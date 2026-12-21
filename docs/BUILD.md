# Building EverBoy

[Home](../README.md) · [Source credits](../CREDITS.md) · [Framebuffer notes](../everboy-direct-2.3/README.md)

## Windows converter and distributable

On Windows with 64-bit .NET Framework 4.x and Python 3.12+, open PowerShell from the repository root. Use a fresh checkout to avoid old conversion outputs.

```powershell
Set-Location everboy-direct-2.3
.\Build.ps1
python test_converter.py
python package.py
```

The script compiles the WinForms app using Framework64's C# compiler and embeds both mapper bitstreams, four 68000 templates, artwork and sounds. The GUI and batch mode use the same converter. Tests create temporary synthetic inputs, exercise header checks, mixed ZIPs, size limits and save metadata. Packaging checks both emitted mappers against the FPGA outputs and writes `build/EverBoy-Windows.zip` with only the EXE, readme and licences. Keep assertions enabled.

The artwork is already rendered. To regenerate the banner and console illustrations run `python banner.py` with resvg-py and Windows fonts including Arial and Impact. The drawing code lives in `mk1.py`. The sound generator uses NumPy.

## FPGA and console launchers

The release projects live in `everdrive-gameboy` and `everdrive-gameboy-color`. Each has a checked-in Quartus project, RTL, upstream sources, integration scripts, assembly and C host fragments, and build summaries. The vendor tree describes upstream hardware. Only a subset is enabled. Use the checked-in project settings for the Pro. No JTAG programming is necessary.

For the complete build use an isolated Ubuntu/WSL environment, Python 3.12+, GNU m68k cross tools and Quartus II 13.1 with Cyclone IV E support. The optional wrapper uses skopeo and proot, downloads a third-party Raetro image and extracts it as trusted input. Review it before running, use a disposable environment with several GB free and give the build user write access to `/opt/everboy-tools`. Do not run the compilation as root. Run serially from the repo root.

```sh
sudo apt-get install skopeo proot gcc-m68k-linux-gnu binutils-m68k-linux-gnu verilator python3-numpy python3-pil
sudo install -d -o "$(id -un)" -g "$(id -gn)" /opt/everboy-tools
(cd everdrive-gameboy && python3 tools/quartus_rootfs.py --se)
(cd everdrive-gameboy-color && python3 tools/quartus_rootfs.py --se)
(cd everboy-direct-2.3 && python3 build_hosts.py)
```

To rebuild only the 68000 launchers, skip the two Quartus commands and use the supplied mapper outputs. Check each `build/quartus-se/mega-pro.fit.summary` and `mega-pro.sta.summary` before distributing a new mapper. `build_hosts.py` compiles the two systems with and without RTC, checks their lengths and copies the matching mapper outputs into `res`. Rebuild the Windows app afterwards. The identical mapper files under `res` and `build/quartus-se` are intentional.

## Colour regression

From `everboy-direct-2.3` with Verilator 5, GNU make, g++ and NumPy installed, run the [scene and framebuffer tests](../everboy-direct-2.3/README.md). Start with `mkdir -p build`. The default synthetic sequence includes an intentional overflow. It checks the frame handoff, palette contents, indices, bezel reservations and page alternation. [Longer development measurements](../everboy-direct-2.3/Colour-tests.md) used private captures.

## Replaying pixels

The [gallery](GALLERY.md) uses a framebuffer replay, not a complete Mega Drive emulator. Supply 240 sequential 160 × 144 frames in raster order as little-endian 16-bit words without headers. Use shade indices 0–3 on GB, or R in bits 0–4, G in 5–9 and B in 10–14 on GBC. The harness feeds pixel, LCD mode and host handshake signals into Verilator. Commercial input streams are excluded.

From the repository root, with a local `input.raw` for GBC, run the following.

```sh
verilator -Wno-fatal -O3 -j 4 --cc --exe --build everdrive-gameboy-color/rtl/gb_framebuffer.sv simulation/replay.cpp -CFLAGS "-DCOLOR"
obj_dir/Vgb_framebuffer < input.raw > output.raw
python3 simulation/render.py gbc output.raw 204 frame.png
```

For GB, use `everdrive-gameboy/rtl/gb_framebuffer.sv`, omit `-CFLAGS "-DCOLOR"`, use a fresh build directory and pass `gb` to the decoder. Each invocation renders one frame using the default shell or LCD colours. The decoder checks the colour mapper's page references and uses the same art generators as the launcher. It doesn't model analog output, physical cartridge timing or the SD save cycle.
