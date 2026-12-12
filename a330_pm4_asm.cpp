#include "a330_pm4_isa.h"

#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <map>
#include <sstream>
#include <string>
#include <vector>

static std::string trim(const std::string &s) {
    size_t a = 0;
    while (a < s.size() && std::isspace(static_cast<unsigned char>(s[a]))) {
        a++;
    }
    size_t b = s.size();
    while (b > a && std::isspace(static_cast<unsigned char>(s[b - 1]))) {
        b--;
    }
    return s.substr(a, b - a);
}

static std::string strip_comment(const std::string &line) {
    size_t p = line.find(';');
    size_t h = line.find('#');
    size_t cut = std::string::npos;
    if (p != std::string::npos) cut = p;
    if (h != std::string::npos && (cut == std::string::npos || h < cut)) cut = h;
    return cut == std::string::npos ? line : line.substr(0, cut);
}

static bool parse_u32(const std::string &tok, uint32_t &out) {
    std::string t = trim(tok);
    if (t.empty()) return false;
    char *endp = nullptr;
    unsigned long val = std::strtoul(t.c_str(), &endp, 0);
    if (endp == t.c_str() || *endp != '\0') return false;
    out = static_cast<uint32_t>(val);
    return true;
}

static bool parse_dst_reg(const std::string &tok, uint8_t &reg_out) {
    std::string t = trim(tok);
    if (t == "flags")       { reg_out = 0;  return true; }
    if (t == "r15(pkt_rem)"){ reg_out = 15; return true; }
    if (t == "HW_ADDR")     { reg_out = 17; return true; }
    if (t == "HW_DATA")     { reg_out = 18; return true; }
    if (t == "HW_POLL")     { reg_out = 19; return true; }
    if (t == "HW_CTRL20")   { reg_out = 20; return true; }
    if (t == "HW_ADDR22")   { reg_out = 22; return true; }
    if (t.size() >= 2 && t[0] == 'r') {
        uint32_t v = 0;
        if (parse_u32(t.substr(1), v) && v < 32) {
            reg_out = static_cast<uint8_t>(v);
            return true;
        }
    }
    return false;
}

static bool parse_src_operand(const std::string &tok,
                              uint8_t &reg_out,
                              uint32_t &imm_val,
                              bool &has_imm,
                              uint8_t &stream_op) {
    std::string t = trim(tok);
    if (t == "MEQ_POP") {
        reg_out = 0;
        stream_op = ME_STREAM_MEQ_POP;
        return true;
    }
    if (t == "PKT_HDR") {
        reg_out = 0;
        stream_op = ME_STREAM_HDR_PEEK;
        return true;
    }
    if (t == "r15(pkt_rem)") { reg_out = 15; return true; }
    if (t == "HW_RDATA")     { reg_out = 16; return true; }
    if (t == "CTX_ID")       { reg_out = 21; return true; }
    if (t.size() >= 2 && t[0] == 'r') {
        uint32_t v = 0;
        if (parse_u32(t.substr(1), v) && v < 32) {
            reg_out = static_cast<uint8_t>(v);
            return true;
        }
    }
    uint32_t imm = 0;
    if (parse_u32(t, imm)) {
        reg_out = 17;
        imm_val = imm;
        has_imm = true;
        return true;
    }
    return false;
}

static bool parse_cond(const std::string &cname, uint8_t &cond_out, uint8_t &flow_out) {
    if (cname == "LE")        { cond_out = 0x02; flow_out = ME_FLOW_BCC_TRUE;  return true; }
    if (cname == "LT")        { cond_out = 0x04; flow_out = ME_FLOW_BCC_TRUE;  return true; }
    if (cname == "GE")        { cond_out = 0x06; flow_out = ME_FLOW_BCC_TRUE;  return true; }
    if (cname == "GT")        { cond_out = 0x08; flow_out = ME_FLOW_BCC_TRUE;  return true; }
    if (cname == "NE")        { cond_out = 0x0a; flow_out = ME_FLOW_BCC_TRUE;  return true; }
    if (cname == "EQ")        { cond_out = 0x0c; flow_out = ME_FLOW_BCC_TRUE;  return true; }
    if (cname == "BIT1")      { cond_out = 0x14; flow_out = ME_FLOW_BCC_TRUE;  return true; }
    if (cname == "AHB_RDY")   { cond_out = 0x1a; flow_out = ME_FLOW_BCC_TRUE;  return true; }
    if (cname == "C26")       { cond_out = 0x26; flow_out = ME_FLOW_BCC_TRUE;  return true; }
    if (cname == "CTX_CLEAN") { cond_out = 0x2c; flow_out = ME_FLOW_BCC_TRUE;  return true; }
    if (cname == "C34")       { cond_out = 0x34; flow_out = ME_FLOW_BCC_TRUE;  return true; }

    if (cname == "BIT0")      { cond_out = 0x14; flow_out = ME_FLOW_BCC_FALSE; return true; }
    if (cname == "C18")       { cond_out = 0x18; flow_out = ME_FLOW_BCC_FALSE; return true; }
    if (cname == "AHB_BUSY")  { cond_out = 0x1a; flow_out = ME_FLOW_BCC_FALSE; return true; }
    if (cname == "DRAW_BUSY") { cond_out = 0x1c; flow_out = ME_FLOW_BCC_FALSE; return true; }
    if (cname == "CTX_DIRTY") { cond_out = 0x2c; flow_out = ME_FLOW_BCC_FALSE; return true; }

    if (cname.size() == 5 && cname[0] == 'c' && cname[3] == '_') {
        unsigned int c = 0, p = 0;
        if (std::sscanf(cname.c_str(), "c%02x_%u", &c, &p) == 2 && p <= 1) {
            cond_out = static_cast<uint8_t>(c);
            flow_out = static_cast<uint8_t>(ME_FLOW_BCC_FALSE + p);
            return true;
        }
    }
    return false;
}

static std::vector<std::string> split_char(const std::string &s, char delim) {
    std::vector<std::string> out;
    size_t start = 0;
    while (start <= s.size()) {
        size_t pos = s.find(delim, start);
        if (pos == std::string::npos) {
            out.push_back(trim(s.substr(start)));
            break;
        }
        out.push_back(trim(s.substr(start, pos - start)));
        start = pos + 1;
    }
    return out;
}

static bool resolve_target(const std::string &tok,
                           const std::map<std::string, uint32_t> &labels,
                           uint32_t &out) {
    std::string t = trim(tok);
    auto it = labels.find(t);
    if (it != labels.end()) {
        out = it->second;
        return true;
    }
    return parse_u32(t, out);
}

struct PendingInsn {
    uint32_t line_no;
    uint32_t slot_idx;
    std::string text;
};

struct PendingJT {
    uint32_t line_no;
    uint8_t opcode;
    std::string target_tok;
};

static bool parse_alu_clause(const std::string &clause,
                             a330_me_slot_t &s,
                             std::string &err) {
    size_t sp = 0;
    while (sp < clause.size() && !std::isspace(static_cast<unsigned char>(clause[sp]))) {
        sp++;
    }
    std::string op = clause.substr(0, sp);
    std::string rest = trim(clause.substr(sp));
    auto args = split_char(rest, ',');

    bool has_imm = false;
    uint32_t imm_val = 0;
    uint8_t st = s.stream_op;

    if (op == "st_bank") {
        if (args.size() != 2) { err = "st_bank expects 2 operands"; return false; }
        std::string idx = args[0];
        if (idx.size() < 3 || idx.front() != '[' || idx.back() != ']') {
            err = "st_bank index must be [reg/imm]";
            return false;
        }
        idx = trim(idx.substr(1, idx.size() - 2));
        s.alu_op = ME_ALU_MOV;
        s.dst = 13;
        if (!parse_src_operand(idx, s.src_a, imm_val, has_imm, st) ||
            !parse_src_operand(args[1], s.src_b, imm_val, has_imm, st)) {
            err = "invalid st_bank operand";
            return false;
        }
    } else if (op == "ld_bank") {
        if (args.size() != 2) { err = "ld_bank expects 2 operands"; return false; }
        std::string idx = args[1];
        if (idx.size() < 3 || idx.front() != '[' || idx.back() != ']') {
            err = "ld_bank index must be [reg/imm]";
            return false;
        }
        idx = trim(idx.substr(1, idx.size() - 2));
        s.alu_op = ME_ALU_MOV;
        s.src_b = 13;
        if (!parse_dst_reg(args[0], s.dst) ||
            !parse_src_operand(idx, s.src_a, imm_val, has_imm, st)) {
            err = "invalid ld_bank operand";
            return false;
        }
    } else if (op == "mov") {
        if (args.size() != 2) { err = "mov expects 2 operands"; return false; }
        s.alu_op = ME_ALU_MOV;
        s.src_a = 0;
        if (!parse_dst_reg(args[0], s.dst) ||
            !parse_src_operand(args[1], s.src_b, imm_val, has_imm, st)) {
            err = "invalid mov operand";
            return false;
        }
    } else if (op == "mov0") {
        if (args.size() != 3) { err = "mov0 expects 3 operands"; return false; }
        s.alu_op = ME_ALU_MOV;
        if (!parse_dst_reg(args[0], s.dst) ||
            !parse_src_operand(args[1], s.src_a, imm_val, has_imm, st) ||
            !parse_src_operand(args[2], s.src_b, imm_val, has_imm, st)) {
            err = "invalid mov0 operand";
            return false;
        }
    } else if (op == "btst") {
        if (args.size() != 2) { err = "btst expects 2 operands"; return false; }
        s.alu_op = ME_ALU_SHR;
        s.dst = 0;
        if (!parse_src_operand(args[0], s.src_b, imm_val, has_imm, st) ||
            !parse_src_operand(args[1], s.src_a, imm_val, has_imm, st)) {
            err = "invalid btst operand";
            return false;
        }
    } else if (op == "cmp") {
        if (args.size() != 2) { err = "cmp expects 2 operands"; return false; }
        s.alu_op = ME_ALU_CMP;
        s.dst = 0;
        if (!parse_src_operand(args[0], s.src_b, imm_val, has_imm, st) ||
            !parse_src_operand(args[1], s.src_a, imm_val, has_imm, st)) {
            err = "invalid cmp operand";
            return false;
        }
    } else {
        uint8_t alu_code = 0xff;
        if (op == "shr")      alu_code = ME_ALU_SHR;
        else if (op == "shl") alu_code = ME_ALU_SHL;
        else if (op == "ror") alu_code = ME_ALU_ROR;
        else if (op == "rol") alu_code = ME_ALU_ROL;
        else if (op == "and") alu_code = ME_ALU_AND;
        else if (op == "or")  alu_code = ME_ALU_OR;
        else if (op == "xor") alu_code = ME_ALU_XOR;
        else if (op == "add") alu_code = ME_ALU_ADD;
        else if (op == "sub") alu_code = ME_ALU_SUB;
        else if (op.rfind("alu_", 0) == 0 && op.size() == 6) {
            unsigned int v = 0;
            if (std::sscanf(op.c_str(), "alu_%02x", &v) == 1) {
                alu_code = static_cast<uint8_t>(v);
            }
        }
        if (alu_code == 0xff) {
            err = "unknown ALU mnemonic '" + op + "'";
            return false;
        }
        if (args.size() != 3) {
            err = op + " expects 3 operands";
            return false;
        }
        s.alu_op = alu_code;
        if (!parse_dst_reg(args[0], s.dst) ||
            !parse_src_operand(args[1], s.src_b, imm_val, has_imm, st) ||
            !parse_src_operand(args[2], s.src_a, imm_val, has_imm, st)) {
            err = "invalid operand for " + op;
            return false;
        }
    }

    if (has_imm) {
        s.imm = imm_val;
    }
    s.stream_op = st;
    return true;
}

static bool is_flow_or_mod_clause(const std::string &clause) {
    if (clause == "nop" || clause == "ret" || clause == "jt_dispatch" ||
        clause == "MEQ_DROP" || clause == "poll_mem_tick" || clause == "scratch_wr" ||
        clause.rfind("next_pkt", 0) == 0 || clause.rfind("jmp", 0) == 0 ||
        clause.rfind("call", 0) == 0 || clause.rfind("b.", 0) == 0 ||
        clause.rfind("spec_", 0) == 0) {
        return true;
    }
    return false;
}

static bool parse_flow_clause(const std::string &clause,
                              const std::map<std::string, uint32_t> &labels,
                              a330_me_slot_t &s,
                              std::string &err) {
    if (clause == "MEQ_DROP") {
        s.stream_op = ME_STREAM_MEQ_POP;
        return true;
    }
    if (clause == "nop") {
        s.flow_op = ME_FLOW_NONE;
        return true;
    }
    if (clause == "ret") {
        s.flow_op = ME_FLOW_RET;
        return true;
    }
    if (clause == "jt_dispatch") {
        s.flow_op = ME_FLOW_JT_DISPATCH;
        return true;
    }
    if (clause == "poll_mem_tick") {
        s.flow_op = ME_FLOW_SPECIAL;
        s.cond = 0x17;
        return true;
    }
    if (clause == "scratch_wr") {
        s.flow_op = ME_FLOW_SPECIAL;
        s.cond = 0x21;
        return true;
    }
    if (clause == "next_pkt" || clause == "next_pkt (delay)") {
        s.flow_op = ME_FLOW_SPECIAL;
        s.cond = 0x19;
        s.stream_op = ME_STREAM_MEQ_POP;
        return true;
    }
    if (clause.rfind("spec_", 0) == 0) {
        uint32_t c = 0;
        if (!parse_u32(clause.substr(5), c) || c > 0x3f) {
            err = "invalid spec_XX";
            return false;
        }
        s.flow_op = ME_FLOW_SPECIAL;
        s.cond = static_cast<uint8_t>(c);
        return true;
    }
    if (clause.rfind("jmp ", 0) == 0) {
        std::string rest = trim(clause.substr(4));
        if (rest == "0x000 / delay_nop" || rest == "0x000 (NEXT_PKT)") {
            s.flow_op = ME_FLOW_JMP;
            s.target = 0;
            return true;
        }
        size_t sp = rest.find_first_of(" \t/");
        if (sp != std::string::npos) {
            rest = trim(rest.substr(0, sp));
        }
        uint32_t tgt = 0;
        if (!resolve_target(rest, labels, tgt)) {
            err = "unresolved jmp target '" + rest + "'";
            return false;
        }
        s.flow_op = ME_FLOW_JMP;
        s.target = tgt;
        return true;
    }
    if (clause.rfind("call ", 0) == 0) {
        std::string rest = trim(clause.substr(5));
        uint32_t tgt = 0;
        if (!resolve_target(rest, labels, tgt)) {
            err = "unresolved call target '" + rest + "'";
            return false;
        }
        s.flow_op = ME_FLOW_CALL;
        s.target = tgt;
        return true;
    }
    if (clause.rfind("b.", 0) == 0) {
        size_t sp = clause.find_first_of(" \t");
        if (sp == std::string::npos) {
            err = "branch missing target";
            return false;
        }
        std::string cname = clause.substr(2, sp - 2);
        std::string rest = trim(clause.substr(sp + 1));
        uint8_t cond = 0, flow = 0;
        if (!parse_cond(cname, cond, flow)) {
            err = "unknown branch condition '" + cname + "'";
            return false;
        }
        uint32_t tgt = 0;
        if (!resolve_target(rest, labels, tgt)) {
            err = "unresolved branch target '" + rest + "'";
            return false;
        }
        s.cond = cond;
        s.flow_op = flow;
        s.target = tgt;
        return true;
    }

    err = "unknown flow clause '" + clause + "'";
    return false;
}

static inline void write_le32(std::vector<uint8_t> &buf, size_t off, uint32_t v) {
    buf[off + 0] = static_cast<uint8_t>(v & 0xffu);
    buf[off + 1] = static_cast<uint8_t>((v >> 8) & 0xffu);
    buf[off + 2] = static_cast<uint8_t>((v >> 16) & 0xffu);
    buf[off + 3] = static_cast<uint8_t>((v >> 24) & 0xffu);
}

static inline void write_le16(std::vector<uint8_t> &buf, size_t off, uint16_t v) {
    buf[off + 0] = static_cast<uint8_t>(v & 0xffu);
    buf[off + 1] = static_cast<uint8_t>((v >> 8) & 0xffu);
}

int main(int argc, char **argv) {
    if (argc < 3) {
        std::fprintf(stderr, "Usage: %s <input.asm> <output.fw>\n", argv[0]);
        return 1;
    }

    std::ifstream ifs(argv[1]);
    if (!ifs) {
        std::fprintf(stderr, "Error: cannot open '%s'\n", argv[1]);
        return 1;
    }

    uint32_t header_pad = 0;
    uint32_t version = 0;
    bool has_version = false;
    uint32_t slot_count = A330_ME_MAX_SLOTS;
    uint32_t jt_slot = A330_ME_JT_SLOT;
    std::string jt_default_tok = "0x0002";

    std::map<std::string, uint32_t> labels;
    std::vector<PendingInsn> insns;
    std::vector<PendingJT> jt_entries;

    std::string raw_line;
    uint32_t line_no = 0;
    uint32_t cur_slot = 0;

    while (std::getline(ifs, raw_line)) {
        line_no++;
        std::string line = trim(strip_comment(raw_line));
        if (line.empty()) {
            continue;
        }

        if (line[0] == '.') {
            std::istringstream iss(line);
            std::string dir;
            iss >> dir;
            if (dir == ".header_pad") {
                std::string val;
                iss >> val;
                if (!parse_u32(val, header_pad)) {
                    std::fprintf(stderr, "Line %u: invalid .header_pad\n", line_no);
                    return 1;
                }
            } else if (dir == ".version") {
                std::string val;
                iss >> val;
                if (!parse_u32(val, version)) {
                    std::fprintf(stderr, "Line %u: invalid .version\n", line_no);
                    return 1;
                }
                has_version = true;
            } else if (dir == ".slot_count") {
                std::string val;
                iss >> val;
                if (!parse_u32(val, slot_count) || slot_count == 0 || slot_count > A330_ME_MAX_SLOTS) {
                    std::fprintf(stderr, "Line %u: invalid .slot_count\n", line_no);
                    return 1;
                }
            } else if (dir == ".jt_slot") {
                std::string val;
                iss >> val;
                if (!parse_u32(val, jt_slot)) {
                    std::fprintf(stderr, "Line %u: invalid .jt_slot\n", line_no);
                    return 1;
                }
            } else if (dir == ".jt_default") {
                iss >> jt_default_tok;
            } else if (dir == ".jt") {
                std::string op_s, tgt_s;
                iss >> op_s >> tgt_s;
                uint32_t op_v = 0;
                if (!parse_u32(op_s, op_v) || op_v < A330_ME_JT_OP_BASE ||
                    op_v >= A330_ME_JT_OP_BASE + A330_ME_JT_OP_COUNT || tgt_s.empty()) {
                    std::fprintf(stderr, "Line %u: invalid .jt directive\n", line_no);
                    return 1;
                }
                jt_entries.push_back({line_no, static_cast<uint8_t>(op_v), tgt_s});
            } else {
                std::fprintf(stderr, "Line %u: unknown directive '%s'\n", line_no, dir.c_str());
                return 1;
            }
            continue;
        }

        if (line.back() == ':') {
            std::string lbl = trim(line.substr(0, line.size() - 1));
            if (lbl.empty()) {
                std::fprintf(stderr, "Line %u: empty label\n", line_no);
                return 1;
            }
            labels[lbl] = cur_slot;
            continue;
        }

        if (cur_slot >= jt_slot) {
            std::fprintf(stderr, "Line %u: code exceeds jump table slot 0x%x\n", line_no, jt_slot);
            return 1;
        }
        insns.push_back({line_no, cur_slot, line});
        cur_slot++;
    }

    std::vector<uint8_t> out(A330_ME_HEADER_BYTES + slot_count * A330_ME_SLOT_BYTES, 0);
    write_le32(out, 0, header_pad);

    for (const auto &pi : insns) {
        a330_me_slot_t s;
        std::memset(&s, 0, sizeof(s));
        s.flow_op = ME_FLOW_NONE;

        auto clauses = split_char(pi.text, '|');
        std::string err;
        for (size_t ci = 0; ci < clauses.size(); ci++) {
            const std::string &c = clauses[ci];
            if (c.empty()) {
                continue;
            }
            if (ci == 0 && !is_flow_or_mod_clause(c)) {
                if (!parse_alu_clause(c, s, err)) {
                    std::fprintf(stderr, "Line %u (slot 0x%03x): %s\n",
                                 pi.line_no, pi.slot_idx, err.c_str());
                    return 1;
                }
            } else {
                if (!parse_flow_clause(c, labels, s, err)) {
                    std::fprintf(stderr, "Line %u (slot 0x%03x): %s\n",
                                 pi.line_no, pi.slot_idx, err.c_str());
                    return 1;
                }
            }
        }

        if (pi.slot_idx == 0 && has_version) {
            s.imm = version;
        }
        uint32_t opc = a330_me_encode_opc(&s);
        size_t off = A330_ME_HEADER_BYTES + pi.slot_idx * A330_ME_SLOT_BYTES;
        write_le32(out, off + 0, s.imm);
        write_le32(out, off + 4, opc);
        write_le32(out, off + 8, s.target);
    }

    uint32_t jt_def_val = A330_ME_DEFAULT_STUB;
    if (!resolve_target(jt_default_tok, labels, jt_def_val)) {
        std::fprintf(stderr, "Error: unresolved .jt_default '%s'\n", jt_default_tok.c_str());
        return 1;
    }

    uint16_t jt_targets[A330_ME_JT_OP_COUNT];
    for (size_t i = 0; i < A330_ME_JT_OP_COUNT; i++) {
        jt_targets[i] = static_cast<uint16_t>(jt_def_val);
    }
    for (const auto &je : jt_entries) {
        uint32_t tgt = 0;
        if (!resolve_target(je.target_tok, labels, tgt) || tgt > 0xffffu) {
            std::fprintf(stderr, "Line %u: unresolved .jt target '%s'\n",
                         je.line_no, je.target_tok.c_str());
            return 1;
        }
        jt_targets[je.opcode - A330_ME_JT_OP_BASE] = static_cast<uint16_t>(tgt);
    }

    for (size_t row = 0; row < A330_ME_JT_ROWS; row++) {
        size_t off = A330_ME_HEADER_BYTES + (jt_slot + row) * A330_ME_SLOT_BYTES;
        for (size_t col = 0; col < 4; col++) {
            write_le16(out, off + col * 2, jt_targets[row * 4 + col]);
        }
    }

    std::ofstream ofs(argv[2], std::ios::binary);
    if (!ofs || !ofs.write(reinterpret_cast<const char *>(out.data()),
                           static_cast<std::streamsize>(out.size()))) {
        std::fprintf(stderr, "Error: failed to write '%s'\n", argv[2]);
        return 1;
    }

    std::printf("[+] Assembled %zu instructions + %u JT slots -> %s (%zu bytes, xor32=0x%08x)\n",
                insns.size(), A330_ME_JT_ROWS, argv[2], out.size(),
                a330_me_xor_checksum(reinterpret_cast<const uint32_t *>(out.data()), out.size() / 4u));
    return 0;
}
