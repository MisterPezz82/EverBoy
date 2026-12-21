"""Decode one Verilator replay frame with the launcher's actual default bezel."""
from pathlib import Path
import os, sys
import numpy as np
from PIL import Image

def render(stream, frame, colour):
    data = np.fromfile(stream, '<u2').reshape(240, 6208 if colour else 5760)
    import bezel
    if colour:
        import color_art
        pages = np.zeros((2, 360, 16), dtype=np.uint16)
        for i, row in enumerate(data[:frame+1]):
            patterns = row[:5760].reshape(360, 16)
            attr = row[5760:6120]
            page = pages[i % 2]
            page[attr < 32768] = patterns[attr < 32768]
            assert np.array_equal(page[attr & 8191], patterns)
        bank = ((attr >> 13) & 3)[:,None] * 16
        palette = row[6144:].copy()
        palette[0] = 0xea2
        border = palette
    else:
        patterns = data[frame].reshape(360, 16)
        bank = 0
        palette = np.array([0, 0x4ca, 0x2a8, 0x462, 0x220])
        border = np.array([bezel.md(c) for c in bezel.colors])
    pixels = ((patterns[:,:,None] >> [12,8,4,0]) & 15).reshape(360,64)
    assert pixels.min() > 0
    indices = (bank + pixels).reshape(18,20,8,8).transpose(0,2,1,3).reshape(144,160)
    screen = border[np.array(bezel.canvas)]
    screen[40:184,80:240] = palette[indices]
    rgb = (((screen[:,:,None] >> [1,5,9]) & 7)*255+3)//7
    return Image.fromarray(rgb.astype('uint8'))

if __name__ == '__main__':
    _, mode, source, index, target = sys.argv
    assert mode in ('gb','gbc') and 0 <= int(index) < 240
    source, target = Path(source).resolve(), Path(target).resolve()
    os.chdir(Path(__file__).resolve().parents[1]/'everboy-direct-2.3')
    sys.path.insert(0, os.getcwd())
    render(source, int(index), mode == 'gbc').resize((960,672),Image.Resampling.NEAREST).save(target)

