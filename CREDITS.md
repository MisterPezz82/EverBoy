# Credit where it's due

EverBoy is a port and integration built on other people's work. If I ever accidentally give the impression I sat down and designed a Game Boy CPU, please refer me back to this page.

## The handheld

- **Till Harbaum** and [Gameboy for MiST](https://github.com/mist-devel/gameboy) for the original core behind the MiSTer port.
- **[MiSTer-devel/Gameboy_MiSTer](https://github.com/MiSTer-devel/Gameboy_MiSTer/tree/f6796f3a021db61f804c3151678941ce4d74a3b9)** for the hardware implementation used here. Thank you to **sorgelig, brNX, paulb-nl, Kitrinx, RobertPeip, maij, kconger, SegaSnatcher** and the [whole contributor list](https://github.com/MiSTer-devel/Gameboy_MiSTer/graphs/contributors). Both versions come from this shared lineage. The nearby vendor READMEs describe upstream features, many of which aren't present here.
- **Daniel Wallner**, MikeJ and the [T80 contributors](everdrive-gameboy/vendor/gameboy/rtl/T80) for the processor implementation. The original notices are in the VHDL and the distribution notices.
- **Lior Halphon (LIJI32)** and [SameBoy](https://github.com/LIJI32/SameBoy) for the MIT-licensed replacement boot programs adapted by MiSTer. The public EverBoy colour bootstrap uses blank artwork. The two startup programs are open-source replacements. No original console BIOS is supplied.

## The cartridge

- **Krikzz**, creator of the EverDrive, for the hardware, the [Mega EverDrive Pro SE example](https://github.com/krikzz/mega-ed-pub/tree/80708bec1c89813458ec02b6b364363addb8269d/fpga/fpga_pro/SE), [Mega-RV](https://github.com/krikzz/mega-rv/tree/221dbbd2a4a795e8d48e20d11f3e1b8a0f148a4d/engine), MCU transport and direct advice about reset, work RAM, interrupts and the VDP. He also suggested using [EDAPP](https://github.com/krikzz/mega-ed-pub/tree/master/edapp), which is how 3.0 launches raw games from the menu. A short reply saved me a long career as a manufacturer of black rectangles.
- **Evan Amos** for the [public-domain PAL Mega Drive reference photograph](https://commons.wikimedia.org/wiki/File:Sega-Mega-Drive-EU-Mk1-wController-FL.png) behind the app's console illustration.
- Thanks to the people behind **Verilator, PyBoy, MAME, GHDL, Icarus Verilog, GCC, binutils** and [Raetro's FPGA tool environment](https://github.com/raetro/sdk-docker-fpga) for making the build, testing and diagnostic work possible.

## The bit with my name on it

**MisterPezz82 / Pezz 82** set the direction, made the hardware and usability decisions, tested on a real console and reported the failures. **OpenAI ChatGPT and Codex** were used extensively to write and revise the integration, FPGA logic, host code, converter, art generators, tests and documentation. The upstream developers didn't sign off on this experiment. Please bring EverBoy bugs here.

## Sources and terms

EverBoy software and integration are distributed under [GPL-3.0-or-later](LICENSE). Preserve individual source notices, including the MIT and T80 terms. See the [GB](everdrive-gameboy/THIRD_PARTY.md) and [GBC](everdrive-gameboy-color/THIRD_PARTY.md) notes, [binary notices](everboy-direct-2.3/app/LICENSES.txt) and recorded base revisions under each vendor directory. The public tree is a subset with EverBoy adaptations. The vendor references retain their own terms. The proprietary EverDrive OS and Quartus tools are not included.

The game imagery in the screenshot gallery belongs to its respective rights holders. It illustrates compatibility and rendering, and is excluded from the software licence. Product names identify compatible hardware and software. No commercial ROMs, game conversions or saves are distributed.
