#!/bin/bash
# Build and run the 16-bit kernel in QEMU

echo "Building kernel..."
./build.sh

if [ $? -ne 0 ]; then
    echo "Build failed!"
    exit 1
fi

echo ""
echo "Starting QEMU with kernel and virtual FAT drive..."
echo "Press Ctrl+A then X to exit QEMU"
echo ""

# Run QEMU with the kernel and virtual FAT filesystem
# -kernel loads our bootloader
# -hda creates a virtual FAT hard drive from ./c directory
qemu-system-i386 -kernel kernel.elf #-hda fat:rw:./c