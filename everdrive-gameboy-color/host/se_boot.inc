/* SPDX-License-Identifier: GPL-3.0-or-later */
    .section .boot,"ax"
    .global _start
_start:
    move.w #0x2700,%sr
    move.b 0x00a10001,%d0
    andi.b #15,%d0
    beq.s 1f
    move.l #0x53454741,0x00a14000
1:  lea __source,%a0
    lea ram_start,%a1
    move.w #__last_word,%d0
2:  move.w (%a0)+,(%a1)+
    dbra %d0,2b
    jmp ram_start

    /* Vector targets stay in the permanent lower ROM window. */
exception:
    move.w #0x2700,%sr
    move.w 0x00c00004,%d0
    move.w #0x8104,0x00c00004
    move.w #0x8700,0x00c00004
    move.l #0xc0000000,0x00c00004
    move.w #0x0e0e,0x00c00000
3:  bra.s 3b

    .section .text.start,"ax"
ram_start:
    lea 0x00c00000,%a2
    lea 0x00c00004,%a3
    move.w #0x2700,%sr
    move.l #0x00fffffc,%sp
1:  move.w (%a3),%d0
    btst #1,%d0
    bne.s 1b
    move.w #0x8104,(%a3)
2:  move.w (%a3),%d0
    btst #9,%d0
    beq.s 2b
    lea video_regs(%pc),%a0
    moveq #18,%d0
3:  move.w (%a0)+,(%a3)
    dbra %d0,3b
    move.l #0xc0000000,(%a3)
    move.w #0x0e00,(%a2)
    /* Check the entire relocated image, including the font and SD library.
       The last word makes the sum zero. No call through C before this test. */
    lea ram_start(%pc),%a0
    move.w #__last_word,%d0
    moveq #0,%d1
4:  add.w (%a0)+,%d1
    dbra %d0,4b
    tst.w %d1
    beq.s copy_ok
    move.l #0xc0000000,(%a3)
    move.w #0x000e,(%a2)
5:  bra.s 5b
copy_ok:
    move.l #0xc0000000,(%a3)
    move.w #0x00ee,(%a2)
    moveq #0,%d0
    lea __bss_start,%a0
    lea __bss_end,%a1
6:  move.w %d0,(%a0)+
    cmpa.l %a1,%a0
    bcs.s 6b
    move.l #0x40000010,(%a3)
    moveq #19,%d7
7:  move.l %d0,(%a2)
    dbra %d7,7b
    move.l #0x40000000,(%a3)
    move.w #16383,%d7
8:  move.l %d0,(%a2)
    dbra %d7,8b
    move.l #0x40000002,(%a3)
    lea font_tiles,%a0
    move.w #1023,%d7
9:  move.l (%a0)+,(%a2)
    dbra %d7,9b
    move.l #0xc0000000,(%a3)
    move.w #0x0620,(%a2)
    move.l #0xc01e0000,(%a3)
    move.w #0x0eee,(%a2)
    move.l #0x450c0003,(%a3)
    lea banner(%pc),%a0
    move.w #0x0400,%d0
1:  move.b (%a0)+,%d0
    beq.s 2f
    move.w %d0,(%a2)
    bra.s 1b
2:  move.w #0x8144,(%a3)
    move.b #0x40,0x00a10009
    jsr main
    jmp exception
video_regs:
    .word 0x8004,0x8104,0x8230,0x8300,0x8405,0x8578,0x8600,0x8700
    .word 0x8800,0x8900,0x8a00,0x8b00,0x8c81,0x8d3d,0x8e00,0x8f02
    .word 0x9001,0x9100,0x9200
banner:
#ifdef EVERBOY_QUICK
    .asciz "EVERBOY COLOR C3   WORK RAM OK"
#else
    .asciz "EVERBOY COLOR C1   WORK RAM OK"
#endif
    .even

#ifdef EVERBOY_QUICK
    /* The sign bit on a descriptor means this physical back page already
       has all 16 matching pattern words. Attributes and CRAM still refresh. */
    .global quick_copy
quick_copy:
    move.l %a2,-(%sp)
    move.l 8(%sp),%d0
    lea 0x00300000,%a0
    lea 0x00c00000,%a1
    lea 0x00302d00,%a2
    move.w #359,%d1
1:  tst.w (%a2)+
    bmi.s 2f
    move.l %d0,4(%a1)
    .rept 8
    move.l (%a0)+,(%a1)
    .endr
    bra.s 3f
2:  lea 32(%a0),%a0
3:  add.l #0x00200000,%d0
    dbra %d1,1b
    move.l (%sp)+,%a2
    rts
#endif
