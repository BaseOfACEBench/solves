; Start-up, from tools/engine_inc.asm. CS=1000, offsets from 2000: cartridge RAM that the game never uses.
org 0x2000
HOME equ 0x1000
%macro FNEAR 1          ; call a NEAR routine of segment f000: it returns to the retf at f000:06fb, which returns here
    push cs
    push word %%back
    push word 0x06FB
    jmp 0xF000:%1
%%back:
%endmacro
%macro SONG 1
    mov ax, %1
    call 0xF000:0x2B94
%endmacro
%macro SE 1
    mov ax, %1
    call 0xF000:0x2B9A
%endmacro
    jmp start                   ; stub.asm unpacks everything to 1000:2000 and jumps here
; The game's own reset code f000:0b7e-0c43 again, without the parts that would lose us. All registers lost, DS=ES=SS=0, SP=1C00.
kboot:
    pop bp
    xor ax, ax
    mov ss, ax
    mov sp, 0x1C00
    mov ds, ax
    mov es, ax
    mov di, 0x80
    mov cx, 0x7EC0
    rep stosw                   ; RAM 0080-FDFF = 0
    mov bx, bp                  ; keep the return address in a register that survives
    push bx
    FNEAR 0x0A4E                ; interrupt vectors, timers off, IRQ enable
    call 0x7000:0x207A          ; input, scroll, sprites
    call 0xF000:0x17B0
    call 0xF000:0x2DF1          ; sound driver
    call 0x7000:0x073D          ; window colours
    FNEAR 0x06FC                ; empty the copy queue
    FNEAR 0x0856                ; empty the decompression queue
    SONG 5                      ; as the game does
    mov word [0x98C], 0x6FB     ; vblank hooks: nothing
    mov word [0x98E], 0xF000
    mov word [0x990], 0x6FB
    mov word [0x992], 0xF000
    ; the scene table: a copy in RAM of ours, so single handlers can be replaced
    push ds
    mov ax, 0xF000
    mov ds, ax
    mov ax, HOME
    mov es, ax
    mov si, 0x0CB3
    mov di, scenes
    mov cx, 0x39*2
    rep movsw
    pop ds
    push ds
    pop es
    mov word [0x988], HOME
    mov word [0x98A], scenes
    mov byte [0x980], 0
    mov byte [0x985], 0         ; "previous scene" 0 has empty handlers
    mov byte [0x600], 0x92      ; world position etc: the game's own start values
    mov byte [0x601], 0x99
    mov word [0x602], 0
    mov byte [0x604], 0x91
    mov byte [0x605], 0x9E
    mov byte [0x74A], 0xF
    mov word [0x994], 0xFFFF
    mov byte [0x660], 0
    mov byte [0x64D], 1
    FNEAR 0x0FCC                ; default party records, items, 400 gil
    ret
%macro MAINLOOP 1               ; enter the game's main loop in this scene
    mov byte [0x984], %1
    mov sp, 0x1C00
    sti
    jmp 0xF000:0x0C44
%endmacro

