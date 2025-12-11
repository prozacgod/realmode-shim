; Minimal 16-bit real mode kernel for QEMU -kernel option
; Using multiboot header for QEMU compatibility

[BITS 32]

SECTION .multiboot
align 4
    dd 0x1BADB002              ; Multiboot magic
    dd 0x00000000              ; Flags
    dd -(0x1BADB002 + 0x00000000) ; Checksum

SECTION .text

global _start
_start:
    ; Switch to 16-bit real mode
    ; First, disable paging
    mov eax, cr0
    and eax, 0x7FFFFFFF        ; Clear PG bit
    mov cr0, eax
    
    ; Jump to 16-bit protected mode segment
    jmp 0x18:.pmode16
    
[BITS 16]
.pmode16:
    ; Set up 16-bit segment registers
    mov ax, 0x20
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    
    ; Disable protected mode
    mov eax, cr0
    and al, ~1                 ; Clear PE bit
    mov cr0, eax
    
    ; Far jump to real mode
    jmp 0x0:.real_mode
    
.real_mode:
    ; Now in real mode
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    
    ; Set up stack at 0x9000:0x0000
    mov ax, 0x9000
    mov ss, ax
    mov sp, 0xFFFE
    
    ; Enable interrupts
    sti
    
    ; Clear screen
    call clear_screen
    
    ; Display message
    call print_message
    
    ; Halt
.halt:
    hlt
    jmp .halt

; Clear screen using BIOS
clear_screen:
    push ax
    push bx
    mov ah, 0x00
    mov al, 0x03
    int 0x10
    pop bx
    pop ax
    ret

; Print message to VGA
print_message:
    push ax
    push bx
    push si
    push di
    push es
    
    mov ax, 0xB800
    mov es, ax
    xor di, di
    
    ; Get message address using position-independent code
    call .get_ip
.get_ip:
    pop si
    add si, message - .get_ip
    
    mov ah, 0x0F
    
.loop:
    lodsb
    test al, al
    jz .done
    stosw
    jmp .loop
    
.done:
    pop es
    pop di
    pop si
    pop bx
    pop ax
    ret

SECTION .data
message: db 'Hello from 16-bit real mode! Ready for IO.SYS integration.', 0