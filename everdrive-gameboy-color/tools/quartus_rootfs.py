#!/usr/bin/env python3
"""Provision a persistent, isolated Quartus 13.1 runtime for WSL/Linux.

The public raetro image includes Cyclone IV support. Keep its Debian libraries
with the old compiler: running this version against modern host glibc can hang.
Uses /opt/everboy-tools rather than volatile /tmp. No hardware is programmed.
"""
import json,subprocess,tarfile,shutil,argparse
from pathlib import Path
from prepare import ROOT

CACHE=Path('/opt/everboy-tools')
IMAGE='docker://ghcr.io/raetro/quartus:13.1'

def provision():
    image=CACHE/'image'; root=CACHE/'rootfs'
    marker=root/'.everboy-ready'
    if marker.exists():return root
    CACHE.mkdir(parents=True,exist_ok=True)
    image.mkdir(exist_ok=True);root.mkdir(exist_ok=True)
    subprocess.run(['skopeo','copy',IMAGE,'dir:'+str(image)],check=True)
    manifest=json.loads((image/'manifest.json').read_text())
    for layer in manifest['layers']:
        path=image/layer['digest'].split(':')[1]
        # Trusted OCI system image: absolute symlinks are intentional inside the
        # isolated runtime. Nothing from this tree is executed outside proot.
        with tarfile.open(path) as tar:tar.extractall(root,filter='fully_trusted')
    marker.write_text('raetro/quartus:13.1\n')
    (CACHE/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    return root

def build(browser=False,compressed=False,reference_boot=False,startup_reset=False,se=False):
    from prepare import prepare
    generated=prepare()
    (generated/'memory_quartus.sv').write_text((ROOT/'rtl/memory.sv').read_text().split('// Verilog-facing save-state')[0])
    root=provision()
    project=CACHE/'public-everdrive-gameboy-color'
    # Exclude generated C++ objects and Quartus's mutable databases; never modify
    # the user's installed Quartus or other WSL toolchains.
    shutil.copytree(ROOT,project,dirs_exist_ok=True,
                    ignore=shutil.ignore_patterns('db','incremental_db','obj_*','__pycache__','.git','dist','cart*.gbc'))
    output_name=('quartus-se' if se else 'quartus-browser-startup' if startup_reset else 'quartus-browser-reference' if reference_boot else
                 'quartus-browser-compressed' if compressed else 'quartus-browser' if browser else 'quartus')
    out=ROOT/'build'/output_name;out.mkdir(exist_ok=True)
    command=['proot','-R',str(root),'-b',str(project)+':/build','-w','/build/fpga',
             '/bin/bash','-c','export QUARTUS_ROOTDIR=/opt/intelFPGA/quartus QUARTUS_64BIT=1; '
             '/opt/intelFPGA/quartus/bin/quartus_sh --64bit --flow compile mega-pro']
    with (ROOT/'build/quartus-build.log').open('w') as log:
        result=subprocess.run(command,stdout=log,stderr=subprocess.STDOUT)
    source=project/'build'/output_name
    if source.exists():
        for p in source.iterdir():
            if p.is_file():shutil.copy2(p,out/p.name)
    # Preserve the image manifest alongside build evidence for reproducibility.
    shutil.copy2(CACHE/'manifest.json',ROOT/'build/quartus-image-manifest.json')
    if result.returncode:raise RuntimeError('Quartus failed: see build/quartus-build.log')
    print((ROOT/'build/quartus-build.log').read_text()[-2000:])

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--provision-only',action='store_true')
    p.add_argument('--browser',action='store_true')
    p.add_argument('--compressed',action='store_true')
    p.add_argument('--reference-boot',action='store_true')
    p.add_argument('--startup-reset',action='store_true')
    p.add_argument('--se',action='store_true')
    args=p.parse_args()
    if args.provision_only:print(provision())
    else:build(args.browser,args.compressed,args.reference_boot,args.startup_reset,args.se)
