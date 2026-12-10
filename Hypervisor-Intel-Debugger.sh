#!/bin/bash

cd "$(dirname "$0")"

taskkill //F //IM bochs.exe > /dev/null 2>&1
rm -f bootloader.bin hypervisor.bin disk.img bochs_vmx.log bochsrc.bxrc

./NASM/nasm.exe -f bin -Werror bootloader.asm -o bootloader.bin
if [ $? -ne 0 ]; then
    echo "[ERROR] Bootloader compilation failed!"
    sleep 10
    exit 1
fi

./NASM/nasm.exe -f bin -Werror Full-Intel-Hypervisor.asm -o hypervisor.bin
if [ $? -ne 0 ]; then
    echo "[ERROR] Hypervisor compilation failed!"
    sleep 10
    exit 1
fi

cat bootloader.bin hypervisor.bin > disk.img
truncate -s 10321920 disk.img

BIOS_WIN=$(cygpath -w "$(find ./Bochs-3.0 -iname "BIOS-bochs-latest*" | head -n 1)")
VGA_WIN=$(cygpath -w "$(find ./Bochs-3.0 -iname "VGABIOS-lgpl-latest*" | head -n 1)")

./Bochs-3.0/bochs.exe -q \
    "megs: 512" \
    "cpu: model=sapphire_rapids, count=1, ips=50000000, reset_on_triple_fault=0" \
    "romimage: file=\"${BIOS_WIN}\"" \
    "vgaromimage: file=\"${VGA_WIN}\"" \
    "ata0: enabled=1, ioaddr1=0x1f0, ioaddr2=0x3f0, irq=14" \
    "ata0-master: type=disk, path=\"disk.img\", mode=flat, cylinders=20, heads=16, spt=63" \
    "boot: disk" \
    "log: bochs_vmx.log" \
    "panic: action=ask"

echo "[DONE] Check bochs_vmx.log"
sleep 10
