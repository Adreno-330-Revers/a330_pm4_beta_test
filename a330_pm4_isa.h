#ifndef A330_PM4_ISA_H
#define A330_PM4_ISA_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/*
 * Adreno 330 (A3xx) CP MicroEngine (ME) 96-bit microcode format
 *
 * File layout (a330_pm4.fw):
 *   word[0]               : 0x00000000 (header pad, skipped by kernel loader)
 *   word[1 .. len-1]      : 768 x 3-dword (96-bit) ME RAM slots
 *     slot[0].imm (word[1]) is also read by Linux/KGSL as the firmware version
 *     (0x00330043 in a330_pm4.fw).
 *
 * Each 96-bit slot (byte offset 4 + 12 * idx):
 *   word 0 : imm    (32-bit immediate, selected when srcA==17 or srcB==17)
 *   word 1 : opc    (32-bit VLIW ALU + control word)
 *   word 2 : target (32-bit instruction index for JMP / CALL / Bcc)
 *
 * opc bitfields:
 *   [31:30] : stream_op (0=none, 1=HDR_PEEK, 3=MEQ_POP)
 *   [29:24] : cond / special (6-bit condition code or 0x19 for NEXT_PKT)
 *   [23:21] : flow_op:
 *             0 = SPECIAL (NEXT_PKT / WAIT_POLL / SCRATCH)
 *             1 = ALU only
 *             2 = JMP target (target==0 returns to main loop @ 0x000)
 *             3 = CALL target
 *             4 = RET
 *             5 = JT_DISPATCH
 *             6 = Bcc (polarity 0 / wait-while / if-false)
 *             7 = Bcc (polarity 1 / if-true)
 *   [20:16] : alu_op
 *   [15]    : reserved (always 0 in a330_pm4.fw)
 *   [14:10] : dst  (0..31)
 *   [9:5]   : srcA (0..31; 17 = IMM)
 *   [4:0]   : srcB (0..31; 17 = IMM; 0 with stream_op 1=HDR, 3=MEQ_POP)
 *
 * Context bank & bus address conventions:
 *   - r12 holds (CTX_ID << 10) = 0x000 or 0x400; sub_2aa remaps [0x2000..0x23ff]
 *     into the active hardware context bank.
 *   - Bit 0x8000 on 16-bit GPU register addresses disables address auto-increment
 *     on the internal bus (NO_AUTOINC, matching Type-0 non-increment writes).
 *   - High-bit constants written to HW_ADDR (0x8100ffff..0xc3000000) are ME
 *     internal bus controller commands, not MMIO registers.
 */

#define A330_ME_HEADER_BYTES   4u
#define A330_ME_SLOT_BYTES     12u
#define A330_ME_MAX_SLOTS      768u
#define A330_ME_JT_SLOT        0x2e4u /* byte offset 0x22b4 = 4 + 740 * 12 */
#define A330_ME_JT_ROWS        28u
#define A330_ME_JT_OP_BASE     0x10u
#define A330_ME_JT_OP_COUNT    (A330_ME_JT_ROWS * 4u) /* 112: 0x10..0x7f */
#define A330_ME_DEFAULT_STUB   0x0002u
#define A330_REG_NO_AUTOINC    0x8000u

enum a330_me_stream_op {
    ME_STREAM_NONE     = 0,
    ME_STREAM_HDR_PEEK = 1,
    ME_STREAM_RESV2    = 2,
    ME_STREAM_MEQ_POP  = 3,
};

enum a330_me_flow_op {
    ME_FLOW_SPECIAL     = 0,
    ME_FLOW_NONE        = 1,
    ME_FLOW_JMP         = 2,
    ME_FLOW_CALL        = 3,
    ME_FLOW_RET         = 4,
    ME_FLOW_JT_DISPATCH = 5,
    ME_FLOW_BCC_FALSE   = 6,
    ME_FLOW_BCC_TRUE    = 7,
};

enum a330_me_alu_op {
    ME_ALU_MOV  = 0x00,
    ME_ALU_SHR  = 0x01, // dst==r0 acts as BTST (bit test)
    ME_ALU_SHL  = 0x02,
    ME_ALU_ROR  = 0x03,
    ME_ALU_ROL  = 0x04,
    ME_ALU_AND  = 0x08,
    ME_ALU_OR   = 0x09,
    ME_ALU_XOR  = 0x0a,
    ME_ALU_CMP  = 0x0f,
    ME_ALU_ADD  = 0x10,
    ME_ALU_SUB  = 0x13,
};

// Internal ME bus controller commands written to HW_ADDR / HW_ADDR22
enum a330_me_bus_cmd {
    ME_BUS_SET_READ_MODE      = 0x8100ffffu,
    ME_BUS_SCRATCH_READ_ADDR  = 0x8300ffffu,
    ME_BUS_SCRATCH_READ_CTL   = 0x8400ffffu,
    ME_BUS_CONST_FLUSH_93     = 0x9300ffffu,
    ME_BUS_CONST_ADDR_94      = 0x9400ffffu,
    ME_BUS_PREEMPT_CTL_96     = 0x9600ffffu,
    ME_BUS_PREEMPT_CTL_9C     = 0x9c00ffffu,
    ME_BUS_AHB_READ_TRIG      = 0x9e00ffffu,
    ME_BUS_REG_READ_TRIG      = 0x9f00ffffu,
    ME_BUS_PROT_INIT_A3       = 0xa300ffffu,
    ME_BUS_SET_PROTECTED_MODE = 0xa400ffffu,
    ME_BUS_CTX_RELEASE        = 0xc1000000u,
    ME_BUS_CTX_SWITCH         = 0xc2000100u,
    ME_BUS_CTX_SYNC_DONE      = 0xc3000000u,
};

typedef struct a330_me_slot {
    uint32_t imm;
    uint32_t opc;
    uint32_t target;
    uint8_t  stream_op;
    uint8_t  cond;
    uint8_t  flow_op;
    uint8_t  alu_op;
    uint8_t  dst;
    uint8_t  src_a;
    uint8_t  src_b;
} a330_me_slot_t;

typedef struct a330_me_jt_entry {
    uint8_t  opcode;
    uint16_t target;
    const char *pm4_name;
} a330_me_jt_entry_t;

typedef struct a330_me_image {
    uint32_t header_pad;
    uint32_t version;
    uint32_t xor_checksum;
    size_t   slot_count;
    size_t   code_end_slot;
    a330_me_slot_t     slots[A330_ME_MAX_SLOTS];
    a330_me_jt_entry_t jt[A330_ME_JT_OP_COUNT];
} a330_me_image_t;

// Low-level NEON / portable slot kernels
#if defined(A330_USE_NEON_ASM) && \
    ((defined(__arm__) && (defined(__ARM_NEON__) || defined(__ARM_NEON))) || defined(__aarch64__))
void a330_me_deinterleave_slots_neon(const uint8_t *slot_bytes,
                                     uint32_t *imm_out,
                                     uint32_t *opc_out,
                                     uint32_t *tgt_out,
                                     size_t slot_count);
size_t a330_me_find_last_nz_slot_neon(const uint8_t *slot_bytes, size_t max_slots);
uint32_t a330_me_xor_checksum_neon(const uint32_t *words, size_t word_count);
#endif

void a330_me_deinterleave_slots(const uint8_t *slot_bytes,
                                uint32_t *imm_out,
                                uint32_t *opc_out,
                                uint32_t *tgt_out,
                                size_t slot_count);
size_t a330_me_find_last_nz_slot(const uint8_t *slot_bytes, size_t max_slots);
uint32_t a330_me_xor_checksum(const uint32_t *words, size_t word_count);
const char *a330_me_backend_name(void);

int a330_me_parse(const uint8_t *buf, size_t len, a330_me_image_t *out);
void a330_me_decode_slot(uint32_t imm, uint32_t opc, uint32_t target, a330_me_slot_t *out);
uint32_t a330_me_encode_opc(const a330_me_slot_t *s);
const char *a330_pm4_opcode_name(uint8_t opcode);
const char *a330_me_bus_cmd_name(uint32_t addr);
const char *a330_gpu_reg_name(uint32_t reg_addr);
int a330_me_format_imm_note(uint32_t imm, char *buf, size_t buf_sz);
const char *a330_me_cond_name(uint8_t cond, uint8_t flow_op);
void a330_me_format_insn(const a330_me_slot_t *s, char *buf, size_t buf_sz);

#ifdef __cplusplus
}
#endif

#endif // A330_PM4_ISA_H
