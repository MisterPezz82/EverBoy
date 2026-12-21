"""Package the native release from an explicit allowlist after build_edapp.py."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).resolve().parent
dist = root / 'dist'
members = {'Read me.txt': root/'EDAPP.md', 'CREDITS.md': root/'CREDITS.md',
           'LICENSES.txt': root/'everboy-direct-2.3/app/LICENSES.txt'}
for system, project in [('gb','everdrive-gameboy'), ('gbc','everdrive-gameboy-color')]:
    handler = dist/'MEGA/edapp'/system
    data = (handler/'app.md').read_bytes()
    assert len(data) == 16384 and int.from_bytes(data[420:424],'big') == 16383
    assert (sum(data[512::2])*256 + sum(data[513::2])) % 65536 == int.from_bytes(data[398:400],'big')
    assert (handler/'mapper.rbf').read_bytes() == (root/project/'build/quartus-se/mega-pro.rbf').read_bytes()
    assert (handler/'config.txt').read_text().splitlines() == ['INC_MODE=0','EXE_MODE=1','BRM_SIZE=6']
    for name in ('app.md','config.txt','mapper.rbf'):
        members[f'MEGA/edapp/{system}/{name}'] = handler/name
dest = dist/'EverBoy-3.0.zip'
with ZipFile(dest,'w',ZIP_DEFLATED) as z:
    for name, path in members.items():
        z.write(path, name)
with ZipFile(dest) as z:
    assert not z.testzip() and len(z.namelist()) == 9
    assert all(z.read(n) == p.read_bytes() for n,p in members.items())
print(sha256(dest.read_bytes()).hexdigest(), dest.name)
