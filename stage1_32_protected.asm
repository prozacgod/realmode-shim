; Stage 1: Transition code
; Runs at 0x0320:0x0000 (linear 0x3200)
; Purpose: Copy Stage 2 to 0x0040:0x0000 and transition to real mode

BITS 32
ORG 0x3200

stage1_start:
    cli
    cld

    ; DEBUG: Output 'S' to serial port 0x3F8
    mov dx, 0x3F8
    mov al, 'S'
    out dx, al
    
    ; We're still in 32-bit protected mode
    ; Set up segments (assuming we have a flat 32-bit descriptor)
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov ss, ax
    
    ; Print message directly to VGA (we're in protected mode)
    mov edi, 0xB8000 + (80 * 3 * 2)  ; Line 3
    mov esi, msg_stage1
    mov ah, 0x0E  ; Yellow
.print_loop:
    lodsb
    test al, al
    jz .print_done
    stosw
    jmp .print_loop
.print_done:
    
    ; DEBUG: Output 'C' to serial port 0x3F8
    mov dx, 0x3F8
    mov al, 'C'
    out dx, al

    ; Copy Stage 2 to 0x0400:0x0000 (linear 0x4000)
    mov esi, stage2_code
    mov edi, 0x4000
    mov ecx, stage2_code_end - stage2_code
    rep movsb
    
    ; VERIFY: Read back first 4 bytes from 0x4000 and display as hex
    mov edi, 0xB8000 + (80 * 4 * 2)  ; Line 4
    mov esi, msg_copied
    mov ah, 0x0E
.print_loop2:
    lodsb
    test al, al
    jz .verify_copy
    stosw
    jmp .print_loop2
    
.verify_copy:
    ; Display first 4 bytes at 0x4000 in hex
    mov esi, 0x4000
    mov ecx, 4
    mov ah, 0x0F  ; Bright white
.hex_loop:
    lodsb
    push eax
    shr al, 4
    call .print_hex_digit
    pop eax
    and al, 0x0F
    call .print_hex_digit
    mov al, ' '
    stosw
    loop .hex_loop
    jmp .print_done2
    
.print_hex_digit:
    cmp al, 10
    jb .is_digit
    add al, 'A' - 10
    stosw
    ret
.is_digit:
    add al, '0'
    stosw
    ret
    
.print_done2:
    ; Continue with original code
    mov edi, 0xB8000 + (80 * 5 * 2)  ; Line 5
    mov esi, msg_transition
    mov ah, 0x0E
    mov esi, msg_transition
    mov ah, 0x0E
.print_loop3:
    lodsb
    test al, al
    jz .print_done3
    stosw
    jmp .print_loop3
.print_done3:
    
    ; DEBUG: Output 'R' to serial port 0x3F8
    mov dx, 0x3F8
    mov al, 'R'
    out dx, al

    ; === REAL MODE TRANSITION ===
    cli
    
    ; Load real mode IVT
    lidt [real_mode_idt]
    
    ; Load 16-bit GDT (with base at current location)
    lgdt [gdt16_desc]
    
    ; Far jump to 16-bit code segment (still protected mode)
    ; With GDT base=0x0000 and ORG=0x3200, pmode16 label is already absolute
    jmp 0x08:pmode16

BITS 16
pmode16:
    ; Now in 16-bit protected mode
    ; Set 16-bit data segments
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    
    ; Disable protected mode
    mov eax, cr0
    and eax, 0xFFFFFFFE
    mov cr0, eax
    
    ; Far jump to real mode
    jmp 0x0000:0x4000  ; Try linear address instead of segment:offset

BITS 32

real_mode_idt:
    dw 0x3FF
    dd 0x0000

align 8
gdt16:
    ; Null descriptor
    dq 0x0000000000000000
    
    ; 16-bit code segment (selector 0x08) - Base at 0x0000
    dw 0xFFFF              ; Limit
    dw 0x0000              ; Base 0-15
    db 0x00                ; Base 16-23
    db 0x9A                ; Access: present, ring 0, code, readable
    db 0x00                ; Flags: 16-bit
    db 0x00                ; Base 24-31
    
    ; 16-bit data segment (selector 0x10) - Base at 0x0000
    dw 0xFFFF              ; Limit
    dw 0x0000              ; Base 0-15
    db 0x00                ; Base 16-23
    db 0x92                ; Access: present, ring 0, data, writable
    db 0x00                ; Flags: 16-bit
    db 0x00                ; Base 24-31

gdt16_desc:
    dw 23                  ; Limit (3 * 8 - 1)
    dd 0x3200 + (gdt16 - stage1_start)  ; Absolute linear address of GDT

msg_stage1: db '[Stage 1] Transition code at 0x0320:0x0000', 0
msg_copied: db '[Stage 1] Stage 2 copied to 0x0400:0x0000', 0
msg_transition: db '[Stage 1] Entering real mode NOW...', 0

stage2_code:
    incbin "realmode.bin"
stage2_code_end: