"""Build the public ZIP from a strict allowlist. Run after Build.ps1."""
from hashlib import sha256
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).resolve().parent
app = root / 'app'
exe = app / 'EverBoy Direct.exe'
destination = root / 'build' / 'EverBoy-Windows.zip'
destination.parent.mkdir(exist_ok=True)
with TemporaryDirectory() as tmp:
    folder = Path(tmp)
    inputs = []
    for name, flag in [('mono', 0), ('colour', 192)]:
        data = bytearray(32768)
        data[0x143] = flag
        data[0x14d] = (-sum(data[0x134:0x14d])-25) & 255
        path = folder / (name + '.gb')
        path.write_bytes(data)
        inputs.append(path)
    subprocess.run([exe, '--batch', folder/'out', *inputs], check=True)
    for system, mode, tree in [('Game Boy','gb','everdrive-gameboy'),
                               ('Game Boy Color','gbc','everdrive-gameboy-color')]:
        output = folder / 'out' / system
        assert len(list(output.glob('*.md'))) == 1
        mapper = (output/'mapper.rbf').read_bytes()
        assert mapper == (root/'res'/(mode+'.rbf')).read_bytes()
        assert mapper == (root.parent/tree/'build/quartus-se/mega-pro.rbf').read_bytes()
with ZipFile(destination, 'w', ZIP_DEFLATED) as z:
    for file in [exe, app/'Read me.txt', app/'LICENSES.txt']:
        z.write(file, 'EverBoy Direct/'+file.name)
with ZipFile(destination) as z:
    assert z.testzip() is None and len(z.namelist()) == 3
print(sha256(destination.read_bytes()).hexdigest(), destination.name)
