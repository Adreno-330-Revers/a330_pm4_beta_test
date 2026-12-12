#include "a330_pm4_isa.h"

#include <stdio.h>
#include <string.h>

#if defined(A330_USE_NEON_ASM) && \
    ((defined(__arm__) && (defined(__ARM_NEON__) || defined(__ARM_NEON))) || defined(__aarch64__))
#define A330_HAS_NEON_ASM 1
#else
#define A330_HAS_NEON_ASM 0
#endif

static inline uint32_t read_le32(const uint8_t *p) {
    return (uint32_t)p[0]
         | ((uint32_t)p[1] << 8)
         | ((uint32_t)p[2] << 16)
         | ((uint32_t)p[3] << 24);
}

static inline uint16_t read_le16(const uint8_t *p) {
    return (uint16_t)p[0] | ((uint16_t)p[1] << 8);
}

const char *a330_me_backend_name(void) {
#if A330_HAS_NEON_ASM
#if defined(__aarch64__)
    return "AArch64 NEON ASM";
#else
    return "ARMv7-A NEON ASM";
#endif
#else
    return "portable C99";
#endif
}

void a330_me_deinterleave_slots(const uint8_t *slot_bytes,
                                uint32_t *imm_out,
                                uint32_t *opc_out,
                                uint32_t *tgt_out,
                                size_t slot_count) {
#if A330_HAS_NEON_ASM
    a330_me_deinterleave_slots_neon(slot_bytes, imm_out, opc_out, tgt_out, slot_count);
#else
    for (size_t i = 0; i < slot_count; i++) {
        const uint8_t *p = slot_bytes + i * A330_ME_SLOT_BYTES;
        imm_out[i] = read_le32(p);
        opc_out[i] = read_le32(p + 4);
        tgt_out[i] = read_le32(p + 8);
    }
#endif
}

size_t a330_me_find_last_nz_slot(const uint8_t *slot_bytes, size_t max_slots) {
#if A330_HAS_NEON_ASM
    return a330_me_find_last_nz_slot_neon(slot_bytes, max_slots);
#else
    for (size_t i = max_slots; i > 0; i--) {
        const uint8_t *p = slot_bytes + (i - 1) * A330_ME_SLOT_BYTES;
        if (read_le32(p) || read_le32(p + 4) || read_le32(p + 8)) {
            return i;
        }
    }
    return 0;
#endif
}

uint32_t a330_me_xor_checksum(const uint32_t *words, size_t word_count) {
#if A330_HAS_NEON_ASM
    return a330_me_xor_checksum_neon(words, word_count);
#else
    uint32_t acc = 0;
    const uint8_t *p = (const uint8_t *)words;
    for (size_t i = 0; i < word_count; i++) {
        acc ^= read_le32(p + i * 4);
    }
    return acc;
#endif
}

void a330_me_decode_slot(uint32_t imm, uint32_t opc, uint32_t target, a330_me_slot_t *out) {
    out->imm       = imm;
    out->opc       = opc;
    out->target    = target;
    out->stream_op = (uint8_t)((opc >> 30) & 0x3u);
    out->cond      = (uint8_t)((opc >> 24) & 0x3fu);
    out->flow_op   = (uint8_t)((opc >> 21) & 0x7u);
    out->alu_op    = (uint8_t)((opc >> 16) & 0x1fu);
    out->dst       = (uint8_t)((opc >> 10) & 0x1fu);
    out->src_a     = (uint8_t)((opc >> 5) & 0x1fu);
    out->src_b     = (uint8_t)(opc & 0x1fu);
}

uint32_t a330_me_encode_opc(const a330_me_slot_t *s) {
    return (((uint32_t)(s->stream_op & 0x3u)) << 30)
         | (((uint32_t)(s->cond & 0x3fu))     << 24)
         | (((uint32_t)(s->flow_op & 0x7u))   << 21)
         | (((uint32_t)(s->alu_op & 0x1fu))   << 16)
         | (((uint32_t)(s->dst & 0x1fu))      << 10)
         | (((uint32_t)(s->src_a & 0x1fu))    << 5)
         |  ((uint32_t)(s->src_b & 0x1fu));
}

const char *a330_pm4_opcode_name(uint8_t opcode) {
    switch (opcode) {
    case 0x10: return "CP_NOP";
    case 0x11: return "CP_RECORD_PFP_TIMESTAMP";
    case 0x12: return "CP_WAIT_MEM_WRITES";
    case 0x13: return "CP_WAIT_FOR_ME";
    case 0x14: return "CP_PFP_WAIT_TIMESTAMP";
    case 0x1a: return "CP_SET_PREDICATION";
    case 0x1c: return "CP_PREEMPT_ENABLE";
    case 0x1e: return "CP_PREEMPT_TOKEN";
    case 0x20: return "CP_DRAW_INDX_DELTA";
    case 0x21: return "CP_REG_RMW";
    case 0x22: return "CP_DRAW_INDX";
    case 0x23: return "CP_VIZ_QUERY";
    case 0x24: return "CP_DRAW_AUTO";
    case 0x25: return "CP_SET_STATE";
    case 0x26: return "CP_WAIT_FOR_IDLE";
    case 0x27: return "CP_IM_LOAD";
    case 0x28: return "CP_DRAW_INDIRECT";
    case 0x29: return "CP_DRAW_INDX_INDIRECT";
    case 0x2a: return "CP_IM_LOAD_IMMEDIATE";
    case 0x2b: return "CP_IM_STORE";
    case 0x2c: return "CP_SET_CONSTANT_FULL";
    case 0x2d: return "CP_SET_CONSTANT";
    case 0x2e: return "CP_LOAD_CONSTANT_CONTEXT";
    case 0x2f: return "CP_SET_BIN_DATA";
    case 0x30: return "CP_LOAD_STATE";
    case 0x31: return "CP_RUN_OPENCL";
    case 0x32: return "CP_COND_INDIRECT_BUFFER_PFD";
    case 0x33: return "CP_EXEC_CS_INDIRECT";
    case 0x34: return "CP_DRAW_INDX_BIN";
    case 0x35: return "CP_DRAW_INDX_2_BIN";
    case 0x36: return "CP_DRAW_INDX_2";
    case 0x37: return "CP_INDIRECT_BUFFER_PFD";
    case 0x38: return "CP_DRAW_INDX_OFFSET";
    case 0x39: return "CP_EXEC_CS";
    case 0x3a: return "CP_COND_INDIRECT_BUFFER_PFE";
    case 0x3c: return "CP_WAIT_REG_MEM";
    case 0x3d: return "CP_MEM_WRITE";
    case 0x3e: return "CP_REG_TO_MEM";
    case 0x3f: return "CP_INDIRECT_BUFFER_PFE";
    case 0x40: return "CP_COPY_TO_SCRATCH";
    case 0x41: return "CP_SCRATCH_TO_REG";
    case 0x43: return "CP_SET_DRAW_STATE";
    case 0x44: return "CP_COND_EXEC";
    case 0x45: return "CP_COND_WRITE";
    case 0x46: return "CP_EVENT_WRITE";
    case 0x47: return "CP_COND_REG_EXEC";
    case 0x48: return "CP_ME_INIT";
    case 0x49: return "CP_REG_TO_SCRATCH";
    case 0x4a: return "CP_MEM_WRITE_4A";
    case 0x4c: return "CP_MEQ_TO_SCRATCH_4C";
    case 0x4d: return "CP_SCRATCH_TO_REG_4D";
    case 0x4f: return "CP_MEM_WRITE_CNTR";
    case 0x52: return "CP_WAIT_REG_EQ";
    case 0x53: return "CP_WAIT_REG_GTE";
    case 0x54: return "CP_TYPE0_54";
    case 0x55: return "CP_TYPE0_55";
    case 0x56: return "CP_TYPE0_56";
    case 0x57: return "CP_TYPE0_57";
    case 0x58: return "CP_EVENT_WRITE_SHD";
    case 0x59: return "CP_EVENT_WRITE_CFL";
    case 0x5b: return "CP_EVENT_WRITE_ZPD";
    case 0x5c: return "CP_WAIT_UNTIL_READ";
    case 0x5d: return "CP_WAIT_IB_PFD_COMPLETE";
    case 0x5e: return "CP_UNK_5E";
    case 0x5f: return "CP_SET_PROTECTED_MODE";
    case 0x70: return "CP_CONTEXT_UPDATE_70";
    case 0x71: return "CP_UNK_71";
    case 0x72: return "CP_MEM_WRITE_72";
    case 0x73: return "CP_REG_MEM_ACCUM_73";
    case 0x76: return "CP_REG_RMW_76";
    case 0x7d: return "CP_TYPE0_SINGLE_7D";
    case 0x7e: return "CP_TYPE0_CTX_7E";
    default:   return "CP_UNIMPL";
    }
}

const char *a330_me_bus_cmd_name(uint32_t addr) {
    switch (addr) {
    case ME_BUS_SET_READ_MODE:      return "ME_BUS_SET_READ_MODE (0=AHB,1=REG)";
    case ME_BUS_SCRATCH_READ_ADDR:  return "ME_BUS_SCRATCH_READ_ADDR";
    case ME_BUS_SCRATCH_READ_CTL:   return "ME_BUS_SCRATCH_READ_CTL";
    case ME_BUS_CONST_FLUSH_93:     return "ME_BUS_CONST_FLUSH_93";
    case ME_BUS_CONST_ADDR_94:      return "ME_BUS_CONST_ADDR_94";
    case ME_BUS_PREEMPT_CTL_96:     return "ME_BUS_PREEMPT_CTL_96";
    case ME_BUS_PREEMPT_CTL_9C:     return "ME_BUS_PREEMPT_CTL_9C";
    case ME_BUS_AHB_READ_TRIG:      return "ME_BUS_AHB_READ_TRIG";
    case ME_BUS_REG_READ_TRIG:      return "ME_BUS_REG_READ_TRIG";
    case ME_BUS_PROT_INIT_A3:       return "ME_BUS_PROT_INIT_A3";
    case ME_BUS_SET_PROTECTED_MODE: return "ME_BUS_SET_PROTECTED_MODE";
    case ME_BUS_CTX_RELEASE:        return "ME_BUS_CTX_RELEASE";
    case ME_BUS_CTX_SWITCH:         return "ME_BUS_CTX_SWITCH";
    case ME_BUS_CTX_SYNC_DONE:      return "ME_BUS_CTX_SYNC_DONE";
    default:                        return NULL;
    }
}

const char *a330_gpu_reg_name(uint32_t reg_addr) {
    switch (reg_addr) {
    case 0x0041: return "RBBM_WAIT_IDLE_CLOCKS";
    case 0x01ea: return "CP_AHB_READ_ADDR";
    case 0x01f5: return "CP_ME_WAIT_IDLE";
    case 0x0578: return "CP_SCRATCH_REG0";
    case 0x0600: return "VSC_BIN_SIZE / EVENT_0";
    case 0x0605: return "EVENT_605";
    case 0x060a: return "EVENT_60A";
    case 0x060d: return "CP_MEM_WRITE_ADDR";
    case 0x060e: return "CP_MEM_WRITE_DATA";
    case 0x0612: return "EVENT_612";
    case 0x21e1: return "VFD_BIN_DATA / PC_BIN_BASE";
    case 0x21f0: return "HLSQ_CL_CTRL";
    case 0x21f9: return "VGT_EVENT_INITIATOR";
    case 0x21fc: return "PC_DRAW_INITIATOR";
    case 0x21fd: return "PC_VGT_DRAW_21FD";
    case 0x2208: return "HLSQ_CONST_BASE";
    case 0x2300: return "A3XX_CTX_2300";
    case 0x2304: return "A3XX_CTX_2304";
    case 0x2308: return "A3XX_CTX_2308";
    case 0x230c: return "A3XX_CTX_230C";
    case 0x2348: return "A3XX_CTX_2348";
    case 0x2350: return "A3XX_CTX_2350";
    case 0x2360: return "A3XX_CTX_2360";
    default:     return NULL;
    }
}

int a330_me_format_imm_note(uint32_t imm, char *buf, size_t buf_sz) {
    if (!buf || buf_sz == 0) {
        return 0;
    }
    const char *bus = a330_me_bus_cmd_name(imm);
    if (bus) {
        snprintf(buf, buf_sz, "%s", bus);
        return 1;
    }
    if (imm <= 0xffffu) {
        uint32_t base = imm & 0x7fffu;
        int no_inc = (imm & A330_REG_NO_AUTOINC) != 0;
        const char *reg = a330_gpu_reg_name(base);
        if (reg) {
            if (no_inc) {
                snprintf(buf, buf_sz, "%s | NO_AUTOINC", reg);
            } else {
                snprintf(buf, buf_sz, "%s", reg);
            }
            return 1;
        }
    }
    return 0;
}

const char *a330_me_cond_name(uint8_t cond, uint8_t flow_op) {
    if (flow_op == ME_FLOW_BCC_TRUE) {
        switch (cond) {
        case 0x02: return "LE";
        case 0x04: return "LT";
        case 0x06: return "GE";
        case 0x08: return "GT";
        case 0x0a: return "NE";
        case 0x0c: return "EQ";
        case 0x14: return "BIT1";
        case 0x1a: return "AHB_RDY";
        case 0x26: return "C26";
        case 0x2c: return "CTX_CLEAN";
        case 0x34: return "C34";
        default:   return NULL;
        }
    } else {
        switch (cond) {
        case 0x14: return "BIT0";
        case 0x18: return "C18";
        case 0x1a: return "AHB_BUSY";
        case 0x1c: return "DRAW_BUSY";
        case 0x2c: return "CTX_DIRTY";
        default:   return NULL;
        }
    }
}

int a330_me_parse(const uint8_t *buf, size_t len, a330_me_image_t *out) {
    if (!buf || !out || len < A330_ME_HEADER_BYTES + A330_ME_SLOT_BYTES) {
        return -1;
    }
    if ((len - A330_ME_HEADER_BYTES) % A330_ME_SLOT_BYTES != 0) {
        return -2;
    }

    memset(out, 0, sizeof(*out));
    out->header_pad = read_le32(buf);
    out->slot_count = (len - A330_ME_HEADER_BYTES) / A330_ME_SLOT_BYTES;
    if (out->slot_count > A330_ME_MAX_SLOTS) {
        return -3;
    }

    const uint8_t *slot_bytes = buf + A330_ME_HEADER_BYTES;
    uint32_t imm_soa[A330_ME_MAX_SLOTS];
    uint32_t opc_soa[A330_ME_MAX_SLOTS];
    uint32_t tgt_soa[A330_ME_MAX_SLOTS];

    a330_me_deinterleave_slots(slot_bytes, imm_soa, opc_soa, tgt_soa, out->slot_count);
    for (size_t i = 0; i < out->slot_count; i++) {
        a330_me_decode_slot(imm_soa[i], opc_soa[i], tgt_soa[i], &out->slots[i]);
    }

    out->version = out->slots[0].imm;
    out->xor_checksum = a330_me_xor_checksum((const uint32_t *)buf, len / 4u);

    size_t scan_limit = out->slot_count < A330_ME_JT_SLOT ? out->slot_count : A330_ME_JT_SLOT;
    out->code_end_slot = a330_me_find_last_nz_slot(slot_bytes, scan_limit);

    if (out->slot_count >= A330_ME_JT_SLOT + A330_ME_JT_ROWS) {
        for (size_t row = 0; row < A330_ME_JT_ROWS; row++) {
            const uint8_t *p = slot_bytes + (A330_ME_JT_SLOT + row) * A330_ME_SLOT_BYTES;
            for (size_t col = 0; col < 4; col++) {
                size_t idx = row * 4 + col;
                uint8_t op = (uint8_t)(A330_ME_JT_OP_BASE + idx);
                out->jt[idx].opcode   = op;
                out->jt[idx].target   = read_le16(p + col * 2);
                out->jt[idx].pm4_name = a330_pm4_opcode_name(op);
            }
        }
    }

    return 0;
}

static void fmt_dst_reg(uint8_t reg, char *out, size_t sz) {
    switch (reg) {
    case 0:  snprintf(out, sz, "flags"); break;
    case 15: snprintf(out, sz, "r15(pkt_rem)"); break;
    case 17: snprintf(out, sz, "HW_ADDR"); break;
    case 18: snprintf(out, sz, "HW_DATA"); break;
    case 19: snprintf(out, sz, "HW_POLL"); break;
    case 20: snprintf(out, sz, "HW_CTRL20"); break;
    case 22: snprintf(out, sz, "HW_ADDR22"); break;
    default: snprintf(out, sz, "r%u", reg); break;
    }
}

static void fmt_src_reg(uint8_t reg, uint32_t imm, uint8_t stream_op, char *out, size_t sz) {
    if (reg == 17) {
        if (imm <= 0xf) {
            snprintf(out, sz, "%u", imm);
        } else {
            snprintf(out, sz, "0x%x", imm);
        }
        return;
    }
    if (reg == 0) {
        if (stream_op == ME_STREAM_MEQ_POP) {
            snprintf(out, sz, "MEQ_POP");
        } else if (stream_op == ME_STREAM_HDR_PEEK) {
            snprintf(out, sz, "PKT_HDR");
        } else {
            snprintf(out, sz, "0");
        }
        return;
    }
    switch (reg) {
    case 15: snprintf(out, sz, "r15(pkt_rem)"); break;
    case 16: snprintf(out, sz, "HW_RDATA"); break;
    case 21: snprintf(out, sz, "CTX_ID"); break;
    default: snprintf(out, sz, "r%u", reg); break;
    }
}

void a330_me_format_insn(const a330_me_slot_t *s, char *buf, size_t buf_sz) {
    char alu_part[128] = {0};
    char flow_part[96] = {0};
    char dst[24], sa[32], sb[32];
    int meq_used_as_operand = 0;

    int has_alu = (s->dst != 0 || s->alu_op != 0 || s->src_a != 0 || s->src_b != 0 ||
                   s->stream_op == ME_STREAM_MEQ_POP || s->stream_op == ME_STREAM_HDR_PEEK);

    if (s->flow_op == ME_FLOW_SPECIAL && s->cond == 0x19) {
        has_alu = (s->dst != 0 || s->alu_op != 0 || s->src_b != 0);
    }

    if (has_alu) {
        fmt_dst_reg(s->dst, dst, sizeof(dst));
        fmt_src_reg(s->src_a, s->imm, s->stream_op, sa, sizeof(sa));
        fmt_src_reg(s->src_b, s->imm, s->stream_op, sb, sizeof(sb));

        switch (s->alu_op) {
        case ME_ALU_MOV:
            if (s->dst == 13 && s->src_a != 0) {
                snprintf(alu_part, sizeof(alu_part), "st_bank [%s], %s", sa, sb);
                meq_used_as_operand = (s->src_b == 0);
            } else if (s->src_b == 13 && s->src_a != 0) {
                snprintf(alu_part, sizeof(alu_part), "ld_bank %s, [%s]", dst, sa);
                meq_used_as_operand = 0;
            } else if (s->src_a == 0) {
                snprintf(alu_part, sizeof(alu_part), "mov %s, %s", dst, sb);
                meq_used_as_operand = (s->src_b == 0);
            } else {
                snprintf(alu_part, sizeof(alu_part), "mov0 %s, %s, %s", dst, sa, sb);
                meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            }
            break;
        case ME_ALU_SHR:
            if (s->dst == 0) {
                snprintf(alu_part, sizeof(alu_part), "btst %s, %s", sb, sa);
            } else {
                snprintf(alu_part, sizeof(alu_part), "shr %s, %s, %s", dst, sb, sa);
            }
            meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            break;
        case ME_ALU_SHL:
            snprintf(alu_part, sizeof(alu_part), "shl %s, %s, %s", dst, sb, sa);
            meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            break;
        case ME_ALU_ROR:
            snprintf(alu_part, sizeof(alu_part), "ror %s, %s, %s", dst, sb, sa);
            meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            break;
        case ME_ALU_ROL:
            snprintf(alu_part, sizeof(alu_part), "rol %s, %s, %s", dst, sb, sa);
            meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            break;
        case ME_ALU_AND:
            snprintf(alu_part, sizeof(alu_part), "and %s, %s, %s", dst, sb, sa);
            meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            break;
        case ME_ALU_OR:
            snprintf(alu_part, sizeof(alu_part), "or %s, %s, %s", dst, sb, sa);
            meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            break;
        case ME_ALU_XOR:
            snprintf(alu_part, sizeof(alu_part), "xor %s, %s, %s", dst, sb, sa);
            meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            break;
        case ME_ALU_CMP:
            snprintf(alu_part, sizeof(alu_part), "cmp %s, %s", sb, sa);
            meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            break;
        case ME_ALU_ADD:
            if (s->stream_op != ME_STREAM_NONE && s->src_a == 0) {
                const char *st = (s->stream_op == ME_STREAM_MEQ_POP) ? "MEQ_POP" : "PKT_HDR";
                snprintf(alu_part, sizeof(alu_part), "add %s, %s, %s", dst, sb, st);
                meq_used_as_operand = 1;
            } else {
                snprintf(alu_part, sizeof(alu_part), "add %s, %s, %s", dst, sb, sa);
                meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            }
            break;
        case ME_ALU_SUB:
            snprintf(alu_part, sizeof(alu_part), "sub %s, %s, %s", dst, sb, sa);
            meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            break;
        default:
            snprintf(alu_part, sizeof(alu_part), "alu_%02x %s, %s, %s", s->alu_op, dst, sb, sa);
            meq_used_as_operand = (s->src_a == 0 || s->src_b == 0);
            break;
        }
    }

    switch (s->flow_op) {
    case ME_FLOW_NONE:
        if (!has_alu) {
            snprintf(flow_part, sizeof(flow_part), "nop");
        }
        break;
    case ME_FLOW_JMP:
        if (s->opc == 0x00400000u && s->target == 0) {
            snprintf(flow_part, sizeof(flow_part), "jmp 0x000 / delay_nop");
        } else if (s->target == 0) {
            snprintf(flow_part, sizeof(flow_part), "jmp 0x000 (NEXT_PKT)");
        } else {
            snprintf(flow_part, sizeof(flow_part), "jmp 0x%03x", s->target);
        }
        break;
    case ME_FLOW_CALL:
        snprintf(flow_part, sizeof(flow_part), "call 0x%03x", s->target);
        break;
    case ME_FLOW_RET:
        snprintf(flow_part, sizeof(flow_part), "ret");
        break;
    case ME_FLOW_JT_DISPATCH:
        snprintf(flow_part, sizeof(flow_part), "jt_dispatch");
        break;
    case ME_FLOW_BCC_FALSE:
    case ME_FLOW_BCC_TRUE: {
        const char *cname = a330_me_cond_name(s->cond, s->flow_op);
        if (cname) {
            snprintf(flow_part, sizeof(flow_part), "b.%s 0x%03x", cname, s->target);
        } else {
            snprintf(flow_part, sizeof(flow_part), "b.c%02x_%u 0x%03x",
                     s->cond, s->flow_op & 1u, s->target);
        }
        break;
    }
    case ME_FLOW_SPECIAL:
        if (s->cond == 0x19) {
            snprintf(flow_part, sizeof(flow_part), "next_pkt (delay)");
        } else if (s->cond == 0x17) {
            snprintf(flow_part, sizeof(flow_part), "poll_mem_tick");
        } else if (s->cond == 0x21) {
            snprintf(flow_part, sizeof(flow_part), "scratch_wr");
        } else {
            snprintf(flow_part, sizeof(flow_part), "spec_0x%02x", s->cond);
        }
        break;
    }

    if (s->stream_op == ME_STREAM_MEQ_POP && !meq_used_as_operand &&
        !(s->flow_op == ME_FLOW_SPECIAL && s->cond == 0x19)) {
        if (flow_part[0]) {
            size_t cur = strlen(flow_part);
            snprintf(flow_part + cur, sizeof(flow_part) - cur, " | MEQ_DROP");
        } else {
            snprintf(flow_part, sizeof(flow_part), "MEQ_DROP");
        }
    }

    if (alu_part[0] && flow_part[0]) {
        snprintf(buf, buf_sz, "%-30s | %s", alu_part, flow_part);
    } else if (alu_part[0]) {
        snprintf(buf, buf_sz, "%s", alu_part);
    } else {
        snprintf(buf, buf_sz, "%s", flow_part);
    }
}
