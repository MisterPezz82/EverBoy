# EverBoy Direct 2.3

## Colour stability

The mapper reserves bank 1 slots when four to six shades each cover at least 10% of two successive frames in the same order. It protects shades that share 31 or more pixel boundaries and waits for 64 misses before learning a scene.

The framebuffer starts with the four-bank allocator from 2.0. When 64 or more pixels lose colour and the frame contains 16 through 64 RGB333
shades, the mapper builds a lookup table during blanking. Each observed
shade can move by one code step on a single channel toward a more
frequent shade. Blue is tried first, then red and green. Black, white
and colours with saturated counts (511 pixels) are protected. The
lookup is one hop. Previously unseen shades pass through unchanged.

The same lookup is used across banks and subsequent frames. The four
banks still score each tile by error, then new slots and size. During
reduction the cost adds two slots for expanding past eleven instead
of one past six. The eight reserved bezel colours are unchanged.
If a frame has fewer than five shades or at least 8192 pixels with
unfamiliar colours, the mapping is dropped for the next picture. LCD
shutdown resets it. A brief change during learning or a scene cut and
some remaining tile approximations are possible. No game IDs are used.

Run the self-contained learning and reset test from this directory.

    verilator --binary --timing -Wno-fatal --top-module tb_scene --Mdir build/obj_scene ../everdrive-gameboy-color/rtl/gb_framebuffer.sv tb_scene.sv
    build/obj_scene/Vtb_scene

## C5 frame transfers

Every committed tile selects a candidate via a nine-bit hash. Only
earlier positions in this frame qualify. All 16 words must match before
the renderer uses the candidate's resolved pattern index. Palette
selection remains local. A slot that held an alias must be rewritten
if it becomes a real pattern on the next visit to that page. The sign
bit skips uploads even on full refreshes for verified aliases only.

The launcher transfers two map entries per longword, accepts a blanking
flip through counter 245, and acknowledges flips by writing CART(7).
CART(12) reads two packed BCD rates sampled every 50 million clocks.
The upper byte counts LCD mode 1 entries and the lower byte counts
acknowledged flips. Read the app instructions for monitor controls.
The counts cannot distinguish repeated game content or measure CRT sync.

In the 300-frame scrolling replay, after two initial frames, C5 issued
7,345 pattern uploads against 15,571 previously. Peak uploads fell from
105 to 52. These measurements use recorded frames and simulated RTL.
No console frame rate is inferred from the transfer counts.


## Build and test

See [the build guide](../docs/BUILD.md) and [colour test results](Colour-tests.md).

## Colour regression

Run in this directory using NumPy and Verilator. The tests use
synthetic inputs if local private captures are absent. Generated
captures for the launcher mocks come from the simulated framebuffer.

    python3 check_dynamic.py
    verilator --binary --timing -Wno-fatal --top-module tb --Mdir build/obj_dyn ../everdrive-gameboy-color/rtl/gb_framebuffer.sv tb_dynamic.sv
    (cd build && obj_dyn/Vtb)
    python3 check_dynamic.py verify

The test holds the front page while rendering a second picture and
releases mid-raster. It verifies the pixel and descriptor words plus
the matching 64 CRAM words. 


The 2.3 Color mapper uses identifier 0x4335. The 360 words at
$302d00 carry tile indices and palette selections. The 64 words at
$303000 supply matching CRAM values in the same lease. The host
reads the palette before release and uploads it at vertical blank
with the display page change.
The Direct launcher omits the browser. Only timer games use RTC_GET.

Metadata at 0x3f00 includes EBD1, expanded byte count, exclusive payload end
and a 16-bit additive checksum of the original big-endian words. Banks begin
at 0x4000. Each has a big-endian encoded length, followed by that many bytes
and padding to even alignment. 16384 means raw. Compressed tokens with bit 7
clear encode 1 to 128 literal bytes. Bit 7 set means copy the low seven bits
plus three bytes from a 16-bit backward distance within this bank.


