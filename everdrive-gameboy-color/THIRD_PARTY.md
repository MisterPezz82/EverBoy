# Sources and notices

## Game Boy core

Source: https://github.com/MiSTer-devel/Gameboy_MiSTer

The base snapshot revision is recorded in `vendor/gameboy-revision.json`. Hardware source is under `vendor/gameboy/rtl`, with its original copyright and licensing headers. The Game Boy integration is GPL-3.0-or-later; T80 CPU sources carry permissive notices reproduced in those files.

`tools/prepare.py` derives the integration without editing the snapshot. It removes the save-state engine, cheats and extra-sprite feature, routes full banked WRAM to external SRAM, supplies explicit RAM port defaults, uses the bundled CGB boot ROM, fixes a stale video save-state reset width, and applies two tool-compatibility edits. Generated source remains available under `build/generated` after building.

## SameBoy boot ROM

Copyright (c) 2015–2023 Lior Halphon, MIT license.

The full MIT notice and assembly source are preserved in `vendor/gameboy/BootROMs/src/cgb_boot.asm`. The corresponding binary is in `vendor/gameboy/BootROMs/bin/cgb_boot.bin`. The hardware ROM contents are generated from that binary.

## EverDrive board reference

Source: https://github.com/krikzz/mega-ed-pub

Revision: `vendor/everdrive-revision.json`. The pin project and simple-mapper board interface are preserved under `vendor/everdrive-reference`. Quartus-generated project headers retain Altera's tool notices. These references establish the board interface; the new mapper does not include the proprietary EverDrive OS.

The public tree omits unused upstream images and boot variants. The open-source colour bootstrap uses blank.rle with zeroed pixel data in place of the splash wordmark. Fast boot remains enabled.

## Build tools

The SD browser uses the EverDrive MCU transport from Krikzz's [Mega-RV engine](https://github.com/krikzz/mega-rv/tree/221dbbd2a4a795e8d48e20d11f3e1b8a0f148a4d/engine). The adapted file protocol driver, upstream SPI FIFO and MIT notice are included in `vendor/mega-rv`.

The isolated Quartus environment is the public `ghcr.io/raetro/quartus:13.1` image from https://github.com/raetro/sdk-docker-fpga . The exact image manifest used for a build is saved with its build reports. Tool installers and container layers are not included in the source release.
