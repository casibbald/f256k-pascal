# What the compiler needs

## What is there

| | |
| --- | --- |
| `asm ... end` | the 65C02's instructions and some of the 65816's, with the names of Pascal's variables and procedures |
| `procedure tick; interrupt;` | saves everything, ends with `rti` |
| `takeover(p)` | the old kernel is out of the way, and `p` is called when the program ends or fails |
| `absolute` | a variable at a fixed place: registers |
| `peek`, `poke`, `pokew` | the same without a name |
| Units, and their code in blocks | for programs with the run-time below them |
| An assembler for whole files, `self/assembler.pas` | 65C02 only. Makes our run-time from `src/run/65c02/*.s` and `machines/f256k2/run/*.s`, on the K2 as well |

So a kernel's assembly can stand within Pascal, and the compiler does not need to learn more of it for steps 0 to 2.

## What is missing

### 1. Programs without the run-time: done

Another program brings 7 KB of run-time at `$0280-$1FFF`, and begins at `$2000`. The kernel is what lies below the others, so it can rely on nothing:

```pascal
{$BARE}                 { no run-time, no kernel }
{$CODE $E000,$FF00}     { from here, and not beyond }
{$DATA $0200,$0FFF}     { global variables }
{$STACK $1000,$1FFF}    { for parameters and local variables, 1 KB at least }
program Kernel;
```

These words stand before everything else. Without the last three it is code from `$2000`, variables from `$A000`, the stack from `$B000`.

| | |
| --- | --- |
| B1 | Code, variables and stack lie where the directives say. Too much of it is "no more room", places that overlap are mistake 232. Code begins at `$2000` or above |
| B2 | There are whole numbers, characters, arrays, records, pointers, sets, `string` up to 255 letters, procedures, units, `asm`, `interrupt`, procedures as values |
| B3 | Only those helpers come along that are called, and no procedure that nobody uses. The smallest program is 80 bytes |
| B4 | What needs the run-time is mistake 231: files, `write`, reals, `longint` beyond storing, the large texts, `new`, classes, `try`, `takeover`. In a procedure that nobody calls it does no harm, so units can be shared |
| B5 | `procedure failed(number, place: integer)` is called at a mistake, if there is one; it finds an empty stack and does not come back. Without it the program stops. `place` is an address, not a line, for that costs nothing in the program; the compiler knows which line it is |
| B6 | `procedure beat; interrupt $FFFE;` puts its address there. `$FFFA` and `$FFFC` can be had too. Unless it is said otherwise, `$FFFC` leads to the beginning, and the others to an `rti`. Only a program that does this begins with its interrupts off: one that runs under a kernel must not stop the clock |
| B7 | A `.pgz`, or from `$C000` on a `.bin`, which is the plain bytes: the K2's present kernel cannot start a program where it lies itself. An image for the cartridge comes with step 7 |
| B8 | The compiler in C and the one in Pascal on the K2 make the same, byte for byte. The one inside the editor does not do it (mistake 234): what it makes, it also runs, and that is not possible here |
| B9 | `assert(condition)`, in every program: if it does not hold, that is run-time error 227, at that line |

**Where the helpers come from.** The proposal was a unit `System`. It became something smaller: [tools/make_bare.py](../tools/make_bare.py) cuts the routines out of the run-time's own source, each for itself, and the compiler puts those that are called in front of the program ([alone.c](../src/compiler/alone.c)). So each of them exists once, and what the tests have proved of it stays true. Six have another form here, in [src/run/65c02/bare.s](../src/run/65c02/bare.s).

`python machines/f256k2/tools/pack_self.py OUT.pgz PROGRAM.pas` makes the file on a computer, `pascalc` on the K2.

**What to know when writing a kernel with it:**

- The K2 multiplies and divides with registers at `$DE00`. They are seen only when `$0001` says so: not while the letters of the screen are at `$C000`. Then an index can go wrong too, for it may need a multiplication.
- **There is one of them for all.** An interrupt that divides spoils the division that it interrupted. When the clock ends a turn, these registers belong to what is put aside, as in [KERNEL.md](KERNEL.md).
- Helpers use the zero page from `$10` to `$67`. `$80-$EF` is free for `asm`.

### 2. Code in blocks, without the run-time

`farcall` in `src/run/65c02/core.s` switches a block in and back. The kernel needs the same, with a table of its own, and it must be safe when an interrupt comes in between. It moves into the kernel as `asm`, and the compiler gets the name of the procedure that does it: `{$FARCALL name}`. Needed from step 3, when the card's code comes.

### 3. Assembly of others

Only if we borrow FAT32. It is written for `ca65`, with `.include`, `.import`, segments and macros, and 8 KB long. Two ways:

- a small tool that brings the files into our assembler's way of writing, once;
- our assembler learns those words.

Proposal: the first. It is done once, and both forms are kept, so that the change can be seen.

## Step 0 is done when

| | | |
| --- | --- | --- |
| 1 | a program without the run-time, smaller than 1 KB, runs in the emulator on both cores, has the machine to itself, and counts on the screen in an interrupt | done: [steps/step0.pas](steps/step0.pas), 1021 bytes. 200 pictures, 200 interrupts |
| 2 | the same on the real K2 | **open** |
| 3 | `takeover` is tried on a whole emulated K2 | done: [steps/taken.pas](steps/taken.pas) |
| 4 | both compilers make the same bytes of it | done |
| 5 | all programs of today come out exactly as before | done: 75 programs, each compiled in two ways |

`tests/test_bare.py` compiles programs made by chance with the run-time and without it: both must write the same.
