"""Original 320x224 DMG-inspired pixel artwork for the Mega Drive VDP.
Store unique 8x8 patterns, followed by a map of the 760 non-game cells."""
from pathlib import Path
import struct
# 3-bit RGB per component. All border art lives in palette 1.
colors="000 222 223 334 445 556 666 777 111 001 503 115 300 700 754 112".split()
canvas=[bytearray([6]*320) for y in range(224)]
def rect(x,y,w,h,c):
    for line in canvas[y:y+h]: line[x:x+w]=bytes([c])*w
def rim(l,t,r,b,rad,big,c):
    for y in range(t,b+1):
        for x in range(l,r+1):
            size=big if x>(l+r)//2 and y>(t+b)//2 else rad
            dx=max(0,size-min(x-l,r-x))
            dy=max(0,size-min(y-t,b-y))
            if dx*dx+dy*dy<=size*size:canvas[y][x]=c
font={
'A':'0e11111f111111','B':'1e11111e11111e','C':'0f10101010100f','D':'1e11111111111e',
'E':'1f10101e10101f','F':'1f10101e101010','G':'0e11101711110f','H':'1111111f111111',
'I':'07020202020207','L':'1010101010101f','M':'111b1515111111','N':'11191915131311',
'O':'0e11111111110e','P':'1e11111e101010','R':'1e11111e141211','S':'0f10100e01011e',
'T':'1f040404040404','U':'1111111111110e','V':'11111111110a04','W':'1111111515150a',
'X':'11110a040a1111','Y':'11110a04040404',' ':'00000000000000'}
def text(x,y,s,c,italic=False):
    for ch in s:
        w=3 if ch in 'I ' else 5
        for j,row in enumerate(bytes.fromhex(font[ch])):
            for i in range(w):
                if row&(1<<(w-1-i)):
                    rect(x+i+(2-j//3 if italic else 0),y+j,2 if italic else 1,1,c)
        x+=w+(2 if italic else 1)
# Mould line and inset lens, including the distinctive large lower corner.
rect(0,0,320,2,5);rect(0,2,320,1,7)
for x in [24,294]:
    rect(x,0,2,8,4);rect(x+2,0,1,8,7)
rect(0,7,320,2,4);rect(0,9,320,1,7)
rim(13,13,306,204,9,30,7)
rim(13,12,306,203,9,30,4)
rim(14,13,305,202,8,29,1)
rim(15,14,304,201,7,28,5)
rim(16,15,303,200,6,27,3)
rim(17,16,302,199,5,26,2)
for x,w in [(26,80),(272,20)]:
    rect(x,23,w,2,10)
    rect(x,29,w,2,11)
text(111,24,'DOT MATRIX WITH STEREO SOUND',6)
# Bevel and dark inner gasket. Never draw over the 160x144 game.
rim(74,34,245,189,4,4,4)
rim(74,34,245,188,4,4,15)
rim(75,35,244,187,3,3,8)
rim(77,37,242,186,2,2,9)
rect(80,40,160,144,0)
# Battery light and a small specular reflection.
rim(39,81,51,93,6,6,4)
rim(39,80,51,92,6,6,9)
rim(40,81,50,91,5,5,12)
rim(41,82,49,90,4,4,13)
rect(43,83,3,2,14);rect(43,83,1,1,7)
text(25,99,'BATTERY',6)
text(36,209,'EVERBOY',11,True)
for i in range(6):
    for j in range(12):
        x=247+i*9+j//2
        rect(x,208+j,5,1,7);rect(x,208+j,4,1,4);rect(x+1,208+j,2,1,3)
# Fold identical, mirrored and flipped patterns into the same tile.
lookup={};tiles=[];cells=[]
for ty in range(28):
    for tx in range(40):
        if 5<=ty<23 and 10<=tx<30:continue
        grid=tuple(bytes(canvas[ty*8+y][tx*8:tx*8+8]) for y in range(8))
        if grid not in lookup:
            n=len(tiles)
            tiles.append(bytes(a*16+b for row in grid for a,b in zip(row[::2],row[1::2])))
            for v in [0,1]:
                for h in [0,1]:
                    g=tuple(r[::-1] if h else r for r in (grid[::-1] if v else grid))
                    lookup.setdefault(g,n|h<<11|v<<12)
        cells.append(lookup[grid])
# RLE for repeated identical bytes. Literal chunks use a low control byte.
def pack(a):
    out=bytearray();i=0
    def run(i):
        n=1
        while i+n<len(a) and a[i]==a[i+n] and n<128:n+=1
        return n
    while i<len(a):
        n=run(i)
        if n>=3:out.extend([127+n,a[i]]);i+=n
        else:
            first=i
            while i<len(a) and i-first<128 and run(i)<3:i+=1
            out.append(i-first-1);out.extend(a[first:i])
    return out
assert len(tiles)<=280
def index(j):
    n=j&2047
    return 0x2000|(j&0x1800)|((0x6d00//32+n) if n<152 else (0x9000//32+n-152))
def md(s):
    r,g,b=map(int,s)
    return 2*r+32*g+512*b
raw=b''.join(tiles)+b''.join(struct.pack('>H',index(n)) for n in cells)
data=pack(raw)
out=Path('build/gb')
out.mkdir(exist_ok=True,parents=True)
(out/'bezel.h').write_text('#define ART_TILES %d\nstatic const u16 border_colors[]={%s};\nstatic const u8 artwork[]={%s};\n'%(len(tiles),','.join(str(md(s)) for s in colors),','.join(map(str,data))))
print(len(tiles),'unique patterns,',len(data),'packed bytes')
if __name__=='__main__':
    (out/'art.bin').write_bytes(bytes(map(int,b''.join(canvas))))
