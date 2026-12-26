| card: H40, plane A at c000, text from the table `lines`
card:   lea     0xc00000,%a4
        lea     0xc00004,%a5
        lea     regs(%pc),%a0
        moveq   #(regsend-regs)/2-1,%d0
1:      move.w  (%a0)+,(%a5)
        dbra    %d0,1b
        move.l  #0x40000000,(%a5)       | clear VRAM
        move.w  #0x3fff,%d0
        moveq   #0,%d1
2:      move.l  %d1,(%a4)
        dbra    %d0,2b
        move.l  #0x40000010,(%a5)       | clear VSRAM
        moveq   #19,%d0
3:      move.l  %d1,(%a4)
        dbra    %d0,3b
        move.l  #0xc0000000,(%a5)       | palettes: colour 1 = text colour of the line
        lea     pal(%pc),%a0
        moveq   #3,%d0
4:      move.w  #0,(%a4)
        move.w  (%a0)+,(%a4)
        moveq   #6,%d2
5:      move.l  %d1,(%a4)
        dbra    %d2,5b
        dbra    %d0,4b
        move.l  #0x40000000,(%a5)       | font, as the ROM does it (59 characters)
        lea     0x490,%a0
        moveq   #0x3a,%d0
        move.l  #0x10000000,%d2
6:      moveq   #7,%d6
7:      move.b  (%a0)+,%d1
        moveq   #0,%d4
        moveq   #7,%d5
8:      rol.l   #4,%d2
        ror.b   #1,%d1
        bcc.s   9f
        or.l    %d2,%d4
9:      dbra    %d5,8b
        move.l  %d4,(%a4)
        dbra    %d6,7b
        dbra    %d0,6b
        lea     lines(%pc),%a0
10:     move.w  (%a0)+,%d3              | VRAM offset in the plane (0 = end)
        beq.s   12f
        move.w  (%a0)+,%d2              | attribute
        move.w  %d3,%d0
        swap    %d0
        clr.w   %d0
        or.l    #0x40000003,%d0
        move.l  %d0,(%a5)
11:     moveq   #0,%d0
        move.b  (%a0)+,%d0
        beq.s   13f
        sub.w   #0x20,%d0
        add.w   %d2,%d0
        move.w  %d0,(%a4)
        bra.s   11b
13:     move.l  %a0,%d0                 | next line starts at an even address
        addq.l  #1,%d0
        and.w   #0xfffe,%d0
        move.l  %d0,%a0
        bra.s   10b
12:     move.w  #0x8144,(%a5)           | display on; no interrupt, so the game cannot draw over the card
        rts
regs:   .word   0x8004,0x8124,0x8230,0x8300,0x8407,0x857c,0x8700,0x8aff,0x8b00,0x8c81,0x8d3f,0x8f02,0x9001,0x9100,0x9200
regsend:
pal:    .word   0x0eee,0x00ee,0x0ee0,0x00e0
        .macro  L row,col,pal,text
        .word   \row*128+\col*2,\pal<<13
        .asciz  "\text"
        .balign 2
        .endm
lines:  L 10,16,1,"THE END"
        L 13,6,0,"NO CHEATS. NO EDITED MEMORY."
        L 15,8,2,"ONLY CONTROLLER BUTTONS."
        .word   0
