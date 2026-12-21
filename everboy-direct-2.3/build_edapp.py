"""Generate native GB and GBC EDAPP handlers. Run under Linux."""
import os, pathlib, subprocess, struct, shutil
here=pathlib.Path(__file__).resolve().parent
os.chdir(here)
import bezel, color_art, splash
for mode,tree in [('gb','everdrive-gameboy'),('gbc','everdrive-gameboy-color')]:
    base=here.parent/tree
    host=base/'host'
    out=here.parent/'dist'/'MEGA'/'edapp'/mode
    out.mkdir(exist_ok=True,parents=True)
    d=here/'build'/mode
    d.mkdir(exist_ok=True,parents=True)
    font_end=splash.generate(base,d)
    def part(filename,a,b=None):
        s=(host/filename).read_text()
        return s[s.index(a):s.index(b,s.index(a)+len(a)) if b else None]
    src=part('main.c','/* SPDX','static u8 scanline')+part('main.c','static void palette','static void text')
    src+=part('main.c','static void text','static void init_video')+part('main.c','static u8 read_pad','#ifdef EVERBOY_BROWSER')
    src+=part('browser.inc','#define STREAM_STATUS','#define PAGE_ROWS')+'static u8 block[512];\n'
    src+=part('browser.inc','static char uppercase','static int rom_suffix')+part('browser.inc','static void row','static void message')
    src+=part('browser.inc','static int configure_rom','static const char *load_game')
    src+='#define LIB_TITLE "EVERBOY '+('COLOR ' if mode=='gbc' else '')+'DIRECT 1.2"\n'
    if mode=='gb':
        src+='#define DMG_BEZEL 1\n#include "bezel.inc"\n'
    else:
        src+='#define DMG_BEZEL 1\n#define COLOR_ART 1\n#include "bezel.inc"\n' 
    src+='#include "playpad.inc"\n'
    src+=part('quickplay.inc','extern void quick_copy','static void quick_run')
    src+='#include "edapp.inc"\nvoid main(void) {\n'
    src+=part('main.c','    /* The RAM bootstrap','    /* Give the console')
    src+='    direct_run();\n}\n'
    src=src.replace('text(6,12,"CHECKING FPGA");','').replace('text(6,12,"FPGA READ AND WRITE OK");','')
    src=src.replace('#include "font.h"','#include "splash.h"')
    (d/'main.c').write_text(src)
    asm=part('start.S','/* SPDX','#ifdef EVERBOY_SE')+part('se_boot.inc','    .section .boot')
    asm=asm.replace('EVERBOY SE3','EVERBOY DIRECT').replace('EVERBOY COLOR C3','EVERBOY COLOR DIRECT')
    asm=asm.replace('EVERBOY DIRECT   WORK RAM OK','').replace('EVERBOY COLOR DIRECT   WORK RAM OK','').replace('#0x0620,(%a2)','#0x0000,(%a2)')
    asm=asm.replace('move.w #1023,%d7','move.w #'+str(font_end)+',%d7')
    (d/'start.S').write_text(asm)
    flags=['-m68000','-Os','-ffreestanding','-fno-pic','-fno-pie','-fno-builtin','-fomit-frame-pointer','-nostdlib','-no-pie','-I.','-I'+str(base/'build'),'-I'+str(base/'vendor/mega-rv'),'-DEVERBOY_SE','-DEVERBOY_QUICK','-DEVERBOY_BROWSER','-Wl,--build-id=none','-Wl,-T,'+str(host/'se.ld')]
    flags+=['-DEVERBOY_RTC','-mstrict-align','-fno-store-merging']
    subprocess.run(['m68k-linux-gnu-gcc',*flags,d/'start.S',d/'main.c','-o',d/'direct.elf'],check=True)
    f=out/'app.md'
    subprocess.run(['m68k-linux-gnu-objcopy','-O','binary',d/'direct.elf',f],check=True)
    data=bytearray(f.read_bytes())
    print(f,len(data))
    assert len(data)<=0x4000 and len(data)==0x400+2*(int.from_bytes(data[0x228:0x22a],'big')+1)
    assert data[-2:]==b'\0\0'
    data[-2:]=struct.pack('>H',(-sum(data[0x400::2])*256-sum(data[0x401::2]))&65535)
    data[0x1b0:0x1bc]=b' '*12
    data.extend(bytes(0x4000-len(data)))
    data[0x1a4:0x1a8]=struct.pack('>I',len(data)-1)
    data[0x120:0x180]=('EVERBOY EDAPP 3.0 '+mode.upper()).encode().ljust(48)*2
    data[0x18e:0x190]=struct.pack('>H',sum(struct.unpack('>7936H',data[0x200:]))&65535)
    f.write_bytes(data)
    (out/'config.txt').write_bytes(b'INC_MODE=0\r\nEXE_MODE=1\r\nBRM_SIZE=6\r\n')
    if '--hosts-only' not in __import__('sys').argv:
        shutil.copyfile(base/'build/quartus-se/mega-pro.rbf',out/'mapper.rbf')
