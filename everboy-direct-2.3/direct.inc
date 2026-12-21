/* SPDX-License-Identifier: GPL-3.0-or-later */
#ifdef EVERBOY_RTC
#include "rtc.inc"
#endif
#define META 0x3f00UL
#define BANK 16384
static u16 buffer[BANK/2];

/* Packed banks use 1..128 literal bytes or 3..130 bytes copied from
   a previous position in the same bank. Bound all input and output. */
static int expand_bank(const volatile u8 *src,u16 length) {
    u8 *out=(u8*)buffer;
    u16 n=0;
    while(length) {
        u8 cmd=*src++; length--;
        u16 count=(cmd&127)+((cmd&128)?3:1);
        if(count>BANK-n) return 0;
        if(cmd&128) {
            if(length<2) return 0;
            u16 distance=((u16)src[0]<<8)|src[1];
            src+=2; length-=2;
            if(!distance || distance>n) return 0;
            while(count--) {out[n]=out[n-distance]; n++;}
        } else {
            if(count>length) return 0;
            length-=count;
            while(count--) out[n++]=*src++;
        }
    }
    return n==BANK;
}
static u16 send_bank(const volatile u16 *source,u16 sum) {
    volatile u16 *port=&STREAM_WORD;
    u16 groups=BANK/16-1,word;
    __asm__ volatile (
        "1:\n\t.rept 8\n\tmove.w (%0)+,%1\n\tadd.w %1,%2\n\tmove.w %1,(%4)\n\t.endr\n\tdbra %3,1b"
        : "+a"(source),"=&d"(word),"+d"(sum),"+d"(groups) : "a"(port) : "memory","cc");
    return sum;
}
static const char *upload(void) {
    u32 size=REG32(META+4),end=REG32(META+8),pos=0x4000;
    u16 expected=REG16(META+12),sum=0,banks=size>>14;
    u8 mapper=0,ram=0;
#ifdef COLOR_ART
    u16 page=0;
    const u32 capacityLimit=0x400000UL;
#else
    const u32 capacityLimit=0x200000UL;
#endif
    checkpoint(0x604,"B1  READ EMBEDDED GAME");
    if(REG32(META)!=0x45424431UL || size<32768 || size>8388608UL ||
       (size&(size-1)) || end>capacityLimit || end<=pos) return "L1  BAD PACKAGE";
#ifndef DMG_BEZEL
    char title[37];
    for(u16 i=0;i<36;i++) title[i]=REG8(0x120+i);
    title[36]=0; row(5,title);
#endif
    CART(2)=0;
    CART(13)=0;
    checkpoint(0x024,"B2  CLEAR GAME MEMORY");
    STREAM_STATUS=1;
    u16 wait=60000;
    while((STREAM_STATUS&3) && --wait) {}
    if(!wait) return "L3  MEMORY CLEAR TIMEOUT";
    checkpoint(0x440,"B3  COPY ROM TO FPGA");
    u16 progress=0;
    for(u16 b=0;b<banks;b++) {
#ifdef COLOR_ART
        // The bottom 512 KiB (including all vectors and metadata) never moves.
        // Start the next page before the longest bank could cross the window.
        if(end>0x200000UL && pos>0x1fbffeUL) {
            CART(10)=0xb400+(++page);
            pos-=0x100000UL;
            end-=0x100000UL;
        }
#endif
        if(pos+2>end) return "L1  MISSING BANK";
        u16 n=REG16(pos); pos+=2;
        if(!n || n>BANK || pos+n>end) return "L1  BAD BANK SIZE";
        const volatile u16 *src=(const volatile u16 *)pos;
        if(n!=BANK) {
            if(!expand_bank((const volatile u8*)pos,n)) return "L1  BAD COMPRESSED BANK";
            src=buffer;
        }
        if(!b) {
            for(u16 i=0;i<512;i++) block[i]=((const volatile u8*)src)[i];
            if(configure_rom(size,&mapper,&ram)) return "L2  BAD CARTRIDGE HEADER";
        }
        sum=send_bank(src,sum);
        pos+=(n+1)&~1;
#ifdef DMG_BEZEL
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
#else
        vram_address(0xc000+(9*64+2+(((u16)(b<<5))>>(block[0x148]+1)))*2);
        DATA=1024+'=';
#endif
    }
#ifdef COLOR_ART
    CART(10)=0xb400;
#endif
    checkpoint(0x042,"B4  VERIFY COPY");
    wait=60000;
    while((STREAM_STATUS&3) && --wait) {}
    u32 words=((u32)STREAM_COUNT_HIGH<<16)|STREAM_COUNT_LOW;
    if(pos!=end || sum!=expected) return "L4  LOCAL CHECKSUM FAILED";
    if(!wait || (STREAM_STATUS&4) || words!=size/2) return "L5  ROM UPLOAD INCOMPLETE";
    CART(4)=mapper; CART(5)=banks-1; CART(6)=ram;
    if(CART(4)!=mapper || CART(5)!=banks-1 || CART(6)!=ram) return "L6  CART CONFIG FAILED";
    // Only arm the battery bus for a validated battery game and matching MD header.
    u8 k=block[0x147];
    u32 save=k==6?512UL:(k==3 || k==9 || k==0x10 || k==0x13 || k==0x1b || k==0x1e)?
        (ram==1?2048UL:ram==2?8192UL:ram==3?32768UL:ram==4?131072UL:ram==5?65536UL:0):0;
#ifdef EVERBOY_RTC
    if(k!=0x10 && k!=0xf) return "L7  EXPECTED MBC3 TIMER";
    u32 capacity=save?save:8192;
    if(REG32(0x1b0)!=0x5241e020UL || REG32(0x1b4)!=0x200000UL ||
       REG32(0x1b8)!=0x1fffffUL+2*capacity)return "L7  BAD RTC HEADER";
    if(save) {
        CART(13)=0x5341;
        if(CART(13)!=0x5341)return "L8  UPDATE MAPPER FOR SRAM";
    }
    return init_clock(expected);
#else
    if(save) {
        if(REG32(0x1b0)!=0x5241f820UL || REG32(0x1b4)!=0x200001UL ||
           REG32(0x1b8)!=0x1fffffUL+2*save) return "L7  BAD SRAM HEADER";
        CART(13)=0x5341;
        if(CART(13)!=0x5341) return "L8  UPDATE MAPPER FOR SRAM";
    }
    return 0;
#endif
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
