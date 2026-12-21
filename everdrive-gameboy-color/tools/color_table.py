"""Map CGB RGB555 to four banks of 15 opaque Mega Drive colours."""
from itertools import combinations

# RGB, each channel 0..7. Index zero is reserved for transparent border tiles.
RGB=[(0,0,0),(2,2,3),(4,4,4),(6,6,6),(7,7,7),
     (6,1,1),(7,4,1),(7,7,2),(2,6,2),(0,3,2),
     (1,6,7),(1,3,7),(3,1,5),(7,3,5),(4,2,1)]
def md(rgb):
    r,g,b=rgb
    return r*2+g*32+b*512
def dist(a,b):
    return sum(w*(x-y)**2 for w,x,y in zip((3,5,2),a,b))
def mixtures():
    for i,a in enumerate(RGB,1):
        yield a,0,i*0x1111
    for (i,a),(j,b) in combinations(enumerate(RGB,1),2):
        for n in (1,2,3):
            mix=tuple((x*(4-n)+y*n)/4 for x,y in zip(a,b))
            cost=dist(a,b)*n*(4-n)/64
            pattern=sum((j if rank<n else i)<<(k*4) for k,rank in enumerate([0,2,3,1]))
            yield mix,cost,pattern
# Black, white and mid sky blue shared across banks help flat backgrounds.
# The colour numbers here are RGB octal digits, not CRAM bit order.
banks = [
 "000 222 444 666 611 741 772 262 032 167 137 315 421 347 777",
 "000 111 231 451 674 573 362 151 042 642 754 530 720 347 777",
 "000 112 224 336 115 157 057 267 567 677 467 355 255 347 777",
 "000 211 411 701 733 755 517 725 747 306 534 743 662 347 777",
]
banks=[[tuple(map(int,v)) for v in line.split()] for line in banks]
assert all(len(bank)==15 for bank in banks)
def candidate(rgb,bank):
    error,index=min((dist(rgb,v),i) for i,v in enumerate(bank,1))
    return index,min(error,31)
def encode_tile(tile,adjacent=()):
    scores=[]
    for n,bank in enumerate(banks):
        data=[candidate(rgb,bank) for rgb in tile]
        scores.append((sum(e for _,e in data)+128*sum(n!=i for i in adjacent),n,[i for i,_ in data]))
    _,sel,shades=min(scores)
    return sel,bytes(a*16+b for a,b in zip(shades[::2],shades[1::2]))
def generate(out):
    lines=[]
    for a in range(512):
        rgb=tuple((a>>k)&7 for k in (0,3,6))
        word=0
        for j,bank in enumerate(banks):
            index,cost=candidate(rgb,bank)
            word|=index<<(4*j) | cost<<(16+5*j)
        lines.append(f"9'h{a:03x}: pattern <= 36'h{word:09x};")
    (out/'color_table.v').write_text("""module color_table(input clk,input [14:0] rgb,output reg [35:0] pattern);
always @(posedge clk) case({rgb[14:12],rgb[9:7],rgb[4:2]})
"""+'\n'.join(lines)+'\nendcase\nendmodule\n')
    colors=[0 if col==0 else md(bank[col-1]) for bank in banks for col in range(16)]
    colors[1:9]=[md(tuple(map(int,v))) for v in "000 112 157 567 701 772 262 777".split()]
    (out.parent/'color_palette.h').write_text('static const u16 color_palette[64]={'+','.join(map(hex,colors))+'};\n')
    (out.parent/'color-palette.bin').write_bytes(b''.join(v.to_bytes(2,'big') for v in colors))
