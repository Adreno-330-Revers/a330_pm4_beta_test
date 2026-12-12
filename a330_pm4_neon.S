/*
 * ARMv7-A / AArch64 NEON kernels for Adreno 330 (A3xx) ME 96-bit microcode
 *
 * Designed for Replicant / Android (Snapdragon 800 / Krait 400 ARMv7-A NEON
 * and AArch64 targets). Each 96-bit ME slot is 3 x little-endian 32-bit words:
 *   (imm, opc, target) = 12 bytes/slot.
 */

#if defined(__arm__) && (defined(__ARM_NEON__) || defined(__ARM_NEON))

    .syntax unified
    .arch   armv7-a
    .fpu    neon
    .arm
    .text
    .align  2

/*
 * void a330_me_deinterleave_slots_neon(const uint8_t *slot_bytes,
 *                                      uint32_t *imm_out,
 *                                      uint32_t *opc_out,
 *                                      uint32_t *tgt_out,
 *                                      size_t slot_count)
 */
    .global a330_me_deinterleave_slots_neon
    .type   a330_me_deinterleave_slots_neon, %function
a330_me_deinterleave_slots_neon:
    push    {r4, r5}
    ldr     r4, [sp, #8]        @ r4 = slot_count
    cmp     r4, #4
    blo     .Ldeint_tail

.Ldeint_loop4:
    vld3.32 {d0, d2, d4}, [r0]! @ slots 0..1 -> d0=imm, d2=opc, d4=tgt
    vld3.32 {d1, d3, d5}, [r0]! @ slots 2..3 -> d1=imm, d3=opc, d5=tgt
    vst1.32 {q0}, [r1]!         @ imm_out[0..3]
    vst1.32 {q1}, [r2]!         @ opc_out[0..3]
    vst1.32 {q2}, [r3]!         @ tgt_out[0..3]
    sub     r4, r4, #4
    cmp     r4, #4
    bhs     .Ldeint_loop4

.Ldeint_tail:
    cmp     r4, #0
    beq     .Ldeint_done

.Ldeint_loop1:
    ldr     r5, [r0], #4
    str     r5, [r1], #4
    ldr     r5, [r0], #4
    str     r5, [r2], #4
    ldr     r5, [r0], #4
    str     r5, [r3], #4
    subs    r4, r4, #1
    bne     .Ldeint_loop1

.Ldeint_done:
    pop     {r4, r5}
    bx      lr
    .size   a330_me_deinterleave_slots_neon, .-a330_me_deinterleave_slots_neon

/*
 * size_t a330_me_find_last_nz_slot_neon(const uint8_t *slot_bytes,
 *                                       size_t max_slots)
 *
 * Returns 1-based index of the last non-zero 12-byte slot (0 if all zero).
 */
    .global a330_me_find_last_nz_slot_neon
    .type   a330_me_find_last_nz_slot_neon, %function
a330_me_find_last_nz_slot_neon:
    push    {r4, lr}
    add     r2, r1, r1, lsl #1  @ r2 = max_slots * 3
    add     r2, r0, r2, lsl #2  @ r2 = slot_bytes + max_slots * 12

.Lnz_loop4:
    cmp     r1, #4
    blo     .Lnz_tail
    sub     r3, r2, #48
    vld1.32 {q0, q1}, [r3]!
    vld1.32 {q2}, [r3]
    vorr    q0, q0, q1
    vorr    q0, q0, q2
    vorr    d0, d0, d1
    vmov    r3, r12, d0
    orrs    r3, r3, r12
    bne     .Lnz_tail
    sub     r2, r2, #48
    sub     r1, r1, #4
    b       .Lnz_loop4

.Lnz_tail:
    cmp     r1, #0
    beq     .Lnz_ret0

.Lnz_loop1:
    sub     r2, r2, #12
    ldr     r3, [r2]
    ldr     r4, [r2, #4]
    ldr     r12, [r2, #8]
    orr     r3, r3, r4
    orrs    r3, r3, r12
    bne     .Lnz_found
    subs    r1, r1, #1
    bne     .Lnz_loop1

.Lnz_ret0:
    mov     r0, #0
    pop     {r4, pc}

.Lnz_found:
    mov     r0, r1
    pop     {r4, pc}
    .size   a330_me_find_last_nz_slot_neon, .-a330_me_find_last_nz_slot_neon

/*
 * uint32_t a330_me_xor_checksum_neon(const uint32_t *words, size_t word_count)
 */
    .global a330_me_xor_checksum_neon
    .type   a330_me_xor_checksum_neon, %function
a330_me_xor_checksum_neon:
    vmov.i32 q0, #0
    cmp     r1, #4
    blo     .Lxor_reduce

.Lxor_loop4:
    vld1.32 {q1}, [r0]!
    veor    q0, q0, q1
    sub     r1, r1, #4
    cmp     r1, #4
    bhs     .Lxor_loop4

.Lxor_reduce:
    veor    d0, d0, d1
    vmov    r2, r3, d0
    eor     r2, r2, r3

    cmp     r1, #0
    beq     .Lxor_done

.Lxor_tail:
    ldr     r3, [r0], #4
    eor     r2, r2, r3
    subs    r1, r1, #1
    bne     .Lxor_tail

.Lxor_done:
    mov     r0, r2
    bx      lr
    .size   a330_me_xor_checksum_neon, .-a330_me_xor_checksum_neon

#elif defined(__aarch64__)

    .text
    .align  2

    .global a330_me_deinterleave_slots_neon
    .type   a330_me_deinterleave_slots_neon, %function
a330_me_deinterleave_slots_neon:
    cmp     x4, #4
    b.lo    .Ldeint64_tail

.Ldeint64_loop4:
    ld3     {v0.4s, v1.4s, v2.4s}, [x0], #48
    st1     {v0.4s}, [x1], #16
    st1     {v1.4s}, [x2], #16
    st1     {v2.4s}, [x3], #16
    sub     x4, x4, #4
    cmp     x4, #4
    b.hs    .Ldeint64_loop4

.Ldeint64_tail:
    cbz     x4, .Ldeint64_done

.Ldeint64_loop1:
    ldr     w5, [x0], #4
    str     w5, [x1], #4
    ldr     w5, [x0], #4
    str     w5, [x2], #4
    ldr     w5, [x0], #4
    str     w5, [x3], #4
    subs    x4, x4, #1
    b.ne    .Ldeint64_loop1

.Ldeint64_done:
    ret
    .size   a330_me_deinterleave_slots_neon, .-a330_me_deinterleave_slots_neon

    .global a330_me_find_last_nz_slot_neon
    .type   a330_me_find_last_nz_slot_neon, %function
a330_me_find_last_nz_slot_neon:
    add     x2, x1, x1, lsl #1
    add     x2, x0, x2, lsl #2

.Lnz64_loop4:
    cmp     x1, #4
    b.lo    .Lnz64_tail
    sub     x3, x2, #48
    ld1     {v0.4s, v1.4s, v2.4s}, [x3]
    orr     v0.16b, v0.16b, v1.16b
    orr     v0.16b, v0.16b, v2.16b
    umaxv   s0, v0.4s
    fmov    w3, s0
    cbnz    w3, .Lnz64_tail
    sub     x2, x2, #48
    sub     x1, x1, #4
    b       .Lnz64_loop4

.Lnz64_tail:
    cbz     x1, .Lnz64_ret0

.Lnz64_loop1:
    sub     x2, x2, #12
    ldr     w3, [x2]
    ldr     w4, [x2, #4]
    ldr     w5, [x2, #8]
    orr     w3, w3, w4
    orr     w3, w3, w5
    cbnz    w3, .Lnz64_found
    subs    x1, x1, #1
    b.ne    .Lnz64_loop1

.Lnz64_ret0:
    mov     x0, #0
    ret

.Lnz64_found:
    mov     x0, x1
    ret
    .size   a330_me_find_last_nz_slot_neon, .-a330_me_find_last_nz_slot_neon

    .global a330_me_xor_checksum_neon
    .type   a330_me_xor_checksum_neon, %function
a330_me_xor_checksum_neon:
    movi    v0.4s, #0
    cmp     x1, #4
    b.lo    .Lxor64_reduce

.Lxor64_loop4:
    ld1     {v1.4s}, [x0], #16
    eor     v0.16b, v0.16b, v1.16b
    sub     x1, x1, #4
    cmp     x1, #4
    b.hs    .Lxor64_loop4

.Lxor64_reduce:
    ext     v1.16b, v0.16b, v0.16b, #8
    eor     v0.16b, v0.16b, v1.16b
    mov     w2, v0.s[0]
    mov     w3, v0.s[1]
    eor     w2, w2, w3
    cbz     x1, .Lxor64_done

.Lxor64_tail:
    ldr     w3, [x0], #4
    eor     w2, w2, w3
    subs    x1, x1, #1
    b.ne    .Lxor64_tail

.Lxor64_done:
    mov     w0, w2
    ret
    .size   a330_me_xor_checksum_neon, .-a330_me_xor_checksum_neon

#endif

    .section .note.GNU-stack,"",%progbits
