@ Starts the scene after the last boss. Runs at 0x0203C000. It expects registers r8, r10 and sp as this
@ exploit leaves them. A listing of payload.bin, not the original source.
    .arm
    .word 0xe24d6c07    @   0: sub r6, sp, #1792 @ 0x700
    .word 0xe3a05c32    @   4: mov r5, #12800 @ 0x3200
    .word 0xe3855001    @   8: orr r5, r5, #1
    .word 0xe14652b8    @   c: strh r5, [r6, #-40] @ 0xffffffd8
    .word 0xe3a02083    @  10: mov r2, #131 @ 0x83
    .word 0xe3a03090    @  14: mov r3, #144 @ 0x90
    .word 0xe3a05048    @  18: mov r5, #72 @ 0x48
    .word 0xe3a07004    @  1c: mov r7, #4
    .word 0xe3a09002    @  20: mov r9, #2
    .word 0xe3a04402    @  24: mov r4, #33554432 @ 0x2000000
    .word 0xe5c42047    @  28: strb r2, [r4, #71] @ 0x47
    .word 0xe5c43048    @  2c: strb r3, [r4, #72] @ 0x48
    .word 0xe5c4910a    @  30: strb r9, [r4, #266] @ 0x10a
    .word 0xe5c48dc9    @  34: strb r8, [r4, #3529] @ 0xdc9
    .word 0xe5c45dc6    @  38: strb r5, [r4, #3526] @ 0xdc6
    .word 0xe2846b13    @  3c: add r6, r4, #19456 @ 0x4c00
    .word 0xe5868050    @  40: str r8, [r6, #80] @ 0x50
    .word 0xe284bc92    @  44: add fp, r4, #37376 @ 0x9200
    .word 0xe58b844c    @  48: str r8, [fp, #1100] @ 0x44c
    .word 0xe54b7188    @  4c: strb r7, [fp, #-392] @ 0xfffffe78
    .word 0xe28b1070    @  50: add r1, fp, #112 @ 0x70
    .word 0xe28a9869    @  54: add r9, sl, #6881280 @ 0x690000
    .word 0xe2893ce1    @  58: add r3, r9, #57600 @ 0xe100
    .word 0xe2830054    @  5c: add r0, r3, #84 @ 0x54
    .word 0xe89003fc    @  60: ldm r0, {r2, r3, r4, r5, r6, r7, r8, r9}
    .word 0xe88103fc    @  64: stm r1, {r2, r3, r4, r5, r6, r7, r8, r9}
    .word 0xe24a9f7e    @  68: sub r9, sl, #504 @ 0x1f8
    .word 0xe28d8010    @  6c: add r8, sp, #16
    .word 0xe5889000    @  70: str r9, [r8]
    .word 0xe1a0d008    @  74: mov sp, r8
    .word 0xe28a3add    @  78: add r3, sl, #905216 @ 0xdd000
    .word 0xe2831e9d    @  7c: add r1, r3, #2512 @ 0x9d0
    .word 0xe28a3b8f    @  80: add r3, sl, #146432 @ 0x23c00
    .word 0xe2834f65    @  84: add r4, r3, #404 @ 0x194
    .word 0xe2842003    @  88: add r2, r4, #3
    .word 0xe3a00000    @  8c: mov r0, #0
    .word 0xe12fff12    @  90: bx r2
