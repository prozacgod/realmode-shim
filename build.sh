#!/bin/bash
# Multi-stage build for 3-stage bootloader

echo "=== Building 3-Stage Bootloader ==="
echo ""

# Stage 2: Build real mode code first (innermost stage)
echo "[1/4] Building Stage 2 (real mode code)..."
nasm -f bin realmode.asm -o realmode.bin

if [ $? -ne 0 ]; then
    echo "ERROR: Stage 2 assembly failed!"
    exit 1
fi
echo "  ✓ realmode.bin created"

# Stage 1: Build transition code (includes Stage 2)
echo "[2/4] Building Stage 1 (transition code)..."
nasm -f bin stage1.asm -o stage1.bin

if [ $? -ne 0 ]; then
    echo "ERROR: Stage 1 assembly failed!"
    exit 1
fi
echo "  ✓ stage1.bin created"

# Stage 0: Build protected mode loader (includes Stage 1)
echo "[3/4] Building Stage 0 (protected mode loader)..."
nasm -f elf32 loader.asm -o loader.o

if [ $? -ne 0 ]; then
    echo "ERROR: Stage 0 assembly failed!"
    exit 1
fi
echo "  ✓ loader.o created"

# Link final kernel
echo "[4/4] Linking kernel..."
ld -m elf_i386 -T linker.ld -o kernel.elf loader.o

if [ $? -ne 0 ]; then
    echo "ERROR: Linking failed!"
    exit 1
fi
echo "  ✓ kernel.elf created"

echo ""
echo "=== Build Successful! ==="
echo ""
echo "Stage 2 (realmode.bin):  Real mode code at 0x0400:0x0000 (linear 0x4000)"
echo "Stage 1 (stage1.bin):    Transition code at 0x0320:0x0000 (linear 0x3200)"
echo "Stage 0 (kernel.elf):    Protected mode loader at 0x100000"
echo ""
echo "To run:"
echo "  qemu-system-i386 -kernel kernel.elf"
echo ""