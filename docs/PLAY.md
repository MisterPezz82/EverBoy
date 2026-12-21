# Playing EverBoy

[Home](../README.md) · [Download for Windows](https://github.com/MisterPezz82/EverBoy/releases/latest/download/EverBoy-Windows.zip)

## First run

1. You'll need a Mega Drive or Genesis, a **Mega EverDrive Pro** with a working SD card and [official firmware](https://krikzz.com/pub/support/mega-everdrive/pro-series/firmware/), and a three- or six-button controller. Other cartridges are untested. Back up saves first.
2. Extract the Windows ZIP somewhere writable and run **EverBoy Direct.exe**. The app uses .NET Framework 4.x. It's unsigned and can also be [built from source](BUILD.md). No extra BIOS, 32X or development tools needed to play.
3. Choose an empty **Parent folder** outside your ROM library. The default is `EverBoy MD` beside the app. Keep your own original cartridge dumps. Each conversion contains the game data, so keep those files private too.
4. Use **Choose files** or **Convert folder**, or drop files or folders onto the window. Conversion starts immediately. Subfolders and ZIPs containing GB or GBC files work too. Try one of each before feeding it the entire loft. **Sound** remembers your preference.
5. Read the results. The cartridge header decides the system. Dual-mode games go to Color even with a `.gb` extension. Matching outputs count as existing, conflicting names get suffixes and conflicting mappers stay untouched. A successful batch can include skipped games. Reports include full paths, so redact those before sharing.
6. Copy the generated folders intact to the SD card. Each appears when you convert a matching game. Example layout below.

```text
EverBoy MD/
├── Game Boy/
│   ├── mapper.rbf
│   ├── My Puzzle Game.md
│   └── My Other Game.md
└── Game Boy Color/
    ├── mapper.rbf
    └── My Colour Game.md
```

7. Eject the card safely, insert it with the console off, boot and open a **.md** file in the regular EverDrive menu. Wait for upload. Larger or compressed games can take longer.

**One mapper per folder.** Same name, different contents. If you split your collection into more folders, put the matching mapper beside the games in each one. Never merge the two systems. The app stays on your PC.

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

**Treat both as experimental.** The results show SRAM size for supported battery games. “Session only” means no persistent save is requested. No save states. Keep filenames unique and stable.

Save in-game using disposable progress. Wait for the write to finish, return to the EverDrive menu, start a different game, then reopen the first. Check again after a normal power cycle. Reload alone cannot test firmware backup and restore. Keep backups separate.

MBC3 timer cartridges (types 0F and 10) request the EverDrive calendar once after upload. **EVERDRIVE CLOCK** means it replied. Set local time and weekday if prompted. The game keeps its own day counter and time. A saved clock record and a fresh hardware reading let EverBoy account for time away. Check after switching games and powering down.

**LOCAL CLOCK ONLY** means the read failed or was skipped. Time runs in-session, including while paused, but elapsed time powered off cannot be recovered from that reading. Hold **C** through loading to skip the request if a timer game stalls.

## Troubleshooting

| Symptom | Try this |
|---|---|
| Black screen or hang | Confirm your cartridge is a Pro. Convert a known-good dump to an empty destination and copy that whole system folder again. Check firmware. |
| Different mapper | Start in a fresh folder. Check the system before replacing any files. |
| L7 / L8 / L9 | L7 means inconsistent SRAM header. Reconvert the original. L8 means backup memory failed to enable. Check the mapper. L9 means RTC initialisation failed. Check the mapper and try holding C during loading. C retries at the error screen. |
| Skipped ROM | Check the report for length, header checksum, cartridge type, RAM or compression limits. Renaming the extension won't fix those. |
| Uneven GBC scrolling | Tap Mode or pause with Start + A, release both, tap B and resume. Give it a few seconds. Left counts handheld LCD frames, right counts displayed page flips. On 60 Hz aim for roughly 59–60 each. A sustained gap suggests missed transfers. The counts include unchanged pictures. |
| Tile changes shade | See [the colour diary](DIARY.md). Report a repeatable scene and movement, ideally with a photo. |

ROM-only, MBC1, MBC2, MBC3 and MBC5 are recognised. GB has an 8 MiB expanded ceiling and a 2 MiB package ceiling. GBC has 4 MiB for each. Cartridge-specific limits apply. Launcher and bank records take space, so some full-size games cannot compress enough. Some GBC rumble layouts work with vibration disabled. Assume special accessories, link play and other MiSTer extras are unavailable.

## Batch conversion in PowerShell

```powershell
& '.\EverBoy Direct.exe' --batch 'D:\EverBoy MD' 'D:\My ROMs' | Out-Host
```

Destination first, then input. Exit 0 means at least one usable result, 1 means none, 2 means the job couldn't run. Always read the skipped count.
