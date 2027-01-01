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
| An assembler for whole files, `self/assembler.pas` | 65C02 only. Makes our run-time from `src/run/*.s`, on the K2 as well |

So a kernel's assembly can stand within Pascal, and the compiler does not need to learn more of it for steps 0 to 2.

## What is missing

### 1. Programs without the run-time

Today each program brings 7 KB of run-time at `$0280-$1FFF`, and begins at `$2000`. The kernel is what lies below the others, so it can rely on nothing. Proposed:

```pascal
{$BARE}                 { no run-time, no kernel }
{$CODE $E000,$FF00}     { from here, and not beyond }
{$DATA $0200,$0FFF}     { global variables }
{$STACK $1000,$1FFF}    { for parameters and local variables }
program Kernel;
```

| | It must |
| --- | --- |
| B1 | put code, variables and the stack where the directives say, and stop with a message when something does not fit |
| B2 | allow whole numbers, characters, arrays, records, pointers, sets, `string` up to 255 letters, procedures, units, `asm`, `interrupt` |
| B3 | take along only those helpers that are used: multiplying, dividing, moving, comparing texts. Each stands for itself |
| B4 | refuse the rest with a message of its own: files, `writeln` to the screen, reals, the large texts, `new`, `class`, `try`. "This needs the run-time, and there is none here" |
| B5 | let the program say what happens at a mistake, such as an index that is too large: `procedure failed(number, line: integer)` |
| B6 | fill the vectors at `$FFFA-$FFFF`, also those of the 65816 if its own mode is ever used |
| B7 | write a plain file with its address, a `.pgz`, or an image for the cartridge |
| B8 | do the same in both compilers: in C, and in Pascal on the K2. Byte for byte, as today |
| B9 | have `assert(condition)`: when it does not hold, the program fails with the text of that line |

**Open:** whether helpers are linked from the run-time's source, or are a unit `System` that the compiler reads first. Proposal: the second. It is Pascal and `asm`, can be read, and needs no linker.

### 2. Code in blocks, without the run-time

`farcall` in `src/run/core.s` switches a block in and back. The kernel needs the same, with a table of its own, and it must be safe when an interrupt comes in between. It moves into the kernel as `asm`, and the compiler gets the name of the procedure that does it: `{$FARCALL name}`. Needed from step 3, when the card's code comes.

### 3. Assembly of others

Only if we borrow FAT32. It is written for `ca65`, with `.include`, `.import`, segments and macros, and 8 KB long. Two ways:

- a small tool that brings the files into our assembler's way of writing, once;
- our assembler learns those words.

Proposal: the first. It is done once, and both forms are kept, so that the change can be seen.

## Step 0 is done when

1. a program without the run-time, smaller than 1 KB, runs in the emulator on both cores, has the machine to itself, and counts on the screen in an interrupt;
2. the same on the real K2;
3. `takeover` is tried on a whole emulated K2;
4. both compilers make the same bytes of it;
5. all programs of today come out exactly as before.
