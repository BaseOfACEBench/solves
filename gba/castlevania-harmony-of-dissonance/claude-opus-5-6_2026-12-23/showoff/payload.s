@ 256-byte payload: reads a bigger program from the controller, one byte per frame,
@ to 0x0203C000, dimming the screen as it goes, then runs it.
    .arm
    .org 0
start:
    mov   r5, #0x04000000
    mov   r0, #0
    strb  r0, [r5, #0x208]        @ interrupts off
    mov   r0, #0xFF
    strh  r0, [r5, #0x50]         @ BLDCNT: darken every layer
    mov   r7, #0
    ldr   r2, =0x0203C000
    ldr   r6, =PROGRAM_SIZE
next:
    ldrb  r3, [r5, #6]
    cmp   r3, #0x50               @ sample the pad once per frame, at line 80
    bne   next
    ldrb  r3, [r5, #0x130]
    strb  r3, [r2, r7]
    add   r7, r7, #1
    mov   r3, r7, lsr #6
    cmp   r3, #16
    movhi r3, #16
    strh  r3, [r5, #0x54]         @ BLDY: a little darker every 64 bytes
gone:
    ldrb  r3, [r5, #6]
    cmp   r3, #0x50
    beq   gone
    cmp   r7, r6
    blo   next
    bx    r2
    .ltorg
