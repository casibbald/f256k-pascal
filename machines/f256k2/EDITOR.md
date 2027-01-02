# Pascal in Forge's Editor

F5 or CTRL R in [Forge's](https://github.com/casibbald/f256k-forge) Editor compiles the program one sees and runs it. A key leads back to the same place in the text; when something is wrong, to the line with the mistake, and a sentence says what it is, in English or Bulgarian. The Editor's part is `programs/editor/run_k2.c` there.

"Make it a program" in the menu puts the program on the card as `Applications/My programs/Stars/Stars.pgz` (for `stars.pas`). Forge shows it like any other. It still finds its files beside `stars.pas`.

The first time, Pascal is read from the card: 1.2 seconds. After that it stays in memory. A program of 37 lines is compiled and has run 0.1 seconds after the key (in the emulator).

## How the two share the memory

A written page keeps in blocks 40 to 47 how its letters look. A program has no such thing, so Pascal lives there:

| Block | |
| --- | --- |
| 11 to 15 | the program that runs, `$2000` to `$BFFF`. Only 15 is the Editor's, for the plain ground of its screen, which it lays anew |
| 16 to 31 | the program's picture and sprites, or large files. The Editor has its letters there, and makes them again if they were touched |
| 32 to 39 | the text, just as the Editor has it, in one piece and with a 0 behind it; then included files; with units, 38 and 39 have the names of those that are done |
| 40 to 43, 50 to 54, 58 to 61 | the compiler; the words it knows are at the beginning of 59 |
| 44 | the sentences, and `machines/f256k2/program/session.s` |
| 45 | the run-time from `$0280` to `$1FFF` |
| 46 | the compiler's names; small files while a program runs |
| 47 | what the Editor had from `$0200` to `$1FFF`, while Pascal is there |
| 51 (its end), 54 (upper half), 55, 58 (its first three quarters) | the rest of the run-time |

`build/pascal.k2` has all that; `machines/f256k2/tools/pack_session.py` makes it and describes the file. 62 and 63 are the panel of the Editor's tutor, and stay as they are. 51 to 55 are where the clipboard keeps the looks of letters, which only a written page has. (The Editor copies no more than 16 KB at once, and remembers 16 KB for "undo".)

## Calling it

Put block 44 to `$A000` and call:

| | |
| --- | --- |
| `$A700` | compile |
| `$A703` | run what was compiled |
| `$A757` | put what was compiled on the card as a program, under the path at `$A75A` (its length, then up to 65 letters) |
| `$A714` | before: the folder where the program's files are, with a / at its end (its length, then up to 65 letters) |
| `$A706` | then: 0 all is well, 1 a mistake, 2 it was stopped, 3 it went wrong while it ran |
| `$A707`, `$A708`, `$A70A` | the number of the mistake; the line, from 1 (two bytes); the letter, from 0 |
| `$A756` | after running, not 0: blocks 16 to 31 were used. After compiling: code was put into them or into block 15, so the caller has to lay there again what it needs, unless it runs the program now |
| `$A70B` | where the sentence begins (two bytes), with a 0 at its end, in the code of Forge's letters |

The caller has blocks 1 to 4 at `$2000` to `$9FFF`, and calls from above `$2000`: what is below goes away meanwhile. Afterwards everything is as it was, the zero page and the stack too.

## By itself

`pascal.pgz` still runs programs from the card without the Editor. Started with the path of a program behind its own, it runs that one and leaves.
