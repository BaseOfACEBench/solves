; Stage 2: typed one byte per frame through the name code, then reads the payload the same way, but on its own.
; Runs at $C60E. Everything of the game is dead from here on.
SECTION "s2", ROM0[$0]
LOAD "ram", WRAMX[$D000]      ; address is irrelevant: position independent
start:
    di
    ld sp, $CFFE
    ld a, 1
    ldh [$ff70], a              ; WRAM bank 1 at $D000
    ld hl, $CFFF              ; the first read still sees the last typed byte: it goes below the payload
    ld de, PAYLOAD_LEN + 1
.byte
    ldh a, [$ff44]
    cp $50
    jr nz, .byte              ; middle of the frame: the buttons of this frame are in
    ld c, 0
    ld a, $20
    ldh [c], a                ; d-pad
    ldh a, [c]
    ldh a, [c]
    ldh a, [c]
    ldh a, [c]
    or $f0                    ; not "and $0f": $0F would be A+B+Start+Select = reset
    cpl
    ld b, a
    ld a, $10
    ldh [c], a                ; buttons
    ldh a, [c]
    ldh a, [c]
    ldh a, [c]
    ldh a, [c]
    or $f0                    ; not "and $0f": $0F would be A+B+Start+Select = reset
    cpl
    swap a
    or b                      ; same bit order as the movie's button mask
    ld [hl+], a
    ld a, $30
    ldh [c], a
.leave
    ldh a, [$ff44]
    cp $50
    jr z, .leave
    dec de
    ld a, d
    or e
    jr nz, .byte
    jp $D000
ENDL
