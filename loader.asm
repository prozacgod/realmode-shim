; Stage 0: 32-bit protected mode loader
; This stage runs at 0x100000 (loaded by QEMU -kernel)
; Purpose: Copy Stage 1 to safe real mode memory at 0x0320:0x0000 (linear 0x3200)

BITS 32

SECTION .multiboot
align 4
multiboot_header:
    dd 0x1BADB002
    dd 0x00000000
    dd -(0x1BADB002 + 0x00000000)

SECTION .text

global _start
_start:
    cli
    cld
    
    ; Set up segments
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov esp, 0x90000
    
    ; Clear screen
    call clear_screen
    
    ; Print startup message
    mov esi, msg_stage0
    call print_string
    
    ; Copy Stage 1 to 0x3200 (0x0320:0x0000)
    mov esi, stage1_code
    mov edi, 0x3200
    mov ecx, stage1_code_end - stage1_code
    rep movsb
    
    mov esi, msg_copied
    call print_string
    
    mov esi, msg_jumping
    call print_string
    
    ; Jump to Stage 1 at 0x3200
    jmp 0x3200

clear_screen:
    push eax
    push ecx
    push edi
    mov edi, 0xB8000
    mov ecx, 80 * 25
    mov ax, 0x0F20
    rep stosw
    pop edi
    pop ecx
    pop eax
    ret

print_string:
    push eax
    push edi
    mov edi, [vga_cursor]
    mov ah, 0x0F
.loop:
    lodsb
    test al, al
    jz .done
    cmp al, 10
    je .newline
    stosw
    jmp .loop
.newline:
    mov eax, edi
    sub eax, 0xB8000
    shr eax, 1
    xor edx, edx
    mov ecx, 80
    div ecx
    inc eax
    xor edx, edx
    imul eax, 80
    shl eax, 1
    add eax, 0xB8000
    mov edi, eax
    jmp .loop
.done:
    mov [vga_cursor], edi
    pop edi
    pop eax
    ret

SECTION .data

msg_stage0: db '[Stage 0] Protected mode loader started', 10, 0
msg_copied: db '[Stage 0] Stage 1 copied to 0x0320:0x0000', 10, 0
msg_jumping: db '[Stage 0] Jumping to Stage 1...', 10, 0

vga_cursor: dd 0xB8000

stage1_code:
    incbin "stage1_32_protected.bin"
stage1_code_end: