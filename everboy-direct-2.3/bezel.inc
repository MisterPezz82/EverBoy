/* SPDX-License-Identifier: GPL-3.0-or-later */
#ifdef COLOR_ART
#include "build/gbc/bezel.h"
#else
#include "build/gb/bezel.h"
#endif
static void checkpoint(u16 color,const char *caption) { (void)color; (void)caption; }
static u16 decoded_art[ART_TILES*16+760];
static void install_bezel(void) {
    const u8 *src=artwork;
    u8 *dst=(u8*)decoded_art;
    while(src<artwork+sizeof artwork) {
        u8 cmd=*src++;
        u16 count=(cmd&127)+1;
        if(cmd&128) {
            u8 pixel=*src++;
            while(count--) *dst++=pixel;
        } else while(count--) *dst++=*src++;
    }
    wait_blank();
    // Page 2 ends at $6cff. Reserve $8000 through $92ff for the splash and diagnostic font.
    vram_address(0x6d00);
    for(u16 i=0;i<ART_TILES*16;i++) {
        if(i==152*16)vram_address(0x9000);
        DATA=decoded_art[i];
    }
    for(u16 page=0;page<2;page++) {
        const u16 *map=decoded_art+ART_TILES*16;
        for(u16 y=0;y<28;y++) {
            vram_address((page?0xe000:0xc000)+128*y);
            for(u16 x=0;x<40;x++)
                DATA=(x>=10 && x<30 && y>=5 && y<23)?0:*map++;
        }
    }
    wait_blank();
#ifdef COLOR_ART
    palette(0);
    cram_address(0); DATA=0x222;
#else
    cram_address(32);
    for(u16 i=0;i<16;i++)DATA=border_colors[i];
    cram_address(0);DATA=0x4ca;
    cram_address(30);DATA=0x220;
#endif
    // Bank 3 is free until the first gameplay frame. Only draw to plane A.
    cram_address(0); DATA=0x200;
    cram_address(30); DATA=0xeee;
    cram_address(96);
    for(u16 i=0;i<16;i++)DATA=loading_pal[i];
    const u8 *map=loading_map;
    for(u16 y=5;y<23;y++){
        vram_address(0xc000+128*y+20);
        for(u16 x=0;x<20;x++)DATA=0x6400+*map++;
    }
}
