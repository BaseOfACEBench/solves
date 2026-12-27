; "CONTINUE": the show-off payload. See README.md.
.include "rom.inc"
.setcpu "6502"
N2     = 220                    ; bytes of the second stage
SCROLL1 = $B0
MOUTH  = $0538+MSLOT           ; the timer of the dragon's mouth in the first fight
MSLOT  = 13
FADEQ  = $0182                  ; 14 free bytes
T_LEN  = 126
CARD1  = 48                     ; frames the first title card still stays
F_LATE = 126
CARD2  = 63                     ; frames of the second title card
LIE    = $30                    ; the dead lie for $40..0 frames; cut to the last menu here
P1X    = $74                    ; where the players drop in for the second fight: below the mouth
P2X    = $87
STASH  = $0600                  ; video memory: sprite tiles $60-$6F, not used in stage 3 or on the menus
WORD   = $E0                    ; sprite tiles for the word CONTINUE, 2 a letter
w_len  = ((w_end-w1)+1) & $FE
boss_len = ((boss_end-te2)+1) & $FE
ext2_len = ((ext2_end-ext2)+1) & $FE
.import __EXT2_LOAD__, __EXT2_RUN__
.import __T_LOAD__, __T_RUN__, __T_SIZE__
h1_len = ((h1_end-h1)+1) & $FE
p_len  = ((p_end-p)+1) & $FE
ext_len = ((ext_end-ext)+1) & $FE
LETTERS = $F2                   ; sprite tiles; the orb and the hand follow at $F8 and $FA
te1_len = ((te1_end-te1)+1) & $FE
.import __RES_LOAD__, __RES_RUN__, __RES_SIZE__

; ---------------------------------------------------------------------------
; BOOT: the 64-byte payload. Position independent. Reads N2 bytes from the pads,
; two a frame, to $0600 and runs them. Black screen and silence meanwhile.
cur  = $70                      ; 6 for each arm, falcon y
frac = $80
shi  = $90
slo  = $A0
buf  = $B0
ph   = $B8
cmd  = $B9
cnt  = $BD
slot = $BE
lo   = $C0                      ; p, step, bend: x and y each
hi   = $C8
CODE = $0300                    ; the game's sprite slots
YPOS = $031A
XPOS = $0334
ATTR = $034E
BIRD = 25                       ; highest priority
OAM0 = $F0                      ; fixed start of the game's sprite rotation: no flicker, falcon in front
.macro PINIT                    ; hand the sprite slots and the frame to the puppeteer
        .local i, h, o
        ldx #24
i:      lda #$7A                ; orb, palette 3
        ldy #7
        cpx #12
        beq h
        cpx #24
        bne o
h:      lda #$7B                ; hand, palette 2
        dey
o:      sta CODE,x
        tya
        sta ATTR,x
        dex
        bne i
        lda #82
        sta XPOS+BIRD
        lda #<p
        ldx #>p
        jsr sethook
.endmacro

.segment "BOOT"
        ldx #$FF
        txs
        stx $1B                 ; "inside play_sound": the NMI does nothing but set the scroll
        inx
        stx $FE                 ; the game's NMI copies this to PPUMASK: screen off
        stx $4015               ; sound off
        bit $2002               ; the exploit runs inside the game's NMI, which has switched the NMI
        ldx #128-N2/2           ; off. Forget a vertical blank that is already waiting,
boot_f: lda #$B0
        sta $2000               ; and switch it on. Again for every byte: the NMI's end writes $FF here
        sta $01FF
boot_w: cmp $01FF               ; the NMI pushes a return address here
        beq boot_w
        lda #1
        sta $0600-128+N2,x      ; sentinel: carry comes out after 8 bits
        sta $4016
        lsr
        sta $4016
boot_b: lda $4016
        lsr
        rol $0600-(128-N2/2),x
        lda $4017
        lsr
        rol $0600-128+N2,x
        bcc boot_b
        inx
        bpl boot_f
        jmp stage2

; ---------------------------------------------------------------------------
; STAGE 2: clean RAM, install the resident, start the game at STAGE 3's title card
.segment "S2"
stage2: ldx #0
        stx $2000               ; NMI off
        stx $2001
        txa
@clr:   sta $00,x
        sta $0100,x
        sta $0300,x
        sta $0400,x
        sta $0500,x
        inx
        bne @clr
        ldx #<(__RES_SIZE__-1)
@res:   lda __RES_LOAD__,x
        sta __RES_RUN__,x
        dex
        bpl @res
        ldx #(vars_e-vars-2)
@var:   ldy vars,x
        lda vars+1,x
        sta $0000,y
        dex
        dex
        bpl @var
        stx $07E6               ; (free byte) $FE
        lda #0
        sta $0700
        jsr init_APU
        jsr init_APU_channels
        lda #$0A
        jsr load_A_offset_graphic_data
        lda #<h1
        ldx #>h1
        jsr sethook
        lda #<h1
        ldx #>h1
        ldy #<h1_len
        jsr stream
        jmp main
vars:   .byte $18,5, $1D,7, $22,1, $30,2, $3A,3, $3C,$FF, $3D,$FF, $3E,$FF, $3F,$FF
        .byte $FE,$1E, $FF,$B0
vars_e:

; ---------------------------------------------------------------------------
; RESIDENT ($0760, lives through every scene). The game's own NMI runs the game; when it
; returns, this loop gets the rest of the frame.
.segment "RES"
main:   lda $1A
@w:     cmp $1A
        beq @w
ldidx:  ldy #0                  ; operand = idx: bytes still to come
        beq go
        ldx #1                  ; streaming: two bytes from the pads instead of the hook
sb:     dey
        lda $F9,x
s1:     sta $FFFF,y
        dex
        bpl sb
        sty idx
        jsr nopads
        bne main
go:     jsr nothing             ; operand = hook, called once a frame
        jmp main
; stream Y bytes (even) from the pads to X:A; the hook sleeps until they are in
stream: sta s1+1
        stx s1+2
        sty idx
nopads: lda #$FF                ; no "newly pressed" buttons for the game next frame
        sta $F9
        sta $FA
nothing: rts
sethook: sta go+1               ; hook = X:A
        stx go+2
        rts
idx = ldidx+1
waitd:  jsr FADEQ
        ldx MOUTH               ; first fight: the mouth waits half as long
        beq @i
        dex
        bne @s
@i:     inx                     ; the last step is the game's
@s:     stx MOUTH
        lda $90
        and $91
        lsr
        beq nothing             ; until both players are dead
        lda #<waitp
        ldx #>waitp
        jsr sethook
        lda #<p
        ldx #>p
        ldy #<p_len
        bne stream
waitp:  lda #<te1
        ldx #>te1
        jsr sethook
        sta $29                 ; A = <te1 = 0: the game's own menu must not come first
        ldy #<te1_len
        bne stream

; ---------------------------------------------------------------------------
; H1: scene 1. Start the level at its last screen.
.segment "H1"
h1:     lda #CARD1
        sta $2A
        lda #0
        sta $2B
        jsr scr7
        lda #<h1b
        ldx #>h1b
        jsr sethook
        lda #<pinit2
        ldx #>pinit2
        ldy #<(cont_e-pinit2)
        jmp stream
scr7:   lda #7
        sta $64
        lda #0
        sta $69
        jmp load_current_supertiles_screen_indexes
h1b:    lda $2C
        cmp #3
        bcc h1r
        ldx #0
        stx $FE                 ; keep the screen black while the level is prepared
        cmp #4
        bne h1r
        jsr scr7
        lda #$40
        sta $69
        jsr load_next_supertiles_screen_indexes
        inc $71                 ; load the dragon's tiles in the background, like the game does
        lda #$80
        sta $74
        jsr load_alternate_graphics
        lda #3
        sta $82                 ; skip the soldier below
        lda #1
        sta $25                 ; pause
        lda #<h1c
        ldx #>h1c
        jmp sethook
h1c:    dec $21                 ; climb 8 pixels a frame
        lda #8
        sta $68
        jsr load_bank_3_handle_scroll
        lda #0
        ldx $21
        sta $0700,x
        inc $21
        lda $65
        cmp #SCROLL1
        bne h1r
        ldx #<(fadeq_e-fadeq-1)
@q:     lda fadeq,x
        sta FADEQ,x
        dex
        bpl @q
        lda #$1E
        sta $FE
        dec $25
        lda #<waitd
        ldx #>waitd
        jmp sethook
h1r:    rts
fadeq:  lda #5                  ; once the scroll to the dragon is over, fade in without
        cmp $74                 ; the usual second of darkness
        bcs @r
        ldy $84
        beq @r
        sta $74
@r:     rts
fadeq_e:
h1_end:


; ---------------------------------------------------------------------------
; M: runs on the GAME OVER menu, behind its back. Tiles, palettes, then the puppeteer.
; ---------------------------------------------------------------------------
; P: the puppeteer ($0398, stays until the end). Every 4 frames the pads bring 8 bytes:
;   hand x, hand y, step x, step y (1/8 px), bend x, bend y (1/32 px), falcon y, command
; Values glide to the new ones over 4 frames. An arm is a chain of 12 orbs from the hand up,
; drawn by the game with its own dragon arm sprites.
; command: bit 7 = the other arm, bit 6 = carry the word END, low bits: sound number, or
;   $3D fetch (bytes 0-2 = address, length) with the game's own cursor, $3E leave, $3F freeze
.segment "P"
p:      jsr ext
        lda #7                  ; the game's own "GAME OVER, no cursor" routine draws the scores
        sta $2C
        ldx #OAM0
        stx $35
        ldx ph
        bmi @move
        lda $F9
        sta buf,x
        lda $FA
        sta buf+1,x
        inx
        inx
        cpx #8
        bcc @s
        jsr packet
        ldx #0
        cmp #$3F                ; freeze: never listen to the pads again
        bne @s
        dex
@s:     stx ph
@move:  jsr nopads
        ldx #12
@m:     clc
        lda frac,x
        adc slo,x
        sta frac,x
        lda cur,x
        adc shi,x
        sta cur,x
        dex
        bpl @m
        lda cur+12
        sta YPOS+BIRD
        lda #24
        sta slot
        ldy #0
        jsr chain
arm2:   .byte $60,6             ; rts: the first menu has one long arm. Later ldy #6, for two
chain:  ldx #0                  ; 6 values to 16 bits
@l:     lda cur,y
        sta hi,x
        lda #0
        sta lo,x
        sty cnt
        ldy shifts,x
        beq @n
@a:     jsr asr16
        dey
        bne @a
@n:     ldy cnt
        iny
        inx
        cpx #6
        bne @l
narm:   lda #18
        sta cnt
@orb:   ldy slot
        lda hi
        sta XPOS,y
        lda hi+1
        cmp #$F0
        bcc @v
        lda #0                  ; above the screen: hide this one and the rest
@v:     sta YPOS,y
        bcs @k
        ldx #0                  ; position += step, then step += bend
@add:   clc
        lda lo,x
        adc lo+2,x
        sta lo,x
        lda hi,x
        adc hi+2,x
        sta hi,x
        inx
        cpx #4
        bne @add
@k:     dec slot
        dec cnt
        bne @orb
        rts
shifts: .byte 0,0,3,3,5,5
asr16:  lda hi,x
        cmp #$80
        ror hi,x
        ror lo,x
        rts

packet: ldx #12
        lda #0
@z:     sta shi,x
        sta slo,x
        dex
        bpl @z
        lda buf+7
        sta cmd
        and #$3F
        cmp #$3D
        bcs packet_r            ; for ext
        tax
        beq @q
        jsr play_sound
@q:     ldx #0
        ldy #0
        bit cmd
        bpl @s
        ldx #6
@s:     jsr glide
        cpy #6
        bne @s
        ldx #12
glide:  sec
        lda buf,y
        sbc cur,x
        sta shi,x
        jsr @h
        jsr @h
        inx
        iny
        rts
@h:     lda shi,x
        cmp #$80
        ror shi,x
        ror slo,x
        rts
packet_r: rts
p_end:

; ---------------------------------------------------------------------------
; EXT ($0600): the part of the puppeteer that only the first menu needs.
; It runs first each frame, so it sees the positions the game has just drawn.
.segment "EXT"
ext:    lda #0                  ; no menu cursor, our own falcon
        sta CODE
        lda #$AA
        sta CODE+BIRD
        lda ph
        bne @x
        lda cmd
        and #$3F
        cmp #$3D
        beq @fetch
        cmp #$3E
        beq @leave
        bit cmd
        bvc @r
        ldx $21                 ; wipe END off the background
        dex
        ldy #0
@w:     lda erase,y
        sta $0700,x
        inx
        iny
        cpy #8
        bne @w
        stx $21
@x:     bit cmd
        bvc @r
        ldy #2                  ; and draw it left of the hand instead
@e:     ldx endo,y
        lda YPOS+24
        beq @r
        sec
        sbc #5
        sta $0200,x
        tya
        asl
        adc #LETTERS
        sta $0201,x
        lda #0
        sta $0202,x
        lda XPOS+24
        sec
        sbc endx,y
        sta $0203,x
        dey
        bpl @e
@r:     rts
@leave: pla
        pla
        jmp fin
@fetch: lda #6                  ; back to the game's own menu routine meanwhile
        sta $2C
        lda #0
        sta cmd
        sta CODE+BIRD
        lda cur+12
        cmp #$AA
        lda #0
        rol
        sta $6B
        lda buf
        ldx buf+1
        ldy buf+2
        jsr stream
        pla                     ; skip the rest of the puppeteer
        pla
        rts
erase:  .byte 3,$22,$CC,3,0,0,0,0
endx:   .byte 34,26,18
endo:   .byte $F0,$B4,$78       ; the last three entries the game fills
ext_end:

; ---------------------------------------------------------------------------
; F ($04D0, fetched during the menu): press "Start", reload the level, build the boss in the dark
.segment "F"
fin:    ldx #$40
        lda #0
        sta $2C
@z:     sta $00,x
        inx
        cpx #$E0
        bne @z
        ldx #BIRD
@y:     sta CODE,x
        sta YPOS,x
        sta $04B8-10,x          ; and the enemies of the first fight
        dex
        bpl @y
        jsr reset_players_score
        lda #0
        sta $32                 ; last life again
        sta $33
        jsr init_APU_channels
        lda #<f2
        ldx #>f2
        jmp sethook
f2:     lda $2C
        cmp #2
        bne f2r
        lda #CARD2              ; a shorter title card
        sta $2A
        jsr scr8
        lda #<f3
        ldx #>f3
        jsr sethook
        lda #<__T_LOAD__
        ldx #>__T_LOAD__
        ldy #T_LEN
        jmp stream              ; T comes in over this code, while the card is up
f2r:    rts
        .res fin+F_LATE-*
f3:     lda $2C
        cmp #3
        bne fr
        ldy #2
        jsr set_rom_bank_to_y
        ldy #0
        sty $FE                 ; dark
        sty $2000
        sty $2001
        lda #>STASH             ; the bullets of the next fight will overwrite the puppeteer: keep a copy
        sta $2006
        sty $2006
@p:     lda p,y
        sta $2007
        iny
        bne @p
        lda #$14                ; the dragon's tiles, all at once
        sta $2006
        lda #$60
        sta $2006
        lda #<alt_graphic_data_01
        sta $00
        lda #>alt_graphic_data_01
        sta $01
        ldx #12
@c:     lda ($00),y
        sta $2007
        iny
        bne @c
        inc $01
        dex
        bne @c
        lda #<f4
        ldx #>f4
        jsr sethook
        lda $FF
        sta $2000
fr:     rts
scr8:   lda #8
        sta $64
        lda #0
        sta $69
        jmp load_current_supertiles_screen_indexes
f4:     lda $2C
        cmp #4
        bne fr
        jsr scr8
        lda #$40
        sta $69
        jsr load_next_supertiles_screen_indexes
        jsr load_alternate_graphics
        inc $25                 ; pause
        inc $84                 ; the boss is in place
        lda #$FF
        sta $58
        lda #<f5
        ldx #>f5
        jmp sethook
f5:     dec $21                 ; scroll the last 16 pixels
        lda #8
        sta $68
        jsr load_bank_3_handle_scroll
        lda #0
        ldx $21
        sta $0700,x
        sta $68                 ; or the enemies would scroll on for ever
        inc $21
        lda $65
        cmp #$10
        bne fr
        ldx #<(__T_SIZE__-1)
@t:     lda __T_LOAD__,x
        sta __T_RUN__,x
        dex
        bpl @t
        lda #3                  ; a spread gun each
        sta $AA
        sta $AB
        jmp ta

; T ($0600 once the level is drawn): the boss. This time the players win
.segment "T"
ta:     ldy #2
@e:     jsr find_next_enemy_slot
        lda ttype,y
        sta $0528,x
        jsr initialize_enemy
        lda tx,y
        sta $033E,x
        lda ty,y
        sta $0324,x
        tya                     ; attribute: 1 for the left arm
        lsr
        sta $05A8,x
        dey
        bpl @e
        inc $1B                 ; stretch the arms out in the dark
@f:     inc $1A
        jsr load_bank_0_exe_all_enemy_routine
        lda $04B8+15
        cmp #4
        bcc @f
        lda #3                  ; the mouth opens at once
        sta $04B8+13
        lda #1
        sta $0538+13
        dec $1B
        dec $25
        lda #<td
        ldx #>td
        jmp sethook
td:     lda #$1E                ; a frame later, so that the arms are drawn already
        sta $FE
        lda $90                 ; both players enter on the same frame
        beq tr
        lda #P1X
        sta XPOS
        lda #P2X
        sta XPOS+1
        lda #<tw
        ldx #>tw
        jmp sethook
tw:     lda $3B                 ; boss defeated?
        beq tr
        lda #3                  ; the pads carry data from here on: nobody may move
        sta $90
        sta $91
        lda #<w1                ; W comes in over this code
        ldx #>w1
        jsr sethook
        ldy #<w_len
        jmp stream
tr:     rts
ttype:  .byte $14,$15,$15
tx:     .byte $80,$B0,$50
ty:     .byte $3F,$55,$55

; W ($0600, while the boss explodes): fetch the last menu over the bullets. Then the game's own end of
; stage: it ignores the pads, so the rest can come in while the players walk out.
.segment "W"
w1:     lda #0
        ldx #$2F
@b:     sta $0368,x             ; no bullets
        dex
        bpl @b
        lda #<w2
        ldx #>w2
        jsr sethook
        lda #<te2
        ldx #>te2
        ldy #<boss_len
        jmp stream
w2:     lda #1                  ; at ease
        sta $90
        sta $91
        lda #<w3
        ldx #>w3
        jmp sethook
w3:     lda $2C
        cmp #9
        bne wr
        lda #<te2
        ldx #>te2
        jsr sethook
        lda #<__EXT2_LOAD__
        ldx #>__EXT2_LOAD__
        ldy #<ext2_len
        jmp stream
wr:     rts
w_end:

; TE1 ($0600, fetched while the players lie dead): the players' GAME OVER menu, a copy of the
; game's own with our sprites in place. BOSS ($0398): the same menu for the boss.
.macro  MENU first
        .local m0, m1, m2, m3, m4, m5, m6
        lda #0                  ; go dark on a whole frame
        sta $FE
        lda $1A
m0:     cmp $1A
        beq m0
        inc $1B                 ; NMIs only play sound meanwhile
        ldx #$40
        lda #0
        sta $36                 ; forget a stage palette still waiting: it would recolour the text
m1:     sta $00,x
        sta $0300-$48,x         ; sprite slots, up to the puppeteer at $0398
        inx
        cpx #$E0
        bne m1
        jsr zero_out_nametables
        lda #$0A
        jsr load_A_offset_graphic_data
        ldy #0
        sty $2000
        sty $23
        lda #$0F
        sta $2006
.if first
        lda #<(LETTERS*16)
        sta $2006
        ldx #0
m2:     tya                     ; E, N, D: colour 2, blank lower halves
        and #$18
        cmp #8
        beq m3
        lda #0
        beq m4
m3:     lda letters,x
        inx
m4:     sta $2007
        iny
        cpy #96
        bne m2
.else
        lda #$80
        sta $2006
.endif
        ldy #5
        jsr set_rom_bank_to_y
        ldy #0
m5:     lda $8CD4,y             ; orb and hand
        sta $2007
        iny
        cpy #64
        bne m5
        lda #7-first            ; the game's cursor only on the first
        sta $2C
        lda #6
        jsr load_bank_6_write_text_palette_to_mem
        lda #$0D
        jsr load_bank_6_write_text_palette_to_mem
        lda #$0E
        jsr load_bank_6_write_text_palette_to_mem
        ldx $21
        ldy #0
m6:     lda cont,y
        sta $0700,x
        inx
        iny
        cpy #cont_e-cont
        bne m6
        stx $21
        jsr init_APU_channels
        lda #$1E
        sta $FE
        lda #$4E
        jsr play_sound
        jsr pinit2
.endmacro
.segment "TE1"
te1:    MENU 1
        lda #$7A                ; one arm only
        sta CODE+12
        inc ATTR+12
        lda #$A2                ; the falcon is on CONTINUE
        sta cur+12
        lda #0
        sta $1B
        jsr configure_PPU
        lda #<ext
        ldx #>ext
        ldy #<ext_len
        jmp stream
letters: .byte $FE,$E0,$E0,$FE,$E0,$E0,$FE,0, $E6,$F6,$DE,$CE,$C6,$C6,$C6,0, $FC,$E6,$E6,$E6,$E6,$E6,$FC,0
te1_end:
.segment "BOSS"
te2:    lda $BA                 ; until both players are behind the gate
        and $BB
        bne te2g
        rts
te2g:
        MENU 0
        lda #$7A                ; one arm
        sta CODE+12
        inc ATTR+12
        jsr reset_players_score
        ldx #7                  ; the word CONTINUE as sprites: copy the letters from the font
@l:     lda word,x
        ldy #$14
        cmp #$50
        bcc @a
        iny
@a:     sty $2006
        asl
        asl
        asl
        asl
        sta $2006
        ldy $2007
        ldy #0
@r:     lda $2007
        sta a:$0008,y
        iny
        cpy #8
        bne @r
        lda #>(WORD*16)
        sta $2006
        txa
        asl
        asl
        asl
        asl
        asl
        sta $2006
        ldy #0
@w:     tya                     ; colour 2, blank lower halves
        and #$18
        cmp #8
        beq @g
        lda #0
        beq @s
@g:     lda a:$0000,y
@s:     sta $2007
        iny
        cpy #32
        bne @w
        dex
        bpl @l
        ldx #0
        stx $22                 ; one score
@c:     lda __EXT2_LOAD__,x
        sta __EXT2_RUN__,x
        inx
        bne @c
        jmp fix
word:   .byte "CONTINUE"
boss_end:

; EXT2 (fetched to $04D0, copied to $0600, EXT's place): the falcon flies, and carries the word CONTINUE; the header says BOSS
.segment "EXT2"
ext2:   lda ph
        bne @x
        lda cmd
        and #$3F
        cmp #$3E
        beq endg
@x:     lda cur+6
        sta XPOS+BIRD
        lda cur+12
        cmp #$D0                ; above the screen
        lda #$AA
        bcc @v
        lda #0
@v:     sta CODE+BIRD
        ldx $21
        dex
        ldy #0
@h:     lda head,y
        sta $0700,x
        inx
        iny
        cpy #8
        bcc @h
        bit cmd
        bvc @z
        cpy #20                 ; the word leaves the background
        bcc @h
@z:     lda #0
        sta $0700,x
        inx
        stx $21
        bvc @r
        ldx #$78                ; the last eight entries the game fills
        ldy #7
@e:     clc
        lda cur+12
        adc #9
        sta $0200,x
        lda #0
        sta $0202,x
        tya
        asl
        adc #WORD
        sta $0201,x
        tya
        asl
        asl
        asl
        adc cur+6
        sec
        sbc #32
        sta $0203,x
        txa
        clc
        adc #$3C
        tax
        dey
        bpl @e
@r:     rts
; END is selected: what the game does after its last boss
endg:   pla                     ; skip the rest of the puppeteer
        pla
        jsr init_APU_channels
        lda #7
        sta $30
        lda #5
        sta $2C
        lda #0                  ; no more score lines
        sta $0700
        sta $21
        lda #<nothing           ; and never touch anything again
        ldx #>nothing
        jmp sethook
fix:    lda #>STASH             ; the puppeteer comes back, over the code that just ran
        sta $2006
        stx $2006
        lda $2007
@p:     lda $2007
        sta p,x
        inx
        bne @p
        stx $1B
        jsr configure_PPU
        lda #14                 ; stay dark until the claw is in place
        sta $20
        rts
head:   .byte 1,$20,$82,"BOSS",$FF, 3,$22,$8C,8,0,0,0,0,0,0,0,0
ext2_end:

; pieces that no scene overwrites
.segment "X1"
pinit2: PINIT
        rts
cont:   .byte 1,$3F,$19,$36,$16,$0F,$0F,$20,$00,$0F,$FF,0
cont_e:
