/* SPDX-License-Identifier: GPL-3.0-or-later */
    .section .text,"ax"
    .global verify_ram_copy
verify_ram_copy:
    lea 0x00ff2000,%a0
    move.w #PAYLOAD_WORDS-1,%d0
    moveq #0,%d1
1:  add.w (%a0)+,%d1
    dbra %d0,1b
    cmpi.w #PAYLOAD_CHECKSUM,%d1
    bne.s 2f
    move.l #0xc0000000,(%a3)
    move.w #0x0e00,(%a2)
    jmp 0x00ff2000
2:  move.l #0xc0000000,(%a3)
    move.w #0x000e,(%a2)
3:  bra.s 3b
