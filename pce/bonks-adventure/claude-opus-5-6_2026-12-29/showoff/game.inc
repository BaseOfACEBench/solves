; Bonk's Adventure (USA): symbols and macros for injected code. See notes/scenes.md. ca65, .setcpu "HuC6280"
.setcpu "HuC6280"
WAIT      = $e0f3   ; A = frames; keeps X, Y. Needs the scheduler (interrupts on, task started by it)
TASK_NEW  = $e0d1   ; A = task 0/1, <$28/<$29 = address. Task must set its own S
SCHED     = $e120   ; jmp: run the scheduler
SND_INIT  = $e32c   ; silence, all sound state cleared
SND_PLAY  = $e309   ; A = id (see table), $ff = fade out
SND_PAUSE = $e2e3
SND_CONT  = $e2f6
PAGES     = $e388   ; normal pages 01 02 03 04 05 at $4000..
IRQ_ON    = $e4e1
SCR_OFF   = $e52e   ; background and sprites off
SCR_ON    = $e53f
SPR_OFF   = $e50c   ; sprites... see e50c/e51d
PALFLUSH  = $e5be   ; queue palette copy: $00/01 = colour, $02/03 = source, $04 = number of colours (0 = 256)
BATCLR    = $e6c9   ; clear BG map and scroll
SATCLR    = $e722   ; clear sprite table
BGQ       = $e85a   ; queue BG write, params $00-$07
GFX_SPR   = $e8a0   ; A = sprite bundle; returns slot in A and $00
GFX_FREE  = $e8e7   ; forget all sprite bundles
GFX_BG    = $e8fc   ; A = BG tile bundle
STAGE_BG  = $fc65   ; load tiles, palettes, map of stage <$67
RAMCLR    = $ed89   ; A = area number
PAL_SET   = $fd5b   ; A = palette set
PAL_FX    = $fd49   ; A = palette effect
PAL_FXOFF = $fcf9
FADE_OUT  = $fcc7   ; start; $2c1a = 1 BG+sprites, 2 = sprites?
FADE_OUTS = $fcd3   ; step, until $2c1b = 0
FADE_IN   = $fcbb
FADE_INS  = $fcdf
TXT_OPEN  = $ffc0   ; A = message number
TXT_STEP  = $ffb2   ; draw one frame of the open message; minus = finished
OBJ_CLR   = $f9f0   ; x = slot
OBJ_ANIM0 = $f282   ; A = animation, x = slot
OBJ_ANIM  = $fa14   ; one step
OBJ_DRAW  = $fa2c
OBJ_MOVE  = $fa50
SPR_END   = $f9e4   ; hide the unused rest of the sprite table
ENDING    = $f638   ; jmp
NSPR      = $2e0b

.macro WAITN n
  lda #n
  jsr WAIT
.endmacro
; From ANY state (irqs off, RAM trashed, code at >= $3c00) to a clean game: RAM $2000-$3bff = 0, VDC registers as at boot, sound off,
; screen off, S = $cf, normal pages, irqs and scheduler running. Falls through to the code after it, as task 0.
.macro COLD
  .local vdc,clr,main
  sei
  cld
  csh
  ldx #$ff
  txs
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
  tii $2000,$2001,$1bff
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
  WAITN 1
.endmacro
; Same but RAM is known good: only pages, stack, decimal and irqs
.macro WARM
  ldx #$cf
  txs
  cld
  jsr PAGES
  cli
.endmacro
.macro TEXT_AT ptr, px, py, delay, hold, base   ; open a message whose text is anywhere in RAM (pointer in $2c5d)
  lda #delay
  sta $2c59
  sta $2c5b
  lda #8
  sta $2c5a
  lda #hold
  sta $2c5c
  lda #<ptr
  sta $2c5d
  lda #>ptr
  sta $2c5e
  lda #<(px+$20)
  sta $2c5f
  lda #>(px+$20)
  sta $2c60
  lda #<(py+$40)
  sta $2c61
  lda #>(py+$40)
  sta $2c62
  lda #<(base)
  sta $2c63
  lda #>(base)
  sta $2c64
  stz $2c65
  stz $2c66
  stz $2c67
  stz $2c68
  stz $2c69
  stz $2c6a
  lda #$80
  sta $2c58
.endmacro
.macro RESERVE_FONT   ; in a running stage: take sprite slots $30-$4f (VRAM $7000-$7fff) and load the text font there (use base $0380)
  .local l,n
  ldx #$2f
l: lda $2b20,x
  bpl n
  sec
  sbc #$20
  sta $2b20,x
n: dex
  bpl l
  lda #$20
  sta $2b50
  lda #$57
  jsr GFX_SPR
.endmacro
OBJ_GFX   = $efb6   ; x = slot, $26c0,x = type: loads the type's tiles (shared, counted), sets $2200,x and palette $2380,x
OBJ_ANIMI = $fa20   ; x = slot, animation number in $2240,x
.macro WARM_ENDING   ; the credits from a running game. $7588 switches the split screen off (1-1 and 1-2 use it)
  sei
  WARM
  jsr $7588
  jmp ENDING
.endmacro
; black screen, no sprites, normal sprite palettes, own scene; after COLD (or WARM + jsr $7588 + fade out)
.macro BLANK_SCENE
  jsr SCR_OFF
  WAITN 1
  jsr BATCLR
  jsr SATCLR
  lda #2
  jsr RAMCLR
  jsr GFX_FREE
  lda #9
  jsr RAMCLR
  cla
  jsr PAL_SET
.endmacro
.macro ACTOR slot, type, anim, px, py   ; make an object that only we move and draw
  ldx #slot
  jsr OBJ_CLR
  lda #type
  sta $26c0,x
  jsr OBJ_GFX
  lda #anim
  sta $2240,x
  jsr OBJ_ANIMI
  lda #1
  sta $25c0,x
  lda #<(px+$20)
  sta $23a0,x
  .if >(px+$20)
  lda #>(px+$20)
  sta $23c0,x
  .else
  stz $23c0,x
  .endif
  lda #<(py+$40)
  sta $23e0,x
  .if >(py+$40)
  lda #>(py+$40)
  sta $2400,x
  .else
  stz $2400,x
  .endif
.endmacro
.macro TALLY n   ; after WARM: the stage-end count (n smiley faces), then "MINDBLOWING!!" etc., then the next stage
  FADEOUT
  jsr $7588           ; split screen off
  jsr PAL_FXOFF
  jsr $75ec           ; clear objects 1-23
  jsr $75c9           ; load the palm tree scene (stage $27)
  jsr GFX_FREE
  RESERVE_FONT6       ; text font at $6000, and nothing else may take its tiles
  ldx #0
  lda #$10
  sta $2680,x
  jsr SATCLR          ; sprite entries 0-$0a (HUD) may hold our own actors
  lda #1              ; fade in everything
  sta $2c1a
  jsr FADE_IN
  lda #$c7
  sta $3405
  stz $3406
  jsr $e51d
  lda #n
  sta $2db9
  stz $2c42
  stz $2c12
  lda #$3c
  sta $2580
  sta $25c0
  jmp $41c7
.endmacro
.macro RESERVE_FONT6  ; same, for scenes with a boss: font at $6000 (base $0300); slots $30-$4f ($7000) are for the boss's fixed tiles
  .local l
  ldx #$0f
l: lda $2b20,x        ; only right after GFX_FREE / STAGE_BG, while nothing else is allocated
  sec
  sbc #$40
  sta $2b20,x
  dex
  bpl l
  lda #$40
  sta $2b30
  lda #$58
  jsr GFX_SPR
.endmacro
.macro BONK px, py, anim   ; Bonk as an actor in slot 0 (tiles come with STAGE_BG, or jsr GFX_SPR with A = 0)
  ldx #0
  jsr OBJ_CLR
  lda #$ff
  sta $2200,x
  stz $2380,x
  lda #anim
  jsr OBJ_ANIM0
  lda #1
  sta $25c0,x
  lda #<(px+$20)
  sta $23a0,x
  .if >(px+$20)
  lda #>(px+$20)
  sta $23c0,x
  .else
  stz $23c0,x
  .endif
  lda #<(py+$40)
  sta $23e0,x
  .if >(py+$40)
  lda #>(py+$40)
  sta $2400,x
  .else
  stz $2400,x
  .endif
.endmacro
.macro FADEOUT
  .local l
  lda #1
  sta $2c1a
  jsr FADE_OUT
l: WAITN 1
  jsr FADE_OUTS
  lda $2c1b
  bne l
.endmacro
.macro FADEIN
  .local l
l: WAITN 1
  jsr FADE_INS
  lda $2c1b
  bne l
.endmacro
.macro SCENE stage   ; own scene with the background of a stage. Screen must be dark. Overwrites $2e65-$3804,
                    ; $2880-$2b1f, $2c70-$2d9f: keep the program in $3c50-$3ed2. Afterwards: actors, SCR_ON, FADEIN
  .local t,u
  jsr $7588
  jsr PAL_FXOFF
  jsr SCR_OFF
  WAITN 1
  jsr BATCLR
  jsr SATCLR
  ldy #5
: phy
  lda t,y
  jsr RAMCLR
  ply
  dey
  bpl :-
  bra u
t: .byte 8,6,5,4,9,2
u:
  jsr GFX_FREE
  stz $83
  stz $2c53
  ldx #$17
: jsr OBJ_CLR
  dex
  bpl :-
  lda #stage
  sta $67
  jsr STAGE_BG
  WAITN 2
  lda #1
  sta $2c1a
  jsr FADE_IN
.endmacro
.macro DRAW_ALL       ; one frame of an own scene: wait, animate and draw every actor, then the text
  .local l,n
  WAITN 1
  stz NSPR
  jsr TXT_STEP
  ldx #0
l: lda $25c0,x
  beq n
  jsr OBJ_ANIM
  jsr OBJ_DRAW
n: inx
  cpx #$18
  bne l
  jsr SPR_END
.endmacro
