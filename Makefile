include a330_pm4.mk

.DEFAULT_GOAL := all
.PHONY: all clean test android-arm android-arm64

all: $(A330_BINS)

android-arm:
	$(MAKE) TARGET=android-arm all

android-arm64:
	$(MAKE) TARGET=android-arm64 all

clean:
	rm -rf .obj_host .obj_android-arm .obj_android-arm64 *.o \
		a330_pm4_disasm a330_pm4_asm \
		a330_pm4_disasm_arm a330_pm4_asm_arm \
		a330_pm4_disasm_arm64 a330_pm4_asm_arm64 \
		a330_pm4_rebuilt.fw

test: $(A330_BINS)
	./$(A330_DISASM_BIN) /home/vptr/Downloads/a330_pm4.fw \
		--emit-ghidra ghidra_a330_pm4_symbols.py \
		--emit-asm a330_pm4.asm > a330_pm4_disasm.txt
	./$(A330_ASM_BIN) a330_pm4.asm a330_pm4_rebuilt.fw
	cmp /home/vptr/Downloads/a330_pm4.fw a330_pm4_rebuilt.fw
	sha256sum /home/vptr/Downloads/a330_pm4.fw a330_pm4_rebuilt.fw
