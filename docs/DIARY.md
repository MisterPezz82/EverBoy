# How I lost an argument with a floor

*Pezz 82's EverBoy development diary · [Back to the project](../README.md)*

## I haven't actually got a 32X

I'd been looking at what people were getting out of the Mega EverDrive Pro. Paprium mapper work, the NES core, R-Type Leo and the whole idea of letting the cartridge do some of the heavy lifting. What else could we borrow from MiSTer? My first contribution to the engineering brief was to rule out a fairly substantial piece of hardware on the grounds that I didn't own one.

The Game Boy sounded sensible. Four shades, 160 × 144 pixels. How hard could it be?

## A detailed review of the first few builds

- Black.
- Also black, including the demo.
- The Sega screen moved a bit.
- Green.

I cannot adequately describe how pleased I was with green. I'd have taken it to a show at that point. Unfortunately, it was a very consistent green.

The useful clue was that Krikzz's Mega-RV worked on the same kit. I asked him about it. He explained that a custom mapper has to handle system reset, and that Mega-RV expects the 68000 to be running from console work RAM with interrupts off once cartridge memory is taken over. The 68000 also manages the framebuffer switch. He pointed us towards the SE mapper example and suggested using the Mega Drive's own VDP for a shot at 60 fps.

That gave us a much better division of labour. The cartridge FPGA runs the adapted Game Boy hardware. The Mega Drive runs a small 68000 launcher from work RAM, reads the finished display data and feeds its own video hardware. The humble green screen had finally earned its keep.

## Getting games in

I wanted a lovely file browser on the console. We got as far as “reading SD card”, followed by a remarkably efficient shortcut back to the EverDrive menu. Another build gave me a choice of blue screen or reboot depending on which button I pressed. Two features.

That didn't prove a particular SD fault. It gave us a good reason to remove that second game read. The EverDrive already knows how to load a Mega Drive game. Let it do that once.

**EverBoy Direct** puts a small launcher and the original game's data in a `.md` file. The Windows converter checks the header, chooses the hardware and splits the input into 16 KiB banks. If space is tight it tries compressing banks, takes the biggest savings first and stops as soon as the package fits. The launcher unpacks the banks on the cartridge. A 4 MiB game in a 4 MiB envelope still has to find room for the envelope.

The FPGA file is shared. Both versions are called `mapper.rbf`, which is why the converter makes two folders. Having designed a system where one could quite easily overwrite the other, I then asked for it to be idiot-proof. I was available for testing.

## Four greens and a purple screen

Once monochrome games were up, I wanted to change palettes. At one point that made the screen purple and crashed the machine. Technically the palette had changed.

The release defaults to an olive display with the full 160 × 144 centre intact. The bezel lives in the Mega Drive tilemap around it. There's an absurd amount of satisfaction in seeing that little red lamp come on, considering it tells you absolutely nothing.

![Super Mario Land through the DMG mapper](screens/land.png)

## Surely the Mega Drive has enough colours?

This was where I became a man who watches the pavement while Donkey Kong jumps.

The GBC can describe a colour with five bits each of red, green and blue. Our normal Mega Drive output has three each. That's 32,768 possible colours down to 512. We round each channel using `(value × 7 + 15) / 31` with integer division. Some shades inevitably meet in the middle.

Then comes the part I kept getting wrong. **64 palette entries doesn't mean any pixel can pick any of the 64.** The VDP offers four banks of sixteen. Each 8 × 8 tile picks one bank. Index zero is transparent, and we keep eight visible entries in the first bank for the bezel. That leaves 7 + 15 + 15 + 15 = **52 game slots**, before duplicates. A tile gets at most 15 of them.

Why not give each original background and sprite palette a permanent home? By the time EverBoy sees the LCD pixels, the core has already combined the background, window and sprites. The output tile might contain a bush, a boot and half a face. It doesn't arrive with a separate sprite we can move to another VDP plane.

![The offending bit of jungle](screens/dkc.png)

When a character moved, the best bank for a tile could change. What looked like one continuous floor to me was a fresh colour negotiation every eight pixels. The floor wasn't moving. Its neighbours were.

## Making the floor less interesting

Early colour output could look dithered. Later attempts looked much cleaner in stills, then a character walked past a bush and part of it changed shade. I had been judging a moving picture by pausing it. Excellent work, Pezz.

The current mapper tries each tile against all four banks. Colour error matters first, then how many slots we'd spend, then bank size. When a scene is too busy, the FPGA can learn a small set of consistent substitutions across tiles and frames.

- A few stray pixels don't get to reorganise the whole picture. The learning path waits for at least 64 misses and a suitable range of colours.
- A shade can move one step along one channel towards a more frequent neighbour. It can't follow a chain of substitutions halfway across the rainbow.
- Frequent boundaries between close shades get protection. Two similar greens touching each other might be the only thing separating a platform from the scenery.
- Large stable areas can earn reserved space. A scene cut or LCD shutdown lets the mapper forget what it learnt.

There are no game-specific fixes hiding behind title checks. There is also no miracle. In the same Puzzle Challenge replay, unwanted colour changes at pixels with unchanged inputs went from **7,559 to zero**. In the 240-frame Donkey Kong Country clip they went from **858 to 858**. I could have left that second number out and had a lovely afternoon.

[Read the measurements](../everboy-direct-2.3/Colour-tests.md). A stable wrong shade still counts as stable. A screenshot can hide flicker. Please tell me what happens when you move.

## The missing plumber

Mario got hurt and disappeared when I expected him to flash. If you only show every other picture, an effect alternating visible and invisible can lose an entire half of the trick. It was a useful clue, though hardly calibrated test equipment.

The launcher uses two display pages. Compare tiles against the page we're about to reuse, skip unchanged patterns and reuse identical patterns after checking every word. Keep the palette and tile attributes with the same frame and switch at vertical blank. In one 300-frame scrolling replay, after the first two frames, pattern uploads fell from 15,571 to 7,345. That's less work per picture. The frame counters are there to check what actually reaches your console.

## My final act of quality control

I spotted a suspicious grey rectangle on Campbell's face in Metal Gear Solid. We found the exact dialogue in the original game and replayed 240 frames through the colour mapper. Every pixel matched the rounded target. I'd submitted a bug report against a man's face.

![Campbell explaining the situation considerably better than I have](screens/metal.png)

## The day I made my favourite bit redundant

Remember that lovely animated cartridge press? I even went back and had the 16-BIT lettering fixed. Then Krikzz suggested building EverBoy as an EDAPP, the same way the EverDrive menu launches its NES emulator. I'd spent all that time teaching a Mega Drive to browse an SD card. I was holding a cartridge with a perfectly good file browser on it.

The clever bit is where the menu puts your game. With `INC_MODE=0` it loads our 16 KiB program and places the raw game immediately afterwards. The extension picks the mapper. The 68000 moves into work RAM and streams the banks across. No second trip to the card to fetch the game. No conversion queue. I have made the sound effects significantly quieter.

This did leave us 16 KiB short on a full 4 MiB cartridge. The old page selector stopped one page too soon. Even if we let it through, adding one to a two-bit three wrapped back to zero. The last bank would have taken us straight back to the beginning. We kept the extra address bit and checked all 2,097,152 word addresses on each mapper. The bottom of the window stays put so the boot vectors don't wander off.

Then came the reports from the telly. Super Mario Land played. Zelda saved. Pokémon Gold's clock worked. Donkey Kong Country ran. So did Shantae. Both of those last two fill the whole 4 MiB.

For once, “works” was quite enough detail. Thanks again, Krikzz. The [cartridge press](https://github.com/MisterPezz82/EverBoy/releases/tag/v2.3) is enjoying a well-earned early retirement.

## Who did what?

I asked ChatGPT and Codex to help build it, and then kept asking. Code, FPGA logic, tests, illustrations, the Windows cartridge-smashing contraption and this diary all had substantial AI involvement. I tested on the actual kit, pestered Krikzz, made decisions and supplied the technical feedback you've read above. “Still green” remains one of my more concise contributions.

The real head start was the existing open hardware work. Please [visit the people who made it possible](../CREDITS.md). If you get a game running, let me know. If the floor changes colour, I fear we shall be speaking quite a lot.

**Pezz 82**
