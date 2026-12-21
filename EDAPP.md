# EverBoy 3.0 EDAPP • hardware test 1

For the Mega EverDrive Pro. This is a local test build. 2.3 Direct stays separate.
The menu selects the FPGA mapper and loads the raw cartridge after a 16 KiB launcher.
No PC converter, extra BIOS or 32X is required.

## Install

1. Back up the SD card, especially MEGA/gamedata and any existing MEGA/edapp/gb or gbc handlers. Use a spare test card if possible. The firmware's save isolation is unverified.
2. Extract the ZIP on your PC. Merge the supplied MEGA folder into the SD root, keeping the rest of your existing MEGA folder. Only these two folders are new.

       MEGA/edapp/gb/    app.md   config.txt   mapper.rbf
       MEGA/edapp/gbc/   app.md   config.txt   mapper.rbf

3. Put copies of your raw .gb and .gbc games together anywhere outside MEGA. Give test copies distinct names, different from existing .md games and valuable saves. Avoid folders with old mapper files. No ZIPs, conversions or saves are included.
4. Select the original .gb or .gbc in the normal EverDrive menu. Don't launch app.md. EDAPP requires OS support (Krikzz documents 4.08 or later). If the extensions aren't recognised check the two paths for an extra nested MEGA folder.
5. To roll back, remove just the two test handler folders and restore any previous handlers from backup. Keep your game data.

## What to test first

- A small .gb such as Tetris. Check picture, controls and sound. Next use an ordinary .gbc and then a full 4 MiB game such as Shantae or Donkey Kong Country.
- Save a different identifiable position in each of two uniquely named battery-backed test games with the same extension. Return to the EverDrive menu and launch the other after each save. Revisit both and check for independent saves. Repeat after a power cycle. Stop if progress vanishes or crosses between games. Do not import 2.3 saves yet.
- For Pokemon Gold or another MBC3 timer title, look for EVERDRIVE CLOCK. Set the in-game time if asked. Save, switch games, power off for a few minutes and reopen. Check both progress and elapsed time. LOCAL CLOCK ONLY means in-session time. Hold C during startup to skip the MCU clock query if it hangs.

## Controls

D-pad moves. B is handheld A, A is handheld B, C is Select and Start is Start.
Start + A pauses or resumes. Start + C cycles GB palettes or GBC shell colours.
X/Y/Z select previous/default/next. Mode toggles GBC frame counters. A+B+C+Start reloads.

## Limits and diagnostics

- Extension selects hardware. A dual-mode .gb runs in monochrome. Give a copy the .gbc extension for colour. Decide before saving, since a different name can mean a different save.
- Raw ROMs up to 4 MiB per system, subject to cartridge limits. For larger supported DMG games keep using Direct 2.3. ROM-only, MBC1/2/3/5 layouts only. Special hardware and vibration are unsupported.
- Only the header and transferred word count are checked. The interface does not give this build an independent file length. Use known-good unpadded dumps. The ROM byte sum is used to identify clock records.
- N1/N2 indicate a mismatched mapper, N3 indicates size, N4 requires .gbc, N5 indicates header or cartridge type, N6 indicates window failure. L3/L5 mean upload problems, L8/L9 mean battery or clock setup. Report the code, filename, game revision, firmware, console and last visible screen. Keep game data private.
- Configuration uses INC_MODE=0, EXE_MODE=1 and BRM_SIZE=6. The design assumes per-target saves, a full 256 KiB backup containing both byte lanes, and uninterrupted loading past 4 MiB. Those firmware behaviours still need console confirmation. The low lane carries game RAM, the high lane holds two 16-byte clock records.

## Validation and source

Both FPGA projects compiled with Quartus II 13.1 for Cyclone IV E with positive reported timing slack. Simulation checked the actual top-level ROM window and page registers for every 16-bit address of a 4 MiB game on both mappers. The handheld core was omitted from that address test.

68 raw inputs passed word-for-word launcher upload in MAME with mocked EverDrive registers, including seven 4 MiB games. Four timer inputs passed a simulated overnight clock restore. These checks end at core startup. They do not test gameplay, the physical menu or actual SD writes.

In the source archive follow docs/BUILD.md for the FPGA steps only. From everboy-direct-2.3 run python3 build_edapp.py under Linux with the m68k cross tools. The six SD files are written under dist/MEGA. The old Windows converter and build_hosts.py are for Direct only. For launcher tests run python3 simulation/edapp.py with your raw GB/GBC paths from the repository root under Linux with MAME installed.

Krikzz EDAPP reference https://github.com/krikzz/mega-ed-pub/tree/master/edapp
See CREDITS.md and LICENSES.txt for contributors and notices. GPL-3.0-or-later integration. Unofficial, AI-assisted project by Pezz 82.
