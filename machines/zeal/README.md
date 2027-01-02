# Zeal 8-bit Computer

**Nothing is here yet but this plan.** The Zeal has a Z80 at 10 MHz, 512 KB of memory that is seen in four pages of 16 KB, and [an operating system of its own](https://github.com/Zeal8bit/Zeal-8-bit-OS) under the Apache licence. Programs begin at `$4000` and call the system with `rst 8`. Turbo Pascal 3 was at home on the Z80, so the language fits well.

## What is in the way

Our compiler writes machine code for the 65C02 directly, in one pass. It does so in many places. Counted on 2 January 2027, in `src/compiler/`:

| | Places with instructions of the 65C02 |
| --- | --- |
| `gen.c`, which is meant for that | 113 |
| `asm.c`, the language's `asm ... end` | 33 |
| all others, most of them in `stmt.c`, `whole.c`, `std.c`, `wide.c` | 313 |
| calls of the run-time, which are the same for any processor | about 190 |

So a folder is not enough: the 313 have to get out of the way first.

## In this order

1. **Names for what those places do.** Each group of instructions in `stmt.c`, `std.c` and so on becomes a procedure of the generator that says what is wanted: "compare this with that and jump", "one more in this variable". The F256K2's programs must stay the same, byte for byte, all the time: that is how we know that nothing broke. It helps the 65C02 machines as well, for the compiler gets easier to read. It can be done a file at a time.
2. **The generator moves** to `src/compiler/65c02/`, with the assembler for `asm ... end`. The machine's `CPU` chooses the folder.
3. **The run-time for the Z80,** `src/run/z80/`: the same routines under the same names. An assembler in `tools/`, as `asm65.py` is for the 65C02. This is the largest part: about 10,000 lines of assembly for the 65C02 have to be matched, though one may begin with whole numbers, strings and writing.
4. **The generator for the Z80,** `src/compiler/z80/`. What is kept "in AX" today would be in HL, the second operand in DE, and the variables of a procedure behind IX.
5. **A simulated Z80 for the tests.** `tools/cpm.py` has one already, in which the real Turbo Pascal runs, to be compared with ours.
6. **This folder:** the screen, keys, files and video by way of Zeal's system, and its pages of 16 KB. Ours are 8 KB everywhere until now.

Steps 1 and 2 are for whoever looks after the compiler for all. From step 3 on, somebody with a Zeal can work alone.

Who wants to begin: please open an issue, so that two do not do the same.
