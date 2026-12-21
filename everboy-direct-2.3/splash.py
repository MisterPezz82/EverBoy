"""Generate EverBoy VDP startup patterns in unused bootstrap font slots."""
import re,struct
from pathlib import Path
from bezel import md
pal='001 112 123 236 357 577 777 077 047 704 725 740 760 775 315 213'.split()
pic=[bytearray(160) for _ in range(144)]
def box(x,y,w,h,c):
    for line in pic[y:y+h]:line[x:x+w]=bytes([c])*w
def star(x,y,c):
    box(x+3,y,1,7,c);box(x,y+3,7,1,c);box(x+2,y+2,3,3,c);box(x+3,y+3,1,1,6)
# Streaks and stars, with clear space around the branding.
for tx,ty in [(1,1),(18,4),(3,5),(15,1),(1,10),(17,15),(4,15),(14,5)]:
    star(tx*8,ty*8,4 if ty%2 else 10)
for tx,ty in [(0,4),(3,2),(18,1),(5,0),(12,0),(14,3),(2,14),(15,16),(9,16),(12,10),(6,5),(17,10),(0,16)]:
    box(tx*8+2,ty*8+2,2,2,3)
# Racing stripes and bolts.
for side in [False,True]:
    def stripe(x,y,w,h,c):box(160-x-w if side else x,y,w,h,c)
    for j in range(8):
        stripe(40+5-j//2,24+j,7,1,12)
        stripe(40+4-j//2,32+j,5-j//2,1,11)
    stripe(40,30,13,3,12)
    stripe(44,31,5,2,13)
    for x,y,w,c in [(16,26,16,8),(8,30,24,4),(24,34,8,10)]:
        stripe(x,y,w,2,c)
# Cartridge with keyed shoulder, ribbed shell, contacts, face and cheek lights.
for y in range(40):
    inset=2 if y in (0,39) else 1 if y in (1,38) else 0
    box(60+inset,8+y,40-2*inset,1,3)
for y in range(36):
    inset=2 if y==0 else 1 if y in (1,35) else 0
    box(61+inset,8+y,38-2*inset,1,5)
box(62,9,35,1,6)
box(62,10,1,31,6)
box(97,10,2,32,4)
box(95,8,5,5,0);box(94,9,1,5,4);box(95,13,4,1,4)
for y in [11,13,15]:
    box(64,y,6,1,3);box(90,y,4,1,3)
box(71,11,18,5,4);box(72,12,16,3,6)
for i in range(3):box(77+i,12+i,6-i*2,1,8)
box(64,17,32,24,4);box(65,18,30,22,1);box(66,19,28,19,0)
box(66,19,28,2,2)
for x in [71,85]:
    box(x,24,4,6,7);box(x+1,24,2,1,5);box(x,24,2,2,6);box(x+1,30,2,1,8)
for x in [68,87]:box(x,32,5,2,10)
box(76,31,2,2,6);box(82,31,2,2,6);box(78,33,4,1,6)
box(66,42,28,6,2)
for x in range(67,94,4):box(x,43,3,4,11);box(x,43,3,2,13)
# Slanted display type with an extruded violet edge.
glyphs={'E':[31,16,16,30,16,16,31],'V':[17,17,17,17,17,10,4],
        'R':[30,17,17,30,20,18,17],'B':[30,17,17,30,17,17,30],
        'O':[14,17,17,17,17,17,14],'Y':[17,17,17,10,4,4,4]}
for d in [3,2,1,0]:
    for j,ch in enumerate('EVERBOY'):
        for y in range(21):
            if d:color=14 if j<4 else 9
            elif j<4:color=6 if y<9 else 5 if y<12 else 7 if y<18 else 4
            else:color=13 if y<3 else 12 if y<11 else 11 if y<18 else 10
            for x in range(5):
                if glyphs[ch][y//3] & (16>>x):
                    box(13+j*19+(20-y)//4+x*3,56+y+d,4,1,color)
# One VDP pattern per distinct 8x8 block. Retain the diagnostic character set.
slots=[i for i in range(176) if not (i in (32,45,46,63) or 48<=i<=58 or 65<=i<=90)]
tiles={bytes(32):32}
def tile(x,y):
    pat=bytes(r[i]*16+r[i+1] for r in pic[y:y+8] for i in range(x,x+8,2))
    if pat not in tiles:tiles[pat]=slots[len(tiles)-1]
    return tiles[pat]
def cell(x,y):return tile(8*x,8*y)
def chip(c,d,e):
    box(0,136,8,8,0);box(0,137,7,6,d);box(1,137,5,1,c);box(1,138,5,4,e)
    return cell(0,17)
empty=chip(3,2,1);lit=chip(6,8,7);head=chip(13,11,12)
box(0,136,8,8,0)
for x in range(2,18):box(8*x,96,8,8,0)
for x in [9,10]:
    for y in range(6):box(8*x+1+min(y,5-y),113+y,3,1,4 if x==9 else 7)
cells=[cell(x,y) if y!=12 or x<2 or x>=18 else empty for y in range(18) for x in range(20)]
eyes=[cell(9,3),cell(10,3)]
bright=cell(1,1);glint=cell(18,4)
for x in (72,84):box(x,23,4,8,0);box(x,28,4,2,7)
# Winking cartridge and twinkling highlights.
wink=cell(10,3)
def generate(base,d):
    font=[int(w,16) for w in re.findall(r'0x([a-fA-F0-9]+)',(base/'build/font.h').read_text())]
    assert len(font)==2048 and max(tiles.values())<152
    font.extend([0]*((max(tiles.values())+1)*16-len(font)))
    for pat,n in tiles.items():font[16*n:16*n+16]=struct.unpack('>16H',pat)
    def arr(t,n,data):return 'const '+t+' '+n+'[]={'+','.join(map(str,data))+'};\n'
    (d/'splash.h').write_text(arr('u16','font_tiles',font)+arr('u8','loading_map',cells)+
        arr('u16','loading_pal',map(md,pal))+
        f'#define LOAD_CHIP {lit+0x6400}\n#define LOAD_HEAD {head+0x6400}\n#define OPEN_EYE {eyes[1]+0x6400}\n#define WINK {wink+0x6400}\n#define GLINT_A {bright+0x6400}\n#define GLINT_B {glint+0x6400}\n')
    print('Splash patterns',len(tiles),'font bytes',len(font)*2)
    return len(font)//2-1
