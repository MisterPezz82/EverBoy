# EverBoy 3.0

**Play Game Boy and Game Boy Color games straight from the Mega EverDrive Pro menu on your Mega Drive or Genesis.** Copy your own `.gb` and `.gbc` files onto the SD card and open a game from the menu. No converter, 32X or separate BIOS required.

**[Download EverBoy 3.0 for SD card](https://github.com/MisterPezz82/EverBoy/releases/download/v3.0/EverBoy-3.0.zip)** · [Setup & controls](docs/PLAY.md) · [Pezz's diary](docs/DIARY.md) · [Build guide](docs/BUILD.md) · [Credits](CREDITS.md)

I spent ages making a Windows app that smashes a Game Boy cartridge into a Mega Drive. Then Krikzz told me how to make the whole thing unnecessary. Cheers, mate.

| Super Mario Land · Game Boy | Donkey Kong Country · Game Boy Color |
|:--:|:--:|
| ![Mario on the first level inside the olive LCD bezel](docs/screens/land.png) | ![Donkey Kong on a jungle platform inside the blue bezel](docs/screens/dkc.png) |
| **Tetris · Game Boy** | **Super Mario Bros. Deluxe · Game Boy Color** |
| ![Falling blocks on the DMG display](docs/screens/tetris.png) | ![Mario and a pipe on the colour display](docs/screens/deluxe.png) |

[See the full gallery and how these were made](docs/GALLERY.md). These are **simulation screenshots**. Recorded game pixels went through the EverBoy framebuffer RTL in Verilator, then a software decoder applied the launcher's bezel and palette. No CRT filter or console capture. No games included.

## From download to sofa

1. Back up your SD card, especially `MEGA/gamedata` and any existing `gb` or `gbc` handlers.
2. Extract **EverBoy-3.0.zip**. Merge its `MEGA` folder into the root of the SD card. Keep the existing system files. You should end up with `MEGA/edapp/gb/app.md` and `MEGA/edapp/gbc/app.md`, each beside its own `mapper.rbf` and `config.txt`.
3. Copy unzipped games to a normal games folder. Both formats can live together. Launch the **game** in the EverDrive menu. Leave the two `app.md` files in their system folders.
4. **B** is handheld A, **A** is B, **C** is Select. **Start + C** changes the GB palette or GBC case colour.

## What actually ran on the telly?

| On a real Mega Drive and Mega EverDrive Pro | Result reported |
|---|---|
| Super Mario Land | Played from a raw GB file |
| Link’s Awakening | In-game save worked |
| Pokémon Gold | Loaded and the clock worked |
| Donkey Kong Country and Shantae | Both 4 MiB games ran |

The launcher also passed 68 simulated uploads. That's a transfer test, not a 68-game compatibility list. [Test details](EDAPP.md). Check your saves before trusting a long playthrough. Colour approximation and frame drops are still possible, and development focused on 60 Hz.

[Report a problem](https://github.com/MisterPezz82/EverBoy/issues) with the console model, region, firmware, game revision, file extension and steps to reproduce. Please leave ROMs, saves and personal paths out of reports.

## A word about the AI slop

Yes. Loads. I used ChatGPT and Codex throughout for code, HDL, the converter, graphics, experiments, debugging and writing this very page. Even the bit where I admit it. I supplied the idea, the hardware testing, the decisions, the photos and an apparently endless supply of “still black”. Please judge the thing by what it does on your telly and have a look at the source.

The hard work that made this possible started long before I turned up. **Till Harbaum, the MiST and MiSTer Game Boy developers, Krikzz, the SameBoy and T80 contributors** and many others deserve the credit. [Full acknowledgements, upstream revisions and licences](CREDITS.md).

Unofficial hobby project by **Pezz 82**. No affiliation with or endorsement by the hardware makers, game publishers or upstream projects. The software is GPL-3.0-or-later with third-party notices as detailed in the credits. Game screenshots are excluded from that licence.
