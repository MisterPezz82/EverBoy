from pathlib import Path
import numpy as np,sys
lab=Path('build/local-captures')
frames=[]
def parse_inputs():
 for f in [lab/'gold.npy',lab/'walk.f.npy',*sorted(v for v in lab.glob('*.npy') if v.name not in ('gold.npy','walk.f.npy'))]:
    a=np.load(f)
    if a.ndim==4:
        frames.extend(a[i] for i in ([0,116,120,152,245] if f.name=='gold.npy' else [4,45,75,100,150,189]))
    else:
        idx=np.argsort([len(np.unique(v)) for v in a])
        for n in [-1,-3,-5,-12]:
            v=a[idx[n]]
            frames.append((((v[:,:,None]>>np.array([6,3,0]))&7)*31+3)//7)
 # Force overflow, then switch to single-bank mode.
 rng=np.random.default_rng(12)
 frames.extend([rng.integers(0,32,(144,160,3)),frames[2]])
Path('build').mkdir(exist_ok=True)
if (lab/'gold.npy').exists() and (lab/'walk.f.npy').exists():
 parse_inputs()
 extra=Path('build/more-captures')
 for fn in sorted(extra.glob('GBC*.npy')):
    a=np.load(fn).astype('int16')
    u=((a*7+15)//31)@np.array([64,8,1])
    worst=np.argmax([len(np.unique(v)) for v in u])
    ids=[worst]
    if fn.stem in ['GBC06','GBC17','GBC21']:
        ids=[k for k,v in enumerate(u) if len(np.unique(v))>15]
    frames[-2:-2]=[a[k] for k in ids]
else:
 rng=np.random.default_rng(17)
 for i in range(12):
    lut=rng.integers(0,32,(24,3))
    f=lut[rng.integers(0,13,(144,160))]
    if i%3==1:f[72:]=lut[rng.integers(13,24,(72,160))]
    frames.append(f)
 frames.extend([rng.integers(0,32,(144,160,3)),frames[2]])
if len(sys.argv)==1:
 with open('build/frames.txt','w') as file:
    print(len(frames),file=file)
    for f in frames:np.savetxt(file,(f@np.array([1,32,1024])).reshape(-1),fmt='%04x')
else:
 w=np.array([int(s,16) for s in Path('build/out.hex').read_text().split()]).reshape(len(frames),6184)
 pages=np.zeros((2,360,16),dtype=w.dtype)
 for i,(f,row) in enumerate(zip(frames,w)):
    pix=((row[:5760,None]>>np.array([12,8,4,0]))&15).reshape(360,64)
    attr=row[5760:6120]
    pal=row[6120:]
    assert pix.min()>0 and np.all((attr&0x1fff)<=np.arange(360))
    dirty=attr<32768
    page=pages[i%2]
    pattern=row[:5760].reshape(360,16)
    page[dirty]=pattern[dirty]
    assert np.array_equal(page[attr&0x1fff],pattern),i
    attr=attr&0x7fff
    assert np.all((pal & ~0xeee)==0)
    assert pal[1:9].tolist()==[0,0x422,0xea2,0xeca,0x20e,0x4ee,0x4c4,0xeee]
    coded=pal[pix+((attr>>13)*16)[:,None]].reshape(18,20,8,8).transpose(0,2,1,3).reshape(144,160)
    rgb=(coded[:,:,None]>>[1,5,9])&7
    correct=(f.astype(int)*7+15)//31
    err=(rgb!=correct).any(-1).sum()
    if i==len(frames)-2:
        assert err and len(np.unique(rgb.reshape(-1,3),axis=0))>=15
        for tile in range(360):
            if (attr[tile]>>13)!=1:continue
            hues=(pal[17:32,None]>>[1,5,9])&7
            block=correct[tile//20*8:tile//20*8+8,tile%20*8:tile%20*8+8].reshape(64,3)
            dist=abs(block[:,None,:]-hues)@[2,3,1]
            assert np.all(np.min(dist,axis=1)==dist[np.arange(64),pix[tile]-1])
    else: assert not err,(i,err,rgb[0,0],correct[0,0])
    if i==len(frames)-1:assert np.all((attr>>13)==1)
 print('PASS',len(frames)-1,'exact rounded frames, one overflow, palette and bezel, indices, mode, page alternation')
 for name,i in [('gold',2),('mario',9)]:
    row=w[i].copy();row[5760:6120]&=0x7fff;Path('build/'+name+'.bin').write_bytes(row.astype('>u2').tobytes())
