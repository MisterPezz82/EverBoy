"""Generate two standalone launchers from the SE3/C3 host sources. Run under Linux."""
import os, pathlib, subprocess, struct, shutil
here=pathlib.Path(__file__).resolve().parent
os.chdir(here)
import bezel, color_art, splash
for rtc in (False,True):
  for mode,tree in [('gb','everdrive-gameboy'),('gbc','everdrive-gameboy-color')]:
    base=here.parent/tree
    host=base/'host'
    out=here/'res'
    out.mkdir(exist_ok=True)
    d=here/'build'/(mode+('-rtc' if rtc else ''))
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
    src+='#include "direct.inc"\nvoid main(void) {\n'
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
    if rtc:flags+=['-DEVERBOY_RTC','-mstrict-align','-fno-store-merging']
    subprocess.run(['m68k-linux-gnu-gcc',*flags,d/'start.S',d/'main.c','-o',d/'direct.elf'],check=True)
    f=out/(mode+('.rtc' if rtc else '.host'))
    subprocess.run(['m68k-linux-gnu-objcopy','-O','binary',d/'direct.elf',f],check=True)
    data=bytearray(f.read_bytes())
    print(f,len(data))
    assert len(data)<0x3f00 and len(data)==0x400+2*(int.from_bytes(data[0x228:0x22a],'big')+1)
    assert data[-2:]==b'\0\0'
    data[-2:]=struct.pack('>H',(-sum(data[0x400::2])*256-sum(data[0x401::2]))&65535)
    data[0x1b0:0x1bc]=b' '*12
    f.write_bytes(data)
    print(mode,len(data))
    shutil.copyfile(base/'build/quartus-se/mega-pro.rbf',out/(mode+'.rbf'))
