# QEMU ASM Kernel Boot

This project implements a multi-stage bootloader designed to transition from a 32-bit Multiboot environment (like QEMU's `-kernel` option) back to 16-bit real mode to boot MS-DOS.

## Architecture

The boot process consists of three stages, each embedded within the previous one:

1.  **Stage 0 (Loader)**: `loader.asm`
    *   **Mode**: 32-bit Protected Mode
    *   **Entry**: 0x100000 (Multiboot)
    *   **Function**: Initializes the environment and copies Stage 1 to low memory (0x3200).

2.  **Stage 1 (Transition)**: `stage1.asm`
    *   **Mode**: 32-bit Protected Mode -> 16-bit Real Mode
    *   **Entry**: 0x3200
    *   **Function**: Sets up a 16-bit GDT and IDT, disables protected mode, and jumps to Stage 2 in real mode.

3.  **Stage 2 (Real Mode)**: `realmode.asm`
    *   **Mode**: 16-bit Real Mode
    *   **Entry**: 0x4000 (0x0400:0x0000)
    *   **Function**: Prepares the real mode environment, loads the embedded MS-DOS `io.sys` to 0x0070:0x0000, and executes it.

## Prerequisites

*   **NASM**: Assembler
*   **LD**: Linker (GNU Binutils)
*   **QEMU**: Emulator (specifically `qemu-system-i386`)
*   **Make**: Build automation tool

## Usage

### Build

To assemble and link the kernel:

```bash
make
```

This produces `kernel.elf`, which contains all stages and the embedded `io.sys`.

### Run

To boot the kernel in QEMU:

```bash
make run
```

### Clean

To remove build artifacts:

```bash
make clean