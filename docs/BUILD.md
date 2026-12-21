# Building EverBoy

[Home](../README.md) Â· [Source credits](../CREDITS.md) Â· [Framebuffer notes](../everboy-direct-2.3/README.md)

## Native EDAPP build

For 3.0 use `build_edapp.py`. The historical converter directory name is retained because it also contains the shared 68000 and bezel sources. For the original Windows converter use the [v2.3 tree and build guide](https://github.com/MisterPezz82/EverBoy/blob/v2.3/docs/BUILD.md).

## FPGA and console launchers

The release projects live in `everdrive-gameboy` and `everdrive-gameboy-color`. Each has a checked-in Quartus project, RTL, upstream sources, integration scripts, assembly and C host fragments, and build summaries. The vendor tree describes upstream hardware. Only a subset is enabled. Use the checked-in project settings for the Pro. No JTAG programming is necessary.

For the complete build use an isolated Ubuntu/WSL environment, Python 3.12+, GNU m68k cross tools and Quartus II 13.1 with Cyclone IV E support. The optional wrapper uses skopeo and proot, downloads a third-party Raetro image and extracts it as trusted input. Review it before running, use a disposable environment with several GB free and give the build user write access to `/opt/everboy-tools`. Do not run the compilation as root. Run serially from the repo root.

```sh
sudo apt-get install skopeo proot gcc-m68k-linux-gnu binutils-m68k-linux-gnu verilator python3-numpy python3-pil
sudo install -d -o "$(id -un)" -g "$(id -gn)" /opt/everboy-tools
(cd everdrive-gameboy && python3 tools/quartus_rootfs.py --se)
(cd everdrive-gameboy-color && python3 tools/quartus_rootfs.py --se)
(cd everboy-direct-2.3 && python3 build_edapp.py)
```

To rebuild only the 68000 launchers, skip the two Quartus commands and use the supplied mapper outputs. Check each `build/quartus-se/mega-pro.fit.summary` and `mega-pro.sta.summary` before distributing a new mapper. `build_edapp.py` builds the two 16 KiB launchers and copies each matching mapper and configuration into `dist/MEGA/edapp/gb` or `gbc`. Run `python3 package_edapp.py` from the repository root to make the SD ZIP. The older `res` files are for Direct only.

## Native loader regression

With MAME at `/usr/games/mame` and Icarus Verilog installed, run from the repository root. Substitute your own local dump paths. These tests never write to the SD card.

```sh
python3 simulation/edapp.py "/path/to/game.gb" "/path/to/game.gbc"
for d in everdrive-gameboy everdrive-gameboy-color; do
  iverilog -g2012 -i -DEVERBOY_SE -DEVERBOY_BROWSER -DEVERBOY_REFERENCE_BOOT -DEVERBOY_STARTUP_RESET -DMEGA_L1_16 -s tb_edapp -o dist/window "$d"/rtl/top.sv "$d"/rtl/everboy_mapper.sv simulation/tb_edapp.sv
  vvp dist/window
done
```

The first test executes the 68000 launcher against mock registers and compares each uploaded word. The second checks physical source addresses, page readback and lockout, omitting the handheld core. [What the tests cover](../EDAPP.md).

## Colour regression

From `everboy-direct-2.3` with Verilator 5, GNU make, g++ and NumPy installed, run the [scene and framebuffer tests](../everboy-direct-2.3/README.md). Start with `mkdir -p build`. The default synthetic sequence includes an intentional overflow. It checks the frame handoff, palette contents, indices, bezel reservations and page alternation. [Longer development measurements](../everboy-direct-2.3/Colour-tests.md) used private captures.

## Replaying pixels

The [gallery](GALLERY.md) uses a framebuffer replay, not a complete Mega Drive emulator. Supply 240 sequential 160 Ã— 144 frames in raster order as little-endian 16-bit words without headers. Use shade indices 0â€“3 on GB, or R in bits 0â€“4, G in 5â€“9 and B in 10â€“14 on GBC. The harness feeds pixel, LCD mode and host handshake signals into Verilator. Commercial input streams are excluded.

From the repository root, with a local `input.raw` for GBC, run the following.

```sh
verilator -Wno-fatal -O3 -j 4 --cc --exe --build everdrive-gameboy-color/rtl/gb_framebuffer.sv simulation/replay.cpp -CFLAGS "-DCOLOR"
obj_dir/Vgb_framebuffer < input.raw > output.raw
python3 simulation/render.py gbc output.raw 204 frame.png
```

For GB, use `everdrive-gameboy/rtl/gb_framebuffer.sv`, omit `-CFLAGS "-DCOLOR"`, use a fresh build directory and pass `gb` to the decoder. Each invocation renders one frame using the default shell or LCD colours. The decoder checks the colour mapper's page references and uses the same art generators as the launcher. It doesn't model analog output, physical cartridge timing or the SD save cycle.
