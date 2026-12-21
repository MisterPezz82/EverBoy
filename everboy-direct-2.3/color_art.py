"""CGB bezel for the four-palette renderer. No change to the game palettes."""
from bezel import canvas,rect,text,rim,pack,font
from pathlib import Path
import struct
# The outer shell is drawn using palette 2. The power lamp and wordmark
# use palette 0 over the black lens. Each tile fits a single bank.
rect(0,0,320,224,0x26)
rect(0,0,320,2,0x28)
rect(0,2,320,1,0x2a)
for x in [6,311]:
    rect(x,0,3,224,0x27)
    rect(x,0,1,224,0x28)
def lens(l,t,r,b,rad,col):
    for y in range(t,b+1):
        for x in range(l,r+1):
            dx=max(0,rad-min(x-l,r-x))
            low=b-((x-160)**2//1850)
            dy=max(0,rad-min(y-t,low-y))
            if dx*dx+dy*dy<=rad*rad:canvas[y][x]=col
lens(12,7,307,222,16,0x29)
lens(12,6,307,220,16,0x23)
lens(13,7,306,219,15,0x22)
lens(14,8,305,218,14,0x24)
lens(15,9,304,217,13,0x22)
lens(16,10,303,216,12,0x21)
# dark violet LCD gasket
rim(75,35,244,188,4,4,0x23)
rim(75,35,244,187,4,4,0x22)
rim(77,37,242,186,3,3,0x21)
rect(80,40,160,144,0)
# Power light and sound-wave arcs
rim(32,70,43,81,5,5,0x32)
rim(33,71,42,80,4,4,0x33)
rim(34,72,41,79,3,3,0x34)
rect(35,73,4,2,0x35);rect(36,73,2,1,0x3f)
for i in range(3):
    for j in range(-6,7):
        x=48+i*5+(36-j*j)//10
        rect(x,76+j,2,1,0x04)
text(30,88,'POWER',0x04)
def letter(ch,x,y,col,slant):
    for j,row in enumerate(bytes.fromhex(font[ch])):
        for i in range(5):
            if row&(16>>i):
                xx=x+i*2+(6-j)*slant//3
                rect(xx,y+j*2,3,2,col)
for i,ch in enumerate('EVERBOY'):letter(ch,78+13*i,193,0x0f,2)
for i,ch in enumerate('COLOR'):
    letter(ch,176+13*i,[193,195,192,194,192][i],[5,12,8,7,10][i],[1,0,-1,1,0][i])
# Eight permanent bezel entries. Leave banks 1, 2 and 3 for the game.
remap={0x21:1,0x22:2,0x23:2,0x24:4,0x26:0,0x27:0,0x28:4,0x29:4,0x2a:8,
       0x32:2,0x33:2,0x34:5,0x35:6,0x3f:8,0x0f:8,0x0c:3,
       0x04:4,0x05:5,0x08:7,0x07:6,0x0a:4,0:0}
for line in canvas:
    for xx,ch in enumerate(line):line[xx]=remap[ch]
# Combine identical VDP patterns across palettes.
tiles=[];cache={};cells=[]
for ty in range(28):
    for tx in range(40):
        if 5<=ty<23 and 10<=tx<30:continue
        pixels=[canvas[y][x] for y in range(ty*8,ty*8+8) for x in range(tx*8,tx*8+8)]
        banks={v>>4 for v in pixels if v&15!=1}
        assert len(banks)<=1,(tx,ty,banks)
        bank=next(iter(banks),0)
        tile=bytes((a&15)*16+(b&15) for a,b in zip(pixels[::2],pixels[1::2]))
        if tile not in cache:
            cache[tile]=len(tiles);tiles.append(tile)
        n=cache[tile]
        cells.append(bank<<13|((0x6d00//32+n) if n<152 else (0x9000//32+n-152)))
assert len(tiles)<=280 and len(cells)==760
raw=b''.join(tiles)+b''.join(struct.pack('>H',n) for n in cells)
data=pack(raw)
out=Path('build/gbc')
out.mkdir(exist_ok=True,parents=True)
(out/'bezel.h').write_text('#define ART_TILES %d\nstatic const u8 artwork[]={%s};\n'%(len(tiles),','.join(map(str,data))))
print(len(tiles),'Color patterns,',len(data),'packed bytes')
