@ Loaded at 0x0203C000. Restarts the game's engine in game mode 0x0B, an 8-bit style
@ "castle crumbles" scene, with our own lettering, then sends it to the staff roll.
    .arm
start:
    ldr   sp, =0x03007F00
    mov   r5, #0x04000000
    mov   r0, #0x80
    strh  r0, [r5]                @ screen off while the engine restarts
    ldr   r0, =0x080006D5         @ the game's own scene/engine init (turns interrupts on)
    mov   lr, pc
    bx    r0
    mov   r0, #0x04000000
    mov   r1, #0
    strb  r1, [r0, #0x208]
    ldr   r1, =0x0B0EFF77         @ sound back on as the game had it, FIFOs emptied (the loader muted them)
    str   r1, [r0, #0x80]
    mov   r1, #0
    ldr   r0, =0x03007FFC         @ put our hook in front of the game's interrupt handler
    ldr   r1, [r0]
    adr   r2, original
    str   r1, [r2]
    adr   r1, hook
    str   r1, [r0]
    ldr   r0, =0x0200000C         @ game mode = 0x0B
    mov   r1, #0x0B
    strb  r1, [r0]
    mov   r1, #0
    strb  r1, [r0, #1]
    strb  r1, [r0, #2]
    mov   r0, #0x04000000
    mov   r1, #1
    strb  r1, [r0, #0x208]
    ldr   r4, =0x02007C18         @ what the main loop keeps in r4
    ldr   r0, =0x08000373         @ enter the game's main loop
    bx    r0
original:
    .word 0
done:
    .word 0

hook:                             @ runs in every interrupt, before the game's handler
    push  {r4-r7}
    ldr   r0, =0x0200000C
    ldrb  r1, [r0]
    cmp   r1, #5                  @ the scene ends in the records screen: go to the staff roll
    moveq r1, #9
    streqb r1, [r0]
    cmp   r1, #0x0B
    ldreqb r2, [r0, #1]
    cmpeq r2, #5                  @ step 5: the lettering is up, still fully transparent
    bne   out
    ldr   r3, done
    cmp   r3, #0
    bne   out
    mov   r3, #1
    str   r3, done
    adr   r0, glyphs              @ unpack 2 bits per pixel to 4, into free tiles 0x100...
    ldr   r1, =0x06002000
    ldr   r2, =GLYPH_BYTES/2
    ldr   r12, =0x5420            @ pixel values 0,1,2,3 -> palette 0,2,4,5
1:  ldrh  r3, [r0], #2
    mov   r4, #0
    mov   r5, #0
2:  and   r6, r3, #3
    mov   r6, r6, lsl #2
    mov   r6, r12, lsr r6
    and   r6, r6, #15
    mov   r7, r5, lsl #2
    orr   r4, r4, r6, lsl r7
    mov   r3, r3, lsr #2
    add   r5, r5, #1
    cmp   r5, #8
    blo   2b
    str   r4, [r1], #4
    subs  r2, r2, #1
    bne   1b
    adr   r0, text                @ two lines of 15 letters, 2x2 tiles each
    ldr   r1, =0x0600E800+7*64
    mov   r2, #0
3:  ldrb  r3, [r0], #1
    cmp   r3, #0xFF
    moveq r4, #0
    moveq r5, #0
    ldrne r4, =0x1100
    addne r4, r4, r3, lsl #2      @ palette 1, tile 0x100 + 4 * letter
    addne r5, r4, #1
    strh  r4, [r1]
    strh  r5, [r1, #2]
    addne r4, r4, #2
    addne r5, r5, #2
    add   r6, r1, #64
    strh  r4, [r6]
    strh  r5, [r6, #2]
    add   r1, r1, #4
    add   r2, r2, #1
    cmp   r2, #15
    addeq r1, r1, #3*64-60
    cmp   r2, #30
    blo   3b
out:
    pop   {r4-r7}
    ldr   pc, original
    .ltorg
text:
    .incbin "text.bin"
    .balign 4
glyphs:
    .incbin "glyphs.bin"
