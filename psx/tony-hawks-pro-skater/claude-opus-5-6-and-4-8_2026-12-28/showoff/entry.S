# Entry of the payload: called (jalr) from Front_Update 0x8001b924 on the tape screen. No register is trusted but sp.
    .set noreorder
    .section .text.entry,"ax"
    .globl _start
_start:
    lui   $gp, 0x800d
    addiu $gp, $gp, 0x1080          # the game's gp
    jal   takeover                  # on the game's stack, below Front_Update's frame
    addiu $sp, $sp, -32
    addiu $sp, $sp, 32
# Find Front_Update's frame: the first stack word that holds its return address (0x80024b94, after the only call).
    lui   $t0, 0x8002
    ori   $t0, $t0, 0x4b94
    move  $t1, $sp
1:  lw    $t2, 0($t1)
    addiu $t1, $t1, 4
    bne   $t2, $t0, 1b
    nop
    addiu $sp, $t1, -0x54           # ra is at 0x50(sp)
    lui   $t0, 0x8001
    ori   $t0, $t0, 0xcb0c          # its epilogue: restores s0-s5 and ra
    lui   $s6, 0x800a               # The loader used s2-s7. The epilogue restores s0-s5, but PlayAway, which we return to,
    addiu $s7, $s6, 0x53f8          # keeps two constant pointers into Levels[] in s6 and s7
    jr    $t0
    addiu $s6, $s6, 0x53a4

    .globl flush_cache
flush_cache:
    addiu $t2, $zero, 0xa0
    jr    $t2
    addiu $t1, $zero, 0x44
