; The payload proper: exactly 64 bytes, like the graded ones, so that the movie has the graded movies' inputs up to here.
; Reads the rest from the buttons, 11 bits a frame: 8 frames = 8 bytes (X and Y pads) + 24 bits (Start, A, B) = 3 more bytes.
cpu 186
bits 16
org 0xE000
    cli
    cld
    push cs
    pop ds
    push cs
    pop es
    mov al, 1                   ; show one layer of the menu, which is still there: the party is gone
    out 0, al
    mov di, 0xE040
    mov bp, GROUPS
.group:
    mov si, 8
.frame:
    in al, 2
    cmp al, 0x94
    jne .frame
    call 0x7000:0x20E1          ; the game's own button reader
    mov ax, [0x15C]
    stosb
    shr ah, 1
    mov cx, 3
.bit:
    shr ah, 1
    rcr bx, 1
    rcr dx, 1
    loop .bit
    dec si
    jnz .frame
    mov al, dh
    stosb
    mov ax, bx
    stosw
    dec bp
    jnz .group
    times 64-($-$$) nop
