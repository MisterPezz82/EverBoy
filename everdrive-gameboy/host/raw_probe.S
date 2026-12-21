/* SPDX-License-Identifier: GPL-3.0-or-later
 * Independent Genesis colour probe. No C runtime, Z80, DMA, HV waits or FPGA.
 * All palette entries have the same colour, so uninitialised VRAM/scroll cannot
 * hide the output. Only the RAM variant copies its display loop to work RAM.
 */
    .section .text,"ax"
    .global _reset, fault
_reset:
    move.w #0x2700,%sr
#ifdef RUN_FROM_RAM
    lea payload(%pc),%a0
    lea 0x00ff0000,%a1
    move.w #payload_end-payload-1,%d0
1:  move.b (%a0)+,(%a1)+
    dbra %d0,1b
    jmp 0x00ff0000
#endif
payload:
    moveq #0,%d0
    move.b 0x00a10001,%d0
    andi.b #15,%d0
    beq 2f
    move.l #0x53454741,0x00a14000
2:  move.w 0x00c00004,%d0
    lea registers(%pc),%a0
    move.w #0x8000,%d0
    moveq #23,%d1
3:  move.b (%a0)+,%d0
    move.w %d0,0x00c00004
    addi.w #0x0100,%d0
    dbra %d1,3b
    move.w #0x8144,0x00c00004
cycle:
    lea colours(%pc),%a1
    moveq #3,%d4
next_colour:
    move.w (%a1)+,%d2
    move.l #0xc0000000,0x00c00004
    moveq #63,%d1
4:  move.w %d2,0x00c00000
    dbra %d1,4b
    moveq #7,%d3
5:  move.w #65535,%d0
6:  dbra %d0,6b
    dbra %d3,5b
#ifdef MAPPER_PROBE
    /* Blue is visible before any cartridge register access. A hung read
       leaves blue on screen. Green means both EverBoy ID words matched. */
    move.w #0x000e,%d2
#ifdef BROWSER_MAPPER_PROBE
    cmpi.w #0x4742,0x003e0000
    bne.s result
    cmpi.w #1,0x003e0002
#else
    cmpi.w #0x4742,0x00a130c0
    bne.s result
    cmpi.w #1,0x00a130c2
#endif
    bne.s result
    move.w #0x00e0,%d2
result:
    move.l #0xc0000000,0x00c00004
    moveq #63,%d1
7:  move.w %d2,0x00c00000
    dbra %d1,7b
8:  bra.s 8b
#else
    dbra %d4,next_colour
    bra cycle
#endif
    .even
registers:
    .byte 0x04,0x04,0x30,0x00,0x05,0x78,0x00,0x00
    .byte 0,0,0,0,0,0x3d,0,2,1,0,0,0,0,0,0,0
colours:
#ifdef MAPPER_PROBE
    .word 0x0e00,0x0e00,0x0e00,0x0e00
#else
    .word 0x0e00,0x00e0,0x000e,0x0eee
#endif
payload_end:
    .even
fault:
    bra fault
