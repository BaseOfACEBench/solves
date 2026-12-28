; "The well takes point". Five phases; each one restarts the game's engine (kboot) and enters a scene.
; 1 town and formation menu (played with the buttons)  2 town again  3 shrine, Garland, battle  4 shrine, after the battle  5 credits
%define USER_AFTER field_after
%include "kit.asm"
WT   equ 0x160                  ; sprite tiles of the well (3x3), free in every scene used here
scenes equ 0x4000               ; free cartridge RAM behind the program: the copy of the scene table
gpal equ 0x4100                 ; and the palettes of Garland's 36 tiles
GT   equ 0x169                  ; sprite tiles of Garland (6x6), battle only
WATTR equ (6<<9) | WT           ; palette 14; bits 12-15 (window, priority) as the game's own hero has them now
start:
                                ; go dark in the vertical blank, so that nobody sees the memory being cleared
.v: in al, 2
    cmp al, 0x8D                ; the line interrupts have done their work, the blank has not begun
    jb .v
    cmp al, 0x90
    jae .v
    cli
.w: in al, 2
    cmp al, 0x91
    jne .w
    xor ax, ax
    out 0, al
    mov es, ax
    mov di, 0xFE00
    mov cx, 0x100
    rep stosw
    call kboot
    call kit_install
    push cs
    pop es
    mov word [es:scenes+0x1C*4], menu_frame      ; scene 9 every frame
    mov word [es:scenes+0x1C*4+2], cs
    mov word [es:scenes+0x19*4], battle_frame    ; scene 8 every frame
    mov word [es:scenes+0x27*4], credits_init    ; scene 0D init
    mov word [es:scenes+0x27*4+2], cs
    push cs
    pop ds
    mov word [n], 0
    mov word [bn], 0
    mov word [ms], 0
    mov byte [dark], 0
    mov byte [maxref], 1
    push ss
    pop es
    ; the names that the player typed: they are the exploit
    mov si, names
    mov di, 0x75B+0x16
    mov dx, 4
.nm: movsw
    movsw
    add di, 0x54
    dec dx
    jnz .nm
    cmp byte [phase], 1
    je .named
    mov word [autotime], 270    ; from now on the windows close by themselves
    mov si, t_well4             ; the well has joined
    mov di, 0x75B+0x16
    movsw
    movsw
.named:
    push ss
    pop ds
    mov al, [cs:phase]
    cmp al, 3
    jae .shrine
    FIELD 0x3A, 0x0A, 0x14
    MAINLOOP 6
.shrine:
    cmp al, 4
    jne .s3
    mov byte [0x75B], 1         ; the thief leads now
    FIELD 0x1F, 0x26, 0x20
    jmp .in
.s3: FIELD 0x1F, 0x26, 0x1F
.in: INSIDE
    MAINLOOP 6
phase: db 1
dark: db 0                      ; 1 = our own fade to black is running
maxref: db 1
attr: dw 0x2000
n: dw 0
bn: dw 0
ms: dw 0
mt: dw 0

nextphase:                      ; restart the engine in the next phase
    inc byte [cs:phase]
    jmp start

user_battle: ret
credits_init:
    call 0xB000:0x738E
    mov byte [ss:0xC00], 0x0A   ; the title card: the credits without the five minutes of story before them
    retf

; ---------------------------------------------------------------- field
user_frame:
    inc word [cs:n]
    mov ax, [cs:n]
    mov bl, [cs:phase]
    cmp bl, 1
    je .r
    cmp ax, 4
    jne .t
    mov ax, scr2
    cmp bl, 2
    je .run
    mov ax, scr3
    cmp bl, 3
    je .run
    mov ax, scr4
.run:
    push ax
    RUNSCRIPT 0
    pop word [cs:script]
.r: ret
.t: cmp byte [0x15FE], 1        ; set by a script: go on to the next phase (kboot clears it)
    jne .r
    jmp nextphase

field_after:                    ; after the game's frame: DS=ES=SS=0
    mov al, [cs:phase]
    cmp al, 1
    je .r
    call wellart
    cmp al, 2
    je .town
    cmp al, 3
    je .lead
    mov dl, 0                   ; phase 4: the well stands where Garland stood, the thief looks at it
    call leader
    sub bl, 16
    jmp .put
.lead:                          ; phase 3: the well leads
    mov dl, 0xE0
    call leader
    jmp .put
.town:                          ; phase 2: the warrior stands on the well's square, the well on the warrior's
    call grass
    mov dl, 0xF0
    call leader
.put: call drawwell             ; BL = y, CL = x of its 16x24 picture
.r: ret

leader:                         ; move the leader's sprites by DL (E0 = off the screen). Returns the old place in BL, CL
    mov si, [0x156]
    mov di, [0x158]
    mov bl, 0x35
    mov cl, 0x68
.l: cmp si, di
    jae .d
    mov ax, [si]
    and ax, 0x1FF
    sub ax, 0x0A
    cmp ax, 4
    jae .n
    or ax, ax
    jnz .k
    mov ax, [si]
    and ax, 0xF000
    mov [cs:attr], ax
    mov bl, [si+2]
    sub bl, 8
    mov cl, [si+3]
.k: cmp dl, 0xE0
    jne .mv
    mov byte [si+2], 0xA0
    jmp .n
.mv: add [si+2], dl
.n: add si, 4
    jmp .l
.d: ret

grass:                          ; the town's own well becomes grass: six map cells, only while the map is there
    mov si, .tab
.g: mov di, [cs:si]
    mov ax, [cs:si+2]
    cmp [di], ax
    jne .n
    mov ax, [cs:si+4]
    mov [di], ax
.n: add si, 6
    cmp si, .tab+36
    jb .g
    ret
%define CELL(l,r,c) (l)+((r)*32+(c))*2
.tab: dw CELL(0x2000,6,14),0x2456,0x2718, CELL(0x2000,6,15),0x2457,0x2719, CELL(0x2000,7,14),0x2476,0x2738, CELL(0x2000,7,15),0x2477,0x2739
    dw CELL(0x2800,5,14),0x2436,0x28FF, CELL(0x2800,5,15),0x2437,0x28FF

wellart:                        ; tiles, and the palette as bright as the leader's. Keeps AX, BX, CX
    pusha
    push cs
    pop ds
    mov si, wellsprite
    mov di, 0x4000+WT*32
    mov cx, 0x90
    rep movsw
    push ss
    pop ds
    mov si, 0xFF00
    mov di, 0xFFC0
    call wellcolours
    popa
    ret
wellcolours:                    ; [DI] = wellpal, dimmed like the palette at SI (which the game fades)
    cmp byte [cs:dark], 0
    jne .r
    mov cx, 16
    xor bx, bx                  ; BL = brightest component now
.m: lodsw
    mov dx, 3
.c: mov bh, al
    and bh, 15
    cmp bh, bl
    jbe .s
    mov bl, bh
.s: shr ax, 4
    dec dx
    jnz .c
    loop .m
    cmp bl, [cs:maxref]
    jbe .k
    mov [cs:maxref], bl
.k: mov bh, [cs:maxref]
    sub bh, bl                  ; BH = how much darker than normal
    mov si, wellpal
    mov cx, 16
.p: cs lodsw
    call dim
    stosw
    loop .p
.r: ret
dim:                            ; each component of colour AX minus BH, not below 0
    push cx
    mov cx, 4
    xor dx, dx
.d: push ax
    and al, 15
    sub al, bh
    jnc .o
    xor al, al
.o: and ax, 15
    or dx, ax
    ror dx, 4
    pop ax
    shr ax, 4
    loop .d
    mov ax, dx
    pop cx
    ret

drawwell:                       ; BL = y, CL = x: six tiles (the left column of the picture is empty)
    mov dx, WATTR+1
    or dx, [cs:attr]
    mov bh, cl
    mov ch, 3
.r: call spr
    inc dx
    add bh, 8
    call spr
    sub bh, 8
    add bl, 8
    add dx, 2
    dec ch
    jnz .r
    ret
spr: call 0x7000:0x1A4F         ; the game's own "add a sprite": DX = tile and palette, BX = x*256 + y
    ret

; ---------------------------------------------------------------- formation menu
menu_frame:
    pusha
    push ds
    push es
    xor ax, ax
    mov ds, ax
    mov es, ax
    cmp word [cs:ms], 0
    jne .ours
    cmp word [0x3002], 0x0105   ; formation, a hero is picked up, cursor on the last row, Down: the game would wrap around
    jne .game
    cmp byte [0x3243], 1
    jne .game
    cmp byte [0x3006], 4
    jne .game
    test word [0x160], 0x40
    jz .game
    mov word [cs:ms], 1
.ours:
    xor ax, ax
    mov [0x15C], ax
    mov [0x160], ax
    mov [0x162], ax
    mov [0x164], ax
.game:
    push cs
    push word .b
    jmp 0xD000:0x0E19
.b: xor ax, ax
    mov ds, ax
    mov es, ax
    mov ax, [cs:ms]
    or ax, ax
    jz .out
    call swapscene
.out:
    pop es
    pop ds
    popa
    retf

T_PICK equ 70                   ; the unseen A
T_FLY  equ 68                   ; frames in the air (x2 pixels)
swapscene:
    inc word [cs:ms]
    call wellart
    mov cx, [cs:ms]
    cmp cx, 2
    jne .a
    SE 4
.a: cmp cx, T_PICK
    jne .b
    SE 5
.b: cmp cx, T_PICK+T_FLY
    jne .c
    ; the name and the job in row 1
    push cs
    pop ds
    mov si, t_well4
    mov di, 0x5400
    call 0x7000:0x05F1
    mov si, t_job
    mov di, 0x5600
    call 0x7000:0x05F1
    push ss
    pop ds
    SE 5
.c: cmp cx, T_PICK+T_FLY+130
    jb .d
    jmp nextphase
.d: ; hand: slides off the bottom
    mov si, [0x156]
.l: cmp si, [0x158]
    jae .e
    mov ax, [si]
    and ax, 0x1FF
    mov dx, ax
    dec dx
    cmp dx, 4
    jb .hand
    sub dx, 4
    cmp dx, 9
    jb .hero
.n: add si, 4
    jmp .l
.hand:
    cmp byte [si+3], 0x40       ; the other hand, at the command
    ja .n
    cmp cx, T_PICK              ; both hands have let go
    jae .gone
    cmp byte [si+2], 0x40       ; the hand on the hero who was picked up stays
    jb .n
    mov ax, cx
    shl ax, 2
    cmp ax, 0x24
    jbe .h1
    mov ax, 0x24
.h1: add [si+2], al
    jmp .n
.gone:
    mov byte [si+2], 0xA0
    jmp .n
.hero:
    call flight
    add [si+2], al
    add [si+3], ah
    jmp .n
.e: ; the well comes up as the hero goes down
    cmp cx, T_PICK
    jb .x
    call flight
    mov bl, 0x0D + T_FLY*2
    sub bl, al
    mov cl, 0x18
    sub cl, ah
    call drawwell
.x: ret
flight:                         ; AL = how far down, AH = how far aside, at time CX
    mov ax, cx
    sub ax, T_PICK
    jae .f
    xor ax, ax
.f: cmp ax, T_FLY
    jbe .g
    mov ax, T_FLY
.g: mov dl, al                  ; aside: 0..14..0
    cmp dl, T_FLY/2
    jbe .i
    neg dl
    add dl, T_FLY
.i: cmp dl, 12
    jbe .j
    mov dl, 12
.j: add al, al
    mov ah, dl
    ret

; ---------------------------------------------------------------- battle
B0 equ 100                      ; the first message
B1 equ B0+150                   ; Garland attacks
B2 equ B1+80                    ; he runs
RUN equ 32
B3 equ B2+RUN                   ; he falls in
FALL equ 48
B4 equ B3+FALL+110              ; plop
B5 equ B4+150                   ; fanfare
B6 equ B5+270                   ; dark
battle_frame:
    pusha
    push ds
    push es
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov [0x15C], ax             ; nobody presses anything
    mov [0x160], ax
    mov [0x162], ax
    mov [0x164], ax
    call 0xE000:0x06BE
    xor ax, ax
    mov ds, ax
    mov es, ax
    push cs                     ; the first hero is the well
    pop ds
    mov si, wellsprite
    mov di, 0x4000
    mov cx, 0x90
    rep movsw
    push ss
    pop ds
    mov si, 0xFF20
    mov di, 0xFF00
    call wellcolours
    inc word [cs:bn]
    mov cx, [cs:bn]
%macro ONOFF 2                  ; message at %1: the bar opens a frame later (asked twice), and closes after %2 frames
    cmp cx, %1+1
    je .on
    cmp cx, %1+2
    je .on
    cmp cx, %1+%2
    je .off
    cmp cx, %1+%2+1
    je .off
%endmacro
    ONOFF B0, 130
    ONOFF B1, B2-B1
    ONOFF B4, 110
    ONOFF B5, 1000
    cmp cx, B0
    je .m0
    cmp cx, B1
    je .m1
    cmp cx, B2+2
    je .run
    cmp cx, B4
    je .m4
    cmp cx, B5
    je .m5
    cmp cx, B5+6
    je .m6
    jmp .draw
.m0: BMSG t_watch
    jmp .draw
.m1: BMSG t_charge
    jmp .draw
     ; (the message goes away as he jumps)
.run: call lift
    SE 0x0B
    jmp .draw
.m4: mov di, 0x2800+(15*32+3)*2  ; and his name leaves the list of enemies
    mov cx, 6
    mov ax, 0x01FF
    rep stosw
    BMSG t_plop
    SE 0x15
    jmp .draw
.m5: BMSG t_level
    jmp .draw
.m6: SONG 0x12
    jmp .draw
.on: BLAYOUT 6
    jmp .draw
.off: BLAYOUT 1
.draw:
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov cx, [cs:bn]
    cmp cx, B3
    jne .s
    SONG 0
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov cx, B3
.s: cmp cx, B2+2
    jb .hop
    cmp cx, B3+FALL
    jae .hop
    call charge
.hop:
    mov dx, WDX + WDY*256
    call shiftwell              ; the well stands in front
    cmp cx, B5
    jb .o
    mov ax, cx                  ; the well jumps for joy
    sub ax, B5
    and al, 31
    cmp al, 16
    jb .up
    neg al
    add al, 31
.up: shr al, 1
    neg al
    mov dh, al
    mov dl, 0
    call shiftwell
    cmp cx, B6
    jb .o
    mov byte [cs:dark], 1
    call fade
    cmp cx, B6+70
    jb .o
    jmp nextphase
.o: pop es
    pop ds
    popa
    retf

shiftwell:                      ; the well's sprites right by DL, down by DH
    mov si, [0x156]
.l: cmp si, [0x158]
    jae .d
    mov bx, [si]
    and bx, 0x1FF
    cmp bx, 9
    jae .n
    add [si+3], dl
    add [si+2], dh
.n: add si, 4
    jmp .l
.d: ret

fade:                           ; every 4th frame all colours one step darker
    test cl, 3
    jnz .r
    mov di, 0xFE00
    mov si, di
.p: lodsw
    mov bh, 1
    call dim
    stosw
    cmp di, 0xFE00
    jae .p
.r: ret

lift:                           ; Garland: from background tiles to sprites, so that he can run
    push cx
    mov si, 0x2800              ; find his first tile
.f: mov ax, [si]
    and ax, 0x21FF
    cmp ax, 0x2158
    je .g
    add si, 2
    cmp si, 0x3000
    jb .f
    jmp .x
.g: mov di, 0x4000+GT*32
    mov bx, gpal
    mov dh, 6
.row:
    mov dl, 6
.col:
    push si
    mov ax, [si]
    mov word [si], 0x01FF       ; an empty tile
    mov si, ax
    and si, 0x1FF
    shl si, 5
    add si, 0x8000
    mov cx, 16
    rep movsw
    shr ax, 9                   ; palette 4 or 5 -> sprite palette 12 or 13
    and al, 1
    mov [cs:bx], al
    inc bx
    pop si
    add si, 2
    dec dl
    jnz .col
    add si, 64-12
    dec dh
    jnz .row
    mov si, 0xFE80
    mov di, 0xFF80
    mov cx, 32
    rep movsw
.x: pop cx
    ret

WDX equ 0x100-0x24              ; the well's place, from where the first hero would stand
WDY equ 0x28
GX equ 0x38                     ; where Garland stands
GY equ 0x28
MX equ 0x7B-0x18                ; above the mouth of the well
MY equ 0x48                     ; the mouth
charge:                         ; CX = time. Garland jumps, and is squeezed into the well
    push cx
    mov ax, cx
    sub ax, B2
    mov byte [cs:wid], 8
    mov byte [cs:cut], 0xFF
    cmp ax, RUN
    jae .fall
    mov dl, al
    mov ah, MX-GX
    mul ah
    mov bl, RUN
    div bl
    add al, GX
    mov [cs:gx], al
    mov al, dl                  ; y: half of the time, and an arc
    cmp al, RUN/2
    jb .up
    neg al
    add al, RUN
.up: shr dl, 1
    shr al, 1
    add dl, al
    mov al, GY
    sub al, dl
    jmp .set
.fall:
    sub ax, RUN                 ; 0..FALL: thinner and deeper
    mov dl, al
    shr al, 3
    neg al
    add al, 8
    cmp al, 3
    jge .w
    mov al, 3
.w: mov [cs:wid], al
    mov dh, al                  ; x = centre - 3 widths - (8-width)/2
    mov al, 5
    mul dh
    shr al, 1
    neg al
    add al, MX+0x18-4
    mov [cs:gx], al
    mov byte [cs:cut], MY
    mov al, dl
    add al, GY-RUN/2
.set:
    mov [cs:gy], al
    mov si, [0x156]             ; window and priority bits as the heroes have them
    mov dx, [si+0x20]
    and dx, 0xF000
    or dx, (4<<9) | GT
    mov si, gpal
    mov ch, 6
    mov bl, [cs:gy]
.r: mov bh, [cs:gx]
    mov cl, 6
.c: push dx
    cs lodsb
    mov ah, al
    xor al, al
    shl ah, 1
    add dx, ax
    cmp bl, [cs:cut]            ; inside the well: not drawn
    jae .skip
    call spr
.skip:
    pop dx
    inc dx
    add bh, [cs:wid]
    dec cl
    jnz .c
    add bl, 8
    dec ch
    jnz .r
    pop cx
    ret
gx: db 0
gy: db 0
wid: db 8
cut: db 0

; ---------------------------------------------------------------- scripts and texts
scr2:
    S_WAIT 170
    S_SAY MSG+0, 1
    S_WAIT 40
    S_SETB 0x15FE, 1
    S_END
scr3:
    S_WAIT 100
    S_FACE 5, 0                 ; Garland turns round
    S_WAIT 40
    S_SAY MSG+1, 1
    S_BATTLE 0x7F, 0x10
    S_END
scr4:
    S_GONE 5                    ; no Garland on the map: the screen is still black
    S_PLAYER 1, 1               ; so nobody sees the thief take this step, to face the well
    S_WAIT 150
    S_SAY MSG+2, 1
    S_WAIT 30
    S_SONG 0
    S_FADEOUT
    S_WAIT 60
    S_SETB 0x984, 0x0D
    S_YIELD
    S_YIELD
    S_END
swaps: dw 0xEF, MSG+3, 0xFFFF    ; the town well: the game's own words, and English below them
texts: dw t_warrior, t_garland, t_punch, t_well
names: db 0x5F,0x89,0x55,0x88, 0xBC,0x5C,0x01,0x5A, 0x89,0x1E,0x84,0x09, 0xBC,0x24,0x42,0xCB
