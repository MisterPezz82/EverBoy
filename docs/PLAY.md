# Playing EverBoy 3.0

[Home](../README.md) · [Download the SD package](https://github.com/MisterPezz82/EverBoy/releases/download/v3.0/EverBoy-3.0.zip)

## First run

1. Use a Mega Drive or Genesis, a three- or six-button controller and a **Mega EverDrive Pro** with a working SD card. [Krikzz documents EDAPP support from OS 4.08](https://github.com/krikzz/mega-ed-pub/tree/master/edapp). Use compatible [official firmware](https://krikzz.com/pub/support/mega-everdrive/pro-series/firmware/).
2. Back up the card, especially `MEGA/gamedata` and any existing `MEGA/edapp/gb` and `gbc` folders. Extract the release ZIP. Merge the supplied `MEGA` folder into the root. If your file manager would replace the entire folder, copy just `gb` and `gbc` into the existing `MEGA/edapp` instead. Leave NES and other applications alone.
3. Put your own clean, uncompressed cartridge dumps in a normal games folder outside `MEGA`. A working layout looks like this.

```text
SD card/
├── MEGA/
│   └── edapp/
│       ├── gb/
│       │   ├── app.md
│       │   ├── config.txt
│       │   └── mapper.rbf
│       └── gbc/
│           ├── app.md
│           ├── config.txt
│           └── mapper.rbf
└── Games/
    ├── My Puzzle Game.gb
    └── My Colour Game.gbc
```

4. Eject safely, insert the card with power off, then open the raw game from the normal EverDrive menu. The system directory may be hidden. That's fine. The menu calls the right app for you. Larger games can take a few seconds.
5. Extension determines hardware. A dual-mode game with `.gb` runs in monochrome. For colour, give a copy the `.gbc` extension before you start playing. A new name may mean a new save. Renaming a monochrome cartridge won't add colour graphics.

To uninstall, remove only the two EverBoy handler folders and restore any previous handlers. Keep your game data.

## Pad

| Mega Drive | Effect |
|---|---|
| D-pad | Move |
| B / A | Game Boy A / B respectively |
| C / Start | Select / Start |
| Start + A | Pause or resume EverBoy |
| Start + C | Next LCD palette on GB or shell colour on GBC |
| X / Y / Z | Previous / default / next palette or shell on a six-button pad |
| A + B + C + Start | Reload. Unsaved progress is lost |
| Mode | Toggle GBC frame counters on a six-button pad |

Start + B passes through. GB offers olive, grey, cool blue, mint, amber and lavender. GBC offers blue, grape, berry, kiwi, yellow and teal cases. Game colours are automatic on GBC. Reload restores defaults. The battery lamp is decorative. I have finally invented a battery that lasts forever.

## Saves and time

Link’s Awakening saves and the Pokémon Gold clock worked in console testing. Use the game's own save facility. There are no save states. Use distinct, stable filenames. Check a disposable save by returning to the menu, starting another game, reopening the first and testing again after a power cycle. Keep backups. Save isolation across all titles and firmware versions hasn't been established.

MBC3 timer cartridges (types 0F and 10) request the EverDrive calendar once after upload. **EVERDRIVE CLOCK** means it replied. Set local time and weekday if prompted. The game keeps its own day counter and time. A saved clock record and a fresh hardware reading let EverBoy account for time away. Check after switching games and powering down.

**LOCAL CLOCK ONLY** means the read failed or was skipped. Time runs in-session, including while paused, but elapsed time powered off cannot be recovered from that reading. Hold **C** through loading to skip the request if a timer game stalls.

## Troubleshooting

| Symptom | Try this |
|---|---|
| File not recognised | Check EDAPP firmware support, the extension, and for an accidental MEGA/MEGA folder. Unzip the game. |
| Black screen or N1/N2 | Confirm your cart is a Pro. Recopy both complete handler folders from the release. Try a small known-good game outside any old mapper folder. |
| N3 / N4 / N5 | Check size, extension and cartridge header respectively. Use .gbc for a colour-only game. |
| N6 / L3 / L5 | Page selection, memory clear or upload failed. Check handlers and try a smaller clean game. |
| L8 / L9 | Battery or clock setup failed. Check the installed files. Hold C during startup to skip the clock query. C retries at the error screen. |
| Uneven GBC scrolling | Tap Mode or pause with Start + A, release both, tap B and resume. Give it a few seconds. Left counts handheld LCD frames, right counts displayed page flips. On 60 Hz aim for roughly 59–60 each. A sustained gap suggests missed transfers. The counts include unchanged pictures. |
| Tile changes shade | See [the colour diary](DIARY.md). Report a repeatable scene and movement, ideally with a photo. |

Raw ROMs up to 4 MiB are supported on either system, subject to ROM-only, MBC1, MBC2, MBC3 and MBC5 cartridge limits. Selected GBC rumble layouts work without vibration. Special accessories and link play are unsupported. The launcher relies on the header for length, so use verified dumps.
