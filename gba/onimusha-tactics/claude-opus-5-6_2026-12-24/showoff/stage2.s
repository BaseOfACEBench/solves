@ Second stage of the show-off (Thumb), a task of the game. One byte per frame from the buttons, as in payload.s.
@ Part 1: text appears on the screen, letter by letter, as it is typed.
@ Part 2: while the viewer reads, the script of the ending is typed: ASCII, stored as the game's full-width text.
@ Part 3: starts the game's own ending scene and gives it our script in place of the one in ROM.
    .equ SCRIPT, 0x02021000
    .equ MAP,    0x03000498             @ the game's copy of the text map, screen block at 0x0600e000
    .thumb
    .global _start
_start:
    push  {r4-r7, lr}
    adr   r4, vars
    ldrb  r0, [r4, #STATE]
    cmp   r0, #1
    beq   receive
    bhi   patch
@ ---- part 0: text display
    ldr   r5, =0x04000000
    mov   r6, #0
    strh  r6, [r5]
    str   r6, [r5, #0x10]
    ldr   r0, =0x1c00
    strh  r0, [r5, #8]
    mov   r0, #0
    mov   r1, #0
    mov   r2, #0
    mov   r3, #15
    ldr   r6, =0x080c3a7d
    bl    call6
    mov   r0, #0
    ldr   r6, =0x080c3dc1
    bl    call6
    ldr   r6, =0x080c3b85
    bl    call6
    ldr   r6, =0x080c3ced
    bl    call6
    mov   r0, #1
    lsl   r1, r0, #8
    strh  r1, [r5]
    strb  r0, [r4, #STATE]
    b     out
patch:
    ldr   r0, =0x03004f94               @ scene task -> its work area -> script pointer
    ldr   r0, [r0]
    ldrh  r0, [r0, #12]
    ldr   r1, =0x03000020
    add   r0, r0, r1
    ldr   r1, [r0]
    ldr   r2, =0x0863ba65               @ the scene has read the first byte of the ROM script
    cmp   r1, r2
    bne   out
    ldr   r1, =SCRIPT+1
    str   r1, [r0]
    ldr   r0, =0x03006144
    ldr   r0, [r0]
    ldr   r1, =0x080ecde9               @ this task has done its work
    str   r1, [r0]
out:
    pop   {r4-r7, pc}
receive:
    ldr   r6, =0x080c48c1
    bl    call6
    ldr   r0, =MAP
    ldr   r1, =0x0600e000
    mov   r2, #2
    lsl   r2, r2, #8
    ldr   r6, =0x080ef6b5               @ CpuSet
    bl    call6
    ldr   r0, =0x04000130
    ldrh  r0, [r0]
    mvn   r0, r0
    lsl   r5, r0, #24
    lsr   r5, r5, #24                   @ r5 = byte
    lsl   r0, r0, #22
    lsr   r0, r0, #30
    ldrb  r1, [r4, #FLAG]
    cmp   r0, r1
    bne   out
    mov   r0, #2
    eor   r1, r0
    strb  r1, [r4, #FLAG]
    ldrb  r0, [r4, #MODE]
    cmp   r0, #1
    beq   text
    bhi   raw
    cmp   r5, #0                        @ live text: 0 ends it
    beq   settext
    cmp   r5, #10
    beq   newline
    add   r7, r4, #BUF
    bl    sjis
    add   r0, r4, #BUF
    ldrb  r1, [r4, #COL]
    ldrb  r2, [r4, #ROW]
    add   r3, r1, #1
    strb  r3, [r4, #COL]
    ldr   r6, =0x080c3e01
    bl    call6
    b     out
newline:
    ldrb  r0, [r4, #ROW]
    add   r0, #2
    strb  r0, [r4, #ROW]
    mov   r0, #COL0
    strb  r0, [r4, #COL]
    b     out
raw:
    cmp   r5, #0x1b                     @ 1b switches between text and plain bytes
    beq   settext
    ldr   r7, [r4, #PTR]
    strb  r5, [r7]
    add   r7, #1
    b     setptr
settext:
    mov   r0, #1
    strb  r0, [r4, #MODE]
    b     out
text:
    mov   r0, #2
    cmp   r5, #0x1b
    beq   setmode
    ldr   r7, [r4, #PTR]
    cmp   r5, #0x1c                     @ 1c: the staff roll, copied from ROM
    beq   credits
    cmp   r5, #0x1d                     @ 1d: start
    beq   start
    bl    sjis
setptr:
    str   r7, [r4, #PTR]
    b     out
setmode:
    strb  r0, [r4, #MODE]
    b     out
credits:
    ldr   r0, =CRED
    ldr   r1, =CREDEND
1:  ldrb  r2, [r0]
    strb  r2, [r7]
    add   r0, #1
    add   r7, #1
    cmp   r0, r1
    bne   1b
    b     setptr
start:
    mov   r0, #2
    strb  r0, [r4, #STATE]
    ldr   r6, =0x080e3025               @ the game starts its ending scene
    bl    call6
    b     out
call6:
    bx    r6
@ ASCII in r5 -> Shift-JIS at r7, r7 += 2
sjis:
    ldr   r0, =0x8281-'a'
    cmp   r5, #'a'
    bhs   1f
    ldr   r0, =0x8260-'A'
    cmp   r5, #'A'
    bhs   1f
    ldr   r0, =0x824f-'0'
    cmp   r5, #'0'
    bhs   2f
3:  adr   r1, punct                     @ list of: character, second byte (first byte 81)
4:  ldrb  r2, [r1]
    ldrb  r3, [r1, #1]
    add   r1, #2
    cmp   r2, r5
    bne   4b
    mov   r0, #0x81
    b     5f
2:  cmp   r5, #'9'
    bhi   3b
1:  add   r3, r0, r5
    lsr   r0, r3, #8
5:  strb  r0, [r7]
    strb  r3, [r7, #1]
    add   r7, #2
    bx    lr
    .align 2
punct:
    .byte ' ',0x40, '.',0x44, ',',0x43, '\'',0x66, '!',0x49, '?',0x48, '-',0x7c, ':',0x46
    .align 2
vars:
    .word SCRIPT
    .byte 0, 0, 0                       @ one full-width character and a zero
    .byte 0, FLAG0, 0, COL0, ROW0
    .align 2
    .equ PTR,0
    .equ BUF,4
    .equ STATE,7
    .equ FLAG,8
    .equ MODE,9
    .equ COL,10
    .equ ROW,11
    .ltorg
end:
