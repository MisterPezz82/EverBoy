/* SPDX-License-Identifier: GPL-3.0-or-later */
extern void quick_copy(void);

/* Leave the bootstrap font and the visible plane intact until we have
   transferred the complete first frame into the other page. */
static void play_page(u16 plane,u16 tile) {
    for(u16 y=5;y<23;y++) {
        vram_address(plane+128*y+20);
        for(u16 x=0;x<20;x++) DATA=tile++;
    }
}
static const char *play(void) {
    u16 old=0;
    u8 back=1,pal=0,paused=0,first=1;
    checkpoint(0x026,"B5  START GAME BOY");
    CART(3)=0;
    CART(2)=1;
    if(!(CART(2)&1)) return "E6  CORE START WRITE FAILED";
    checkpoint(0x402,"B6  WAIT FOR FIRST FRAME");
    for(u16 i=0;!(CART(7)&1);i++) {
        if(i==300) return (CART(7)&4)?"E5  LCD ON BUT NO COMPLETE FRAME":"E4  NO LCD OUTPUT FROM CORE";
        wait_blank();
    }
    checkpoint(0x060,"B7  FRAME READY");
    play_page(0xe000,512);
    checkpoint(0x640,"B8  COPY FIRST PICTURE");
    for(;;) {
        u16 keys=play_pad();
        u16 edge=keys&~old;
        if((keys&0xf0)==0xf0) return 0;
        if((keys&0xc0)==0xc0 && (edge&0xc0))paused^=1;
        if((edge&0x700) || ((keys&0xa0)==0xa0 && (edge&0xa0))) {
            if(edge&0x200) pal=0;
            else if(edge&0x400) pal=pal?pal-1:5;
            else pal=pal==5?0:pal+1;
            wait_blank();palette(pal);cram_address(0);DATA=0xccc;
        }
        CART(2)=paused?3:1;
        CART(3)=game_keys(keys);
        old=keys;
        if(!(CART(7)&1)) {wait_blank();continue;}
        CART(8)=1;
        if(!(CART(7)&2)) return "E7  FRAME LOCK FAILED";
        vram_address(back?0x4000:0x20);
        quick_copy();
        CART(9)=1;
        wait_blank();
        if(first) {
            palette(pal);
            cram_address(0); DATA=0xccc;
        }
        CTRL=back?0x8238:0x8230;
        if(first) { play_page(0xc000,1); first=0; }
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
