@ Starts the scene after the last boss. Runs at 0x0203C000. It expects register r10 as this
@ exploit leaves it. A listing of payload.bin, not the original source.
    .arm
    .word 0xe3a06403    @   0: mov r6, #50331648 @ 0x3000000
    .word 0xe3866c76    @   4: orr r6, r6, #30208 @ 0x7600
    .word 0xe38660c4    @   8: orr r6, r6, #196 @ 0xc4
    .word 0xe3a05c32    @   c: mov r5, #12800 @ 0x3200
    .word 0xe3855001    @  10: orr r5, r5, #1
    .word 0xe1c650b0    @  14: strh r5, [r6]
    .word 0xe3a04402    @  18: mov r4, #33554432 @ 0x2000000
    .word 0xe3a06402    @  1c: mov r6, #33554432 @ 0x2000000
    .word 0xe3866b13    @  20: orr r6, r6, #19456 @ 0x4c00
    .word 0xe3866050    @  24: orr r6, r6, #80 @ 0x50
    .word 0xe3a05000    @  28: mov r5, #0
    .word 0xe5865000    @  2c: str r5, [r6]
    .word 0xe3a05083    @  30: mov r5, #131 @ 0x83
    .word 0xe5c45047    @  34: strb r5, [r4, #71] @ 0x47
    .word 0xe3a05090    @  38: mov r5, #144 @ 0x90
    .word 0xe5c45048    @  3c: strb r5, [r4, #72] @ 0x48
    .word 0xe3a05002    @  40: mov r5, #2
    .word 0xe5c4510a    @  44: strb r5, [r4, #266] @ 0x10a
    .word 0xe59a6008    @  48: ldr r6, [sl, #8]
    .word 0xe3a05048    @  4c: mov r5, #72 @ 0x48
    .word 0xe5c65006    @  50: strb r5, [r6, #6]
    .word 0xe3a05000    @  54: mov r5, #0
    .word 0xe5c65009    @  58: strb r5, [r6, #9]
    .word 0xe59a6028    @  5c: ldr r6, [sl, #40] @ 0x28
    .word 0xe586500c    @  60: str r5, [r6, #12]
    .word 0xe59a6000    @  64: ldr r6, [sl]
    .word 0xe3a05004    @  68: mov r5, #4
    .word 0xe5c65000    @  6c: strb r5, [r6]
    .word 0xe3a00302    @  70: mov r0, #134217728 @ 0x8000000
    .word 0xe3800869    @  74: orr r0, r0, #6881280 @ 0x690000
    .word 0xe3800ce5    @  78: orr r0, r0, #58624 @ 0xe500
    .word 0xe38000f0    @  7c: orr r0, r0, #240 @ 0xf0
    .word 0xe3a01402    @  80: mov r1, #33554432 @ 0x2000000
    .word 0xe3811c92    @  84: orr r1, r1, #37376 @ 0x9200
    .word 0xe3811070    @  88: orr r1, r1, #112 @ 0x70
    .word 0xe89003fc    @  8c: ldm r0, {r2, r3, r4, r5, r6, r7, r8, r9}
    .word 0xe88103fc    @  90: stm r1, {r2, r3, r4, r5, r6, r7, r8, r9}
    .word 0xe3a09302    @  94: mov r9, #134217728 @ 0x8000000
    .word 0xe3899c02    @  98: orr r9, r9, #512 @ 0x200
    .word 0xe38990a5    @  9c: orr r9, r9, #165 @ 0xa5
    .word 0xe3a08403    @  a0: mov r8, #50331648 @ 0x3000000
    .word 0xe3888c7d    @  a4: orr r8, r8, #32000 @ 0x7d00
    .word 0xe38880fc    @  a8: orr r8, r8, #252 @ 0xfc
    .word 0xe5889000    @  ac: str r9, [r8]
    .word 0xe1a0d008    @  b0: mov sp, r8
    .word 0xe3a01302    @  b4: mov r1, #134217728 @ 0x8000000
    .word 0xe381180d    @  b8: orr r1, r1, #851968 @ 0xd0000
    .word 0xe3811cde    @  bc: orr r1, r1, #56832 @ 0xde00
    .word 0xe381106c    @  c0: orr r1, r1, #108 @ 0x6c
    .word 0xe3a02302    @  c4: mov r2, #134217728 @ 0x8000000
    .word 0xe3822802    @  c8: orr r2, r2, #131072 @ 0x20000
    .word 0xe3822c42    @  cc: orr r2, r2, #16896 @ 0x4200
    .word 0xe3822033    @  d0: orr r2, r2, #51 @ 0x33
    .word 0xe3a00000    @  d4: mov r0, #0
    .word 0xe12fff12    @  d8: bx r2
