# The small screen on the big screen

[Home](../README.md) · [Colour and frame transfer diary](DIARY.md) · [Replay method](BUILD.md#replaying-pixels)

Each image is frame 204 (zero-based) of a 240-frame replay. The inputs came from emulated games. Verilator ran the release framebuffer RTL, then a software decoder reconstructed the VDP patterns and applied the launcher's actual default bezel artwork. Each 320 × 224 output is enlarged 3× with nearest-neighbour scaling. This tests the display path. It cannot prove cartridge compatibility, console frame rate or CRT colour.

## Game Boy

| Super Mario Land | Tetris |
|---|---|
| ![Mario beneath clouds in World 1-1](screens/land.png) | ![Tetris level zero with the next piece on the right](screens/tetris.png) |

## Game Boy Color

| Donkey Kong Country | Super Mario Bros. Deluxe |
|---|---|
| ![Donkey Kong on the jungle floor](screens/dkc.png) | ![Mario beside a pipe](screens/deluxe.png) |
| **Pokémon Puzzle Challenge** | **Metal Gear Solid** |
| ![Puzzle Challenge title screen](screens/puzzle.png) | ![Campbell and Snake in the opening briefing](screens/metal.png) |

### Shantae

![Shantae framebuffer replay](screens/shantae.png)

Game imagery belongs to the respective rights holders. No game data files are included.
