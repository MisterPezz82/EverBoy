# EverBoy 3.0 • Mega EverDrive Pro

## Installation

1. Back up your SD card, particularly MEGA/gamedata and existing gb or gbc handlers. Use an EDAPP-capable OS (Krikzz documents 4.08 or later).
2. Merge the supplied MEGA folder into the SD card root. Keep the existing system files. Each folder below must contain its own app.md, config.txt and mapper.rbf.

       MEGA/edapp/gb/
       MEGA/edapp/gbc/

3. Put your own unzipped .gb and .gbc files in a games folder outside MEGA. Both systems can share that folder. Launch a game directly from the EverDrive menu. Don't launch app.md. No PC converter or extra BIOS required.
4. To uninstall, remove only the two new handler folders and restore any previous handlers. Keep your game data.

## Controls

B is handheld A, A is B, C is Select. Start + A pauses or resumes. Start + C cycles GB palettes or GBC shells. X/Y/Z select previous/default/next. Mode toggles GBC frame counters. A+B+C+Start reloads and discards unsaved progress.

## Saves and RTC

Use in-game saves. Test disposable progress by switching games and power cycling before relying on it. Keep filenames unique and stable. For MBC3 timer games the launcher reads the EverDrive clock once. Set the in-game time and weekday when prompted. LOCAL CLOCK ONLY means time runs in-session. Hold C through loading to skip the clock query if needed.

## Limits and testing

Raw games up to 4 MiB, subject to cartridge type and RAM layout. The extension chooses the core. Use .gbc for colour-capable games you want in colour. The header supplies the expected length. Use clean dumps. Some scenes can still show colour shifts or dropped frames.

Super Mario Land played, Link’s Awakening saved and Pokémon Gold's clock worked on console. Donkey Kong Country and Shantae both ran at 4 MiB. Other hardware and firmware combinations may differ.

Both mappers compiled with positive reported timing slack. Simulation checked all 2,097,152 source word addresses per mapper. MAME verified 68 launcher uploads including seven 4 MiB games and four simulated midnight clock restores. These tests stop at core startup.

INC_MODE=0 appends the raw game to the 16 KiB launcher. EXE_MODE=1 enables recent games. BRM_SIZE=6 requests 256 KiB of backup. The low byte lane holds game RAM and the high lane holds clock records. The full backup capacity and isolation between every game and firmware combination have not been verified.

Setup, troubleshooting and corresponding source
https://github.com/MisterPezz82/EverBoy/tree/v3.0

Thanks to Krikzz, the MiST and MiSTer Game Boy developers, SameBoy and T80 contributors. Unofficial project by Pezz 82 with extensive AI assistance. See the credits and licences. No games are bundled.
