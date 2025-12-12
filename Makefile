# Tools
NASM = nasm
LD = ld

# Flags
NASM_FLAGS_BIN = -f bin
NASM_FLAGS_ELF = -f elf32
LD_FLAGS = -m elf_i386 -T linker.ld

# Targets
all: kernel.elf

kernel.elf: loader.o linker.ld
	@echo "[Linking] $@"
	$(LD) $(LD_FLAGS) -o $@ loader.o

loader.o: loader.asm stage1_32_protected.bin
	@echo "[Building Stage 0] $@"
	$(NASM) $(NASM_FLAGS_ELF) -o $@ loader.asm

stage1_32_protected.bin: stage1_32_protected.asm realmode.bin
	@echo "[Building Stage 1] $@"
	$(NASM) $(NASM_FLAGS_BIN) -o $@ stage1_32_protected.asm

realmode.bin: realmode.asm io.sys
	@echo "[Building Stage 2] $@"
	$(NASM) $(NASM_FLAGS_BIN) -o $@ realmode.asm

run: kernel.elf
	@echo "[Running] QEMU..."
	qemu-system-i386 -kernel kernel.elf

clean:
	rm -f *.bin *.o *.elf

.PHONY: all clean run