; Adreno 330 ME Firmware Symbolic Assembly (round-trip assemblable)
.header_pad 0x0
.version    0x330043
.slot_count 768
.jt_slot    0x2e4
.jt_default ME_UNIMPL_HALT

; PM4 Type-3 Opcode Jump Table (non-default entries)
.jt 0x10 pkt_10_CP_NOP                    ; CP_NOP
.jt 0x13 pkt_13_CP_WAIT_FOR_ME            ; CP_WAIT_FOR_ME
.jt 0x21 pkt_21_CP_REG_RMW                ; CP_REG_RMW
.jt 0x22 pkt_22_CP_DRAW_INDX              ; CP_DRAW_INDX
.jt 0x26 pkt_26_CP_WAIT_FOR_IDLE          ; CP_WAIT_FOR_IDLE
.jt 0x2d pkt_2d_CP_SET_CONSTANT           ; CP_SET_CONSTANT
.jt 0x2f pkt_2f_CP_SET_BIN_DATA           ; CP_SET_BIN_DATA
.jt 0x30 pkt_30_CP_LOAD_STATE             ; CP_LOAD_STATE
.jt 0x31 pkt_31_CP_RUN_OPENCL             ; CP_RUN_OPENCL
.jt 0x34 pkt_22_CP_DRAW_INDX              ; CP_DRAW_INDX_BIN
.jt 0x35 pkt_35_CP_DRAW_INDX_2_BIN        ; CP_DRAW_INDX_2_BIN
.jt 0x36 pkt_36_CP_DRAW_INDX_2            ; CP_DRAW_INDX_2
.jt 0x3c pkt_3c_CP_WAIT_REG_MEM           ; CP_WAIT_REG_MEM
.jt 0x3d pkt_3d_CP_MEM_WRITE              ; CP_MEM_WRITE
.jt 0x3e pkt_3e_CP_REG_TO_MEM             ; CP_REG_TO_MEM
.jt 0x40 pkt_40_CP_COPY_TO_SCRATCH        ; CP_COPY_TO_SCRATCH
.jt 0x45 pkt_3c_CP_WAIT_REG_MEM           ; CP_COND_WRITE
.jt 0x46 pkt_46_CP_EVENT_WRITE            ; CP_EVENT_WRITE
.jt 0x47 pkt_10_CP_NOP                    ; CP_COND_REG_EXEC
.jt 0x48 pkt_48_CP_ME_INIT                ; CP_ME_INIT
.jt 0x49 pkt_49_CP_REG_TO_SCRATCH         ; CP_REG_TO_SCRATCH
.jt 0x4c pkt_4c_CP_MEQ_TO_SCRATCH_4C      ; CP_MEQ_TO_SCRATCH_4C
.jt 0x4d pkt_4d_CP_SCRATCH_TO_REG_4D      ; CP_SCRATCH_TO_REG_4D
.jt 0x52 pkt_52_CP_WAIT_REG_EQ            ; CP_WAIT_REG_EQ
.jt 0x53 pkt_53_CP_WAIT_REG_GTE           ; CP_WAIT_REG_GTE
.jt 0x54 pkt_54_CP_TYPE0_54               ; CP_TYPE0_54
.jt 0x55 pkt_55_CP_TYPE0_55               ; CP_TYPE0_55
.jt 0x56 pkt_54_CP_TYPE0_54               ; CP_TYPE0_56
.jt 0x57 pkt_54_CP_TYPE0_54               ; CP_TYPE0_57
.jt 0x58 pkt_58_CP_EVENT_WRITE_SHD        ; CP_EVENT_WRITE_SHD
.jt 0x59 pkt_59_CP_EVENT_WRITE_CFL        ; CP_EVENT_WRITE_CFL
.jt 0x5b pkt_5b_CP_EVENT_WRITE_ZPD        ; CP_EVENT_WRITE_ZPD
.jt 0x5c pkt_5c_CP_WAIT_UNTIL_READ        ; CP_WAIT_UNTIL_READ
.jt 0x5e pkt_5e_CP_UNK_5E                 ; CP_UNK_5E
.jt 0x5f pkt_5f_CP_SET_PROTECTED_MODE     ; CP_SET_PROTECTED_MODE
.jt 0x70 pkt_70_CP_CONTEXT_UPDATE_70      ; CP_CONTEXT_UPDATE_70
.jt 0x71 pkt_71_CP_UNK_71                 ; CP_UNK_71
.jt 0x72 pkt_72_CP_MEM_WRITE_72           ; CP_MEM_WRITE_72
.jt 0x73 pkt_73_CP_REG_MEM_ACCUM_73       ; CP_REG_MEM_ACCUM_73
.jt 0x76 pkt_76_CP_REG_RMW_76             ; CP_REG_RMW_76
.jt 0x7d pkt_7d_CP_TYPE0_SINGLE_7D        ; CP_TYPE0_SINGLE_7D
.jt 0x7e pkt_7e_CP_TYPE0_CTX_7E           ; CP_TYPE0_CTX_7E


ME_MAIN_DISPATCH:
    mov r1, MEQ_POP
    mov flags, r10                 | jt_dispatch

ME_UNIMPL_HALT:
    mov HW_ADDR, 0x60
    mov HW_DATA, 0x200

loc_004:
    jmp loc_004

pkt_7d_CP_TYPE0_SINGLE_7D:
    and HW_ADDR, r1, 0xffff
    mov HW_DATA, MEQ_POP           | next_pkt (delay)
    jmp 0x000 / delay_nop

pkt_7e_CP_TYPE0_CTX_7E:
    b.C34 ME_MAIN_DISPATCH

loc_009:
    call sub_241

pkt_55_CP_TYPE0_55:
    b.CTX_DIRTY loc_009
    and r2, MEQ_POP, 0xffff
    or HW_ADDR, r2, r12
    mov HW_DATA, MEQ_POP           | next_pkt (delay)
    jmp 0x000 / delay_nop

loc_00f:
    call sub_241

pkt_54_CP_TYPE0_54:

pkt_56_CP_TYPE0_56:

pkt_57_CP_TYPE0_57:
    b.CTX_DIRTY loc_00f
    and HW_ADDR, MEQ_POP, 0xffff
    mov HW_DATA, MEQ_POP           | next_pkt (delay)
    jmp 0x000 / delay_nop

pkt_22_CP_DRAW_INDX:

pkt_34_CP_DRAW_INDX_BIN:
    b.DRAW_BUSY pkt_22_CP_DRAW_INDX
    b.C26 loc_017
    call sub_250

loc_017:
    mov HW_CTRL20, 1
    mov r3, MEQ_POP
    or HW_ADDR, r12, 0x21fc                              ; PC_DRAW_INITIATOR
    mov HW_DATA, r3                | jmp 0x000 (NEXT_PKT)

pkt_36_CP_DRAW_INDX_2:
    b.DRAW_BUSY pkt_36_CP_DRAW_INDX_2
    sub r15(pkt_rem), r15(pkt_rem), 1
    b.C26 loc_01f
    call sub_250

loc_01f:
    mov flags, MEQ_POP
    mov HW_CTRL20, 1
    mov r3, MEQ_POP
    or HW_ADDR, r12, 0x21fc                              ; PC_DRAW_INITIATOR
    mov HW_DATA, r3
    cmp r15(pkt_rem), 0x3fff
    b.EQ ME_MAIN_DISPATCH
    or HW_ADDR, r12, 0xa1fd                              ; PC_VGT_DRAW_21FD | NO_AUTOINC
    mov HW_DATA, MEQ_POP           | next_pkt (delay)
    jmp 0x000 / delay_nop

pkt_35_CP_DRAW_INDX_2_BIN:
    jmp 0x000 / delay_nop

pkt_26_CP_WAIT_FOR_IDLE:
    mov HW_ADDR, 0x41                                    ; RBBM_WAIT_IDLE_CLOCKS
    mov HW_DATA, 0x7bff            | MEQ_DROP
    mov HW_ADDR, 0x1f5                                   ; CP_ME_WAIT_IDLE
    mov HW_DATA, 0                 | jmp 0x000 (NEXT_PKT)

pkt_13_CP_WAIT_FOR_ME:
    mov HW_ADDR, 0x1f5             | MEQ_DROP            ; CP_ME_WAIT_IDLE
    mov HW_DATA, 0                 | jmp 0x000 (NEXT_PKT)

pkt_46_CP_EVENT_WRITE:
    and r2, PKT_HDR, 0x1f
    cmp r2, 0x16
    b.EQ loc_043
    cmp r2, 2
    b.EQ loc_04a
    cmp r2, 3
    b.EQ loc_051
    cmp r2, 4
    b.EQ pkt_59_CP_EVENT_WRITE_CFL
    cmp r2, 0x15
    b.EQ pkt_5b_CP_EVENT_WRITE_ZPD
    or HW_ADDR, r12, 0x21f9                              ; VGT_EVENT_INITIATOR
    mov HW_DATA, r2                | jmp 0x000 (NEXT_PKT) | MEQ_DROP

pkt_58_CP_EVENT_WRITE_SHD:
    and r2, PKT_HDR, 0x1f
    cmp r2, 0x16
    b.EQ loc_043
    cmp r2, 2
    b.EQ loc_04a
    jmp loc_051

loc_043:
    shr r3, MEQ_POP, 0x1d
    mov HW_ADDR, 0x612                                   ; EVENT_612
    and HW_DATA, r3, 4
    mov HW_DATA, MEQ_POP
    mov HW_DATA, MEQ_POP
    or HW_ADDR, r12, 0x21f9                              ; VGT_EVENT_INITIATOR
    mov HW_DATA, r2                | jmp 0x000 (NEXT_PKT)

loc_04a:
    shr r3, MEQ_POP, 0x1d
    mov HW_ADDR, 0x600                                   ; VSC_BIN_SIZE / EVENT_0
    and HW_DATA, r3, 4
    mov HW_DATA, MEQ_POP
    mov HW_DATA, MEQ_POP
    or HW_ADDR, r12, 0x21f9                              ; VGT_EVENT_INITIATOR
    mov HW_DATA, r2                | jmp 0x000 (NEXT_PKT)

loc_051:
    shr r3, MEQ_POP, 0x1d
    mov HW_ADDR, 0x605                                   ; EVENT_605
    and HW_DATA, r3, 4
    mov HW_DATA, MEQ_POP
    mov HW_DATA, MEQ_POP
    or HW_ADDR, r12, 0x21f9                              ; VGT_EVENT_INITIATOR
    mov HW_DATA, r2                | jmp 0x000 (NEXT_PKT)

pkt_59_CP_EVENT_WRITE_CFL:
    and r2, PKT_HDR, 0x1f
    shr r3, MEQ_POP, 0x1d
    mov HW_ADDR, 0x60a                                   ; EVENT_60A
    and HW_DATA, r3, 4
    mov HW_DATA, MEQ_POP
    mov HW_DATA, MEQ_POP
    or HW_ADDR, r12, 0x21f9                              ; VGT_EVENT_INITIATOR
    mov HW_DATA, r2                | jmp 0x000 (NEXT_PKT)

pkt_5b_CP_EVENT_WRITE_ZPD:
    and r2, MEQ_POP, 0x1f          | call sub_250
    or HW_ADDR, r12, 0x21f9                              ; VGT_EVENT_INITIATOR
    mov HW_DATA, r2                | jmp 0x000 (NEXT_PKT)

pkt_21_CP_REG_RMW:
    call sub_065
    jmp 0x000 / delay_nop

sub_065:
    mov HW_ADDR, 0x8100ffff                              ; ME_BUS_SET_READ_MODE (0=AHB,1=REG)
    mov HW_DATA, 1
    and r9, PKT_HDR, 0x7fff        | call sub_2aa
    mov r2, r9
    and r3, PKT_HDR, 0x80000000
    and r4, PKT_HDR, 0x40000000
    and r8, MEQ_POP, 0x1f000000
    shr r8, r8, 0x18
    or HW_ADDR, r2, 0x40000        | call sub_2a5
    mov r5, HW_RDATA
    cmp r3, 0
    b.NE loc_072
    mov r6, MEQ_POP                | jmp loc_075

loc_072:
    and r9, MEQ_POP, 0x7fff        | call sub_2aa
    or HW_ADDR, r9, 0x40000        | call sub_2a5
    mov r6, HW_RDATA

loc_075:
    cmp r4, 0
    b.NE loc_078
    mov r7, MEQ_POP                | jmp loc_07b

loc_078:
    and r9, MEQ_POP, 0x7fff        | call sub_2aa
    or HW_ADDR, r9, 0x40000        | call sub_2a5
    mov r7, HW_RDATA

loc_07b:
    mov HW_ADDR, r2
    and r9, r5, r6
    rol r9, r9, r8
    or HW_DATA, r9, r7             | ret

pkt_76_CP_REG_RMW_76:
    call sub_065
    mov HW_ADDR, 0x40
    mov HW_DATA, 1
    mov r4, r2
    mov r5, MEQ_POP
    mov r6, MEQ_POP
    mov r7, 15                     | call sub_137
    jmp 0x000 / delay_nop

loc_087:
    call sub_241

pkt_30_CP_LOAD_STATE:
    b.CTX_DIRTY loc_087
    mov r2, MEQ_POP
    mov r3, MEQ_POP
    and r4, r2, 0x70000
    or HW_ADDR, r12, 0x2208                              ; HLSQ_CONST_BASE
    mov HW_DATA, r2
    mov HW_DATA, r3
    cmp r4, 0
    b.NE ME_MAIN_DISPATCH
    shr r2, r2, 0x12
    and r2, r2, 14
    and r3, r3, 3
    sub r3, 0, r3
    shr r3, r3, 0x1f
    or r2, r2, r3
    btst 0x3fbb, r2
    b.BIT0 ME_UNIMPL_HALT
    add r2, r2, 0x30
    ld_bank r6, [r2]
    or HW_ADDR, r6, r12
    mov HW_DATA, MEQ_POP           | next_pkt (delay)
    jmp 0x000 / delay_nop

pkt_31_CP_RUN_OPENCL:
    call sub_250
    or HW_ADDR, r12, 0x21f0                              ; HLSQ_CL_CTRL
    mov HW_DATA, MEQ_POP           | jmp 0x000 (NEXT_PKT)

pkt_2d_CP_SET_CONSTANT:
    b.CTX_CLEAN loc_0a3
    call sub_241

loc_0a3:
    shr r2, PKT_HDR, 0x10
    and r2, r2, 0xff
    and r3, PKT_HDR, 0x7ff
    and r9, PKT_HDR, 0x80000000
    and r10, PKT_HDR, 0x40000000
    shr r4, MEQ_POP, 5
    and r4, r4, 0x80000
    cmp r2, 4
    b.EQ loc_0b1
    cmp r2, 5
    b.NE loc_1d2
    ld_bank r5, [0x17]
    mov r8, 0xc00
    mov r10, 0                     | jmp loc_0b3

loc_0b1:
    ld_bank r5, [0x12]
    or r8, r12, 0x2000

loc_0b3:
    btst r4, 0x13
    b.BIT0 loc_0b9
    mov HW_ADDR, 0x9400ffff                              ; ME_BUS_CONST_ADDR_94
    shl r7, r3, 2
    or HW_DATA, r5, r7
    or r8, r8, r4

loc_0b9:
    mov r6, 0
    cmp r9, 0
    b.EQ loc_0bf
    and r9, MEQ_POP, 0x7fff        | call sub_2aa
    call sub_29d
    mov r6, HW_RDATA

loc_0bf:
    add r2, r6, PKT_HDR
    cmp r10, 0
    b.NE loc_0ca
    add HW_ADDR, r3, r8
    add HW_DATA, r6, MEQ_POP       | next_pkt (delay)

loc_0c4:
    btst r4, 0x13
    b.BIT0 ME_MAIN_DISPATCH
    mov HW_ADDR, 0x9400ffff                              ; ME_BUS_CONST_ADDR_94
    or HW_DATA, r5, r7
    mov HW_ADDR, 0x9300ffff                              ; ME_BUS_CONST_FLUSH_93
    mov HW_DATA, r2                | jmp 0x000 (NEXT_PKT)

loc_0ca:
    mov HW_ADDR, 0xc3000000                              ; ME_BUS_CTX_SYNC_DONE
    add r3, r3, r8

loc_0cc:
    and HW_ADDR, r3, 0xfff7ffff
    add HW_DATA, r6, PKT_HDR
    xor HW_ADDR, r3, 0x400
    add HW_DATA, r6, MEQ_POP
    nop
    nop
    cmp r15(pkt_rem), 0x3fff
    b.EQ loc_0c4
    add r3, r3, 1                  | jmp loc_0cc

pkt_49_CP_REG_TO_SCRATCH:
    b.CTX_CLEAN loc_0d7
    call sub_241

loc_0d7:
    mov r2, MEQ_POP
    and r3, PKT_HDR, 0x7ff
    shr r4, MEQ_POP, 0x10
    cmp r4, 4
    b.EQ loc_0e0
    cmp r4, 5
    b.NE loc_1d2
    st_bank [0x17], r2
    mov r5, 0xc00                  | jmp loc_0e2

loc_0e0:
    st_bank [0x12], r2
    or r5, r12, 0x2000

loc_0e2:
    mov HW_ADDR, 0x8300ffff                              ; ME_BUS_SCRATCH_READ_ADDR
    add HW_DATA, r3, r5
    mov HW_ADDR, 0x8400ffff                              ; ME_BUS_SCRATCH_READ_CTL
    mov HW_DATA, MEQ_POP
    scratch_wr
    and r3, PKT_HDR, 0x7ff
    btst MEQ_POP, 0x1f
    b.BIT0 loc_0e2
    jmp 0x000 / delay_nop

pkt_5c_CP_WAIT_UNTIL_READ:
    mov HW_ADDR, 0x8100ffff                              ; ME_BUS_SET_READ_MODE (0=AHB,1=REG)
    mov HW_DATA, 1
    mov HW_ADDR, 0x40578           | call sub_2a5
    mov flags, MEQ_POP             | jmp 0x000 (NEXT_PKT)

pkt_3c_CP_WAIT_REG_MEM:

pkt_45_CP_COND_WRITE:
    mov r3, MEQ_POP
    mov r4, MEQ_POP
    mov r5, MEQ_POP
    mov r6, MEQ_POP
    and r2, r1, 0x7f00
    cmp r2, 0x4500
    b.EQ loc_0f7
    mov r7, MEQ_POP

loc_0f7:
    poll_mem_tick
    btst r3, 5
    b.BIT1 loc_100
    btst r3, 4
    b.BIT1 loc_103
    mov HW_ADDR, 0x8100ffff                              ; ME_BUS_SET_READ_MODE (0=AHB,1=REG)
    mov HW_DATA, 1
    or HW_ADDR, r4, 0x40000        | call sub_2a5
    jmp loc_104

loc_100:
    and r4, r4, 7
    add r4, r4, 0x18
    ld_bank r8, [r4]               | jmp loc_104

loc_103:
    call sub_1c3

loc_104:
    and r8, HW_RDATA, r6
    and r2, r3, 7
    cmp r2, 1
    b.NE loc_10b
    cmp r8, r5
    b.LT loc_124
    jmp loc_12b

loc_10b:
    cmp r2, 2
    b.NE loc_110
    cmp r8, r5
    b.LE loc_124
    jmp loc_12b

loc_110:
    cmp r2, 3
    b.NE loc_115
    cmp r8, r5
    b.EQ loc_124
    jmp loc_12b

loc_115:
    cmp r2, 4
    b.NE loc_11a
    cmp r8, r5
    b.NE loc_124
    jmp loc_12b

loc_11a:
    cmp r2, 5
    b.NE loc_11f
    cmp r8, r5
    b.GE loc_124
    jmp loc_12b

loc_11f:
    cmp r2, 6
    b.NE loc_124
    cmp r8, r5
    b.GT loc_124
    jmp loc_12b

loc_124:
    and r2, r1, 0x7f00
    cmp r2, 0x4500
    b.NE ME_MAIN_DISPATCH
    shr r2, r3, 8
    b.BIT1 pkt_3d_CP_MEM_WRITE
    mov HW_ADDR, MEQ_POP
    mov HW_DATA, MEQ_POP           | jmp 0x000 (NEXT_PKT)

loc_12b:
    and r2, r1, 0x7f00
    cmp r2, 0x4500
    b.NE loc_130
    mov flags, MEQ_POP
    mov flags, MEQ_POP             | jmp 0x000 (NEXT_PKT)

loc_130:
    mov HW_POLL, r7                | jmp loc_0f7

pkt_52_CP_WAIT_REG_EQ:
    mov r4, MEQ_POP
    mov r5, MEQ_POP
    mov r6, MEQ_POP
    mov r7, MEQ_POP                | call sub_137
    jmp 0x000 / delay_nop

loc_136:
    mov HW_POLL, r7

sub_137:
    poll_mem_tick
    mov HW_ADDR, 0x8100ffff                              ; ME_BUS_SET_READ_MODE (0=AHB,1=REG)
    mov HW_DATA, 1
    or HW_ADDR, r4, 0x40000        | call sub_2a5
    and r8, HW_RDATA, r6
    cmp r8, r5
    b.NE loc_136
    ret

pkt_53_CP_WAIT_REG_GTE:
    mov r4, MEQ_POP
    mov r5, MEQ_POP
    mov r6, MEQ_POP
    mov r7, MEQ_POP

loc_143:
    poll_mem_tick
    mov HW_ADDR, 0x8100ffff                              ; ME_BUS_SET_READ_MODE (0=AHB,1=REG)
    mov HW_DATA, 1
    or HW_ADDR, r4, 0x40000        | call sub_2a5
    and r8, HW_RDATA, r6
    cmp r8, r5
    b.GE ME_MAIN_DISPATCH
    mov HW_POLL, r7                | jmp loc_143

pkt_3d_CP_MEM_WRITE:
    mov HW_ADDR, 0x60d                                   ; CP_MEM_WRITE_ADDR
    mov HW_DATA, MEQ_POP
    mov HW_ADDR, 0x860e                                  ; CP_MEM_WRITE_DATA | NO_AUTOINC
    mov HW_DATA, MEQ_POP           | next_pkt (delay)
    jmp 0x000 / delay_nop

pkt_72_CP_MEM_WRITE_72:
    mov r2, MEQ_POP
    mov r3, MEQ_POP
    and r4, PKT_HDR, 0x80000
    cmp r4, 0
    b.NE loc_157
    and r9, MEQ_POP, 0x3ffff       | call sub_2a1
    add r1, HW_RDATA, r3           | jmp loc_15d

loc_157:
    and r9, MEQ_POP, 7
    add r9, r9, 0x18
    ld_bank r4, [r9]
    add r1, r4, r3                 | jmp loc_15d

pkt_3e_CP_REG_TO_MEM:
    mov r2, MEQ_POP
    mov r1, MEQ_POP

loc_15d:
    and r9, r2, 0x3ffff
    shr r8, r2, 0x12
    and r8, r8, 0xfff
    cmp r8, 0
    b.NE loc_163
    mov r8, 1

loc_163:
    call sub_2aa
    and r5, r2, 0x40000000
    cmp r5, 0
    b.NE loc_178

loc_167:
    call sub_2a1
    mov r3, HW_RDATA
    and r6, r2, 0x80000000
    cmp r6, 0
    b.EQ loc_16f
    mov r4, r1                     | call sub_1c3
    add r6, r3, HW_RDATA
    mov r3, r6

loc_16f:
    mov HW_ADDR, 0x60d                                   ; CP_MEM_WRITE_ADDR
    mov HW_DATA, r1
    mov HW_DATA, r3
    add r9, r9, 1
    add r1, r1, 4
    sub r8, r8, 1
    cmp r8, 0
    b.NE loc_167
    jmp 0x000 / delay_nop

loc_178:
    add r9, r9, 1                  | call sub_2a1
    mov r3, HW_RDATA
    sub r9, r9, 1                  | call sub_2a1
    mov r5, HW_RDATA
    add r9, r9, 1                  | call sub_2a1
    mov r7, HW_RDATA
    sub r9, r9, 1
    cmp r3, r7
    b.EQ loc_183
    call sub_2a1
    mov r5, HW_RDATA

loc_183:
    and r6, r2, 0x80000000
    cmp r6, 0
    b.EQ loc_18f
    mov r4, r1                     | call sub_1c3
    add r6, r5, HW_RDATA
    mov r5, r6
    cmp r5, HW_RDATA
    b.GE loc_18c
    add r7, r7, 1

loc_18c:
    add r4, r4, 4                  | call sub_1c3
    add r6, r7, HW_RDATA
    mov r7, r6

loc_18f:
    mov HW_ADDR, 0x60d                                   ; CP_MEM_WRITE_ADDR
    mov HW_DATA, r1
    mov HW_DATA, r5
    add r1, r1, 4
    mov HW_ADDR, 0x60d                                   ; CP_MEM_WRITE_ADDR
    mov HW_DATA, r1
    mov HW_DATA, r7
    add r9, r9, 2
    add r1, r1, 4
    sub r8, r8, 2
    cmp r8, 0
    b.NE loc_178
    jmp 0x000 / delay_nop

pkt_73_CP_REG_MEM_ACCUM_73:
    mov r2, MEQ_POP
    mov r3, MEQ_POP
    shr r10, r2, 0x1d
    and r10, r10, 1
    shl r9, 1, r15(pkt_rem)
    shl r8, r2, 0x10
    or r8, r8, r9
    rol r8, r8, 1
    mov r5, 0
    mov r2, 0

loc_1a6:
    mov r4, MEQ_POP                | call sub_1c3
    mov r6, HW_RDATA
    mov r7, 0
    cmp r10, 0
    b.EQ loc_1ad
    add r4, r4, 4                  | call sub_1c3
    mov r7, HW_RDATA

loc_1ad:
    btst r8, 0x11
    b.BIT0 loc_1b5
    mov r9, r2
    sub r2, r2, r6
    sub r5, r5, r7
    cmp r2, r9
    b.LE loc_1ba
    sub r5, r5, 1                  | jmp loc_1ba

loc_1b5:
    add r2, r2, r6
    add r5, r5, r7
    cmp r2, r6
    b.GE loc_1ba
    add r5, r5, 1

loc_1ba:
    ror r8, r8, 1
    b.BIT0 loc_1a6
    mov HW_ADDR, 0x60d                                   ; CP_MEM_WRITE_ADDR
    mov HW_DATA, r3
    mov HW_ADDR, 0x860e                                  ; CP_MEM_WRITE_DATA | NO_AUTOINC
    mov HW_DATA, r2
    cmp r10, 0
    b.EQ ME_MAIN_DISPATCH
    mov HW_DATA, r5                | jmp 0x000 (NEXT_PKT)

sub_1c3:
    mov HW_ADDR, 0x8100ffff                              ; ME_BUS_SET_READ_MODE (0=AHB,1=REG)
    mov HW_DATA, 0
    mov HW_ADDR, 0xa400ffff                              ; ME_BUS_SET_PROTECTED_MODE
    mov HW_DATA, 0
    mov HW_ADDR, 0x1ea                                   ; CP_AHB_READ_ADDR
    mov HW_DATA, r4

loc_1c9:
    b.AHB_BUSY loc_1c9
    mov HW_ADDR, 0x9e00ffff                              ; ME_BUS_AHB_READ_TRIG
    mov HW_DATA, 0xdeadbeef

loc_1cc:
    b.AHB_RDY loc_1cc
    mov HW_ADDR, 0xa400ffff                              ; ME_BUS_SET_PROTECTED_MODE
    and HW_DATA, r11, 0x20000000   | ret

pkt_40_CP_COPY_TO_SCRATCH:
    mov HW_ADDR, 0x60
    and r2, MEQ_POP, 0xe0000000
    shr HW_DATA, r2, 0x10          | jmp 0x000 (NEXT_PKT)

loc_1d2:
    cmp r15(pkt_rem), 0x3fff
    b.EQ ME_MAIN_DISPATCH

pkt_10_CP_NOP:

pkt_47_CP_COND_REG_EXEC:
    next_pkt (delay)
    jmp 0x000 / delay_nop

pkt_48_CP_ME_INIT:
    mov r11, 1
    add r15(pkt_rem), r15(pkt_rem), 1
    mov r2, MEQ_POP
    cmp r2, 0
    b.EQ loc_1dd
    next_pkt (delay)
    jmp 0x000 / delay_nop

loc_1dd:
    call sub_23f
    mov HW_ADDR, 0xc3000000                              ; ME_BUS_CTX_SYNC_DONE
    mov r2, MEQ_POP
    btst r2, 9
    b.BIT0 loc_1e5
    call sub_252
    mov r3, 0
    st_bank [0x16], r3

loc_1e5:
    btst r2, 0
    b.BIT0 loc_1e8
    mov flags, MEQ_POP

loc_1e8:
    btst r2, 1
    b.BIT0 loc_1eb
    mov flags, MEQ_POP

loc_1eb:
    btst r2, 2
    b.BIT0 loc_1f5
    st_bank [4], MEQ_POP
    st_bank [5], MEQ_POP
    st_bank [6], MEQ_POP
    st_bank [7], MEQ_POP
    st_bank [8], MEQ_POP
    st_bank [9], MEQ_POP
    st_bank [10], MEQ_POP
    st_bank [11], MEQ_POP

loc_1f5:
    btst r2, 4
    b.BIT0 loc_1fe
    mov HW_ADDR, 0xa300ffff                              ; ME_BUS_PROT_INIT_A3
    mov HW_DATA, 1
    and r3, MEQ_POP, 1
    and r11, r11, 0xfffffffe
    or r11, r11, r3
    mov HW_ADDR, 0x2a
    shr HW_DATA, r12, 10           | call sub_252

loc_1fe:
    btst r2, 5
    b.BIT0 loc_201
    mov flags, MEQ_POP

loc_201:
    btst r2, 6
    b.BIT0 loc_207
    mov HW_ADDR, 0x9c00ffff                              ; ME_BUS_PREEMPT_CTL_9C
    shr HW_DATA, PKT_HDR, 0x1f
    mov HW_ADDR, 0x9600ffff                              ; ME_BUS_PREEMPT_CTL_96
    mov HW_DATA, MEQ_POP

loc_207:
    btst r2, 7
    b.BIT0 loc_213
    and r14, r14, 0x3fffffff
    and r3, PKT_HDR, 0xc0000000
    or r14, r14, r3
    and r3, PKT_HDR, 0x18000000
    st_bank [0x16], r3
    mov HW_ADDR, 0xa400ffff                              ; ME_BUS_SET_PROTECTED_MODE
    and r3, MEQ_POP, 0x20000000
    and r11, r11, 0xdfffffff
    or r11, r11, r3
    mov HW_DATA, r3

loc_213:
    btst r2, 8
    b.BIT0 loc_21f
    mov r3, MEQ_POP
    st_bank [0x13], r3
    st_bank [0x15], r3
    shl r4, PKT_HDR, 2
    add r4, r3, r4
    st_bank [0x14], r4
    shr r3, MEQ_POP, 3
    and r3, r3, 0x10000000
    and r14, r14, 0xefffffff
    or r14, r14, r3

loc_21f:
    mov r4, 0
    mov r3, 0xa348                                       ; A3XX_CTX_2348 | NO_AUTOINC
    st_bank [0x30], r3
    mov r3, 0xa350                                       ; A3XX_CTX_2350 | NO_AUTOINC
    st_bank [0x31], r3
    st_bank [0x32], r4
    mov r3, 0xa360                                       ; A3XX_CTX_2360 | NO_AUTOINC
    st_bank [0x33], r3
    mov r3, 0xa348                                       ; A3XX_CTX_2348 | NO_AUTOINC
    st_bank [0x34], r3
    mov r3, 0xa350                                       ; A3XX_CTX_2350 | NO_AUTOINC
    st_bank [0x35], r3
    st_bank [0x36], r4
    mov r3, 0xa360                                       ; A3XX_CTX_2360 | NO_AUTOINC
    st_bank [0x37], r3
    mov r3, 0xa300                                       ; A3XX_CTX_2300 | NO_AUTOINC
    st_bank [0x38], r3
    mov r3, 0xa308                                       ; A3XX_CTX_2308 | NO_AUTOINC
    st_bank [0x39], r3
    st_bank [0x3a], r4
    st_bank [0x3b], r4
    mov r3, 0xa304                                       ; A3XX_CTX_2304 | NO_AUTOINC
    st_bank [0x3c], r3
    mov r3, 0xa30c                                       ; A3XX_CTX_230C | NO_AUTOINC
    st_bank [0x3d], r3
    st_bank [0x3e], r4
    st_bank [0x3f], r4             | jmp 0x000 (NEXT_PKT)
    mov HW_ADDR, 0x60
    mov HW_DATA, 0x400

loc_23c:
    jmp loc_23c

pkt_5e_CP_UNK_5E:
    mov flags, MEQ_POP             | call sub_23f
    jmp 0x000 / delay_nop

sub_23f:
    b.CTX_DIRTY sub_241
    ret

sub_241:
    mov HW_CTRL20, 2
    mov r10, r12
    btst r11, 0
    b.BIT1 loc_246
    or HW_ADDR, r12, 0xc2000100                          ; ME_BUS_CTX_SWITCH

loc_246:
    shl r12, CTX_ID, 10
    or HW_ADDR, r12, 0xc2000100                          ; ME_BUS_CTX_SWITCH
    or HW_ADDR, r10, 0x21f9                              ; VGT_EVENT_INITIATOR
    mov HW_DATA, 5
    shl r10, r10, 0x10
    mov HW_ADDR, 0x2a
    or r10, r12, r10
    rol HW_DATA, r10, 6
    or r14, r14, 0x400000
    and r14, r14, 0xdf7fffff       | ret

sub_250:
    or HW_ADDR, r12, 0xc1000000                          ; ME_BUS_CTX_RELEASE
    and r14, r14, 0xffbfffff       | ret

sub_252:
    mov r12, 0
    st_bank [0x10], r12            | ret

pkt_5f_CP_SET_PROTECTED_MODE:
    add r15(pkt_rem), r15(pkt_rem), 1
    mov r2, MEQ_POP
    cmp r2, 0
    b.EQ loc_259
    mov flags, MEQ_POP             | jmp 0x000 (NEXT_PKT)

loc_259:
    mov r2, MEQ_POP
    cmp r2, 0
    b.EQ loc_25d
    and r2, r11, 0x20000000

loc_25d:
    mov HW_ADDR, 0xa400ffff                              ; ME_BUS_SET_PROTECTED_MODE
    mov HW_DATA, r2                | jmp 0x000 (NEXT_PKT)

pkt_2f_CP_SET_BIN_DATA:
    mov r1, MEQ_POP
    mov r4, MEQ_POP                | call sub_1c3
    call sub_23f
    or HW_ADDR, r12, 0x21e1                              ; VFD_BIN_DATA / PC_BIN_BASE
    mov HW_DATA, r1
    mov HW_DATA, HW_RDATA
    mov HW_ADDR, 0x1f5                                   ; CP_ME_WAIT_IDLE
    mov HW_DATA, 0                 | jmp 0x000 (NEXT_PKT)

pkt_4c_CP_MEQ_TO_SCRATCH_4C:
    mov r1, MEQ_POP
    shr r1, r1, 0x10
    add r15(pkt_rem), r15(pkt_rem), 1

loc_26a:
    and r1, r1, 7
    add r2, r1, 0x18
    st_bank [r2], MEQ_POP
    add r1, r1, 1
    b.C18 loc_26a
    jmp 0x000 / delay_nop

pkt_4d_CP_SCRATCH_TO_REG_4D:
    mov r1, MEQ_POP
    and r2, r1, 0x8000
    and r9, r1, 0x7fff
    cmp r9, 0x2000
    b.LT loc_279
    cmp r9, 0x2400
    b.GE loc_279
    call sub_23f
    or r9, r9, r12

loc_279:
    or HW_ADDR, r2, r9
    shr r2, r1, 0x18
    and r2, r2, 7
    shr r1, r1, 0x10

loc_27d:
    and r1, r1, 7
    add r3, r1, 0x18
    ld_bank r3, [r3]
    mov HW_DATA, r3
    cmp r2, 0
    b.EQ ME_MAIN_DISPATCH
    add r1, r1, 1
    sub r2, r2, 1                  | jmp loc_27d

pkt_70_CP_CONTEXT_UPDATE_70:
    and r2, MEQ_POP, 0x7fff
    and r3, MEQ_POP, 0x7fff
    mov r4, MEQ_POP

loc_288:
    mov r9, r2                     | call sub_29d
    mov r6, HW_RDATA
    cmp r6, 0
    b.EQ ME_MAIN_DISPATCH
    mov r9, r3                     | call sub_29d
    mov r6, HW_RDATA
    cmp r6, r4
    b.EQ loc_288
    jmp 0x000 / delay_nop

pkt_71_CP_UNK_71:
    mov r2, MEQ_POP
    mov r3, MEQ_POP
    mov r5, MEQ_POP

loc_294:
    mov r4, r2                     | call sub_1c3
    mov r6, HW_RDATA
    cmp r6, 0
    b.EQ ME_MAIN_DISPATCH
    mov r4, r3                     | call sub_1c3
    mov r6, HW_RDATA
    cmp r6, r5
    b.EQ loc_294
    jmp 0x000 / delay_nop

sub_29d:
    mov HW_ADDR, 0x8100ffff                              ; ME_BUS_SET_READ_MODE (0=AHB,1=REG)
    mov HW_DATA, 1
    or HW_ADDR, r9, 0x40000        | call sub_2a5
    ret

sub_2a1:
    mov HW_ADDR22, 0x8100ffff                            ; ME_BUS_SET_READ_MODE (0=AHB,1=REG)
    mov HW_DATA, 1
    or HW_ADDR22, r9, 0x200000     | call sub_2a5
    ret

sub_2a5:
    b.AHB_BUSY sub_2a5
    mov HW_ADDR, 0x9f00ffff                              ; ME_BUS_REG_READ_TRIG
    mov HW_DATA, 0xdeadbeef

loc_2a8:
    b.AHB_RDY loc_2a8
    ret

sub_2aa:
    cmp r9, 0x2000
    b.LT loc_2af
    cmp r9, 0x2400
    b.GE loc_2af
    or r9, r9, r12

loc_2af:
    ret
