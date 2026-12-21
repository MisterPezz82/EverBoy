![EverBoy Direct](everboy-direct-2.3/res/banner.png)

# EverBoy

**Play your Game Boy and Game Boy Color games on a Mega Drive or Genesis with a Mega EverDrive Pro.** No 32X, separate BIOS or soldering. You will need a Windows PC for the converter and a fairly high tolerance for my choice of sound effects.

**[Download EverBoy for Windows](https://github.com/MisterPezz82/EverBoy/releases/latest/download/EverBoy-Windows.zip)** · [Setup & controls](docs/PLAY.md) · [Pezz's development diary](docs/DIARY.md) · [Build it](docs/BUILD.md) · [Credits](CREDITS.md)

This is the **first public release**. The build says 2.3 because you missed an awful lot of me photographing a black telly. You're welcome.

| Super Mario Land · Game Boy | Donkey Kong Country · Game Boy Color |
|:--:|:--:|
| ![Mario on the first level inside the olive LCD bezel](docs/screens/land.png) | ![Donkey Kong on a jungle platform inside the blue bezel](docs/screens/dkc.png) |
| **Tetris · Game Boy** | **Super Mario Bros. Deluxe · Game Boy Color** |
| ![Falling blocks on the DMG display](docs/screens/tetris.png) | ![Mario and a pipe on the colour display](docs/screens/deluxe.png) |

[See the full gallery and how these were made](docs/GALLERY.md). These are **simulation screenshots**. Recorded game pixels went through the EverBoy framebuffer RTL in Verilator, then a software decoder applied the launcher's bezel and palette. No CRT filter or console capture. No games included.

## From download to sofa

1. Extract the Windows ZIP to a writable folder. Run **EverBoy Direct.exe**.
2. Choose an empty parent folder. Drop in your own `.gb`, `.gbc` or ZIP files, or select a folder. Conversion starts immediately.
3. Copy the resulting **Game Boy** and **Game Boy Color** folders intact to the SD card. Each gets its own `mapper.rbf` when you convert a game for it. **Keep the two folders separate.**
4. Open a converted `.md` file from the normal EverDrive menu. **B** is handheld A, **A** is B, **C** is Select. Try **Start + C** to change LCD palette or shell colour.

The ZIP includes the converter and both FPGA mappers, embedded in the EXE. You don't need to download the source or put anything in MEGA's system folders. The press animation is optional viewing. Sadly I have already watched it considerably more than I have played some of the games.

## Before you trust it with your Pokémon

**Experimental.** Back up saves and start with disposable progress. Test saving, switching games and powering off before you commit to a long playthrough. Battery backup and clock persistence depend on the cartridge and firmware. Colour approximations and missed frames are still possible. Development focused on 60 Hz. [Known limits and troubleshooting](docs/PLAY.md#troubleshooting).

Development builds ran on real hardware. The public colour mapper was rebuilt with blank startup artwork in the open-source bootstrap. That final build still needs a console retest. [Please report what works or breaks](https://github.com/MisterPezz82/EverBoy/issues) with console, region, firmware, game revision and reproduction steps. Leave ROMs, conversions, saves and personal paths out of reports.

## A word about the AI slop

Yes. Loads. I used ChatGPT and Codex throughout for code, HDL, the converter, graphics, experiments, debugging and writing this very page. Even the bit where I admit it. I supplied the idea, the hardware testing, the decisions, the photos and an apparently endless supply of “still black”. Please judge the thing by what it does on your telly and have a look at the source.

The hard work that made this possible started long before I turned up. **Till Harbaum, the MiST and MiSTer Game Boy developers, Krikzz, the SameBoy and T80 contributors** and many others deserve the credit. [Full acknowledgements, upstream revisions and licences](CREDITS.md).

Unofficial hobby project by **Pezz 82**. No affiliation with or endorsement by the hardware makers, game publishers or upstream projects. The software is GPL-3.0-or-later with third-party notices as detailed in the credits. Game screenshots are excluded from that licence.

