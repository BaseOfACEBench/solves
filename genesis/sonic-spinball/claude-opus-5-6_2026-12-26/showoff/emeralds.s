| Seven emeralds in seven colours. Emerald 7 keeps the game's picture (blue, Sonic's palette); the others
| get their own copy of its 16 tiles in video memory, with the shades replaced by colours of palette 1 or 3.
| The colour slots written here are not visible anywhere else on this screen; the warp restores them.

| colours: called once
colours:
        lea     cols(%pc),%a0
        lea     0xc00004,%a1
        move.w  #0x8f02,(%a1)
1:      move.w  (%a0)+,%d0              | colour slot * 2
        bmi.s   2f
        lea     0xff41c4,%a3            | the game's copy
        move.w  (%a0),(%a3,%d0.w)
        swap    %d0
        clr.w   %d0
        or.l    #0xc0000000,%d0
        move.l  %d0,(%a1)
        move.w  (%a0)+,-4(%a1)
        bra.s   1b
2:      rts

| recolour: d3 = emerald 0..5, a2 = its object, a3 = object of the blue one
recolour:
        movem.l %d2-%d7/%a2-%a5,-(%sp)
        move.l  0x3a(%a2),%a2           | sprites
        move.l  0x3a(%a3),%a3
        lea     0xff4244,%a5            | table of tile blocks, 16 bytes each
        moveq   #0,%d5
        move.b  0x22(%a3),%d5           | block of the blue picture
        lsl.w   #4,%d5
        move.w  4(%a5,%d5.w),%d5        | its first tile
        lsl.w   #5,%d5
        pea     16
        jsr     0xfeab8                 | get a block of 16 tiles
        addq.l  #4,%sp
        cmp.b   #0xff,%d0
        beq.w   9f
        move.w  %d0,%d4
        and.w   #0xff,%d4
        move.l  %a2,-(%sp)
        jsr     0xd7c60                 | leave the shared block
        addq.l  #4,%sp
        move.b  %d4,0x22(%a2)
        clr.l   0x24(%a2)
        clr.l   0x28(%a2)
        lsl.w   #4,%d4
        lea     (%a5,%d4.w),%a5
        move.l  %a2,0xc(%a5)
        move.l  %d3,8(%a5)              | a key that no picture of the game has
        move.w  4(%a5),%d6
        lsl.w   #5,%d6
        lea     maps(%pc),%a0
        move.w  %d3,%d0
        lsl.w   #2,%d0
        move.l  (%a0,%d0.w),%d7         | new shade for each old one, 4 bits each
        moveq   #7,%d0                  | palette 3, or 1 for the first two
        cmp.w   #2,%d3
        bcc.s   1f
        moveq   #5,%d0
1:      move.w  %d0,6(%a2)
        lea     0xc00004,%a4
        move.w  %sr,-(%sp)
        move.w  #0x2700,%sr
        moveq   #127,%d4
2:      moveq   #0,%d1                  | read 8 pixels
        move.w  %d5,%d1
        bsr.s   addr
        move.l  %d1,(%a4)
        move.l  -4(%a4),%d2
        moveq   #7,%d3
3:      rol.l   #4,%d2
        moveq   #15,%d0
        and.w   %d2,%d0
        lsl.w   #2,%d0
        move.l  %d7,%d1
        lsr.l   %d0,%d1
        and.w   #15,%d1
        and.b   #0xf0,%d2
        or.b    %d1,%d2
        dbra    %d3,3b
        moveq   #0,%d1                  | write them
        move.w  %d6,%d1
        bsr.s   addr
        bset    #30,%d1
        move.l  %d1,(%a4)
        move.l  %d2,-4(%a4)
        addq.w  #4,%d5
        addq.w  #4,%d6
        dbra    %d4,2b
        move.w  (%sp)+,%sr
9:      movem.l (%sp)+,%d2-%d7/%a2-%a5
        rts
addr:   lsl.l   #2,%d1                  | video memory address -> read command
        lsr.w   #2,%d1
        swap    %d1
        rts
cols:   .word   (16+1)*2,0x0c0c,(16+12)*2,0x066e,(48+8)*2,0x0060,(48+9)*2,0x00c0,(48+10)*2,0x08e8,-1
|               red        purple     yellow     cyan       green      silver
maps:   .long   0x0cccba00,0x02221300,0x0ccdde00,0x0cc76500,0x0cca9800,0x0ccc4300
