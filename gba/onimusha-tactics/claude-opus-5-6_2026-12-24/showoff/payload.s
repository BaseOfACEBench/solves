@ Show-off payload, 256 bytes at most, entered at 0x02000000 in ARM state with nothing else known.
@ 1. Runs the game's own start-up code (0x08000ef8): all RAM, IRQ handler, sound and display are fresh again.
@ 2. Adds one task to the game's task list and enters the game's own main loop.
@ 3. The task takes one byte per frame from the buttons (R = byte present, L flips for every byte) into STAGE2, then becomes STAGE2.
    .equ HOME,   0x02020000             @ the payload moves here, out of the way of the game's variables
    .equ STAGE2, HOME+0x100
    .arm
    .global _start
_start:
    mov   r1, #0x04000000
    strb  r1, [r1, #0x208]              @ IME = 0
    mov   r0, #0x02000000
    add   r5, r0, #HOME-0x02000000
1:  ldr   r2, [r0], #4
    str   r2, [r5], #4
    tst   r0, #0x100
    beq   1b
    sub   pc, r5, #_start+256-go
go: msr   cpsr_c, #0xd2
    ldr   sp, =0x03007fa0               @ stacks as in the ROM's entry code
    msr   cpsr_c, #0x1f
    ldr   sp, =0x03007e60
    mov   r0, #0xfe                     @ BIOS RegisterRamReset: everything except EWRAM
    swi   0x010000
    mov   r0, #0                        @ EWRAM repeats every 0x40000 bytes: this clears all of it except HOME
    add   r2, r5, #0x40000
    sub   r2, r2, #0x100
1:  str   r0, [r5], #4
    cmp   r5, r2
    blo   1b
    push  {r0-r3}                       @ stack frame of the start-up function 0x08000ef8: 8 bytes locals, r7, lr
    adr   r0, back+1                    @ comes back in Thumb state
    str   r0, [sp, #12]
    mov   r7, sp
    ldr   r4, =0x08000f05
    bx    r4                            @ start-up, after its own memory clear
    .ltorg
    .thumb
    .align 2
back:
    adr   r0, rd                        @ new task: function, destructor, priority, no work area
    ldr   r5, =0x080ecde9               @ (an empty function)
    mov   r1, r5
    mov   r2, #8
    lsl   r2, r2, #8
    mov   r3, #0
    ldr   r4, =0x080ecf95
    bl    call
    mov   r0, #SONG                     @ music while the second stage comes in
    ldr   r4, =0x080eb979
    bl    call
    ldr   r0, =0x03002538               @ main task (logo, title) does nothing
    ldr   r0, [r0]
    str   r5, [r0]
    mov   r7, sp
    ldr   r4, =0x080010bd               @ main loop, just after its call of the start-up code
call: bx  r4
    .ltorg
    .align 2
rd: adr   r3, 9f
    ldmia r3!, {r0, r1, r2}             @ KEYINPUT, next address, end | flag of the next byte in bit 31
    ldrh  r0, [r0]
    mvn   r0, r0
    lsl   r0, r0, #22                   @ L R down up left right start select B A
    lsr   r0, r0, #22
    lsr   r4, r0, #8                    @ 1 or 3: byte present
    cmp   r4, r2
    bne   2f
    strb  r0, [r1]
    add   r1, #1
    mov   r4, #2
    eor   r2, r4
    sub   r3, #8
    stmia r3!, {r1, r2}
    ldr   r2, 9f+12
    cmp   r1, r2
    bne   2f
    ldr   r0, 9f+16                     @ *(0x03006144) = the task that is running
    ldr   r0, [r0]
    ldr   r1, 9f+20
    str   r1, [r0]
2:  mov   pc, lr
    .align 2
9:  .word 0x04000130, STAGE2, 1, STAGE2+S2LEN, 0x03006144, STAGE2
end:
