"""Run in repository root under Linux after building EDAPP. Supply private raw ROMs as arguments."""
import datetime as dt, os, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

def run(path):
    mode=path.suffix.lower()[1:]
    assert mode in ('gb','gbc')
    rom=path.read_bytes()
    app=Path('dist/MEGA/edapp',mode,'app.md').read_bytes()
    assert len(app)==16384
    env=dict(os.environ,ORIGINAL=str(path.resolve()),COLOR=str(int(mode=='gbc')),
             SDL_VIDEODRIVER='dummy',SDL_AUDIODRIVER='dummy')
    if rom[0x147] in (15,16):
        now=dt.datetime(2024,3,1,0,0,4)
        def wall(t):
            return bytes([t.second,t.minute,t.hour])+((t-dt.datetime(2000,1,1)).days).to_bytes(2,'little')
        tag=((sum(rom[0::2])*256+sum(rom[1::2]))&65535).to_bytes(2,'little')
        last=bytes([58,59,23,255,0])+wall(now-dt.timedelta(seconds=10))+tag+bytes([13,99])
        saved=bytes(16)+last+bytes([sum(last)&255,165])
        expect=bytes([8,0,0,0,1])+wall(now)+tag+bytes([13])
        env.update(CLOCK_CASE='midnight',MCU_TIME=now.strftime('%y%m%d%H%M%S'),SAVE_RECORD=saved.hex(),CLOCK_EXPECT=expect.hex())
    with tempfile.TemporaryDirectory() as tmp:
        md=Path(tmp)/'launch.md'
        md.write_bytes((app+rom)[:2097152].ljust(2097152,b'\xff'))
        cmd=['/usr/games/mame','genesis','-cart',str(md),'-video','soft','-window','-sound','none','-skip_gameinfo','-nothrottle','-autoboot_delay','0','-autoboot_script',str(Path('simulation/edapp.lua').resolve()),'-seconds_to_run','30','-noreadconfig']
        r=subprocess.run(cmd,cwd=tmp,capture_output=True,text=True,env=env,timeout=165)
        log=r.stdout+r.stderr
        print(path.name,log[:280],flush=True)
        return r.returncode==0 and 'PASS EDAPP' in log and 'error' not in log.lower() and ('CLOCK_CASE' not in env or 'PASS CLOCK' in log)
assert len(sys.argv)>1
with ThreadPoolExecutor(max_workers=3) as pool:
    results=list(pool.map(run,map(Path,sys.argv[1:])))
assert all(results)

