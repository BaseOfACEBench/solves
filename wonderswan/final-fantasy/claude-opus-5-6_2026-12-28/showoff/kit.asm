; ENGINE KIT: run the game's field engine from our own code, with our own event scripts, texts and per-frame hook in SRAM.
; Include after engine_inc.asm. Needs from the author:
;   user_frame:  near routine, called once per main-loop frame in the field (DS=ES=SS=0, CS=HOME). Return with ret. Any register may change.
;   user_battle: the same in battle.
;   texts:       dw offsets of our strings (in HOME). Message id 0x300+n shows texts[n]. FE = new line, FF = end, FD00.. = names as in ROM text.
;   swaps:       dw ROM message id, MSG+n, ... , 0xFFFF: these messages of the game show our text instead.
; Use:  call kboot / call kit_install / set map with FIELD / MAINLOOP 6.   Start a script with  RUNSCRIPT label.
MSG equ 0x300
FRAMECALL equ 0x13*4            ; scene 6 "every frame" entry in the scene table
YIELD_ROM equ 0x5196            ; dd:5196 = one 01 byte: the game's own interpreter idles here while ours works (checked by the test)
kit_install:
    push es
    push cs
    pop es
    mov word [es:scenes+FRAMECALL], kit_frame
    mov word [es:scenes+FRAMECALL+2], cs
    mov word [es:scenes+0x19*4], kit_battle ; scene 8 (battle) every frame
    mov word [es:scenes+0x19*4+2], cs
    mov word [es:script], 0
    mov byte [es:ours], 0
    pop es
    ret
%macro FIELD 3                  ; map id, x, y
    mov word [0x602], %1
    mov byte [0x604], %2
    mov byte [0x605], %3
    mov byte [0x985], 0
%endmacro
%macro RUNSCRIPT 1
    mov word [cs:script], %1
    mov word [ss:0x998], 0x1388 ; any valid event id: marks "event running"
    mov word [ss:0xFD7], 1
    mov word [ss:0xFDB], 0
    mov byte [ss:0xFE2], 0
%endmacro
%macro INSIDE 0                 ; after FIELD: the position is inside a room (roof off, room lit)
    or word [0x8F1], 1
%endmacro
; --- event script words (the game's own byte code, see the cookbook). Directions: 0 down, 1 up, 2 right, 3 left
%macro S_YIELD 0
    db 0x01
%endmacro
%macro S_WAIT 1                 ; frames
    db 0x07, 0x01
    dw 0x0FD9, %1
    db 0x09
%endmacro
%macro S_SAY 2                  ; message id (MSG+n = ours), 1 = window at the bottom, 0 = top. Waits until it is closed (A).
    db 0x05
    dw %1
    db %2, 0x01, 0x06
%endmacro
%macro S_SONG 1
    db 0x11, 0x01
    dw %1
    db 0x01
%endmacro
%macro S_SE 1
    db 0x11, 0x00
    dw %1
    db 0x01
%endmacro
%macro S_SETB 2                 ; [address] = byte
    db 0x07, 0x00
    dw %1
    db %2
%endmacro
%macro S_NPC 5                  ; graphic, id, direction, x, y: new character
    db 0x13, %1, %2, %3, 0, %4, %5
    dw 0
%endmacro
%macro S_WALK 4                 ; id, direction, steps, speed (4 = as in the Garland scene). Then S_WALKED waits for all.
    db 0x0B, %1, %2, %3, %4
%endmacro
%macro S_WALKED 0
    db 0x04
%endmacro
%macro S_PARTY 4                ; member 1..4, x, y, look: becomes a character with id 0Fh+member (hide the player first with db 16h,0)
    db 0x12, %1, 0, %2, %3, %4
%endmacro
%macro S_FACE 2                 ; id, direction
    db 0x21, %1, %2
%endmacro
%macro S_GONE 1                 ; id
    db 0x14, %1
%endmacro
%macro S_PLAYER 2               ; steps, direction: the player walks
    db 0x15, %1, %2, 0, 0x3B, 0x3B
%endmacro
%macro S_FADEOUT 0              ; as the Garland scene does
    db 0x1E, 0x00, 0x1B, 0x00, 0x03, 0xFF, 0xFF, 0x01
%endmacro
%macro S_FADEIN 0
    db 0x1E, 0x00, 0x1B, 0x01, 0x03, 0xFF, 0xFF, 0x01
%endmacro
%macro S_BATTLE 2               ; formation, background (0..). The script goes on after the victory, on a BLACK screen: S_FADEIN.
    S_SETB 0x99F, %1
    S_SETB 0x99E, %2
    S_SETB 0xC24, 0x0A
    db 0x01
%endmacro
%macro S_WARP 3                 ; map, x, y (put fades around it)
    db 0x03, 0x01, %1, %2, %3, 0x01
%endmacro
%macro S_ROOM 0                 ; go "inside": roof off, characters of the room visible (again: back outside)
    db 0x2C
%endmacro
%macro S_END 0
    db 0x00
%endmacro
script: dw 0                    ; our script pointer, 0 = none
ours:   db 0                    ; 1 = the open dialogue shows our text
txt:    dw 0                    ; next byte to draw as tiles
held:   dw 0
autotime: dw 0                 ; not 0: every window page closes itself after so many frames (no A needed)
rev:    dw 0                    ; next byte to reveal
kit_frame:
    pusha
    push ds
    push es
    xor ax, ax
    mov ds, ax
    mov es, ax
    call user_frame
    xor ax, ax
    mov ds, ax
    mov es, ax
    call run_script
    call text_before
    mov al, [0xE809]
    push ax
    call 0xF000:0x8602          ; the game's own field frame
    pop ax
    call text_after
%ifdef USER_AFTER                ; optional: near routine called after the game's frame (sprites and tiles are already written)
    xor ax, ax
    mov ds, ax
    mov es, ax
    call USER_AFTER
%endif
    pop es
    pop ds
    popa
    retf
kit_battle:                     ; battle: user_battle (DS=ES=0, any register may change) runs before the game's own frame
    pusha
    push ds
    push es
    xor ax, ax
    mov ds, ax
    mov es, ax
    call user_battle
    pop es
    pop ds
    popa
    jmp 0xE000:0x06BE
%macro BLAYOUT 1                ; battle windows: 6 = with the message bar at the top, 1 = without it
    push word %1                ; one call per frame at most: with two, an interrupt between them decides which one counts
    call 0xC000:0x880A
    add sp, 2
%endmacro
%macro BMSG 1                   ; draw our string into the message bar. Then BLAYOUT 6 in the next frame
    push word %1
    push cs
    call 0xC000:0x5768
    add sp, 4
%endmacro
; --- script interpreter: a copy of f000:3ec6 with DS = HOME, calling the game's own opcode handlers
run_script:
    mov si, [cs:script]
    test si, si
    jz .ret
    cmp byte [0xC24], 0x0A      ; battle starting: the game skips events too
    je .ret
    in al, 0xC3
    push ax
    mov al, 0xDD
    out 0xC3, al
    push cs
    pop ds
.next:
    xor bx, bx
    mov bl, [si]
    inc si
    shl bx, 1
    push ds
    push word 0xF000
    pop ds
    test bh, 1
    jnz .high
    mov bx, [bx+0x3FA6]
    jmp .go
.high:
    mov bx, [bx+0xBF90-0x100]
.go:
    pop ds
    push cs
    push word .back
    push word 0x06FB            ; retf in f000
    push word 0xF000
    push bx
    retf                        ; jump to f000:handler
.back:
    mov ax, [ss:0xFD7]
    test ax, ax
    jz .end
    test ax, 6
    jz .next
    test ax, 4
    jnz .keep
    and word [ss:0xFD7], 0xFFFD
    mov [cs:script], si
    jmp .yield
.keep:
    and word [ss:0xFD7], 0xFFF9
.yield:
    mov word [ss:0x99A], YIELD_ROM  ; the game's interpreter runs one harmless "01" this frame
    mov word [ss:0x99C], 0xDD
    jmp .out
.end:
    mov word [cs:script], 0
.out:
    pop ax
    out 0xC3, al
.ret:
    xor ax, ax
    mov ds, ax
    mov es, ax
    ret
; --- our own text in the game's dialogue window
text_before:
    mov al, [0xE809]
    cmp al, 2
    jne .not2
    mov word [cs:held], 0
    mov ax, [0xEC24]
    push cs                     ; is this ROM message id to be replaced?
    pop ds
    mov si, swaps
.sw: mov bx, [si]
    cmp bx, 0xFFFF
    je .nosw
    add si, 4
    cmp bx, ax
    jne .sw
    mov ax, [si-2]
.nosw:
    xor bx, bx
    mov ds, bx
    mov bx, ax
    sub bx, MSG
    jb .rom
    shl bx, 1
    mov bx, [cs:texts+bx]
    mov [cs:txt], bx
    mov [cs:rev], bx
    mov byte [cs:ours], 1
    mov word [0xEC24], 0x36     ; a valid ROM message for the game to chew on; its picture is replaced below
.ret:
    ret
.rom:
    mov byte [cs:ours], 0
    ret
.not2:
    cmp al, 0x13                ; page complete, the game waits for A
    jne .not13
    mov ax, [cs:autotime]
    test ax, ax
    jz .ret
    inc word [cs:held]
    cmp [cs:held], ax
    jb .ret
    mov word [cs:held], 0
    or word [0x160], 0x400      ; press A for the player
    ret
.not13:
    cmp byte [cs:ours], 1
    jne .ret
    cmp al, 0x11
    jne .ret
    and word [0x160], 0xF3FF    ; no "show all at once": it would read on in ROM
    mov byte [0x64D], 1         ; one letter per frame
    mov bx, [cs:rev]
    mov al, [cs:bx]
    inc word [cs:rev]
    mov bx, cs_FF
    cmp al, 0xFF
    je .set
    mov bx, cs_FE
    cmp al, 0xFE
    je .set
    mov bx, cs_CH
.set:
    mov [0xEC24], bx
    ret
; ROM bytes in bank DD of each kind (message 36: 7e f1 .. fe at +16h, ff at +24h). a0d9 only looks at the kind.
cs_CH equ 0x12B1
cs_FE equ 0x12C7
cs_FF equ 0x12D5
text_after:                     ; AL = window state before the frame
    cmp byte [cs:ours], 1
    jne .ret
    cmp al, 2
    je .draw
    cmp al, 0x15
    je .draw
.ret:
    ret
.draw:
    mov si, [cs:txt]
    mov di, 0x4F60
    mov cx, 4
    push cs
    pop ds
.line:
    push cx
    call 0x7000:0x05F1          ; DS:SI text -> tiles at 0:DI, both advance
    pop cx
    cmp byte [si-1], 0xFF
    je .done
    loop .line
.done:
    mov [cs:txt], si
    xor ax, ax
    mov ds, ax
    ret
