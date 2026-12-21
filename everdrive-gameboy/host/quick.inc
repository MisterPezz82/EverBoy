/* SPDX-License-Identifier: GPL-3.0-or-later */
/* A small read-only library below the 2 MiB peripheral boundary.
   No FIFO register is read or written on the local path. */
#ifdef EVERBOY_COLOR
#define LIB_TITLE "EVERBOY COLOR   C3"
#define LIB_PATH "GBC ROMs"
#else
#define LIB_TITLE "EVERBOY   SE3"
#define LIB_PATH "GB ROMs"
#endif
#define LIB_BASE 0xc000UL
static u16 chosen;
static void phase(const char *detail) {
    cram_address(0); DATA=0x044;
    message(LIB_TITLE,detail);
    for (u8 frame=0;frame<32;frame++) wait_blank();
}
static void checkpoint(u16 color,const char *detail) {
    wait_blank();
    cram_address(0); DATA=color;
    row(2,detail);
    for(u8 f=0;f<7;++f) wait_blank();
}
static void copy_string(char *to,const char *from) {
    while ((*to++=*from++)) {}
}
static void library_name(u16 index,char *dest) {
    const volatile u8 *src=(const volatile u8 *)(LIB_BASE+16+index*64+12);
    u16 i;
    for(i=0;i<51 && src[i];i++) dest[i]=src[i];
    dest[i]=0;
}
static const char *local_load(u32 start,u32 size,u16 expected) {
    u8 mapper=0,ram=0;
    u16 i,check=0;
    const volatile u16 *src=(const volatile u16 *)start;
    if (start<65536UL || (start&1) || size<32768UL || size>0x200000UL ||
        start>0x200000UL-size) return "L1  BAD LIBRARY RANGE";
    checkpoint(0x604,"B1  READ LOCAL HEADER");
    row(5,filename);
    CART(2)=0;
    for (i=0;i<512;i++) block[i]=REG8(start+i);
    if(configure_rom(size,&mapper,&ram)) return "L2  BAD CARTRIDGE HEADER";
    checkpoint(0x024,"B2  CLEAR GAME MEMORY");
    STREAM_STATUS=1;
    u16 wait=60000;
    while ((STREAM_STATUS&3) && --wait) {}
    if(!wait) return "L3  MEMORY CLEAR TIMEOUT";
    checkpoint(0x440,"B3  COPY ROM TO FPGA");
    for(u32 n=0;n<size/2;n++) {
        u16 value=*src++;
        check+=value;
        /* Even consecutive 68000 loop iterations exceed the FPGA write
           pulse. Check the hardware word counter and sticky error below. */
        STREAM_WORD=value;
        if((n&32767UL)==0) {
            vram_address(0xc000+(9*64+2+(n>>15))*2);
            DATA=1024+'=';
        }
    }
    checkpoint(0x042,"B4  VERIFY COPY");
    wait=60000;
    while ((STREAM_STATUS&3) && --wait) {}
    u32 words=((u32)STREAM_COUNT_HIGH<<16)|STREAM_COUNT_LOW;
    if(check!=expected) return "L4  LOCAL COPY CHECKSUM FAILED";
    if(!wait || (STREAM_STATUS&4) || words!=size/2) return "L5  ROM UPLOAD INCOMPLETE";
    CART(4)=mapper; CART(5)=(size>>14)-1; CART(6)=ram;
    if(CART(4)!=mapper || CART(5)!=(size>>14)-1 || CART(6)!=ram)
        return "L6  CART SETTINGS DID NOT STICK";
    return 0;
}
/* Read the active launcher path as in Mega-RV. Go up one folder to find
   the raw games. Do not load the root directory or rely on its sorting. */
static int game_folder(void) {
    phase("S0  CHECK SD CONTROLLER");
    if(ed_probe_link()) return -1;
    phase("S1  REQUEST LAUNCHER PATH");
    if(ed_dev_get_path(directory,PATH_TYPE_ROM,sizeof directory)) return 0;
    u16 n=length(directory);
    for(u8 i=0;i<2;i++) {
        while(n && directory[n-1]!='/' && directory[n-1]!='\\') --n;
        if(n) --n;
    }
    if(n+sizeof LIB_PATH+1>=sizeof directory) return 0;
    directory[n++]='/';
    copy_string(directory+n,LIB_PATH);
    return 1;
}
static void browse(void) {
    u16 count=REG16(LIB_BASE+4);
    if(REG32(LIB_BASE)!=0x45424c32UL || count<1 || count>12) {
        message(LIB_TITLE,"L0  LIBRARY HEADER ERROR");
        for(;;) {}
    }
    if(chosen>=count) chosen=0;
    for(;;) {
        cram_address(30); DATA=0xeee;
        cram_address(0); DATA=0x420;
        message(LIB_TITLE,"");
        row(4,"LOCAL GAMES");
        for(u16 i=0;i<count;i++) {
            char line[56];
            line[0]=i==chosen?'>':' '; line[1]=' ';
            library_name(i,line+2);
            row(6+i,line);
        }
        row(20,"UP DOWN   SELECT GAME");
        row(21,"B         PLAY LOCAL COPY");
        row(23,"START     READ RAW FILE FROM SD");
        row(24,"A         BROWSE SD FOLDERS");
        wait_button_release();
        u8 keys;
        do {wait_blank(); keys=read_pad();} while(!keys);
        if(keys&4) {chosen=chosen?chosen-1:count-1;continue;}
        if(keys&8) {chosen=chosen+1<count?chosen+1:0;continue;}
        if(!(keys&(16|64|128))) continue;
        checkpoint(0x404,keys&16?"B0  RELEASE BUTTON":"SD  RELEASE BUTTON");
        wait_button_release();
        message(LIB_TITLE,"READING SELECTION");
        u32 item=LIB_BASE+16+chosen*64;
        u32 size=REG32(item+4);
        library_name(chosen,filename);
        const char *err;
        int folder;
        if(keys&16) {
            err=local_load(REG32(item),size,REG16(item+8));
        } else if((folder=game_folder())<=0) {
            err=folder<0?"S0  SD CONTROLLER DID NOT RESPOND":"S1  PATH REQUEST FAILED";
        } else if(keys&64) {
            if(explore()) return;
            continue;
        } else {
            err=child_path()?"S2  PATH TOO LONG":load_game(size);
        }
        if(!err) return;
        error_screen(err);
    }
}
