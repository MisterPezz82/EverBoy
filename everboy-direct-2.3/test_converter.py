import subprocess,random,struct,zipfile,hashlib,tempfile
from pathlib import Path
Path("build").mkdir(exist_ok=True)
def convert(dest,*args,ok=True):
    x=subprocess.run(['app/EverBoy Direct.exe','--batch',dest,*args],capture_output=True,text=True)
    print(x.stdout[:300])
    assert x.returncode==(0 if ok else 1),x.stderr
    return x.stdout
def check(md,orig):
    x=md.read_bytes()
    assert sum(w[0] for w in struct.iter_unpack('>H',x[0x200:]))&65535==int.from_bytes(x[0x18e:0x190],'big')
    assert len(x)==1+int.from_bytes(x[0x1a4:0x1a8],'big')<=(4194304 if orig[0x143] in (128,192) else 2097152)
    assert x[0x3f00:0x3f04]==b'EBD1'  
    k=orig[0x147]
    size=512 if k==6 else (0,2048,8192,32768,131072,65536)[orig[0x149]] if k in (3,9,16,19,27,30) else 0
    if k in (15,16):
        assert x[0x1b0:0x1bc]==struct.pack('>III',0x5241e020,0x200000,0x1fffff+2*(size or 8192))
    else:assert x[0x1b0:0x1bc]==(struct.pack('>III',0x5241f820,0x200001,0x1fffff+2*size) if size else b' '*12)
    end=int.from_bytes(x[0x3f08:0x3f0c],'big')
    data=bytearray()
    p=16384
    lengths=[]
    while p<end:
        n=int.from_bytes(x[p:p+2],'big')
        assert 0<n<=16384
        lengths.append(n)
        s=x[p+2:p+2+n]
        p+=2+n+(n&1)
        if n==16384:data.extend(s);continue
        buf=bytearray()
        i=0
        while i<n:
            c=s[i];i+=1
            if c<128:buf.extend(s[i:i+c+1]);i+=c+1
            else:
                distance=s[i]*256+s[i+1];i+=2
                assert 0<distance<=len(buf)
                for j in range(c-125):buf.append(buf[-distance])
        assert len(buf)==16384 and i==n
        data+=buf
    assert p==end and data==orig
    return lengths
def fix(b):
    b[0x14d]=(-sum(b[0x134:0x14d])-25)&255
    return b
def tests():
    b=fix(bytearray(32768))
    prng=random.Random(10)
    big=bytearray(b+prng.randbytes(983040)+b'1234'*270336)
    assert len(big)==2097152
    big[0x147]=0x1b;big[0x148]=6
    fix(big)
    Path('build/large.gb').write_bytes(big)
    convert('build/fixture-md','build/large.gb')
    lengths=check(Path('build/fixture-md/Game Boy/large.md'),big)
    assert sum(n<16384 for n in lengths)==2
    # A 4 MiB ROM needs 16 KiB + 512 bytes of savings.
    # Every fill bank saves 16000 bytes, so exactly 2 are required.
    with tempfile.TemporaryDirectory() as d:
        root=Path(d)
        v=bytearray(4194304)
        v[:0x150]=big[:0x150]
        v[0x143]=192
        v[0x148]=7
        f=root/'fill.gbc'
        f.write_bytes(fix(v))
        report=convert(root/'out',f)
        assert 'Packed 2/256 banks' in report
        md=root/'out/Game Boy Color/fill.md'
        lengths=check(md,v)
        assert lengths[0]==16384 and lengths[1:3]==[384]*2 and lengths[3:]==[16384]*253
        assert '1 existing' in convert(root/'out',f)

    with tempfile.TemporaryDirectory() as d:
        dest=Path(d)/'out'
        files=Path(d)/'files'
        files.mkdir()
        with zipfile.ZipFile(files/'mixed.zip','w',zipfile.ZIP_DEFLATED) as z:
            z.writestr('inner/test.GB',b)
            z.writestr('other/test.GB',b[:-1]+b'x')
            z.writestr('test2.gbc',b)
            z.writestr('broken.gb',b[:115])
            z.writestr('badheader.gb',b[:0x14d]+bytes([b[0x14d]^1])+b[0x14e:])
            b[0x147]=0xfc
            z.writestr('camera.gb',fix(b))
        assert '3 created    0 existing    3 skipped' in convert(dest,files)
        assert len(list(dest.rglob('*.md')))==3
        (dest/'Game Boy/mapper.rbf').write_bytes(b'unrelated')
        assert 'different mapper' in convert(dest,'build/large.gb',ok=False)
        assert (dest/'Game Boy/mapper.rbf').read_bytes()==b'unrelated'
        big[16384:]=prng.randbytes(len(big)-16384)
        (files/'huge.gb').write_bytes(big)
        assert 'after compression' in convert(dest,files/'huge.gb',ok=False)
    with tempfile.TemporaryDirectory() as d:
        root=Path(d)
        for kind,size in [(0,0),(1,2),(2,2),(3,2),(5,0),(6,0),(8,2),(9,1),(15,0),(16,3),(18,3),(19,3),(26,2),(27,4),(27,5)]:
            for flag in [0,192]:
                v=fix(bytearray(32768))
                v[0x143]=flag
                v[0x147]=kind
                v[0x149]=size
                (root/(f'case-{kind}-{size}-{flag}.gb')).write_bytes(fix(v))
        out=root/'results'
        assert '30 created' in convert(out,root)
        for f in root.glob('*.gb'):
            raw=f.read_bytes()
            check(out/('Game Boy Color' if raw[0x143] else 'Game Boy')/(f.stem+'.md'),raw)
    print('PASS converter')
tests()
