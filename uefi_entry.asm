; UEFI Entry and Mode Switching Stub
; This code runs in 64-bit Long Mode (UEFI environment)
; It switches to 32-bit Protected Mode and jumps to Stage 1

BITS 64
ORG 0x1000

switch_to_pmode_and_jump:
    cli                     ; Disable interrupts

    ; 1. Prepare for mode switch
    ; We need a 32-bit GDT.
    lgdt [rel gdt32_desc]

    ; 2. Jump to 32-bit compatibility mode
    ; We need a far jump to load CS with a 32-bit code segment selector.
    ; In Long Mode, we can use retfq to simulate a far jump.
    
    push 0x08               ; CS selector (32-bit code)
    lea rax, [rel pmode_entry]  ; Target address
    push rax
    retfq                   ; Far return (pops RIP then CS)

BITS 32
pmode_entry:
    ; We are now in 32-bit compatibility mode (or protected mode)
    ; Set up data segments
    mov ax, 0x10            ; Data selector
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov esp, 0x90000        ; Set up a safe stack

    ; Disable Paging (CR0.PG = 0) to leave Long Mode fully
    mov eax, cr0
    and eax, 0x7FFFFFFF     ; Clear PG bit (bit 31)
    mov cr0, eax

    ; Disable Long Mode (EFER.LME = 0)
    mov ecx, 0xC0000080     ; EFER MSR
    rdmsr
    and eax, 0xFFFFFEFF     ; Clear LME bit (bit 8)
    wrmsr

    ; Now we are in pure 32-bit Protected Mode (legacy)
    
    ; Jump to Stage 1 at 0x3200
    jmp 0x3200

; GDT for 32-bit Protected Mode
align 8
gdt32:
    dq 0x0000000000000000   ; Null Descriptor
    
    ; Code Segment (0x08): Base=0, Limit=4GB, Type=Code, Read, Exec, 32-bit
    dw 0xFFFF               ; Limit 0-15
    dw 0x0000               ; Base 0-15
    db 0x00                 ; Base 16-23
    db 0x9A                 ; Access: Present, Ring 0, Code, Read
    db 0xCF                 ; Flags: 4KB Granularity, 32-bit
    db 0x00                 ; Base 24-31

    ; Data Segment (0x10): Base=0, Limit=4GB, Type=Data, Read, Write
    dw 0xFFFF
    dw 0x0000
    db 0x00
    db 0x92                 ; Access: Present, Ring 0, Data, Write
    db 0xCF
    db 0x00

gdt32_desc:
    dw gdt32_desc - gdt32 - 1
    dq gdt32