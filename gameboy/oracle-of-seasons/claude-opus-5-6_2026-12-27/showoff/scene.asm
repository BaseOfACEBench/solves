; "You're not Santa" -- show-off payload.
; Typed to $D000 by stage 2; moves itself to cartridge RAM, which nothing else touches, and revives the game.
INCLUDE "syms.inc"
DEF wGameState EQU $c2ee
DEF NL EQU 1
DEF END EQU 0
DEF COL EQU 9
MACRO PAGE
    db $0c, $18
ENDM
DEF textBuf EQU $af00
SECTION "p", ROM0[0]
LOAD "boot", WRAMX[$D000]
boot:
    ld a, $0a
    ld [$0000], a
    ld hl, bootEnd
    ld de, $A000
.copy
    ld a, [hl+]
    ld [de], a
    inc de
    ld a, d
    cp HIGH($A000 + $1000)
    jr nz, .copy
    jp start
bootEnd:
ENDL
LOAD "main", SRAM[$A000]
tSanta:     db "Santa will come", NL, "down my chimney!", END
tNotSanta:  db "You're not", NL, "Santa!", END
tShovel:    db "Now take this", NL, COL, 1, "shovel", COL, 0
            PAGE
            db NL, "and clear my", NL, "walkway!", END
tGot:       db "You got the", NL, COL, 1, "Shovel", COL, 0, "!", END
tFinished:  db "Finished.", END
tWho:       db "WHO DID THIS?!?", END
tYou:       db "You did.", END
start:
    ld hl, $c5b0                ; an empty file
    ld bc, $cb00 - $c5b0
    call clearMemoryBc
    ld hl, fileInit
.file
    ld a, [hl+]
    ld e, a
    ld a, [hl+]
    ld d, $c6
    ld [de], a
    ld a, e
    or a
    jr nz, .file
    ; w_c600 = 0 (written by the terminator)
    xor a
    ld [wGameState], a
    ld [wOpenedMenuType], a
    ld a, LOW(wThreadStateBuffer) + 24
    ld bc, paletteFadeThreadStart
    call threadRestart
    ld a, LOW(wThreadStateBuffer) + 16
    call threadStop
    ld a, LOW(wThreadStateBuffer)
    call threadStop
    ld a, LOW(wThreadStateBuffer) + 8
    ld bc, director
    call threadRestart
    ld sp, wMainStackTop
    xor a
    ldh [$ff0f], a
    ei
    jp _mainLoop

fileInit:
    db LOW(wDeathRespawnBuffer), 3, LOW(wDeathRespawnBuffer)+1, $a3, LOW(wDeathRespawnBuffer)+2, 3
    db LOW(wDeathRespawnBuffer)+3, 0, LOW(wDeathRespawnBuffer)+4, $58, LOW(wDeathRespawnBuffer)+5, $28
    db LOW(wLinkHealth), 12, LOW(wLinkMaxHealth), 12
    db LOW(wGlobalFlags)+4, $02     ; pregame intro done ($21)
    db LOW(wInventoryA), 5, LOW(wObtainedTreasureFlags), $20, LOW(wSwordLevel), 1
    db LOW(wc608), 1, LOW(wActiveRing), $ff, LOW(wTextSpeed), 4
    db LOW(wLinkName), "L", LOW(wLinkName)+1, "i", LOW(wLinkName)+2, "n", LOW(wLinkName)+3, "k"
    db 0, 0



MACRO wait
    ld b, \1
    call waitB
ENDM
MACRO sfx
    ld a, \1
    call playSound
ENDM
MACRO say
    ld hl, \1
    call sayHL
ENDM
MACRO pose
    ld e, \1
    call poseE
ENDM
MACRO look                      ; Holly: 0 up, 1 right, 2 down, 3 left
    ld e, \1
    call lookE
ENDM
MACRO shovelAt                  ; dy, dx from Onox, flags
    ld bc, ((\1) & $ff) << 8 | ((\2) & $ff)
    ld e, \3
    call placeShovel
ENDM

; ---- engine glue -------------------------------------------------------------------------------
waitB:
    push bc
    call tick
    pop bc
    dec b
    jr nz, waitB
    ret
waitFade:
    call tick
    ld a, [wPaletteThread_mode]
    or a
    jr nz, waitFade
    ret
bank1:
    ld a, 1
bankA:
    ldh [hRomBank], a
    ld [$2222], a
    ret
tick:                           ; one frame of the game
    ld hl, wPlaytimeCounter
    inc [hl]
    ld a, [hl]
    ld [wFrameCounter], a
    call bank1
    call runGameLogic
    ld hl, linkY                ; Link stays where he is told
    ld a, [hl+]
    ld [$d00b], a
    ld a, [hl+]
    ld [$d00d], a
    ld a, [onox]
    or a
    jr z, .noOnox
    call setOnox
    call enemyAnimate
.noOnox
    ld a, [holly]
    or a
    jr z, .noHolly
    ld h, a
    ld l, $6b
    ld [hl], l                  ; keep her from turning to Link by herself
.noHolly
    call drawAllSprites
    call checkReloadStatusBarGraphics
    jp resumeThreadNextFrame

setOnox:                        ; every "object" routine wants d = object, and its type
    ld a, $80
    ldh [hActiveObjectType], a
    ld a, [onox]
    ld d, a
    ld h, a
    ret
spawnOnox:                      ; bc = yx.  State 1 of the real enemy is an empty stub: he is our puppet.
    push bc
    call getFreeEnemySlot
    pop bc
    ld [hl], $02
    ld a, h
    ld [onox], a
    ld l, $84
    ld [hl], 1
    ld l, $8b
    ld [hl], b
    ld l, $8d
    ld [hl], c
    ld a, $89
    call loadPaletteHeader
    call setOnox
    ld a, BANK_enemyLoadGraphicsAndProperties
    call bankA
    call enemyLoadGraphicsAndProperties
    ld a, 2
    ld [wEnemyIDToLoadExtraGfx], a
    call refreshObjectGfx
    call setOnox
    ld l, $a4
    res 7, [hl]
    jp objectSetVisible82
poseE:
    call setOnox
    ld a, e
    jp enemySetAnimation

setHolly:
    ld a, $40
    ldh [hActiveObjectType], a
    ld a, [holly]
    ld d, a
    ld h, a
    ret
lookE:
    call setHolly
    ld a, e
    jp interactionSetAnimation
lookLong:                       ; ... while she is being set up behind the opening curtain
    ld b, 40
.again
    push bc
    push de
    call lookE
    call tick
    pop de
    pop bc
    dec b
    jr nz, .again
    ret
hop:
    call setHolly
    ld l, $54
    ld a, $40
    ld [hl+], a
    ld [hl], $ff
    ret

spawnShovel:
    call getFreeInteractionSlot
    ld [hl], $60
    inc l
    ld [hl], $1b
    ld a, h
    ld [shovel], a
    ld l, $44
    ld [hl], 2                  ; "lying on the floor", but with no size, so nobody can pick it up
    ld d, h
    ld a, $40
    ldh [hActiveObjectType], a
    call interactionInitGraphics
    jp objectSetVisible82
placeShovel:
    call setOnox
    ld l, $8b
    ld a, [hl+]
    inc l
    ld l, [hl]
    add b
    ld b, a
    ld a, l
    add c
    ld c, a
    ld a, [shovel]
    ld h, a
    ld l, $4b
    ld [hl], b
    ld l, $4d
    ld [hl], c
    ld l, $5c
    ld a, [hl]
    and $1f
    or e
    ld [hl], a
    ret

chimney:                        ; the bricks go in front of the sprites, or back behind them: in the next vblank
    di
    ldh a, [hVBlankFunctionQueueTail]
    ld l, a
    ld h, HIGH(wVBlankFunctionQueue)
    ld a, [vblankFunctionOffset5]
    ld [hl+], a
    ld a, LOW(.flip)
    ld [hl+], a
    ld a, HIGH(.flip)
    ld [hl+], a
    ld a, l
    ldh [hVBlankFunctionQueueTail], a
    reti
.flip
    ld a, 1
    ldh [$ff4f], a
    ld hl, bricks
    ld d, $98
.next
    ld a, [hl+]
    or a
    ret z
    ld e, a
    ld a, [de]
    xor $80
    ld [de], a
    jr .next
bricks:     db $06, $07, $08, $09, $0a, $0b, $26, $27, $2a, $2b, $46, $47, $4a, $4b, 0

sayHL:                          ; the game's own text box, reading our text
    ld de, textBuf              ; the reader breaks when a text crosses a 256-byte page: copy it to one
.copy
    ld a, [hl+]
    ld [de], a
    inc e
    jr nz, .copy
    ld a, 8                     ; "don't move the box"
    ld [wTextboxFlags], a
    ld bc, $2c01
    call showText
    call tick                   ; the text thread sets itself up
    ld a, 7
    ldh [$ff70], a
    ld hl, w7TextAddress
    xor a
    ld [hl+], a
    ld [hl], HIGH(textBuf)
    ld a, 1
    ldh [$ff70], a
.shown
    call tick
    ld a, [wTextIsActive]
    or a
    jr nz, .shown
    ret

placePeople:                    ; bc = Link, de = Holly
    ld hl, linkY
    ld a, b
    ld [hl+], a
    ld [hl], c
    ld a, [holly]
    ld h, a
    ld l, $4b
    ld [hl], d
    ld l, $4d
    ld [hl], e
    ld a, 1
    ld [wDisabledObjects], a
    ld [wMenuDisabled], a
    ret

walk:                           ; bc = where Onox goes
.step
    push bc
    call tick
    pop bc
    ld a, [wFrameCounter]
    and 15
    ld a, $70
    call z, playSound
    call setOnox
    call .both
    call .both
    ret z
    push bc
    shovelAt 6, 18, 0
    pop bc
    jr .step
.both
    ld l, $8b
    ld a, b
    call .toward
    ld e, a
    ld l, $8d
    ld a, c
    call .toward
    or e
    ret
.toward                         ; a = target, [hl] = position.  returns a = 0 when there
    sub [hl]
    ret z
    jr c, .less
    inc [hl]
    ret
.less
    dec [hl]
    ret

dig:                            ; c = tile
    push bc
    pose 5
    shovelAt -35, 11, $40
    wait 12
    pose 3
    shovelAt 6, 18, 0
    sfx $a9
    pop bc
    push bc
    ld a, $04
    call setTile
    call getFreeInteractionSlot
    pop bc
    ld a, $09
    ld [hl+], a
    ld [hl], 1
    ld l, $4b
    ld a, c
    and $f0
    or 8
    ld [hl], a
    ld l, $4d
    swap c
    ld a, c
    and $f0
    or 8
    ld [hl], a
    ld b, 14
    jp waitB

flip:                           ; a = season
    push af
    sfx $5c
    call fastFadeoutToWhite
    call waitFade
    pop af
    ld [wRoomStateModifier], a
    call bank1
    call disableLcd
    call loadTilesetData
    call loadTilesetGraphics
    call func_131f
    ld a, [wRoomStateModifier]
    cp 3
    jr nz, .noSnow
    ld a, $04                   ; the path is still clear for a moment
    ld hl, wRoomLayout + $56
    ld [hl+], a
    inc l
    ld [hl], a
    ld l, $67
    ld [hl+], a
    ld [hl], a
    call loadRoomCollisions
    call generateVramTilesWithRoomChanges
    ld a, $10
    call loadUncompressedGfxHeader
.noSnow
    ld a, $89
    call loadPaletteHeader
    ld a, 2
    call loadGfxRegisterStateIndex
    call fastFadeinFromWhiteToRoom
    jp waitFade
land:                           ; hl = list of tiles, d = frames between them
    ld a, [hl+]
    or a
    jr z, .thud
    push hl
    push de
    ld c, a
    ld a, $d9
    call setTile
    sfx $52
    pop de
    push de
    ld b, d
    call waitB
    pop de
    pop hl
    jr land
.thud
    sfx $81
    ld a, 20
    ld [wScreenShakeCounterX], a
    ret
allTiles:   db $53, $63, $54, $64, $55, $65, $66
pathTiles:  db $56, $67, $68, $58, 0

; ---- the scene -----------------------------------------------------------------------------------
director:
    call restartSound
    call tick
    ld a, 2
    ld [wTextboxPosition], a    ; bottom
    ld a, $d2
    ld [holly], a
    ld bc, $5878
    ld de, $3828
    call placePeople
    sfx $0e
    ld e, 2
    call lookLong
    wait 15
    say tSanta
    wait 25

    sfx $f0
    sfx $b3
    ld a, 90
    ld [wScreenShakeCounterX], a
    wait 25
    call chimney
    ld bc, $3848
    call spawnOnox
    ld l, $8f
    ld [hl], $cb                ; his boots hang out of the chimney ...
    wait 45
    call setOnox                ; ... and down he comes
.fall
    call tick
    call setOnox
    ld c, $10
    call objectUpdateSpeedZ_paramC
    jr nz, .fall
    call chimney
    sfx $81
    ld a, 40
    ld [wScreenShakeCounterX], a
    look 1
    call hop
    wait 35
    sfx $2e
    wait 20
    say tOnox
    sfx $f0
    wait 45
    call hop
    wait 28
    say tNotSanta
    wait 8
    call hop
    wait 28
    call spawnShovel            ; over her head
    shovelAt -14, -32, $40
    wait 20
    say tShovel
    ld bc, (-14 & $ff) << 8 | (-32 & $ff)
.give                           ; and over to him
    push bc
    ld e, $40
    call placeShovel
    call tick
    pop bc
    dec b
    inc c
    inc c
    ld a, c
    cp 12
    jr nz, .give
    pose 5
    shovelAt -35, 11, $40
    sfx $4c
    wait 40
    say tGot
    call fadeoutToWhite
    call waitFade

    xor a
    ld [onox], a
    ld [holly], a
    ld hl, wDeathRespawnBuffer
    ld [hl+], a
    ld [hl], $7f
    inc l
    inc l
    ld [hl], 1                  ; Link looks right
    ld [wGameState], a
    call tick
    call getFreeInteractionSlot
    ld [hl], $70
    ld a, h
    ld [holly], a
    ld bc, $5818
    ld de, $582a
    call placePeople
    ld bc, $5048
    call spawnOnox
    call spawnShovel
    shovelAt 6, 18, 0
    sfx $0a
    ld e, 1
    call lookLong
    wait 30
.again
    ld hl, digs
.digs
    push hl
    pose 0
    shovelAt 6, 18, 0
    pop hl
    ld a, [hl+]
    or a
    jr z, .done
    ld b, a
    ld a, [hl+]
    ld c, a
    ld a, [hl+]
    push hl
    push af
    call walk
    pop af
    ld c, a
    call dig
    pop hl
    jr .digs
.done
    ld bc, $5048                ; out of the way, to look at his work
    call walk
    ld hl, passes
    inc [hl]
    dec [hl]
    jp nz, .twice
    inc [hl]
    sfx $4d
    pose 5
    shovelAt -35, 11, $40
    wait 25
    say tFinished
    wait 40
    pose 0
    shovelAt 6, 18, 0
    sfx $f0
    xor a
.seasons
    push af
    call flip
    wait 60
    pop af
    inc a
    cp 4
    jr nz, .seasons
    wait 20                     ; the path is still clear ...
    ld hl, pathTiles
    ld d, 16
    call land
    wait 70
    pose 5
    shovelAt -35, 11, $40
    ld a, 20
    ld [wScreenShakeCounterX], a
    wait 20
    say tWho
    wait 15
    call hop
    wait 28
    say tYou
    wait 10
    pose 4
    shovelAt 10, 18, 0
    wait 60
    sfx $0a
    jp .again
.twice
    pose 5
    shovelAt -35, 11, $40
    wait 25
    sfx $f0
    ld a, 3
    call flip
    wait 6
    ld hl, allTiles
    ld d, 4
    call land
    pose 0
    shovelAt 6, 18, 0
    wait 200                    ; a long look at the snow
    ld a, 3
    call fadeoutToBlackWithDelay
    call waitFade
    xor a                       ; ... and the game's own credits, as if nothing had happened
    ld [onox], a
    ld [holly], a
    call bank1
    call disableLcd
    call clearEnemies
    call clearParts
    call clearItems
    call clearDynamicInteractions
    call clearOam
    call clearScreenVariablesAndWramBank1
    call hideStatusBar
    ld a, $3c                   ; the picture with the title that the credits start on
    call loadGfxHeader
    ld a, 4
    call loadGfxRegisterStateIndex
    ld hl, $cbb3
    ld b, $10
    call clearMemory
    ld a, 60
    ld [$cbb3], a
    xor a
    ldh [hCameraY], a
    ldh [hCameraY+2], a
    ld a, $0a                   ; CUTSCENE_S_CREDITS
    ld [$c2ef], a
.credits                        ; the game's main loop, without our puppets
    ld hl, wPlaytimeCounter
    inc [hl]
    ld a, [hl]
    ld [wFrameCounter], a
    call bank1
    call runGameLogic
    call drawAllSprites
    call checkReloadStatusBarGraphics
    call resumeThreadNextFrame
    jr .credits

digs:
    db $50, $50, $56
    db $5c, $60, $67
    db $5c, $70, $68
    db $50, $70, $58
    db 0

tOnox:      db "I, ", COL, 3, "Onox", COL, 0, ", General", NL, "of Darkness,"
            PAGE
            db NL, "cast the seasons", NL, "into chaos!", END
linkY: db 0, 0
passes: db 0
onox: db 0
holly: db 0
shovel: db 0
ENDL
