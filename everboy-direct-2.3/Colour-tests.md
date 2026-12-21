# EverBoy 2.3 display tests

Each event counts one pixel changing output colour between samples
while its RGB555 input stayed the same. The input clips are identical
between builds. These counts measure colour changes, not frame rate.

| Replay | Samples | 2.2 | 2.3 |
| --- | ---: | ---: | ---: |
| Pokémon Puzzle Challenge | 120 | 7,559 | 0 |
| Donkey Kong Country | 240 | 858 | 858 |
| DKC bottom eight rows | 240 | 13 | 13 |
| Shantae | 120 | 45 | 45 |
| Super Mario Bros. Deluxe | 240 | 0 | 0 |

The puzzle flash involved 3,503 pixels on one transition and 4,056
on the next. Both fell to zero. Across the clip, 105 of 2,764,800
pixel samples differed from the ideal rounded colour, down from
76,531. A stable approximation can still differ from the ideal shade.
The broader 212-frame test passed, with 211 exact frames and one
intentional overflow. The scene test covers area confirmation, slot
limits, protected edges and resets. This is a simulation result.
It still needs physical console testing.

