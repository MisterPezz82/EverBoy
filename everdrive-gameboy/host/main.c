/* SPDX-License-Identifier: GPL-3.0-or-later */
#ifdef EVERBOY_BROWSER
#include "everdrive.h"
#else
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned long u32;
#endif
#define REG16(a) (*(volatile u16 *)(a))
#define REG32(a) (*(volatile u32 *)(a))
#define REG8(a) (*(volatile u8 *)(a))
#define DATA REG16(0xc00000)
#define CTRL REG16(0xc00004)
#define STATUS REG16(0xc00004)
#define HV REG16(0xc00008)
#ifdef EVERBOY_BROWSER
#define CART(n) REG16(0x3e0000+(n)*2)
#else
#define CART(n) REG16(0xa130c0+(n)*2)
#endif
#define INFO ((const volatile u8 *)0x300)
#include "font.h"
extern void vdp_dma_command(u32 command);

static void vram_address(u16 a) {
    REG32(0xc00004)=0x40000000UL|((u32)(a&0x3fff)<<16)|(a>>14);
}
static void cram_address(u16 a) {
    REG32(0xc00004)=0xc0000000UL|((u32)(a&0x3fff)<<16)|(a>>14);
}
static void wait_blank(void) {
    /* VDP status bit 3 also reads as blank when display is disabled. Poll the
       physical vertical counter so forced borders cannot deadlock this loop. */
    /* PAL can wrap through 0..2 and then jump back above 200 before line
       zero. Require a line inside the actual picture before the next blank. */
    u16 line;
    do { line=HV>>8; } while(line<4 || line>=200);
    while((HV>>8)<224) {}
}
static u8 scanline(void) { return (u8)(HV>>8); }
static void picture_start(void) {
    /* DMA may finish before the vertical counter wraps (especially on PAL).
       Wait for the next visible period before seeking the 40-line border. */
    u8 line;
    do { line=scanline(); } while(line<4 || line>=184);
    /* Enable during the preceding empty tile row, before the first GB pixels. */
    while(scanline()<39) {}
}
static void dma(u32 source,u16 dest,u16 bytes) {
    u16 words=bytes>>1;
    source>>=1;
    CTRL=0x9300|(words&255); CTRL=0x9400|(words>>8);
    CTRL=0x9500|(source&255); CTRL=0x9600|((source>>8)&255);
    CTRL=0x9700|((source>>16)&127);
    vdp_dma_command(0x40000080UL|((u32)(dest&0x3fff)<<16)|(dest>>14));
    /* Readback waits for DMA completion. Source is a leased, immutable frame. */
    while(STATUS&2) {}
}
static void palette(u8 which) {
    static const u16 palettes[6][5]={
        {0x000,0x4ca,0x2a8,0x462,0x220}, /* DMG olive LCD */
        {0x000,0xeee,0xaaa,0x666,0x000},
        {0x000,0xeec,0xaa8,0x664,0x220}, /* Cool blue */
        {0x000,0xce8,0xac4,0x682,0x220}, /* Mint backlight */
        {0x000,0x8ee,0x4ae,0x268,0x024}, /* Amber */
        {0x000,0xeee,0xeac,0xa66,0x422}  /* Lavender */
    };
    u16 i; cram_address(0);
    for(i=0;i<5;i++) DATA=palettes[which][i];
    cram_address(30); DATA=0xeee;
}
static void text(u16 x,u16 y,const char *s) {
    vram_address(0xc000+(y*64+x)*2);
    while(*s) DATA=(u16)(1024+(u8)*s++);
}
static void init_video(void) {
    static const u8 registers[24]={
        0x04,0x04,0x30,0x00,0x05,0x78,0x00,0x00,
        0x00,0x00,0x00,0x00,0x81,0x3d,0x00,0x02,
        0x01,0x00,0x00,0x00,0x00,0x00,0x00,0x00};
    u16 i,j,x,y;
    /* A flash-cart menu/warm launch can leave VDP memory and DMA state behind.
       Disable DMA while initialising, and explicitly reset both scroll planes. */
    while(STATUS&2) {}
    (void)STATUS;
    for(i=0;i<24;i++) CTRL=0x8000|(i<<8)|registers[i];
    REG32(0xc00004)=0x40000010UL;
    for(i=0;i<40;i++) DATA=0;
    cram_address(0); for(i=0;i<64;i++) DATA=0;
#ifdef EVERBOY_BOOT_TRACE
    cram_address(0); DATA=0x400;
#endif
    vram_address(0); for(i=0;i<32768;i++) DATA=0;
    vram_address(0x8000); for(i=0;i<128*16;i++) DATA=font_tiles[i];
    for(j=0;j<2;j++) {
        vram_address(j?0xe000:0xc000);
        for(y=0;y<32;y++) for(x=0;x<64;x++) {
            if(y>=5 && y<23 && x>=10 && x<30)
                DATA=(j?512:1)+(y-5)*20+x-10;
            else DATA=0;
        }
    }
    palette(0);
#if !defined(EVERBOY_BOOT_TRACE) && !defined(EVERBOY_SE)
    REG8(0xc00011)=0x9f; REG8(0xc00011)=0xbf;
    REG8(0xc00011)=0xdf; REG8(0xc00011)=0xff;
#endif
    REG8(0xa10009)=0x40;
    CTRL=0x8114;
}
static u8 read_pad(void) {
    u8 a,b,keys=0;
    REG8(0xa10003)=0x40;
    __asm__ volatile("nop\n\tnop\n\tnop\n\tnop");
    a=(u8)~REG8(0xa10003);
    REG8(0xa10003)=0;
    __asm__ volatile("nop\n\tnop\n\tnop\n\tnop");
    b=(u8)~REG8(0xa10003);
    if(a&8) keys|=1; if(a&4) keys|=2;
    if(a&1) keys|=4; if(a&2) keys|=8;
    if(a&16) keys|=16; /* Genesis B -> Game Boy A */
    if(a&32) keys|=32; /* Genesis C -> Game Boy B */
    if(b&16) keys|=64; if(b&32) keys|=128;
    return keys;
}
#ifdef EVERBOY_BROWSER
#include "browser.inc"
#ifdef EVERBOY_QUICK
#include "quickplay.inc"
#else
static void launch_from_browser(void) {
    for (;;) {
        browse();
        message("EVERBOY","WAITING FOR FIRST FRAME");
        CART(3)=0;
        CART(2)=1;
        for (u16 i=0;i<300;i++) {
            if (CART(7)&1) {
                init_video();
                return;
            }
            wait_blank();
        }
        u16 status=CART(7);
        CART(2)=0;
        error_screen(status&4?"E5 LCD ON BUT NO COMPLETE FRAME":"E4 NO LCD OUTPUT FROM CORE");
    }
}
#endif
#endif
void main(void) {
    u8 back=1,old=0,pal=0,paused=0;
#ifdef DIRTY_VIDEO_TEST
    /* Deliberately dirty vertical scrolling before init, like a warm launch. */
    { u16 i; CTRL=0x8f02; REG32(0xc00004)=0x40000010UL;
      for(i=0;i<40;i++) DATA=0x01ff; }
#endif
#ifdef EVERBOY_SE
    /* The RAM bootstrap already loaded the font and cleared the planes. */
    text(6,12,"CHECKING FPGA");
    if (CART(0)!=0x4742 || CART(1)!=1 || CART(11)!=0x5345) {
        text(6,14,"E1  CHECK MAPPER.RBF");
        for (;;) {}
    }
    CART(2)=0;
    CART(3)=0x5a;
    if (CART(3)!=0x5a) {
        text(6,14,"E2  FPGA WRITE FAILED");
        for (;;) {}
    }
    CART(3)=0;
    if (CART(3)!=0) {
        text(6,14,"E3  FPGA CLEAR FAILED");
        for (;;) {}
    }
    text(6,12,"FPGA READ AND WRITE OK");
    /* Give the console time to sync before opening the SD directory. */
    for (u8 i=0;i<60;i++) wait_blank();
#else
    init_video();
#endif
#ifdef EVERBOY_QUICK
    quick_run();
#elif defined(BOOT_TEST)
    text(9,8,"EVERBOY BOOT TEST 0.2");
    text(10,11,"68000 AND VIDEO OK");
    text(10,14,"NO FPGA - NO DMA");
    text(7,17,"PRESS B TO CHANGE COLOUR");
    cram_address(0); DATA=0x400;
    CTRL=0x8154;
    for(;;) {
        u8 keys=read_pad();
        volatile u16 delay;
        if((keys&16) && !(old&16)) { pal^=1; cram_address(0); DATA=pal?0x040:0x400; }
        old=keys;
        for(delay=0;delay<1000;delay++) {}
    }
#elif defined(DISPLAY_TEST)
    extern const u8 display_frame[];
    for(;;) {
        wait_blank(); CTRL=0x8114;
        dma((u32)display_frame,back?0x4000:0x20,11520);
        CTRL=back?0x8238:0x8230; back^=1;
        picture_start(); CTRL=0x8154;
        while(scanline()<184) {} CTRL=0x8114;
    }
#else
#ifdef EVERBOY_BOOT_TRACE
    cram_address(0); DATA=0x064;
    CTRL=0x8144;
    text(5,3,"EVERBOY - CHECKING MAPPER");
#endif
#ifndef EVERBOY_SE
    if(CART(0)!=0x4742 || CART(1)!=1) {
        text(15,9,"EVERBOY");
        text(6,12,"GAME BOY FPGA MAPPER MISSING");
#ifdef EVERBOY_BROWSER
        text(6,15,"KEEP MAPPER.RBF BESIDE EVERBOY");
#else
        text(5,15,"COPY MEGA-PRO.RBF BESIDE THIS ROM");
#endif
        text(8,18,"MEGA EVERDRIVE PRO REQUIRED");
        CTRL=0x8154;
        for(;;) {}
    }
    CART(2)=0;
#endif
#ifdef EVERBOY_BROWSER
    launch_from_browser();
#else
    CART(4)=INFO[8];
    CART(5)=((u16)INFO[12]<<8)|INFO[13];
    CART(6)=INFO[9];
#endif
    CART(2)=1;
    for(;;) {
        u8 keys;
        wait_blank(); CTRL=0x8114;
        keys=read_pad();
#ifdef EVERBOY_BROWSER
        if ((keys&0xf0)==0xf0) {
            CART(2)=0;
            wait_button_release();
            launch_from_browser();
            back=1; old=0; paused=0; pal=0;
            CART(2)=1;
            continue;
        }
#endif
        if((keys&0xc0)==0xc0 && (old&0xc0)!=0xc0) paused^=1;
        if((keys&0xa0)==0xa0 && (old&0xa0)!=0xa0) { pal=(pal==2)?0:pal+1; palette(pal); }
        if((keys&0xe0)==0xe0 && (old&0xe0)!=0xe0) { CART(2)=0; paused=0; }
        CART(2)=paused?3:1;
        CART(3)=(keys&0x80 && keys&0x60)?(keys&0x1f):keys;
        old=keys;
        if(CART(7)&1) {
            CART(8)=1;
            dma(0x300000,back?0x4000:0x20,11520);
            CTRL=back?0x8238:0x8230; back^=1;
            CART(9)=1;
        }
        picture_start(); CTRL=0x8154;
        while(scanline()<184) {} CTRL=0x8114;
    }
#endif
}
