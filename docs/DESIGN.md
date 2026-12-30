# How it is made, and why

Forge's plan for its Pascal decides the main things: the language of Turbo Pascal 3, one pass, written in C, 65C02 machine code straight into memory, stopping at the first mistake. The rest was chosen here.

## Choices

| What | Chosen | Why |
| --- | --- | --- |
| The run-time | assembly, with a small assembler of our own (`tools/asm65.py`) | 9 KB instead of perhaps 20, quick, and no compiler whose faults end up in every program |
| Machine code, or a compact code that is interpreted | machine code | an interpreter would add perhaps 40 to 60 cycles to each step; adding two variables takes 26. Programs for learning are small: the largest in `programs/` is under 2 KB, and there is room for 38 |
| Expressions | the left operand waits on the 65C02's stack. When the right one turns out to be a constant or a variable, that is taken back | one pass, and still `a + 1` is what one would write by hand |
| Variables of procedures | on a stack of our own, so every procedure may call itself | Turbo Pascal for CP/M does that only after `{$A-}` |
| Array bounds | always checked, until the program says `{$R-}` | a wrong index would otherwise overwrite something on the K2, and nobody could tell a child why. Turbo Pascal checks only after `{$R+}`, which here also checks ranges |
| Reals | six bytes, cut off after 40 bits, and written digit for digit as Turbo Pascal does | then listings give the printed results |
| Where a mistake is shown | the end of the last good word, when something is missing or does not fit | Turbo Pascal names the line where it noticed, often the next one. The tests compare that one too |
| Multiplying | the K2's own multiplier | a real multiplication takes 1070 cycles instead of perhaps 2500 |

## Memory on the K2

`$0280` to `$1FFF` always stays. The rest changes between three parts (blocks of 8 KB):

| | Blocks | Size |
| --- | --- | --- |
| The run-time, which also leads from one part to another | 0, its end in 11 | 9 KB |
| What one sees, in `pascal.pgz`: list, messages, the card | 1 to 5 | 8 KB |
| The program that runs: `$2600` to `$BFFF` | 11 to 15 | 38 KB |
| The program's text | 32 to 39 | 64 KB |
| The compiler | 40 to 43 | 30 KB with its variables, and 2.4 KB of stack |
| The words the compiler knows from the beginning | 44 | 1 KB |
| Its names and types | 46 | 8 KB: room for about 200 names of one's own |

These places were chosen so that Forge's Editor can stay in memory beside it: [EDITOR.md](EDITOR.md).

A program's code begins at `$2600`, its global variables end at `$BFFF`. Between them the stack grows upwards and the heap downwards.

The 65C02's stack has only 256 bytes. When it gets full in deep recursion, `enter` puts it aside, and `leave` brings it back.

A run-time error only knows an address. To find the line, the program is compiled once more, up to there.

## What differs from Turbo Pascal 3.00A

On purpose:

- `mod` below zero. There `-5 mod 7` is 5 and `7 mod -2` is -1, which fits no rule. Here `a mod b` is always `a - (a div b) * b`: -5 and 1.
- Arrays are checked, as above. All global variables begin as 0 or empty; there they are what lay in memory.
- Zero is zero, also when a minus stands before it.

Because it is not there yet: files, `inline`, `external`, overlays, `absolute` with a number, `{$I file}`, `getmem`, `addr` and what else belongs to CP/M. The compiler then says so (numbers 200 and 201 are our own).

Smaller limits: things can stand in one another less deeply, for instance 22 brackets or 22 `if ... begin`. Lines may have 255 letters instead of 127.

Left over:

- `sin`, `cos`, `arctan`, `ln` and `exp` are worked out in our own way and are at most about four units of the last bit off. With all eleven digits, a quarter of the sines and cosines, a fifth of the values of `exp` and a few of the others end in another digit than there. With four digits behind the point, none of 2300 differed. `sqrt` is always the same.
- Of 6000 programs made by chance, 5978 gave the same, 18 had no answer in the time allowed, and 4 differed. Three of those have to do with zero below zero: Turbo Pascal finds `-(0.0) = 0` false. One is not explained.
- A string function used inside a longer string expression, and `pos` with an empty string, sometimes give Turbo Pascal something that was only left in memory. The programs made by chance avoid both.
- A spoilt program in a hundred gets another number than there, though nearly always in the same line.

## Speed on the K2, at 6.29 MHz

| | Cycles | |
| --- | --- | --- |
| Compiling | 23,000 a line | 270 lines a second |
| `bubble.pas`: 8 numbers | 15,300 | 2.4 ms |
| `primes.pas`: up to 200 | 97,800 | 16 ms |
| `fibonacci.pas`, which calls itself 1200 times | 667,000 | 0.11 s |
| Reals: `+`, `*`, `/` | 560, 1070, 3700 | |
| `sqrt`, `sin`, `ln` | 12,400, 15,400, 23,600 | |

These are counts of the simulated processor, without drawing the letters.

A small array (up to 128 whole numbers, or 256 letters) is reached by the 65C02's own index, everything else by a routine.

## Tests

- `tests/sim65.c` is a 65C02 with the K2's multiplier and blocks of memory. `test_sim.py` compares it with py65.
- `test_real.py` puts the run-time's reals beside `model.py`, which was found by giving Turbo Pascal many thousands of sums.
- `test_programs.py`: all of `programs/`.
- `test_k2.py` runs the K2's own compiler and compares every byte it makes with what the same C makes here.
- `test_card.py`: the whole K2 in an emulator, with its real kernel: chooses each program from the list, types into it, and reads the screen.
- `turbo_mistakes.py`, `turbo_chance.py`: programs by chance, beside the real Turbo Pascal.

## Faults of oscar64 that came up here

Besides those that Prince of Persia and Gods for the K2 list:

- `for (i = from; i != at; i++) { n++; to[n] = line[i]; }` read its first letter from anywhere. Written as `do ... while` it is right.
- Comparisons of two signed 16-bit values in a chain of `? :` were sometimes wrong. Compare without a sign, after turning the highest bit.
- `(u16) list[i].x` is misread when `list` is a macro with a cast in it. Put brackets round what is cast.
- With a `startup` region of one's own, the loop that clears the memory jumps to the wrong place and clears everything up to `$FFFF`, the chips too: `-dNOBSSCLEAR`.

And one of our own: an index that goes round beyond `$FFFF` is harmless on a 65C02, but some K2s have a 65816, where it comes out in the next 64 KB.
