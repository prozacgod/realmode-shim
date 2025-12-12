; Stage 2: Real mode code
; Runs at 0x0400:0x0000 (linear 0x4000)
; Purpose: Load MS-DOS io.sys and execute it

BITS 16
ORG 0x0000                     ; Offset 0 within segment 0x0400

real_mode_entry:
    ; DEBUG: Output '2' to serial port 0x3F8
    mov dx, 0x3F8
    mov al, '1'
    out dx, al

    ; Force VGA Text Mode 3 (80x25)
    ; This is necessary when booting from UEFI, as the screen might be in a graphics mode.
    mov ax, 0x0003
    int 0x10

    ; Set up real mode segments
    cli

    ; DEBUG: Output '2' to serial port 0x3F8
    mov dx, 0x3F8
    mov al, '2'
    out dx, al
    
    ; DS must point to segment where our code/data is (0x0400:0x0000)
    mov ax, 0x0400
    mov ds, ax
    
    xor ax, ax
    mov ss, ax
    mov sp, 0x7C00             ; Safe stack below boot sector area
    cld
    
    ; Set ES to VGA text buffer segment for status messages
    mov ax, 0xB800
    mov es, ax
    
    ; Write status message
    mov di, (80 * 6 * 2)       ; Line 6, column 0
    mov si, msg_loading
    mov ah, 0x0A               ; Bright green
    call print_string
    
    ; Copy io.sys to 0x0070:0x0000 (linear 0x700) - standard DOS location
    push ds
    mov ax, 0x0400
    mov ds, ax
    mov si, iosys_data         ; Source: our embedded io.sys
    mov ax, 0x0070
    mov es, ax
    xor di, di                 ; Destination: 0x0070:0x0000
    mov cx, iosys_size
    rep movsb
    pop ds
    
    ; Display success message
    mov ax, 0xB800
    mov es, ax
    mov di, (80 * 7 * 2)       ; Line 7
    mov si, msg_jumping
    mov ah, 0x0E               ; Yellow
    call print_string
    
    ; Set up registers for io.sys as expected by MS-DOS boot process
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov dl, 0x80               ; Boot drive number (0x80 = first HDD for virtual FAT drive)
    
    sti                        ; Enable interrupts for BIOS calls
    
    ; DEBUG: Output 'J' to serial port 0x3F8
    mov dx, 0x3F8
    mov al, 'J'
    out dx, al

    ; Jump to io.sys at 0x0070:0x0000
    jmp 0x0070:0x0000

print_string:
    ; DS:SI = string, ES:DI = VGA buffer, AH = color
    push ax
.loop:
    lodsb
    test al, al
    jz .done
    stosw
    jmp .loop
.done:
    pop ax
    ret

msg_loading: db '[Stage 2] Loading MS-DOS io.sys...', 0
msg_jumping: db '[Stage 2] Jumping to io.sys at 0x0070:0x0000', 0

iosys_data:
    incbin "io.sys"
iosys_end:
iosys_size equ (iosys_end - iosys_data)