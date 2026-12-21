/* SPDX-License-Identifier: GPL-3.0-or-later */
    .section .vectors,"a"
    .long 0x00fffffc
    .long _start
    .rept 62
    .long exception
    .endr
    .section .header,"a"
    .ascii "SEGA MEGA DRIVE "
    .ascii "(C)EVERBOY 2026 "
    .ascii "EVERBOY - FPGA GAME BOY HOST                    "
    .ascii "EVERBOY - FPGA GAME BOY HOST                    "
    .ascii "GM EVERBOY-001"
    .word 0
    .ascii "J               "
    .long 0
    .long 0x00807fff
    .long 0x00ff0000
    .long 0x00ffffff
    .ascii "RA"
    .byte 0xf8,0x20
    .long 0x00200001
    .long 0x00203fff
    .ascii "            "
    .ascii "EverBoy custom FPGA mapper              "
    .ascii "JUE             "
    .section .packinfo,"a"
    .ascii "EVERBOY1"
    .byte 0,0,0,0
    .word 1,0
    .long 32768
    .ascii "EVERBOY DEMO    "
#ifdef EVERBOY_SE
#include "se_boot.inc"
#else
    .section .text.start,"ax"
    .global _start
_start:
    move.w #0x2700,%sr
#ifdef EVERBOY_RAM_HOST
    move.l #0x00fffffc,%sp
    /* Mega-RV's worker has already enabled the display and set backdrop 0. */
    move.l #0xc0000000,0x00c00004
    move.w #0x0e0e,0x00c00000
#else
    moveq #0,%d0
    move.b 0x00a10001,%d0
    andi.b #0x0f,%d0
    beq 1f
    move.l #0x53454741,0x00a14000
1:
#ifndef EVERBOY_BROWSER
    move.w #0x0100,0x00a11100
    move.w #0x0000,0x00a11200
#endif
#endif
    lea __bss_start,%a0
    lea __bss_end,%a1
2:
    cmpa.l %a1,%a0
    bcc 3f
    clr.b (%a0)+
    bra 2b
3:
#ifdef EVERBOY_RAM_HOST
    move.l #0xc0000000,0x00c00004
    move.w #0x00ee,0x00c00000
#endif
    jsr main
exception:
    move.w #0x2700,%sr
4:  bra 4b
#endif

    .section .text,"ax"
    .global vdp_dma_command
vdp_dma_command:
    /* Sega's DMA notes require the final control-port write to read its
       operand from work RAM. The C argument lives on the 68000 RAM stack.
       Keep this sequence in assembly so the compiler cannot replace it with
       a register-sourced MOVE.L, which can deadlock the real console bus. */
    move.w 4(%sp),0x00c00004
    move.w 6(%sp),0x00c00004
    nop
    rts
