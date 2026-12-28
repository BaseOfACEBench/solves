; Loaded by boot.asm: unpacks the program behind it (LZSS) to 1000:2000 and jumps there. Runs at 0:E040 with interrupts off.
; A flag byte, lowest bit first, for each 8 items: 1 = a byte, 0 = a copy: 12 bits distance-1, 4 bits length-3.
cpu 186
bits 16
org 0xE040
    cld
    xor ax, ax
    mov ds, ax
    mov ax, 0x1000
    mov es, ax
    mov si, data
    mov di, 0x2000
    push es
    push di
.flags:
    lodsb
    mov dl, al
    mov dh, 8
.item:
    cmp si, data.end
    jae .done
    shr dl, 1
    jnc .copy
    movsb
    jmp .next
.copy:
    lodsw
    mov cx, ax
    shr ax, 4
    not ax                      ; -(distance)
    and cx, 15
    add cx, 3
    push si
    mov si, di
    add si, ax
    es rep movsb
    pop si
.next:
    dec dh
    jnz .item
    jmp .flags
.done:
    retf
data: incbin "body.lz"
.end:
