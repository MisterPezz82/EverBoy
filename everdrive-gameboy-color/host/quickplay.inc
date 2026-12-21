/* SPDX-License-Identifier: GPL-3.0-or-later */
extern void quick_copy(u32 first);

/* Leave the bootstrap font and the visible plane intact until we have
   transferred the complete first frame into the other page. */
static u16 frame_color[64];
/* Only the transparent case shows through to the backdrop. All game
   pixels have nonzero indices. Never replace an opaque game colour. */
static const u16 shell[6]={0xea2,0xa28,0x42e,0x2e8,0x0ce,0xac0};
static void capture_colors(u8 which) {
    const volatile u16 *src=(const volatile u16*)0x303000;
    for(u16 i=0;i<64;i++)frame_color[i]=*src++;
    frame_color[0]=shell[which];
}
static const char *play(void) {
    u16 old=0;
    u8 back=1,pal=0,paused=0,stats=0;
    // Diagnostic digits use only fixed black and white bezel entries.
    vram_address(0x3000);
    for(u16 i=0;i<160;i++) {
        u16 f=font_tiles[48*16+i];
        DATA=(f&0x8888)|(~f&0x1111);
    }
    checkpoint(0x026,"B5  START GAME BOY");
    CART(14)=0;
    CART(3)=0;
    CART(2)=1;
    if(!(CART(2)&1)) return "E6  CORE START WRITE FAILED";
    checkpoint(0x402,"B6  WAIT FOR FIRST FRAME");
    for(u16 i=0;!(CART(7)&1);i++) {
        if(i==300) return (CART(7)&4)?"E5  LCD ON BUT NO COMPLETE FRAME":"E4  NO LCD OUTPUT FROM CORE";
        wait_blank();
    }
    checkpoint(0x060,"B7  FRAME READY");
    checkpoint(0x640,"B8  COPY FIRST PICTURE");
    for(;;) {
        u16 keys=play_pad();
        u16 edge=keys&~old;
        if((keys&0xf0)==0xf0) return 0;
        if((keys&0xc0)==0xc0 && (edge&0xc0))paused^=1;
        if((edge&0x800) || (paused && (edge&16))) stats^=1;
        if((edge&0x700) || ((keys&0xa0)==0xa0 && (edge&0xa0))) {
            if(edge&0x200) pal=0;
            else if(edge&0x400) pal=pal?pal-1:5;
            else pal=pal==5?0:pal+1;
            if(paused) {wait_blank();cram_address(0);DATA=shell[pal];}
        }
        CART(2)=paused?3:1;
        CART(3)=game_keys(keys);
        old=keys;
        if(!(CART(7)&1)) {
            /* Poll the FPGA frequently, but allow the controller to reset
               before another handshake if no frame is available. */
            for(u16 i=0;i<4096 && !(CART(7)&1);i++) {}
            if(!(CART(7)&1))continue;
        }
        CART(8)=1;
        if(!(CART(7)&2)) return "E7  FRAME LOCK FAILED";
        quick_copy(back?0x40000001UL:0x40200000UL);
        // Update the inactive tilemap while the palette choices are locked
        // with the corresponding pixels. Bits 14:13 select the VDP palette.
        const volatile u32 *attr=(const volatile u32*)0x302d00;
        u32 first_tile=back?0x02000200UL:0x00010001UL;
        for(u16 y=5;y<23;y++) {
            vram_address((back?0xe000:0xc000)+y*128+20);
            for(u16 x=0;x<10;x++) REG32(0xc00000)=(*attr++ & 0x7fff7fffUL) + first_tile;
        }
        capture_colors(pal);
        CART(9)=1;
        // Two digits for source FPS on the left, displayed FPS on the right.
        u16 rates=CART(12);
        vram_address((back?0xe000:0xc000)+14*128+6);
        for(u16 i=0;i<4;i++) {
            if(i==2) DATA=decoded_art[ART_TILES*16+5*40+9*20+5];
            DATA=stats?384+(rates>>12):decoded_art[ART_TILES*16+5*40+9*20+3+i+(i>=2)];
            rates<<=4;
        }
        // A copy ending just before or in early VBlank can flip this refresh.
        u16 scan=HV>>8;
        if(scan>=246)wait_blank();
        else if(scan<224)while((HV>>8)<224){}

        // Push the whole leased palette from WRAM during blanking, then flip.
        cram_address(0);
        for(u16 i=0;i<64;i++) DATA=frame_color[i];
        CTRL=back?0x8238:0x8230;
        CART(7)=1;
        back^=1;
    }
}
static void quick_run(void) {
    for(;;) {
        browse();
        const char *error=play();
        CART(2)=0;
        wait_blank();
        cram_address(30); DATA=0xeee;
        if(error) error_screen(error);
        else wait_button_release();
    }
}
