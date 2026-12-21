/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "everdrive.h"

#define STREAM_STATUS REG16(0x3e0024)
#define STREAM_WORD REG16(0x3e0026)
#define STREAM_COUNT_LOW REG16(0x3e0026)
#define STREAM_COUNT_HIGH REG16(0x3e0028)
#define PAGE_ROWS 15
#define MAX_ENTRIES 16384

static char directory[MAX_STRING_LEN];
static char filename[MAX_STRING_LEN];
static char selected_path[MAX_STRING_LEN];
static u16 entries[MAX_ENTRIES];
static u16 entry_count;
static u8 block[512];
#ifdef EVERBOY_QUICK
static void phase(const char *detail);
#endif

static u16 length(const char *s) {
    u16 n=0;
    while (s[n]) ++n;
    return n;
}

static char uppercase(char c) {
    return c>='a' && c<='z' ? c-('a'-'A') : c;
}

static int rom_suffix(const char *name) {
    u16 n=length(name);
    if (n>4 && uppercase(name[n-1])=='C') --n;
    return n>3 && name[n-3]=='.' &&
           uppercase(name[n-2])=='G' && uppercase(name[n-1])=='B';
}

static int child_path(void) {
    u16 prefix=length(directory), n=length(filename), i;
    if (!n || filename[0]=='.' || prefix+n+1>=MAX_STRING_LEN) return ERR_PATH;
    for (i=0; i<n; ++i)
        if (filename[i]=='/' || filename[i]=='\\' || filename[i]==':') return ERR_PATH;
    for (i=0; i<prefix; ++i) selected_path[i]=directory[i];
    if (prefix>1) selected_path[prefix++]='/';
    for (i=0; i<=n; ++i) selected_path[prefix+i]=filename[i];
    return 0;
}

static int record(u16 index, FileInfo *info) {
    int rc=ed_fs_dir_get_recs(index,1,MAX_STRING_LEN-1);
    if (rc) return rc;
    info->file_name=filename;
    info->capacity=sizeof filename;
    return ed_rx_next_rec(info);
}

static int scan(void) {
    FileInfo info;
    u16 count, i;
#ifdef EVERBOY_QUICK
    phase("D1  LOAD FOLDER");
    int rc=ed_fs_dir_load(directory,0);
#else
    int rc=ed_fs_dir_load(directory,DIR_OPT_SORTED | DIR_OPT_HIDESYS);
#endif
    entry_count=0;
    if (rc) return rc;
#ifdef EVERBOY_QUICK
    phase("D2  COUNT ENTRIES");
#endif
    rc=ed_fs_dir_get_size(&count);
    if (rc) return rc;
#ifdef EVERBOY_QUICK
    phase("D3  READ NAMES");
#endif
    for (i=0; i<count && entry_count<MAX_ENTRIES; ++i) {
        rc=record(i,&info);
        if (rc==ERR_PATH) continue;
        if (rc) return rc;
        if ((info.is_dir || rom_suffix(filename)) && !child_path()) entries[entry_count++]=i;
    }
    return 0;
}

static void row(u16 y,const char *value) {
    u16 i;
    vram_address(0xc000+(y*64+1)*2);
    for (i=0; i<38; ++i) {
        unsigned char ch=*value ? uppercase(*value++) : ' ';
        if (ch<32 || ch>=127) ch='?';
        DATA=1024+ch;
    }
}

static void message(const char *title,const char *detail) {
    u16 y;
#ifndef EVERBOY_QUICK
    CTRL=0x8104;
#endif
    CTRL=0x8230;
    for (y=0; y<28; ++y) row(y,"");
    row(2,title);
    row(5,detail);
#ifndef EVERBOY_QUICK
    CTRL=0x8144;
#endif
}

static void wait_button_release(void) {
#ifdef EVERBOY_QUICK
    do { wait_blank(); } while (read_pad());
#else
    while (read_pad()) {}
#endif
}

static void error_screen(const char *detail) {
#ifdef EVERBOY_QUICK
    cram_address(0); DATA=0x006;
    message("EVERBOY ERROR",detail);
#else
    message("EVERBOY SD BROWSER",detail);
#endif
    row(8,"PRESS C TO GO BACK");
    wait_button_release();
#ifdef EVERBOY_QUICK
    do { wait_blank(); } while (!(read_pad()&32));
#else
    while (!(read_pad()&32)) {}
#endif
    wait_button_release();
}

static int draw_page(u16 cursor) {
    FileInfo info;
    char line[39];
    u16 page=(cursor/PAGE_ROWS)*PAGE_ROWS;
    u16 i, j;
#ifndef EVERBOY_QUICK
    CTRL=0x8104;
#endif
#ifdef EVERBOY_SE
#ifdef EVERBOY_QUICK
    row(0,"EVERBOY COLOR C3   SD BROWSER");
    row(25,"A   BACK TO LOCAL GAMES");
#else
    row(0,"EVERBOY COLOR C1   SD BROWSER");
#endif
#else
    row(0,"EVERBOY SD BROWSER");
#endif
    row(2,directory);
    for (i=0; i<PAGE_ROWS; ++i) {
        u16 index=page+i;
        if (index>=entry_count) {
            row(4+i,"");
            continue;
        }
        if (record(entries[index],&info)) return -1;
        line[0]=index==cursor?'>':' ';
        line[1]=info.is_dir?'/':' ';
        for (j=0; j<36 && filename[j]; ++j) line[j+2]=filename[j];
        line[j+2]=0;
        row(4+i,line);
    }
    if (!entry_count) row(4,"NO GB FILES OR SUBFOLDERS");
    row(21,"D-PAD MOVE   B OPEN   C PARENT");
    row(23,"LEFT AND RIGHT CHANGE PAGE");
#ifndef EVERBOY_QUICK
    CTRL=0x8144;
#endif
    return 0;
}

static int configure_rom(u32 size,u8 *mapper,u8 *ram) {
    u8 checksum=0, type=block[0x147], code=block[0x148];
    u16 i;
    u32 limit;
    if (code>7 || size!=(32768UL<<code) || block[0x149]>5)
        return -1;
    for (i=0x134; i<0x14d; ++i) checksum=checksum-block[i]-1;
    if (checksum!=block[0x14d]) return -1;
    switch (type) {
        case 0: case 8: case 9: *mapper=0; limit=32768UL; break;
        case 1: case 2: case 3: *mapper=1; limit=2097152UL; break;
        case 5: case 6: *mapper=2; limit=262144UL; break;
        case 0xf: case 0x10: case 0x11: case 0x12: case 0x13:
            *mapper=3; limit=2097152UL; break;
        case 0x1c: case 0x1d: case 0x1e:
            if(block[0x149]==4)return -1; /* motor bit is outside the SRAM mask */
            /* fall through */
        case 0x19: case 0x1a: case 0x1b: *mapper=5; limit=4194304UL; break;
        default: return -1;
    }
    *ram=block[0x149];
    return size<=limit?0:-1;
}

static const char *load_game(u32 size) {
    const char *error=0;
    u32 offset;
    u16 i;
    u8 mapper=0,ram=0;
    if (size<32768UL || size>4194304UL) return "UNSUPPORTED ROM SIZE";
    CART(2)=0;
#ifdef EVERBOY_QUICK
    phase("F1  OPEN RAW FILE");
#endif
    if (ed_fs_file_open(selected_path,FA_READ)) return "F1  COULD NOT OPEN ROM";
#ifdef EVERBOY_QUICK
    phase("F2  READ HEADER");
#endif
    if (ed_fs_file_read(block,sizeof block)) {
        error="COULD NOT READ ROM HEADER";
    } else if (configure_rom(size,&mapper,&ram)) {
        error="UNSUPPORTED OR INVALID GB ROM";
    } else {
        message("LOADING GAME BOY ROM",filename);
        STREAM_STATUS=1;
        { u16 wait=60000;
          while ((STREAM_STATUS&3) && --wait) {}
          if (!wait) error="RAM CLEAR TIMEOUT";
        }
        for (offset=0; !error && offset<size; offset+=sizeof block) {
            if (offset && ed_fs_file_read(block,sizeof block)) {
                error="SD READ FAILED";
                break;
            }
            for (i=0; i<sizeof block; i+=2) {
                u16 timeout=2000;
                while ((STREAM_STATUS&1) && --timeout) {}
                if (!timeout) break;
                STREAM_WORD=((u16)block[i]<<8)|block[i+1];
            }
            if (i!=sizeof block) {
                error="ROM WRITE TIMED OUT";
                break;
            }
            if (!(offset&0x3ffffUL)) {
                char progress[33];
                u16 n=(u16)(offset>>18)+1;
                for (i=0;i<n;++i) progress[i]='=';
                progress[n]=0;
                row(8,progress);
            }
        }
        if (!error) {
            u16 timeout=60000;
            while ((STREAM_STATUS&3) && --timeout) {}
            u32 words=((u32)STREAM_COUNT_HIGH<<16)|STREAM_COUNT_LOW;
            if (!timeout || (STREAM_STATUS&4) || words!=size/2)
                error="ROM TRANSFER INCOMPLETE";
        }
    }
    if (ed_fs_file_close() && !error) error="SD CLOSE FAILED";
    if (!error) {
        CART(4)=mapper;
        CART(5)=(u16)((size>>14)-1);
        CART(6)=ram;
    }
    return error;
}

#ifdef EVERBOY_QUICK
static int explore(void) {
#else
static void browse(void) {
#endif
    FileInfo info;
    u16 cursor=0;
#ifndef EVERBOY_QUICK
    directory[0]='/';
    directory[1]=0;
#endif
    for (;;) {
#ifdef EVERBOY_SE
        cram_address(30); DATA=0xeee;
        cram_address(0); DATA=0x420;
#endif
        message("EVERBOY SD BROWSER","READING SD DIRECTORY");
        if (scan()) {
            error_screen("COULD NOT READ SD DIRECTORY");
#ifdef EVERBOY_QUICK
            return 0;
#endif
            directory[1]=0;
            continue;
        }
        cursor=0;
        for (;;) {
            u8 keys;
            if (draw_page(cursor)) {
                error_screen("COULD NOT READ SD ENTRY");
#ifdef EVERBOY_QUICK
                return 0;
#endif
                break;
            }
            wait_button_release();
#ifndef EVERBOY_QUICK
            do { keys=read_pad(); } while (!keys);
#else
            do { wait_blank(); keys=read_pad(); } while (!keys);
            if(keys&64) return 0;
#endif
            if (keys&32) {
                u16 n=length(directory);
                if (n>1) {
                    while (directory[--n]!='/') {}
                    directory[n?n:1]=0;
                    break;
                }
            } else if ((keys&(16|128)) && entry_count) {
                if (record(entries[cursor],&info) || child_path()) {
                    error_screen("COULD NOT OPEN SD ENTRY");
                    break;
                }
                if (info.is_dir) {
                    u16 i=0;
                    do { directory[i]=selected_path[i]; } while (selected_path[i++]);
                    break;
                }
                const char *error=load_game(info.size);
                if (!error) {
                    wait_button_release();
#ifdef EVERBOY_QUICK
                    return 1;
#else
                    return;
#endif
                }
                error_screen(error);
                break;
            } else if (entry_count) {
                if ((keys&4) && cursor) --cursor;
                if ((keys&8) && cursor+1<entry_count) ++cursor;
                if (keys&2) cursor=cursor>=PAGE_ROWS?cursor-PAGE_ROWS:0;
                if (keys&1) cursor=cursor+PAGE_ROWS<entry_count?cursor+PAGE_ROWS:entry_count-1;
            }
        }
    }
}
#ifdef EVERBOY_QUICK
#include "quick.inc"
#endif
