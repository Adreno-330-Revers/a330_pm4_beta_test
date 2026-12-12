# Adreno 330 ME (`a330_pm4.fw`) — Microcode ISA & Jump Table Analysis (Replicant)

- **Target:** `a330_pm4.fw` (Qualcomm Adreno 330 Command Processor MicroEngine, R600-derived 96-bit VLIW ISA)
- **Size:** `9220` bytes (`2305` × `uint32` words = `4` header pad bytes + `768` × `12`-byte microcode slots)
- **Version:** `0x00330043` (`slot[0].imm` / `ptr[1]`)
- **MD5:** `71ce5efe6aafc8393c135b333d495c3d`
- **SHA-256:** `2057bff39ad2ab0b4d4ad755c52bf9d0c139293aa823bde992094ce27304b000`
- **XOR32 Checksum:** `0xd4c9180b`
- **Memory map:**
  - `0x0000`–`0x0003`: Header pad (`0x00000000`, skipped by `a3xx_gpu.c` / KGSL)
  - `0x0004`–`0x2043`: Active ME microcode (`688` slots, indices `0x000`–`0x2af`)
  - `0x2044`–`0x22b3`: Zero padding (`52` empty slots)
  - `0x22b4`–`0x2403`: PM4 Opcode Jump Table (starts at slot `0x2e4` = `740`, `28` × 12-byte rows = `112` × `uint16` handlers for opcodes `0x10`–`0x7f`)

## 1. Recovered 96-bit Instruction Format (`0x0004 + 12 * slot`)

Each slot in `CP_ME_RAM` consists of three 32-bit little-endian words:

| Word | Byte Offset | Role |
| :--- | :--- | :--- |
| `word[0]` | `+0x0` | `imm` — 32-bit immediate (selected when `srcA == 17` or `srcB == 17`; at slot `0` carries firmware version `0x00330043`) |
| `word[1]` | `+0x4` | `opc` — VLIW ALU + stream + control-flow word |
| `word[2]` | `+0x8` | `target` — 32-bit instruction slot index for `JMP`, `CALL`, and `Bcc` |

### `opc` Bitfields

```text
31..30 │ 29..24 │ 23..21  │ 20..16 │ 15 │ 14..10 │  9..5  │  4..0
stream │  cond  │ flow_op │ alu_op │  0 │  dst   │  srcA  │  srcB
```

- **`stream` (`[31:30]`):**
  - `0` = normal
  - `1` = `PKT_HDR` (peek current packet header when `srcA` or `srcB == 0`)
  - `3` = `MEQ_POP` (pop next dword from MEQ FIFO; if not consumed as an ALU source operand — e.g. `0x02b`, `0x02e`, `0x03c` — acts as a side-effect `MEQ_DROP`!)
- **`flow_op` (`[23:21]`):**
  - `0`: Special (`cond=0x19` -> `next_pkt` with 1 delay slot and `stream=3`; `cond=0x17` -> `poll_mem_tick`; `cond=0x21` -> `scratch_wr`)
  - `1`: ALU only
  - `2`: `jmp target` (`target == 0` returns to `ME_MAIN_DISPATCH` @ `0x000`)
  - `3`: `call target`
  - `4`: `ret`
  - `5`: `jt_dispatch` (at `0x001`)
  - `6` / `7`: Conditional branch `b.cond target` (`flow_op[0]` selects polarity; e.g., `0x02`=LE, `0x04`=LT, `0x06`=GE, `0x08`=GT, `0x0a`=NE, `0x0c`=EQ, `0x14`=BIT0/1, `0x1a`=AHB_BUSY/RDY, `0x1c`=DRAW_BUSY, `0x2c`=CTX_DIRTY/CLEAN)
- **`alu_op` (`[20:16]`):**
  - `0x00`: `MOV` (or `st_bank [srcA], srcB` when `dst == r13`; `ld_bank dst, [srcA]` when `srcB == r13`)
  - `0x01`: `SHR` (`dst == r0` acts as `BTST`)
  - `0x02`: `SHL`
  - `0x03`: `ROR`
  - `0x04`: `ROL`
  - `0x08`: `AND`
  - `0x09`: `OR`
  - `0x0a`: `XOR`
  - `0x0f`: `CMP`
  - `0x10`: `ADD`
  - `0x13`: `SUB`

### Special Register & Address Conventions

| Reg | Read Role | Write Role |
| :--- | :--- | :--- |
| `r0` | `0` / `PKT_HDR` (`stream=1`) / `MEQ_POP` (`stream=3`) | `flags` (discard result, update condition flags) |
| `r1..r11` | General purpose GPRs | General purpose GPRs |
| `r12` | Context bank offset (`CTX_ID << 10`, `0x000` or `0x400`) | Context bank offset |
| `r13` | `ld_bank dst, [srcA]` (internal state / scratch bank) | `st_bank [srcA], srcB` (internal bank `0x18..0x3f`) |
| `r14` | ME status flags (`0x00400000` / `0x00800000`) | ME status flags |
| `r15` | Remaining packet dword counter (`pkt_rem`) | `pkt_rem` |
| `r16` | `HW_RDATA` (read result from `sub_1c3` / `sub_29d` / `sub_2a1`) | — |
| `r17` | `IMM` (`slot.imm`) | `HW_ADDR` (register / bus target address) |
| `r18` | — | `HW_DATA` (write data to `HW_ADDR`) |
| `r19` | — | `HW_POLL` |
| `r20` | — | `HW_CTRL20` |
| `r21` | `CTX_ID` (current context index) | — |
| `r22` | — | `HW_ADDR22` |

- **Context banks (`r12` & `sub_2aa`):** `sub_241` computes `r12 = CTX_ID << 10` (`0x000` or `0x400`), and `sub_2aa` maps any register in `[0x2000..0x23ff]` onto the active hardware context bank (`r9 |= r12`).
- **`NO_AUTOINC` bit (`0x8000`):** 16-bit addresses like `0x860e` (`0x060e | 0x8000`), `0xa1fd` (`0x21fd | 0x8000`), and `0xa300..0xa360` (`0x2300..0x2360 | 0x8000`) disable internal bus address auto-increment (analogous to non-increment Type-0 writes).
- **`0x21f9` = `VGT_EVENT_INITIATOR`:** Confirmed by `CP_EVENT_WRITE` (`0x030..0x062`) and `sub_241` (writes event `5`).
- **Opcodes `0x4c` & `0x4d`:** `0x4c` (`CP_MEQ_TO_SCRATCH_4C`, slots `0x267..0x26f`) loads words from `MEQ_POP` into the 8-entry internal bank `[0x18..0x1f]`; `0x4d` (`CP_SCRATCH_TO_REG_4D`, slots `0x270..0x284`) flushes them out to GPU registers (with `NO_AUTOINC` and context bank remap).

### Internal ME Bus Controller Commands (`HW_ADDR` / `HW_ADDR22`)

| Constant | Role |
| :--- | :--- |
| `0x8100ffff` | `ME_BUS_SET_READ_MODE`: `HW_DATA = 0` for AHB memory read, `1` for GPU register read |
| `0x8300ffff` | `ME_BUS_SCRATCH_READ_ADDR`: set source address for `scratch_wr` (`CP_REG_TO_SCRATCH`) |
| `0x8400ffff` | `ME_BUS_SCRATCH_READ_CTL`: scratch write control/mask (`CP_REG_TO_SCRATCH`) |
| `0x9300ffff` | `ME_BUS_CONST_FLUSH_93`: constant update commit (`CP_SET_CONSTANT`) |
| `0x9400ffff` | `ME_BUS_CONST_ADDR_94`: constant RAM base/offset (`CP_SET_CONSTANT`) |
| `0x9600ffff` | `ME_BUS_PREEMPT_CTL_96`: preemption/state init (`CP_ME_INIT`) |
| `0x9c00ffff` | `ME_BUS_PREEMPT_CTL_9C`: preemption/state init (`CP_ME_INIT`) |
| `0x9e00ffff` | `ME_BUS_AHB_READ_TRIG`: triggered with `0xdeadbeef` in `sub_1c3` |
| `0x9f00ffff` | `ME_BUS_REG_READ_TRIG`: triggered with `0xdeadbeef` in `sub_2a5` |
| `0xa300ffff` | `ME_BUS_PROT_INIT_A3`: protection/boot init (`CP_ME_INIT`) |
| `0xa400ffff` | `ME_BUS_SET_PROTECTED_MODE`: toggles Protected Mode (`sub_1c3`, `CP_SET_PROTECTED_MODE`) |
| `0xc1000000` | `ME_BUS_CTX_RELEASE`: ORed with `r12` in `sub_250` |
| `0xc2000100` | `ME_BUS_CTX_SWITCH`: ORed with `r12` in `sub_241` |
| `0xc3000000` | `ME_BUS_CTX_SYNC_DONE`: context sync commit (`CP_SET_CONSTANT`, `CP_ME_INIT`) |

## 2. Recovered Subroutines

| Slot | File Offset | Purpose |
| :--- | :--- | :--- |
| `sub_065` | `0x04c0` | `CP_REG_RMW` core (reads register via `sub_2a5`, applies AND/ROL/OR masks) |
| `sub_137` | `0x0e98` | `CP_WAIT_REG_*` memory/register poll loop body |
| `sub_1c3` | `0x1528` | `MEM_READ_32`: reads 32-bit dword at `r4` via AHB (`0x01ea`) -> `HW_RDATA` (`r16`) |
| `sub_23f` | `0x1af8` | `CTX_SYNC_IF_NEEDED`: calls `sub_241` if `CTX_DIRTY` |
| `sub_241` | `0x1b10` | `CTX_SYNC`: switches context bank `r12 = CTX_ID << 10`, writes `VGT_EVENT_INITIATOR=5`, updates `r14` |
| `sub_250` | `0x1bc4` | Clears `r14` bit `22` (`0xffbfffff`), writes `r12 | 0xc1000000` to `HW_ADDR` |
| `sub_252` | `0x1bdc` | Resets `r12 = 0`, stores into bank `[0x10]` |
| `sub_29d` | `0x1f60` | `REG_READ_0x40000`: reads register `r9` via `sub_2a5` -> `HW_RDATA` (`r16`) |
| `sub_2a1` | `0x1f90` | `REG_READ_0x200000`: reads register `r9` (`0x200000`) via `sub_2a5` -> `HW_RDATA` |
| `sub_2a5` | `0x1fc0` | `HW_READ_POLL`: waits `AHB_BUSY`/`AHB_RDY` around `0x9f00ffff` (`0xdeadbeef`) |
| `sub_2aa` | `0x1ffc` | `CTX_REMAP_R9`: if `0x2000 <= r9 < 0x2400`, adds `r12` (`r9 |= r12`) |

## 3. Tooling & Round-Trip Verification (Replicant + Host)

- [a330_pm4_isa.h](file:///home/vptr/replicant-bcm4334/a330_pm4_beta_test/a330_pm4_isa.h) & [a330_pm4_decode.c](file:///home/vptr/replicant-bcm4334/a330_pm4_beta_test/a330_pm4_decode.c): C99 decoder/encoder library (`liba330_pm4`).
- [a330_pm4_disasm.cpp](file:///home/vptr/replicant-bcm4334/a330_pm4_beta_test/a330_pm4_disasm.cpp): C++17 CFG disassembler + `--emit-asm` + `--emit-ghidra`.
- [a330_pm4_asm.cpp](file:///home/vptr/replicant-bcm4334/a330_pm4_beta_test/a330_pm4_asm.cpp): C++17 two-pass symbolic assembler (`make test` performs `a330_pm4.fw -> a330_pm4.asm -> a330_pm4_rebuilt.fw` and verifies **bit-for-bit equality** via `cmp` and `sha256sum`: `2057bff39ad2ab0b4d4ad755c52bf9d0c139293aa823bde992094ce27304b000`).
- [a330_pm4_neon.S](file:///home/vptr/replicant-bcm4334/a330_pm4_beta_test/a330_pm4_neon.S): Optional ARMv7-A / AArch64 NEON ASM kernels for Replicant targets.
- [a330_pm4.mk](file:///home/vptr/replicant-bcm4334/a330_pm4_beta_test/a330_pm4.mk), [Android.mk](file:///home/vptr/replicant-bcm4334/a330_pm4_beta_test/Android.mk) & [Makefile](file:///home/vptr/replicant-bcm4334/a330_pm4_beta_test/Makefile): Replicant Android.mk + NDK + host GNU Make rules.
- [ghidra_a330_pm4_symbols.py](file:///home/vptr/replicant-bcm4334/a330_pm4_beta_test/ghidra_a330_pm4_symbols.py): Ghidra Jython annotation script.
