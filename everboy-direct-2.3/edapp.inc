/* SPDX-License-Identifier: GPL-3.0-or-later
 * EDAPP INC_MODE=0 appends the raw game exactly at APP_SIZE.
 * No filesystem reads. Only MBC3 timer carts talk to the clock. */
#include "rtc.inc"
#define APP_SIZE 0x4000UL
#define BANK 16384UL
#ifdef COLOR_ART
#define CORE_ID 0x4335
#else
#define CORE_ID 0x5345
#endif
static u16 send_bank(const volatile u16 *source,u16 sum) {
    volatile u16 *port=&STREAM_WORD;
    u16 groups=BANK/16-1,word;
    __asm__ volatile (
        "1:\n\t.rept 8\n\tmove.w (%0)+,%1\n\tadd.w %1,%2\n\tmove.w %1,(%4)\n\t.endr\n\tdbra %3,1b"
        : "+a"(source),"=&d"(word),"+d"(sum),"+d"(groups) : "a"(port) : "memory","cc");
    return sum;
}

static const char *upload(void) {
    if(CART(0)!=0x4742 || CART(11)!=CORE_ID) return "N1  CHECK EDAPP MAPPER";
    CART(2)=0;
    CART(13)=0;
    if(CART(14)!=0xb400) return "N2  NEED EDAPP 3 MAPPER";
    for(u16 i=0;i<512;i++) block[i]=REG8(APP_SIZE+i);
    if(block[0x148]>7) return "N3  BAD SIZE OR ABOVE 4 MIB";
#ifndef COLOR_ART
    if(block[0x143]==0xc0) return "N4  USE GBC EXTENSION";
#endif
    u32 size=32768UL<<block[0x148];
    u16 banks=size>>14;
    u8 mapper=0,ram=0;
    if(configure_rom(size,&mapper,&ram))return "N5  CHECK RAW ROM HEADER";
    STREAM_STATUS=1;
    u16 wait=60000;
    while((STREAM_STATUS&3) && --wait) {}
    if(!wait) return "L3  MEMORY CLEAR TIMEOUT";
    u16 progress=0, sum=0, page=0;
    for(u16 b=0;b<banks;b++) {
        u32 pos=APP_SIZE+(u32)b*BANK-(u32)page*0x100000UL;
        // Aligned raw banks never straddle the 2 MiB window.
        if(pos==0x200000UL) {
            CART(10)=0xb400+(++page);
            if(CART(14)!=0xb400+page) return "N6  PAGE SWITCH FAILED";
            pos-=0x100000UL;
        }
        sum=send_bank((const volatile u16 *)pos,sum);
        u16 fill=((u16)((b+1)<<4))>>(block[0x148]+1);
        if(fill>progress) {
            vram_address(0xc000+17*128+24+(progress?progress-1:0)*2);
            if(progress) DATA=LOAD_CHIP;
            while(++progress<fill)DATA=LOAD_CHIP;
            DATA=fill==16?LOAD_CHIP:LOAD_HEAD;
            vram_address(0xc000+8*128+40);
            DATA=(fill&7)==5?WINK:OPEN_EYE;
            vram_address(0xc000+6*128+22);
            DATA=(fill&1)?GLINT_B:GLINT_A;
            vram_address(0xc000+9*128+56);
            DATA=(fill&1)?GLINT_A:GLINT_B;
        }
    }
    CART(10)=0xb400;
    if(CART(14)!=0xb400)return "N6  PAGE RESET FAILED";
    wait=60000;
    while((STREAM_STATUS&3) && --wait) {}
    u32 words=((u32)STREAM_COUNT_HIGH<<16)|STREAM_COUNT_LOW;
    if(!wait || (STREAM_STATUS&4) || words!=size/2) return "L5  ROM UPLOAD INCOMPLETE";
    CART(4)=mapper; CART(5)=banks-1; CART(6)=ram;
    if(CART(4)!=mapper || CART(5)!=banks-1 || CART(6)!=ram) return "L6  CART CONFIG FAILED";
    // BRM_SIZE=6 requests 256 KiB. Low lane for battery RAM,
    // high lane for the two clock records. Leave other carts volatile.
    u8 k=block[0x147];
    if(k==6 || (ram && (k==3 || k==9 || k==0x10 || k==0x13 || k==0x1b || k==0x1e))) {
        CART(13)=0x5341;
        if(CART(13)!=0x5341)return "L8  BACKUP NOT ENABLED";
    }
    if(k==15 || k==16)return init_clock(sum);
    return 0;
}
static void direct_run(void) {
    for(;;) {
        wait_blank();
        cram_address(30); DATA=0xeee;
        CTRL=0x8230;
        for(u16 y=0;y<28;y++) row(y,"");
#ifdef DMG_BEZEL
        install_bezel();
#else
        row(12,"EVERBOY DIRECT   FPGA OK");
#endif
        const char *err=upload();
        if(!err) err=play();
        CART(2)=0;
        wait_blank();
        cram_address(30); DATA=0xeee;
#ifndef DMG_BEZEL
        cram_address(0); DATA=0x006;
#endif
        CTRL=0x8230;
        if(err) {
#ifdef DMG_BEZEL
            cram_address(0); DATA=0x006;
            for(u16 y=0;y<28;y++) row(y,"");
#endif
            row(2,err); row(5,"PRESS C TO RETRY");
            do {wait_blank();} while(!(read_pad()&32));
        }
        do {wait_blank();} while(read_pad());
    }
}
