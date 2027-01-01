# PascalOS for the F256K2: product requirements

**Status:** 1 January 2027. The kernel has begun: programs take turns by the clock, see [KERNEL.md](KERNEL.md). What it waited for is there: the compiler compiles itself, and there is a [shell with Git](../docs/SHELL.md). Steps 0 and 1 of section 8 are done, but for the try on a real K2. Of step 2 memory, programs, signals, pipes and the keyboard are there, and step 3, reading the card. It stays in this repository, in this folder; the detailed specifications of [PascalOS](https://github.com/superpascal/PascalOS) are taken over from there piece by piece, as far as they fit a K2.

**In one sentence:** a small operating system for the Foenix F256K2, written in our own Pascal and compiled on the K2 itself, that takes the place of the kernel the machine comes with, opens all 2 MB of its fast memory, and runs several programs at once.

**It follows early BSD,** as close as the K2 allows: its calls, its way of starting programs, its pipes, signals and devices. [BSD.md](BSD.md) says how close that is. It is no copy of its source.

**Before this one:** [REQUIREMENTS.md](REQUIREMENTS.md) collects what was wanted so far, from all older papers as well, with what holds on the K2 and what does not. Its section 7 has the questions to answer before building.

Three parts have a page of their own: [DEVICES.md](DEVICES.md), what each device needs and how much of it is assembly; [BORROWED.md](BORROWED.md), what may come from others and how; [COMPILER.md](COMPILER.md), what our Pascal still has to learn.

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
| Fast memory | 2 MB in blocks of 8 KB. A block has a number of 8 bits, and 2 more bits that choose the quarter. Whether the quarters lie behind one another, as the emulator has it, or with gaps between them (`$00-$3F`, `$100-$13F`, ...), as the specification reads, is to be tried on the K2 | the wiki, the Core2x short specification, the emulator |
| Four memory tables | each maps the processor's 64 KB, in eight places of 8 KB. The upper two bits of a block's number, at `$0002-$0003` while a table is changed, are there for table 0 only | short specification of 7 August 2025; the emulator |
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
| Early BSD: 2.11BSD, and DiscoBSD | **The guide.** The calls and what they mean, `fork` and `execve`, pipes, signals, devices as files, a kernel in one piece that is not interrupted by another program. A minimal DiscoBSD has 128 KB of memory, 32 KB of that for its kernel: the K2 has sixteen times as much. [BSD.md](BSD.md) |
| The older PascalOS papers | That it is made to be understood, and in Pascal. 64 KB for each program in blocks of 8 KB, which is BSD's way on the PDP-11 as well. OS-9's modules are for a later version |
| Forge | What a child sees, and all programs that exist |

From these, ideas and structure are taken. BSD's licence would allow more: [BORROWED.md](BORROWED.md).

**No source from the K2's present kernel.** Nearly all of it is under GPL 3, and with a part of it in ours, all of PascalOS would have to be given out under GPL 3. What it tells about the hardware, where a register lies and how a device behaves, may be known and used. So the drivers are our own. One thing may be worth borrowing, a library for FAT32: a mistake there harms a card. That is decided at step 3. The rules are in [BORROWED.md](BORROWED.md).

## 5. What it must do

### Version 1

| | Requirement | It is met when |
| --- | --- | --- |
| R1 | Starts by itself: from the cartridge, or as a program from the card | the K2 shows Forge without a key being pressed |
| R2 | Memory: gives out blocks of all 2 MB, takes them back when a program ends in whatever way | 1000 programs started and ended one after the other leave as many blocks free as before |
| R3 | Programs: `fork`, `vfork`, `execve`, `exit` and `wait` as in BSD, from the card by their path, with arguments | `run` in the shell; a program that stops with a mistake is cleaned up and named |
| R4 | At least eight programs at a time, each with 64 KB of its own, taking turns by the clock | two count on the screen while a third reads keys and a fourth runs in an endless loop |
| R5 | Keyboard (both kinds), PS/2 mouse, joystick, clock, timer | the test programs of Forge pass |
| R6 | Files on the card, FAT32: read, write, make, rename, delete, folders; several open at a time | the files are found right by a Mac, also after the power was cut while writing (nothing else on the card is harmed) |
| R7 | Text screen, pictures, sprites, sound: one program at a time has each of them | Forge gets its screen back as it was |
| R8 | Signals, as in BSD. RUN/STOP sends `INT` to the program in front; held, `KILL`. It works unless the program has switched interrupts off | a program with an endless loop; one that catches `INT` and says so |
| R9 | Forge, its programs, the Editor and Pascal run on it | the list in Forge's `PROGRAMS.md`, one by one |
| R10 | Built with our Pascal on the K2 itself, from source on the card | the kernel that a K2 has compiled is the same, byte for byte, as the one from the Mac |
| R11 | Everything that comes from others is named, with its licence, in the source and in what is given out | `tools/` has a check that runs with the tests: each file in `third_party` is in `NOTICE`, and no file of ours has a GPL header |
| R12 | Programs talk through pipes, and wait for several things at once with `select` | two programs play ping-pong through two pipes |
| R13 | Each program has something to read from and to write to, chosen by who starts it; its own folder, and up to 16 open files | `ls \| sort > x` in the shell, with programs of their own |
| R14 | A program that fails is ended, and name, place and reason are shown in a sentence. If the kernel itself fails, a page says so and what to do | a set of programs that each do one thing wrong |
| R15 | The kernel is a file on the card. The cartridge has a loader and a spare kernel; a key held at the start takes that one, without Forge | a broken kernel on the card, and the K2 still starts |
| R16 | Times: change of program 50 µs, in and out of a call 20 µs, an interrupt 100 µs, from switching on to Forge 1.5 s | measured at each step, written down beside the goal |
| R17 | A log of the last 2 KB in memory, which goes to the card when something fails | `log` in the shell |
| R18 | What is called as in BSD does as in BSD | the same small programs, in our Pascal and in C on a real BSD, print the same |

### Later

- Putting programs aside on the card when the memory is full
- Sockets, for the device with WiFi; `parallel` and channels in the language
- Modules in the manner of OS-9, loaded and shared; drivers from the card; pointers that the system checks
- A debugger in the Editor
- `ansistring`, larger heaps and what else is in the compiler's [list](../docs/TODO.md)
- Network, for Forge's post
- The DDR3, if a core opens it

### Not

- **All of Unix.** No owners and rights, no links, as the card has FAT32 and the K2 one person. Programs in C from elsewhere do not run as they are: the calls mean the same, but there is no C here.
- **Safety from malice.** Nothing in the machine stops a program from changing the memory tables. PascalOS survives a program that ends badly; it does not survive one that writes where it should not. It is for a family's computer.
- **Interrupting the kernel.** The clock ends the turn of a program, never the work of the kernel.

## 6. How it is built

```
        kernel (table 1)            the program that runs (table 0)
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

- **A change from one program to another** is a table and a stack pointer, with no copying. Programs have table 0, which alone reaches beyond 512 KB, and it is written anew at each change; the kernel has table 1. Measured in step 1: [KERNEL.md](KERNEL.md).
- **Calls** go through a list of jumps at a fixed place, as with the kernel of today. The 36 of version 1 are in [BSD.md](BSD.md).
- **The kernel is not entered twice.** A program that has to wait sleeps on something and is woken, BSD's `sleep` and `wakeup`, and the next one runs. The clock only notes that it is somebody else's turn; the change comes on the way out of the kernel. So the kernel needs no locks.
- **Interrupts** do little: they put a key, a tick or a mouse's step into a queue.
- **Pascal first.** Assembly only where a table or the stack changes, at the door of an interrupt, and in the loops that move the card's bytes. A few hundred lines; [DEVICES.md](DEVICES.md) counts them. It is written as `asm ... end` within Pascal, so that there is one language, one compiler and one way to build.

**Size.** Our Pascal's code is up to twice as long as that of the C compiler. Aim: 64 KB for the kernel with FAT32, in blocks that take turns, of which 8 KB are always there. That is one thirty-second of the memory.

**Beside BSD's calls, those of today.** Programs of today call the present kernel at fixed addresses. For them the same list of jumps is offered, as far as they use it. Forge's own source, its programs, and our Pascal's run-time and units use 18 of its calls:

| | |
| --- | --- |
| Events | `NextEvent`, `ReadData`, `ReadExt`, `Yield` |
| Programs | `RunNamed` |
| Files | `Open`, `Read`, `Write`, `Close`, `Rename`, `Delete` |
| Folders | `Open`, `Read`, `Close`, `MkDir`, `RmDir` |
| Clock | `GetTime`, `SetTimer` |

The arcade games, the Piano Coach and SuperBASIC are not counted yet: that is part of step 4. The list of calls itself (`api.asm`) is the one file of the old kernel that says programs may include it freely. Our kernel offers the same addresses and numbers, written down anew.

## 7. What the compiler needs first

| | |
| --- | --- |
| It compiles itself | done; R10 depends on it |
| `asm ... end`, `interrupt` procedures, variables at fixed places (`absolute`) | done |
| A program that takes the machine from the kernel: `takeover(p)` | done, but only tried in the simulation, not on a whole emulated K2 |
| A program without the run-time, at an address we choose | **missing.** [COMPILER.md](COMPILER.md) says what it must do |
| Units in blocks that take turns | there for programs; for the kernel the switching must work without the run-time |

`class` and exceptions are not needed for it, and the kernel should do without them.

## 8. Steps

Each ends with something one can watch. All of it is tried in the emulator first, which has Core2x, then on the K2.

| | | Seen |
| --- | --- | --- |
| 0 | **The compiler.** Programs without the run-time, at an address we choose; `takeover` on a whole emulated K2 | a program of less than 1 KB that has the machine to itself, with a picture that an interrupt changes |
| 1 | **Two programs.** A kernel of a few hundred lines, loaded like any program, that changes between two counters: first where they agree, then by the clock | both count, also when one of them never lets go. How long a change takes is measured, also with the tables in table 0 |
| 2 | **Memory, `fork`, pipes and keys.** All 2 MB given out and taken back; `fork`, `execve` from memory, `wait`, signals, pipes; keyboards, mouse, joystick and timer | R2, R5, R12; `mem`, `ps` and `kill` |
| 3 | **The card, reading.** First the choice: FAT32 of our own, or the library of van den Hoef and Steil. Then SPI and reading | programs start from the card; at least half as fast as today |
| 4 | **The old calls.** What Forge uses of the present kernel | Forge comes up, and starts Paint; the [shell](../docs/SHELL.md) runs, and a program started from it comes back to it |
| 5 | **The card, writing** | R6, first on images of a card, checked by another computer's tools, long before a real one |
| 6 | **Pictures, sprites, sound**, handed from one program to another | R7, R9 |
| 7 | **From the cartridge and the card**, and compiled on the K2 | R1, R10, R15. That is version 1 |

The goals in R16 are what we aim at. If step 1 shows that a change costs more than a thousandth of a second, or step 3 that the card is too slow, we stop and think again before going on.

## 9. What stays from the older designs

Point by point in [REQUIREMENTS.md](REQUIREMENTS.md). In short:

- **Stays:** 8 KB blocks and a table for each program, one page of code that runs across a change, starting programs at a fixed place, a short list of calls, one way for files and devices, testing on the machine by a tool, and the log of what a person had to do by hand.
- **Goes:** turns that end only where a program agrees, OS-9 as the model, 64 KB banks, a second processor for the card, and pointers that the system checks at each use. They belonged to another computer.
- **Changes:** our own compiler instead of Mad Pascal; Core2x instead of the core the K2 comes with; our own kernel instead of a supervisor on top of the existing one. That design remains the shorter way to a demo, if one is wanted before.

## 10. Risks

| | What we do |
| --- | --- |
| The card's driver harms a card | Images and other computers' checking tools first; a backup of the real card before each trial, by a script |
| Core2x is not in the family's K2 yet, or behaves otherwise than the emulator | Step 1 is tried on the K2 early. How the present core comes back is written down and tried before |
| Forge uses the kernel in more ways than thought | The list for step 4 is made by a tool, from all sources |
| The kernel becomes too large or too slow in Pascal | Measured at each step. A part that needs it is written in assembly |
| Somebody else's code slips in under a licence that does not fit | R11, and the rules in [BORROWED.md](BORROWED.md) |
| A device behaves on the K2 otherwise than in the emulator | The emulator has no optical keyboard, and its mouse has two buttons. Each driver has a small test program of its own for the real machine |

## 11. Open

The first ones, which shape everything else, are in [REQUIREMENTS.md](REQUIREMENTS.md), section 7. Beside them:

1. Does it take the place of the old kernel in the K2's flash some day, or does it always start from the cartridge? Proposal: the cartridge, for the K2 stays as it was without it.
2. Is Core2x to be the K2's usual core from then on? The arcade games and Forge have to be tried with it.
3. Its name on the screen: PascalOS, or simply Forge?
4. Licence: Apache 2.0, like the others? [BORROWED.md](BORROWED.md) is written as if it were.
5. **Answered:** FAT32 by the library of van den Hoef and Steil: BSD licence, 8.6 KB of code.
6. **Answered:** the family's K2 has the mechanical keyboard. So its driver is written first.

## Sources

- [DiscoBSD](https://github.com/chettrick/discobsd)
- [Memory management of the F256 and K2](https://f256wiki.wildbitscomputing.com/index.php/Memory_Management)
- [Core2x short specification, 7 August 2025](https://github.com/Nitrobotics/Wildbits/blob/main/Docs/F256K2x_Cores_Core2x_ShortFormSpec_Aug7th.pdf)
- [The K2 emulator with Core2x](https://github.com/cc8b/wildbitsk2-emu)
- [k2lib](https://github.com/cmassat/k2lib)
- [AExp-K2](https://github.com/mbrukner/AExp-K2), read on 31 December 2026: `K2/README.md`, `K2/vhdl/avm_mig_bridge.vhd`, `K2/ip/DDR3_CTRL/mig_a.prj`
