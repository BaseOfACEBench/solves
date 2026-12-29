; Bonk's Adventure show-off, "One more": Bonk headbutts a palm tree for food, and does not know when to stop. No text at all.
; Entered by jmp $2800, irqs off, any RAM contents. Uses the game's own backdrop, actors, animations, music and sounds (only the sun is
; new), then starts the game's own ending ($f638), unchanged.
; STUB and BOOT run once. MAIN, DATA, MID, LOW and TEXT stay in RAM that loading a backdrop leaves alone.
.include "game.inc"
MOREV = $6c00
SUNV = $6e00                 ; VRAM: a quarter of the sun
GROUND = 194
HITX = 109+$20               ; where Bonk touches the trunk
cnt  = $d8
vy   = $d9                   ; falling speed, signed
tick = $da
shk  = $db                   ; frames of shaking left
amp  = $dc
sx   = $dd                   ; +1: sun, sprite coordinates of its left edge
sy   = $e2
son  = $e3
step = $e4
goal = $e5
fxon = $ea
crw  = $e6                   ; frames of shaking treetop left
CROWN = 8*64+12              ; its place on the map
.import __MORE_LOAD__,__MORE_RUN__,__BOOT_LOAD__,__BOOT_RUN__,__BOOT_SIZE__,__DATA_LOAD__,__DATA_RUN__,__DATA_SIZE__,__MAIN_LOAD__,__MAIN_RUN__,__MAIN_SIZE__,__MID_LOAD__,__MID_RUN__,__MID_SIZE__
.macro HOLD n
  ldy #n
  jsr hold
.endmacro
.macro SOUND n
  lda #n
  jsr SND_PLAY
.endmacro
.macro ANIM n
  lda #n
  jsr anim
.endmacro
.macro WALK px, speed        ; Bonk walks to px at 1 or 2 pixels a frame, facing that way
  lda #<(px+$20)
  ldx #speed
  jsr walk
.endmacro
.macro SHAKE n, av
  lda #n
  sta shk
  lda #av
  sta amp
.endmacro

.segment "STUB"
  sei
  cld
  ldx #$ff
  txs
  st0 #5                     ; MORE waits in VRAM: its RAM is free only after the fade-in
  st1 #0
  st2 #0
  st0 #0
  st1 #<MOREV
  st2 #>MOREV
  st0 #2
  tia __MORE_LOAD__,$0002,$0200
  tii __BOOT_LOAD__,__BOOT_RUN__,__BOOT_SIZE__
  tii __MAIN_LOAD__,__MAIN_RUN__,__MAIN_SIZE__
  tii __DATA_LOAD__,__DATA_RUN__,__DATA_SIZE__
  tii __MID_LOAD__,__MID_RUN__,__MID_SIZE__
  jmp __BOOT_RUN__

.segment "BOOT"              ; like COLD in game.inc, but keeps our blocks
  csh
  stz a:$1402
  clx
vdc: lda $e071,x
  sta a:$0000
  inx
  lda $e071,x
  sta a:$0002
  inx
  lda $e071,x
  sta a:$0003
  inx
  cpx #$24
  bne vdc
  stz $2000
  tii $2000,$2001,$089f      ; to $289f
  stz $2b20
  tii $2b20,$2b21,$017b      ; to $2c9b (from $2c70: who owns which sprite tiles; type 6 is $2c98)
  stz $2d80
  tii $2d80,$2d81,$0384      ; to $3104
  stz $31c5
  tii $31c5,$31c6,$016f      ; to $3334
  stz $3405
  tii $3405,$3406,$03ff      ; $3405-$3804
  stz $3c05
  tii $3c05,$3c06,$009a      ; $3c05-$3c9f. $3c83+column must be 0, or the game takes our code for changes to the map
  jsr PAGES
  jsr SND_INIT
  lda #<main
  sta $28
  lda #>main
  sta $29
  cla
  jsr TASK_NEW
  lda #1
  sta $48
  jmp SCHED
main: ldx #$cf
  txs
  jsr PAGES
  lda #$50
  sta $49
  lda #$05
  sta $4a
  sta a:$0000
  lda #$0c
  sta $41
  sta a:$0002
  stz a:$0003
  lda #$06
  sta $4a
  sta a:$0000
  lda #$40
  sta a:$0002
  stz a:$0003
  jsr IRQ_ON
  inc $5c                    ; normal play, not the demo
  sei
  st0 #0                     ; the sun: a quarter of it, 32x32, two planes used
  st1 #<SUNV
  st2 #>SUNV
  st0 #2
  clx
  ldy #4
sun1: lda #32
  sta cnt
sun2: lda SUNPIC,x           ; planes 0 and 1 of one 16x16 cell
  sta a:$0002
  inx
  lda SUNPIC,x
  sta a:$0003
  inx
  dec cnt
  bne sun2
  lda #32
  sta cnt
sun3: st1 #0
  st2 #0
  dec cnt
  bne sun3
  dey
  bne sun1
  clx                        ; then 2 cells of 4 planes: a leaf, a flash
sun4: lda FXPIC,x
  sta a:$0002
  inx
  lda FXPIC,x
  sta a:$0003
  inx
  bne sun4
  lda $4a
  sta a:$0000
  cli
  jmp script
.include "sun.inc"

.segment "MAIN"
script:
  lda #5                     ; the palm tree place, with a day sky
  clx
  ldy #$27
  jsr scene
  cla
  jsr PAL_SET
  lda #$c7
  sta $3405
  stz $3406
  tii sunpal,$3405+$3e2,8
  lda #8                     ; Huey's tiles
  jsr GFX_SPR
  lda #14+$20
  sta sx
  stz sx+1
  lda #14+$40
  sta sy
  inc son
  BONK 84,GROUND,0
  SOUND 3
  jsr draw                   ; the sun must be there from the first moment
  jsr draw
  jsr FADE_INS               ; the first dark step goes out before the screen comes on
  WAITN 2
  jsr SCR_ON
  FADEIN
  WAITN 3                    ; its last colours go out one frame later
  sei
  st0 #1
  st1 #<MOREV
  st2 #>MOREV
  st0 #2
  tai $0002,__MORE_RUN__,$0200
  lda $4a
  sta a:$0000
  cli
  jsr crsave
  inc fxon

; ---- one: food
  WALK 109,1
  HOLD 5
  jsr butt
  HOLD 12
  ACTOR 1,$37,$75,110,92
  lda #256-1
  sta drift
  jsr fall
  HOLD 10
  WALK 97,1
  jsr munch
  HOLD 12
  WALK 109,1

; ---- two: somebody small
  HOLD 6
  jsr butt
  HOLD 12
  ACTOR 1,4,$19,142,92
  lda #1
  sta drift
  jsr fall
  HOLD 18
  jsr leave

; ---- three: somebody big
  WALK 48,2
  HOLD 6
  lda #4
  jsr dash
  SHAKE 20,2
  jsr back
  HOLD 26
  ACTOR 1,$0c,1,186,0
  lda #1
  sta $2220,x
  lda #$0d
  sta $2380,x
  jsr OBJ_ANIMI
  jsr fall
  SHAKE 34,4
  SOUND $23
  ldx #1
  lda #2
  sta $2240,x
  jsr OBJ_ANIMI
  jsr bounce
  HOLD 16
  lda #8                     ; he looks at Bonk
  sta $2361
  HOLD 32
  stz $2361
  HOLD 8
  inc big
  jsr leave
  HOLD 12
  jmp part2
big: .byte 0

.segment "TEXT"
; ---- four: with everything he has
part2: WALK -24,2            ; off to the left
  HOLD 32
  stz $2360
  lda #7
  jsr dash
  jsr SND_INIT               ; the music stops here
  jsr hit
  SHAKE 48,5
  jsr back
  HOLD 34                    ; nothing falls
; ---- the sun: loose, he looks, looser, falls
  jsr wob
  lda #8
  sta $2360
  HOLD 22
  jsr wob
  lda sy
  clc
  adc #6
  sta sy
  SOUND $21
  HOLD 26
  stz vy
sf: jsr draw
  jsr grav
  clc
  adc sy
  sta sy
  cmp #GROUND
  bcc sf
  lda #GROUND
  sta sy
  SOUND $23
  SHAKE 40,6
  ANIM $11
  lda #14
  sta cnt3
  lda #GROUND+$40-20
  sta py+3
  lda sx
  clc
  adc #58
  sta px+3
  inc sunf                   ; both are thrown up
  jsr bounce
  lda #GROUND
  sta sy
  SOUND $13
  HOLD 36
  jsr dim
  stz tick
roll: jsr draw               ; it rolls away and takes the light with it
  inc tick
  lda tick
  cmp #40
  bne :+
  jsr dim
  lda #2                     ; night blue
  sta $3405
  jsr flush
: lda tick
  lsr
  lsr
  lsr
  lsr
  lsr
  inc a
  eor #$ff
  sec
  adc sx
  sta sx
  bcs :+
  dec sx+1
: lda sx+1
  beq roll
  lda sx
  cmp #$e0
  bcs roll
  stz son
  HOLD 36
  ANIM 0
  HOLD 22
  jmp part3

.segment "DATA"
; ---- one more
part3: lda #$40                ; the leaves are dark now too
  sta $3405+$3e8
  stz $3405+$3e9
  lda #$f4
  sta $00
  lda #1
  sta $01
  sta $04
  lda #<($3405+$3e8)
  sta $02
  lda #>($3405+$3e8)
  sta $03
  jsr PALFLUSH
  HOLD 16
  stz $2360                  ; he looks at the tree
  HOLD 44
  WALK 109,1
  HOLD 20
  ANIM 9
  lda #HITX+5
  sta $23a0
  jsr hit
  SHAKE 14,1
  HOLD 20
  jsr SCR_OFF                ; black. Something big lands
  WAITN 40
  SOUND $23
  WAITN 90
end:
  sei                        ; leave no trace: the ending finds the RAM as after a cold start
  stz $2c53
  stz $2840
  tii $2840,$2841,$02df
  stz $2c70
  tii $2c70,$2c71,$012f
  stz $3105
  tii $3105,$3106,$00bf
  WARM_ENDING                ; the game's own ending, then its title screen

; Y frames of nothing new
hold: phy
  jsr draw
  ply
  dey
  bne hold
  rts
anim: clx                    ; Bonk's animation A
  jmp OBJ_ANIM0

.segment "MID"
; backdrop of stage Y at camera column A, row X; screen dark, sprites gone
scene: sta $96
  stx $95
  sty $67
  jsr $7588
  jsr PAL_FXOFF
  jsr SCR_OFF
  WAITN 1
  jsr BATCLR
  jsr SATCLR
  jsr GFX_FREE
  stz $83
  stz $94
  stz $97
  stz $98
  stz $99
  ldx #$17
: stz $25c0,x
  dex
  bpl :-
  lda #1
  sta $2c53                  ; use our camera, not the start of the stage
  jsr STAGE_BG
  WAITN 2
  lda #1
  sta $2c1a
  jsr FADE_IN
  rts


; he eats what is in slot 1
munch: SOUND $3c
  lda #3
  sta step
eat: ANIM 9
  HOLD 9
  ANIM 0
  HOLD 7
  dec step
  bne eat
  stz $25c1
  rts
; half the light, for the background
.macro HALF at
  .local l
l: lda at+1,x
  lsr
  lda at,x
  ror
  and #$db
  sta at,x
  stz at+1,x
  inx
  inx
  bne l
.endmacro
dim: clx
  HALF $3405
flush: stz $00
  stz $01
  lda #<$3405
  sta $02
  lda #>$3405
  sta $03
  lda #64                    ; colours; the backdrop has 4 rows
  sta $04
  jmp PALFLUSH
sunpal: .word $f8,$1b8,$1fb,$140

.segment "LOW"
draw: WAITN 1
  sei                        ; 8 sprites of our own: the sun in four mirrored quarters, three leaves, a flash
  st0 #0
  st1 #<$5700
  st2 #>$5700
  st0 #2
  clx
: lda son
  beq :+
  lda sy
  clc
: adc suny,x
  sta a:$0002
  cla
  rol
  sta a:$0003
  lda sx
  clc
  adc sunx,x
  sta a:$0002
  lda sx+1
  adc #0
  sta a:$0003
  st1 #<(SUNV/32)
  st2 #>(SUNV/32)
  st1 #$8f
  lda suna,x
  sta a:$0003
  inx
  cpx #4
  bne :--
  lda fxon
  beq :+
  jsr fx
:
  lda $4a
  sta a:$0000
  cli
  lda #8
  sta NSPR
  lda shk
  beq d3
  dec shk
  and #2
  beq d3
  lda amp
  sta $78
d3: clx
: lda $25c0,x
  beq :+
  jsr OBJ_ANIM
  jsr OBJ_DRAW
: inx
  cpx #2
  bne :--
  jmp SPR_END
suny: .byte 0,0,32,32
sunx: .byte 0,32,0,32
suna: .byte $11,$19,$91,$99

grav: inc tick               ; new speed in vy and A
  lda tick
  lsr
  bcc :+
  inc vy
: lda vy
  rts

.segment "TEXT"
; slot 1 falls to the ground
fall: stz vy
fl: jsr draw
  lda $23a1                  ; out of the treetop, sideways
  clc
  adc drift
  sta $23a1
  jsr grav
  jsr addy
  bcc fl
  stz drift
  SOUND $13
  rts
; slot 1 y += A (signed). Carry set and y corrected when it reaches the ground
addy: ldx #1
  clc
  adc $23e0,x
  sta $23e0,x
  lda vy
  bmi :+
  bcc ay
  inc $2400,x
  bra ay
: bcs ay
  dec $2400,x
ay: lda $2400,x
  beq :+                     ; GROUND+$40 = $102
  lda $23e0,x
  cmp #<(GROUND+$40)
  bcc :+
  lda #<(GROUND+$40)
  sta $23e0,x
  sec
  rts
: clc
  rts
; slot 1 hops off to the right
leave: lda big
  beq :+
  SHAKE 10,3
: lda #256-3
  sta vy
  SOUND $11
lv: jsr draw
  jsr grav
  jsr addy
  php
  ldx #1
  lda $23a0,x
  clc
  adc #3
  sta $23a0,x
  bcc :+
  inc $23c0,x
: plp
  bcc lv
  SOUND $13
  lda $23c1
  beq leave
  lda $23a1
  cmp #$60
  bcc leave
  stz $25c1
  rts
; a small headbutt
butt: ANIM 9
  lda #HITX+5
  sta $23a0
  jsr hit
  SHAKE 14,1
  HOLD 9
  lda #HITX
  sta $23a0
  ANIM 0
  rts
; Bonk flies at the tree, A pixels a frame
dash: sta step
  stz $2360
  lda $23c0
  beq :+
  stz $23c0
  stz $23a0
: ANIM $28
  dec $23e0                  ; a little above the ground
: jsr draw
  lda $23a0
  clc
  adc step
  sta $23a0
  cmp #HITX+4
  bcc :-
  lda #HITX+4
  sta $23a0
  inc $23e0
  jmp hit
; and bounces back
back: ANIM $2d
  lda #18
  sta cnt
: jsr draw
  dec $23a0
  dec cnt
  bne :-
  ANIM 0
  rts
; Bonk walks to A (sprite coordinate) at X pixels a frame
walk: sta goal
  stx step
  ldx #8
  cmp $23a0
  bcc :+
  ldx #0
: stx $2360
  ANIM 1
wl: jsr draw
  lda $2360
  bne wleft
  lda $23a0
  clc
  adc step
  sta $23a0
  cmp goal
  bcc wl
  bra wend
wleft: lda $23a0
  sec
  sbc step
  sta $23a0
  bcc wend
  cmp goal
  beq wend
  bcs wl
wend: ANIM 0
  rts

; Bonk is thrown up by the landing
bounce: lda #256-4
  sta vy
  lda #$fe
  sta $23e0
  stz $2400
bo: jsr draw
  jsr grav
  clc
  adc $23e0
  sta $23e0
  ldx sunf
  beq :+
  clc
  adc #$c0                   ; from his height to the sun's
  sta sy
: lda $23e0
  cmp #$40                   ; past 255 = back on the ground ($102)
  bcs bo
  lda #<(GROUND+$40)
  sta $23e0
  lda #1
  sta $2400
  rts

.segment "MORE"
; particles, and the treetop's jerks. The VDC is at register 2, in the sprite table
fx: clx
fx1: lda py,x
  sta a:$0002
  stz a:$0003
  beq fx2
  cpx #3
  beq fx3
  inc py,x                   ; a leaf sinks and sways
  lda py,x
  and #8
  beq :+
  dec px,x
  bra fx2
: inc px,x
  bra fx2
fx3: dec cnt3
  bne fx2
  stz py,x
fx2: lda px,x
  sta a:$0002
  stz a:$0003
  lda fxt,x
  sta a:$0002
  st2 #>(SUNV/32)
  st1 #$8f
  st2 #0
  inx
  cpx #4
  bne fx1
  lda crw
  beq fx9
  dec crw
  and #3
  bne fx9
  lda crw
  lsr
  lsr
  and #3
  tax
  lda jerk,x
  sta goal2
  clx
  lda #<CROWN
cr1: pha                     ; four rows
  st0 #0
  clc
  adc goal2
  sta a:$0002
  st2 #>CROWN
  st0 #2
  ldy #11
: lda crown,x
  sta a:$0002
  inx
  lda crown,x
  sta a:$0003
  inx
  dey
  bne :-
  pla
  clc
  adc #64
  cpx #88
  bne cr1
fx9: rts
crsave: sei
  clx
  lda #<CROWN
cs1: pha
  st0 #1
  sta a:$0002
  st2 #>CROWN
  st0 #2
  ldy #11
: lda a:$0002
  sta crown,x
  inx
  lda a:$0003
  sta crown,x
  inx
  dey
  bne :-
  pla
  clc
  adc #64
  cpx #88
  bne cs1
  lda $4a
  sta a:$0000
  cli
  rts
; the sun wobbles in its place
wob: lda #5
  sta step
wo: SOUND $21
  lda #3
  jsr nudge
  lda #256-3
  jsr nudge
  dec step
  bne wo
  rts
nudge: clc
  adc sx
  sta sx
  HOLD 4
  rts
jerk: .byte 0,1,0,256-1
fxt: .byte <(SUNV/32+8),<(SUNV/32+8),<(SUNV/32+8),<(SUNV/32+10)
; the head meets the trunk: flash, leaves, treetop
hit: SOUND $1b
  lda #20
  sta crw
  lda #9
  sta cnt3
  ldx #7
: lda parts,x
  sta py,x
  dex
  bpl :-
  rts
parts: .byte 86+$40,96+$40,90+$40,168+$40, 112+$20,130+$20,150+$20,121+$20
cnt3: .byte 0
drift: .byte 0
py: .res 4                   ; 4 particles: y (0 = none), x. 0-2 are leaves, 3 is the flash
px: .res 4
crown: .res 88               ; the treetop: 4 rows of 11 map words, blank at both ends
goal2: .byte 0
sunf: .byte 0
