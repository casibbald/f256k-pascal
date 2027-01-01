# PascalOS for the F256K2: product requirements

**Status:** proposed direction, 31 December 2026. Nothing is built. Work starts when the compiler here is complete and compiles itself. It stays in this repository; the detailed specifications of [PascalOS](https://github.com/superpascal/PascalOS) are taken over from there piece by piece, as far as they fit a K2.

**In one sentence:** a small operating system for the Foenix F256K2, written in our own Pascal and compiled on the K2 itself, that takes the place of the kernel the machine comes with, opens all 2 MB of its fast memory, and runs several programs at once.

It borrows its shape from DiscoBSD and OS-9. It is not a port of either.

An earlier design (November 2026, in the PascalOS repository) described a demo on top of the existing kernel, written with Mad Pascal. Since then we have a compiler of our own. Section 9 says what still holds.

## 1. Why

| Today | With PascalOS |
| --- | --- |
| A program gets 512 KB of the 2 MB | All of it, in blocks of 8 KB |
| One program has the whole machine. Forge goes away while a game runs and is read from the card again | Forge stays, and coming back is immediate |
| The kernel is 17,000 lines of assembly that few can read | A kernel that a child who has learned Pascal can read, change and compile on the machine it runs on |
| `ansistring`, larger programs and more wait for "somebody's kernel for Core2x" | We no longer wait |

## 2. Who it is for

- **The children**, from about eight years: they see Forge, and that everything answers at once. They need not know that there is an operating system.
- **Older children and teachers:** they read it, as an example of how such a thing works.
- **The Foenix and Wildbits community:** an open kernel for Core2x with all the memory.

## 3. What the machine gives

| | | Seen where |
| --- | --- | --- |
| Processor | 65816, on Core2x at 12.6 MHz. Our Pascal makes 65C02 code, which it runs | the emulator's documentation |
| Fast memory | 2 MB: blocks `$00-$3F`, `$100-$13F`, `$200-$23F`, `$300-$33F` of 8 KB | the wiki, the Core2x short specification |
| Four memory tables | each maps the processor's 64 KB, in eight places of 8 KB. The specification has the upper two bits of a block's number for the first table only | short specification of 7 August 2025 |
| Protection | none described. A program can change the tables itself | nothing found |
| DDR3, 128 MB | works on the board, with cores of others: [AExp-K2](https://github.com/mbrukner/AExp-K2), an Amiga, keeps its picture for HDMI in it. A program under Core2x does not reach it. The wiki keeps a place for a window at `$200000-$9FFFFF`, marked as not yet there | the wiki, AExp-K2 |
| Card | SD, reached through SPI; FAT32 | k2lib, the emulator |

**The core that a K2 comes with** gives 512 KB and is not a goal of its own. Whether a smaller PascalOS runs there as well is decided when it is seen how large the kernel gets.

**The DDR3 is not planned with.** A kernel cannot reach it; that is up to whoever makes the core. That it can be done is shown: AExp-K2 has the pins, the settings for AMD's memory controller, and a bridge to it as source, under the GPL 3 and only for the RevB0C board. What it is good for follows from what it is, quick for long pieces and slower for a single byte:

| Good | Not good |
| --- | --- |
| whole programs put aside, large pictures and sounds, files kept in memory, undo | code that runs, variables, the stacks |

The smallest thing that would do is that the DMA takes addresses in the window. It runs only while no picture is drawn, which is right for large pieces and wrong for the large heap's small ones. That heap goes another way, and its variables have two bytes in steps of 32, which reach 2 MB and no further, so what lies in the DDR3 would be a second heap with larger steps. To be asked of whoever makes the core: does the DMA reach it, how many bytes in one pause of the picture, how warm does the FPGA get, and on which boards.

## 4. What we take from where

| From | What |
| --- | --- |
| DiscoBSD and 2.11BSD | A small kernel with a short, fixed list of calls. Whole programs are put aside, not pieces of them. Devices are opened, read and written like files. A minimal DiscoBSD has 128 KB of memory, 32 KB of that for its kernel: the K2 has sixteen times as much |
| OS-9, and the PascalOS specifications | 64 KB for each program in blocks of 8 KB, with a table of its own. Starting a program anew instead of copying one (`fork`). Taking turns at agreed places instead of being interrupted |
| Forge | What a child sees, and all programs that exist |

Only ideas are taken. DiscoBSD is C for 32-bit processors. The kernel that the K2 comes with is under GPL 3, so none of its source goes into ours. The drivers of k2lib (MIT) may be used, with their notice; that is to be checked file by file before one is copied.

## 5. What it must do

### Version 1

| | Requirement | It is met when |
| --- | --- | --- |
| R1 | Starts by itself: from the cartridge, or as a program from the card | the K2 shows Forge without a key being pressed |
| R2 | Memory: gives out blocks of all 2 MB, takes them back when a program ends in whatever way | 1000 programs started and ended one after the other leave as many blocks free as before |
| R3 | Programs: starts one from the card by its path, with arguments, and ends it | `run` in a test shell; a program that stops with a mistake is cleaned up and named |
| R4 | At least eight programs at a time, each with 64 KB of its own, taking turns | two count on the screen while a third reads keys |
| R5 | Keyboard (both kinds), PS/2 mouse, joystick, clock, timer | the test programs of Forge pass |
| R6 | Files on the card, FAT32: read, write, make, rename, delete, folders; several open at a time | the files are found right by a Mac, also after the power was cut while writing (nothing else on the card is harmed) |
| R7 | Text screen, pictures, sprites, sound: one program at a time has each of them | Forge gets its screen back as it was |
| R8 | RUN STOP, held, ends the program in front, whatever it does, unless it has switched interrupts off | a program with an endless loop |
| R9 | Forge, its programs, the Editor and Pascal run on it | the list in Forge's `PROGRAMS.md`, one by one |
| R10 | Built with our Pascal on the K2 itself, from source on the card | the kernel that a K2 has compiled is the same, byte for byte, as the one from the Mac |

### Later

- Putting programs aside on the card when the memory is full
- Messages from one program to another, and pipes
- `ansistring`, larger heaps and what else is in the compiler's [list](TODO.md)
- Network, for Forge's post
- The DDR3, if a core opens it

### Not

- **Unix.** No users, rights, `fork`, or programs from elsewhere that would run as they are.
- **Safety from malice.** Nothing in the machine stops a program from changing the memory tables. PascalOS survives a program that ends badly; it does not survive one that writes where it should not. It is for a family's computer.
- **Taking turns by force.** A program that never calls the kernel keeps the others waiting. RUN STOP is the way out.

## 6. How it is built

```
        kernel (table 0)            the program that runs (its own table)
$E000  +--------------------+      +--------------------+
       | kernel: always     |      | the same block:    |  small, the same everywhere:
       | there, vectors     |      | calls, interrupts  |  the only code that runs across a change
$C000  +--------------------+      +--------------------+
       | the K2's registers |      | registers, for who |
       |                    |      | has the screen     |
$A000  +--------------------+      +--------------------+
       | a window: any      |      |                    |
       | block of anybody   |      | the program        |
$2000  +--------------------+      | 48 KB, and blocks  |
       | kernel: parts that |      | it switches itself |
       | take turns, tables |      |                    |
$0000  +--------------------+      +--------------------+
       | its zero page,     |      | its own zero page, |
       | its stack          |      | its own stack      |
```

- **A change from one program to another** is a table and a stack pointer, with no copying. As only table 0 reaches beyond 512 KB, either programs' tables live in table 0 and are written anew at each change, or their first blocks stay in the lower 512 KB. Which is better is the first thing to measure.
- **Calls** go through a list of jumps at a fixed place, as with the kernel of today. About 40 at most in version 1.
- **The kernel is not entered twice.** A program that has to wait is put aside in the kernel's own list, and the next one runs. So the kernel needs no locks.
- **Interrupts** do little: they put a key, a tick or a mouse's step into a queue.
- **Assembly** only where a table or the stack changes, in the interrupts, and in the inner loop of the card's driver.

**Size.** Our Pascal's code is up to twice as long as that of the C compiler. Aim: 64 KB for the kernel with FAT32, in blocks that take turns, of which 8 KB are always there. That is one thirty-second of the memory.

**Programs of today** call the present kernel at fixed addresses. For them the same list of jumps is offered, as far as Forge and its programs use it. That list is made from their source before step 4, not guessed.

## 7. What the compiler needs first

| | |
| --- | --- |
| Self-hosting | R10 depends on it |
| Programs without the run-time and a kernel below them | `{$...}` for where the code lies and what comes along |
| `interrupt` procedures | done |
| Some assembly within a program | done: `asm ... end` |
| A program that takes the machine from the kernel | done: `takeover(p)`. To be tried on a whole emulated K2 |
| Variables at fixed places | there already: `absolute` |
| Units in blocks that take turns | there already, for programs; for the kernel the switching must work without the run-time |

`class` and exceptions are not needed for it, and the kernel should do without them.

## 8. Steps

Each ends with something one can watch. All of it is tried in the emulator first, which has Core2x, then on the K2.

| | | Seen |
| --- | --- | --- |
| 1 | **Two programs.** A kernel of a few hundred lines, loaded like any program, that changes between two counters | both count. How long a change takes is measured, also with the tables in table 0 |
| 2 | **Memory and keys.** All 2 MB given out and taken back; keyboard and timer by interrupts | R2; `mem`, `ps` and `kill` in [the shell](SHELL.md), which there is since January 2027 |
| 3 | **The card, reading.** SPI and FAT32 in Pascal, the inner loop in assembly | programs start from the card; at least half as fast as today |
| 4 | **The old calls.** What Forge uses of the present kernel | Forge comes up, and starts Paint |
| 5 | **The card, writing** | R6, first on images of a card, checked by another computer's tools, long before a real one |
| 6 | **Pictures, sprites, sound**, handed from one program to another | R7, R9 |
| 7 | **From the cartridge**, and compiled on the K2 | R1, R10. That is version 1 |

If step 1 shows that a change costs more than a thousandth of a second, or step 3 that the card is too slow, we stop and think again before going on.

## 9. What stays from the design of November

Stays: tasks that take turns, six blocks of 8 KB for each program, one page of code that runs across a change, starting programs at a fixed place, a short list of calls, testing on the machine by a tool, and the log of what a person had to do by hand.

Changes: our own compiler instead of Mad Pascal; Core2x instead of the core the K2 comes with; our own kernel instead of a supervisor on top of the existing one. That design remains the shorter way to a demo, if one is wanted before.

## 10. Risks

| | What we do |
| --- | --- |
| The card's driver harms a card | Images and other computers' checking tools first; a backup of the real card before each trial, by a script |
| Core2x is not in the family's K2 yet, or behaves otherwise than the emulator | Step 1 is tried on the K2 early. How the present core comes back is written down and tried before |
| Forge uses the kernel in more ways than thought | The list for step 4 is made by a tool, from all sources |
| The kernel becomes too large or too slow in Pascal | Measured at each step. A part that needs it is written in assembly |
| Two projects at once | This one waits until the compiler is complete |

## 11. Open

1. Does it take the place of the old kernel in the K2's flash some day, or does it always start from the cartridge? Proposal: the cartridge, for the K2 stays as it was without it.
2. Is Core2x to be the K2's usual core from then on? The arcade games and Forge have to be tried with it.
3. Its name on the screen: PascalOS, or simply Forge?
4. Licence: Apache 2.0, like the others?

## Sources

- [DiscoBSD](https://github.com/chettrick/discobsd)
- [Memory management of the F256 and K2](https://f256wiki.wildbitscomputing.com/index.php/Memory_Management)
- [Core2x short specification, 7 August 2025](https://github.com/Nitrobotics/Wildbits/blob/main/Docs/F256K2x_Cores_Core2x_ShortFormSpec_Aug7th.pdf)
- [The K2 emulator with Core2x](https://github.com/cc8b/wildbitsk2-emu)
- [k2lib](https://github.com/cmassat/k2lib)
- [AExp-K2](https://github.com/mbrukner/AExp-K2), read on 31 December 2026: `K2/README.md`, `K2/vhdl/avm_mig_bridge.vhd`, `K2/ip/DDR3_CTRL/mig_a.prj`
