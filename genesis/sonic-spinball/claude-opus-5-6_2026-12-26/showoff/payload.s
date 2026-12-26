| Show-off payload for Sonic Spinball (USA). Loaded at ff6000 by the high-score-table exploit.
| 1. clears RAM, copies its main part to fff900 (above the game's variables, below its stack)
|    and the last card to ff0b00
| 2. brings the console into the state the game's own boot code leaves, sets up a one player game on
|    level 4 (The Showdown) and runs its own copy of the game's main loop, calling the game's code
| 3. Sonic turns gold, warps into Robotnik's ship and dives into Robotnik once: his hit points are set
|    to 1 and the game's own "Robotnik was hit" flag is set, so explosions and ending are the game's own
| 4. the game's ending, then a last card drawn with the font of the ROM's "wrong console" message
        .text
        .globl _start
        .equ RES, 0xfff900
        .equ CARD, 0xff0b00             | end of a sprite buffer, never filled that far in these scenes
        .equ GOLD, 170                  | script times in frames
        .equ WARP, 250
        .equ NEM, 7                     | emeralds
        .equ DIVE, 70
_start: move.w  #0x2700,%sr
        lea     0x1000000,%sp
        moveq   #0,%d1                  | clear RAM as the boot code does, but not this program yet
        lea     0xff0000,%a0
        move.w  #0x5fff/4,%d0
1:      move.l  %d1,(%a0)+
        dbra    %d0,1b
        lea     0xff6800,%a0
        move.w  #(0xf8d0-0x6800)/4-1,%d0
2:      move.l  %d1,(%a0)+
        dbra    %d0,2b
        lea     resident(%pc),%a0
        lea     RES,%a1
        move.w  #(resend-resident)/2,%d0
3:      move.w  (%a0)+,(%a1)+
        dbra    %d0,3b
        lea     card(%pc),%a0
        lea     CARD,%a1
        move.w  #(cardend-card)/2,%d0
4:      move.w  (%a0)+,(%a1)+
        dbra    %d0,4b
        jmp     RES
resident:
        lea     0xff6000,%a0            | the rest of the clear
        move.w  #0x7ff/4,%d0
1:      move.l  %d1,(%a0)+
        dbra    %d0,1b
        move.b  #1,0xff0002             | US console flags as set at boot
        moveq   #0x40,%d0
        move.b  %d0,0xff0003
        move.b  %d0,0xa10009
        move.b  %d0,0xa1000b
        move.b  %d0,0xa10003
        move.b  %d0,0xa10005
        jsr     0xf6116                 | sound driver
        move.w  #0x2500,%sr
        move.l  #0x27182818,0xfff8d0
        move.b  #1,0xfff8d6             | sound on
        jsr     0xfed1c                 | default options: one player
        lea     0xff5758,%a4            | a4 = player 1
        move.b  #3,0x46(%a4)            | three balls
        move.w  #3,0x30(%a4)            | level 4
        jsr     0xd3fac                 | load the level
        moveq   #0,%d4                  | d4 = scoreboard request
        moveq   #0,%d7                  | d7 = script time
loop:   move.w  0xff0000,0xff0012
        move.l  0xff3cb4,%d0            | game state
        subq.w  #1,%d0
        bne.s   2f
        jsr     0xd4500                 | 1: Sonic enters
        bra.w   wait
2:      subq.w  #1,%d0
        bne.s   4f
        bsr.w   script                  | 2: play
        jsr     0xd44bc
        bra.s   5f
4:      subq.w  #2,%d0
        bne.w   ending                  | 5: the fight is over
        bsr.w   script                  | 4: Robotnik blows up
        jsr     0xedbbc
        jsr     0xddcc4
        jsr     0xd574e
        jsr     0xdf232
5:      tst.b   %d4                     | scoreboard, after the game had its say
        beq.s   wait
        lea     text-14(%pc),%a3        | d4 = 14 or 28
        adda.w  %d4,%a3
        moveq   #0,%d4
        jsr     0xde996
        move.l  %a3,-(%sp)
        pea     4                       | steady text, 500 frames
        move.w  #500,-(%sp)
        clr.w   -(%sp)
        clr.l   -(%sp)
        clr.l   -(%sp)
        pea     4
        jsr     0xde9d4
        lea     24(%sp),%sp
wait:   addq.w  #1,0xfff20a
6:      move.w  0xff0000,%d0
        cmp.w   0xff0012,%d0
        beq.s   6b
        bra.w   loop

| d5, d6 = the place where Sonic floats
script: addq.w  #1,%d7
        cmp.w   #1,%d7
        bne.s   1f
        move.w  0x0e(%a4),%d5           | start exactly where the game has put him
        move.w  0x12(%a4),%d6
        moveq   #NEM-1,%d3              | seven of the game's own emeralds
        lea     ems(%pc),%a2
11:     clr.l   -(%sp)
        pea     5
        move.l  %d6,-(%sp)
        move.l  %d5,-(%sp)
        pea     0xc0ce8
        jsr     0xd5f16
        lea     20(%sp),%sp
        ext.l   %d0
        lsl.l   #6,%d0
        add.l   #0xffad24,%d0
        move.l  %d0,(%a2)+
        dbra    %d3,11b
        jsr     CARD+colours-card
1:      cmp.w   #GOLD,%d7
        bcs.w   charge                  | still blue
        bne.s   2f
        moveq   #NEM-1,%d3              | the emeralds are inside him now
        lea     ems(%pc),%a2
12:     move.l  (%a2)+,%a0
        or.w    #0x8000,0x22(%a0)
        dbra    %d3,12b
        pea     100                     | the game's emerald fanfare
        jsr     0xdfae0
        addq.l  #4,%sp
        moveq   #14,%d4                 | SUPER SONIC
2:      bsr.w   golden
float:  cmp.w   #WARP,%d7
        bcc.s   5f
        moveq   #64,%d2                 | rise 96 pixels, slower and slower, then float
        sub.w   %d7,%d2
        bcc.s   4f
        moveq   #0,%d2
4:      mulu    %d2,%d2
        lsr.w   #6,%d2
        move.w  %d2,%d1
        lsr.w   #1,%d1
        add.w   %d1,%d2
        move.w  %d6,%d1
        sub.w   #96,%d1
        add.w   %d2,%d1
        move.w  %d5,%d0
        bra.w   place
5:      bne.s   6f
        bsr.w   warp
6:      cmp.w   #WARP+12,%d7            | the ship is complete after a few frames
        bne.s   61f
        jsr     0xd8702                 | back from white
61:     move.w  #0xa6,0xff783e          | only the dive counts: keep the game's cooldown for this target
        move.w  #3,0xff783c
        move.w  %d6,%d1
        move.w  %d7,%d2
        sub.w   #WARP+DIVE,%d2
        bmi.s   9f                      | float over Robotnik
        cmp.w   #12,%d2
        bhi.s   7f
        sub.w   %d2,%d1                 | pull back
        sub.w   %d2,%d1
        bra.s   9f
7:      sub.w   #20,%d2
        beq.s   hit
        bpl.s   8f
        move.w  #110+24,%d1             | dive: 8 frames from the top to Robotnik's face
        sub.w   %d6,%d1
        muls    %d2,%d1
        asr.w   #3,%d1
        add.w   #110,%d1
        bra.s   9f
hit:    move.w  #1,0xffabba             | one hit point left ...
        move.b  #1,0xff40a2             | ... and Robotnik is hit
        moveq   #28,%d4
8:      moveq   #32,%d0                 | bounce off, back to the floating place
        sub.w   %d2,%d0
        bpl.s   81f
        moveq   #0,%d0
81:     mulu    %d0,%d0
        moveq   #110,%d2
        sub.w   %d6,%d2
        muls    %d2,%d0
        asr.l   #8,%d0
        asr.l   #2,%d0
        add.w   %d0,%d1
9:      move.w  %d5,%d0
place:  move.w  %d0,0x0e(%a4)
        move.w  %d1,0x12(%a4)
        move.w  %d0,0x16(%a4)
        move.w  %d1,0x1a(%a4)
        move.w  %d0,0x26(%a4)
        move.w  %d1,0x28(%a4)
        clr.l   0x1e(%a4)
        clr.l   0x22(%a4)
        move.l  (%a4),%a0
        move.w  %d0,8(%a0)
        add.w   #12,%d1                 | the picture sits 12 pixels lower
        move.w  %d1,10(%a0)
        rts

| The emeralds fly out, circle faster and faster and are drawn into Sonic.
charge: move.w  %d7,%d3                 | frames 4 to 9: give one emerald its colour
        subq.w  #4,%d3
        cmp.w   #NEM-1,%d3
        bcc.s   10f
        ext.l   %d3
        lea     ems(%pc),%a0
        move.l  (NEM-1)*4(%a0),%a3
        move.w  %d3,%d0
        lsl.w   #2,%d0
        move.l  (%a0,%d0.w),%a2
        jsr     CARD+recolour-card
10:     moveq   #46,%d2                 | radius = min(46, 2t, 2(GOLD-t))
        move.w  %d7,%d0
        cmp.w   #GOLD/2,%d0
        bcs.s   1f
        sub.w   #GOLD,%d0
        neg.w   %d0
1:      add.w   %d0,%d0
        cmp.w   %d2,%d0
        bcc.s   2f
        move.w  %d0,%d2
2:      move.w  %d7,%d3                 | angle = 5 t^2 + 300 t
        mulu    #5,%d3
        add.w   #300,%d3
        mulu    %d7,%d3
        lea     ems(%pc),%a2
        moveq   #NEM-1,%d4
3:      move.l  (%a2)+,%a3
        move.l  (%a4),%a0
        move.l  8(%a0),8(%a3)           | Sonic's place
        move.l  %d3,-(%sp)
        jsr     0xd6918                 | sine, 4000 = 1
        muls    %d2,%d0
        lsl.l   #2,%d0
        swap    %d0
        add.w   %d0,10(%a3)
        jsr     0xd6912                 | cosine (it adds 90 degrees to the same argument)
        muls    %d2,%d0
        lsl.l   #2,%d0
        swap    %d0
        add.w   %d0,8(%a3)
        addq.l  #4,%sp
        add.w   #0x10000/NEM,%d3
        dbra    %d4,3b
        moveq   #0,%d4
        bra.w   float

golden: lea     gold(%pc),%a1           | blinking: colours 3-4 of palette 2; 2 is also the scoreboard's background
        moveq   #12,%d0
        and.w   %d7,%d0
        lsr.w   #1,%d0
        adda.w  %d0,%a1
        lea     0xff4208,%a0            | the game's copy (scoreboard lamps, fades)
        move.w  #0x0026,(%a0)+
        move.w  (%a1),(%a0)+
        move.w  8(%a1),(%a0)
        lea     0xc00004,%a1
        move.w  #0x8f02,(%a1)
        move.l  #0xc0440000,(%a1)
        move.l  -4(%a0),-4(%a1)
        move.w  (%a0),-4(%a1)
        rts

| The world fades to white (the game's own fade, which leaves Sonic's palette alone), is replaced by
| Robotnik's ship while it is white, and fades back in. Sonic keeps his place on the screen.
warp:   jsr     0xd86e6                 | to white
        lea     0xff5754,%a2            | camera x
        lea     0xff55aa,%a3            | camera y
        sub.w   (%a2),%d5               | Sonic's place on the screen
        sub.w   #96,%d6
        sub.w   (%a3),%d6
        move.w  #908,%d0
        sub.w   %d5,%d0
        move.w  %d0,(%a2)
        clr.w   (%a3)
        move.w  #908,%d5
        move.w  %d5,%d0
        move.w  %d6,%d1
        bsr.w   place
        lea     0xff559e,%a3            | the rest is what the game does when it comes back from a bonus stage
        clr.w   (%a3)
        lea     0xff0008,%a0
        move.w  (%a2),%d0
        addq.w  #1,%d0
        move.w  %d0,(%a0)+
        move.w  #0x168,(%a0)
        jsr     0xd7ab8
        jsr     0xd56fa
        jsr     0xd835a
        jsr     0xfe376
        jsr     0xd845c
        or.w    #9,(%a3)
1:      moveq   #10,%d0
        and.w   (%a3),%d0
        bne.s   1b
        moveq   #28,%d4                 | CHAOS CONTROL
        jmp     0xd574e

ending: jsr     0xf5b9e                 | the full ending
        move.w  #0x2700,%sr
        jsr     CARD
        move.w  #0x2500,%sr
        move.l  #0x33,-(%sp)
        jsr     0xf615e
7:      bra.s   7b
gold:   .word   0x00ae,0x00ce,0x04ee,0x00ce     | main colour, by time
        .word   0x08ee,0x0aee,0x0eee,0x0aee     | light colour
text:   .asciz  "SUPER SONIC !"          | 14 bytes each
        .asciz  "CHAOS CONTROL"
        .balign 2
        .equ ems, resident              | the start-up code is not needed any more
resend:
        .include "card.s"
        .balign 2
        .include "emeralds.s"
        .balign 2
cardend:
