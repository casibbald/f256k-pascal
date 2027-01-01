# All requirements and principles, collected

Before anything is built: what was wanted so far, from every source, in one place. For each point it says whether it holds on the K2. [PRD.md](PRD.md) has what follows from it for version 1. Where the two differ, this page is the older wish and the PRD the plan.

Put together on 1 January 2027. Everything marked **open** waits for an answer; section 7 has them all in one list.

**Decided since, on the same day:** early BSD is the guide, as closely as the K2 allows ([BSD.md](BSD.md)). Checked pointers are dropped for now and may come back. Modules in the manner of OS-9 are for a later version. The rows below that this changes are marked with *BSD*.

## 1. What was read

| Source | What it is | How much it still counts |
| --- | --- | --- |
| What was asked for since November 2026, in talks about Forge, Pascal and the kernel | the newest wishes | **first** |
| PascalOS repository, `docs/K2_Shortest_Path_Design.md`, 19 November 2026 | a demo on top of the K2's kernel, with Mad Pascal | second: made for the K2, but before we had a compiler |
| its `README.md`, and `background/PascalOS_A_Modular_OS9_Inspired_Teaching_OS...md` | the idea: OS-9's way, 8 KB pages, a table for each program | second: **fits the K2 best of all the older papers** |
| its `OSspecification/`, 25 specifications and an order for building them, December 2024 by their own date | a full system for a 65C816 computer of one's own, with 64 KB banks and a helper processor for the card | for its goals. Most of its details are for another machine |
| its `background/PascalOS_MemoryGuard.md` | safe memory by the compiler alone, without hardware | the goal counts, the way does not: section 4 |
| its `docs/AI_Planning/`, 13 papers | studies of Zeal 8-bit OS and NitrOS-9; a memory controller of one's own | the two studies; the controller is not needed, the K2 has one |
| The course "From resistor to compiler", year 5 | PascalOS as what the pupils build at the end | the order of learning |

## 2. Principles

They appear in nearly all sources, and nothing since has spoken against them.

| | Principle | In practice |
| --- | --- | --- |
| P1 | **Made to be understood.** Clear before clever, and before quick | a part that cannot be explained on one page is too large |
| P2 | **Pascal from top to bottom.** Programs, drivers and kernel are in one language | assembly only where the machine demands it, or where a measurement has shown the need |
| P3 | **It builds itself.** On the K2, without a PC or Mac | source, compiler and kernel are on the card |
| P4 | **The kernel is never interrupted by another program.** Programs are, by the clock | *BSD*. Before: turns that end only at agreed places |
| P5 | **Small.** A short, fixed list of calls. A new one only when a program needs it | about 40 at most |
| P6 | **A program that fails harms only itself,** and says in a sentence what went wrong | its memory and files are given back; the rest goes on |
| P7 | **Early BSD is the guide.** What is called as there does as there | *BSD*. Before: "OS-9's ideas, not a Unix" |
| P8 | **Protection from mistakes, not from malice** | |
| P9 | **Works without a network** | the network is a guest |
| P10 | **In steps, each of which can be seen and used** | no step is done because its tests pass; something has to run on the screen |
| P11 | **Measure, then make it quicker** | each piece of assembly for speed has its numbers beside it |
| P12 | **Its source is free of what does not belong to us** | [BORROWED.md](BORROWED.md) |
| P13 | **What a person had to do by hand is written down.** What is there twice becomes a script | `INTERVENTIONS.md`, from the November design |
| P14 | **For children it is invisible.** They see Forge, and every key answers at once | everything can be reached with the keyboard |

## 3. Where the old papers contradict each other

| | One says | The other says | On the K2 |
| --- | --- | --- | --- |
| Memory controller | README and teaching paper: there is one, 8 KB pages, a table for each program | specifications: there is none, and never will be | The K2 **has** one, with 8 KB blocks and four tables. The first is right |
| Unit of memory | 8 KB | whole banks of 64 KB, 254 of them | 8 KB. The K2 has 256 blocks, so a bank for every small program would be gone after 32 |
| Taking turns | agreed places only | the draft for an encyclopedia article: also by timer | by the clock, as in *BSD* |
| The processor | specifications: its own 16-bit mode is a must | November: 65C02 code | 65C02 code, as our Pascal makes it. The 65816's own mode may come when a measurement asks for it |
| Who reads the card | specifications: a second processor | November: the K2's kernel | we do, through SPI |
| Who it is for | 13 to 18 years, and universities | since December 2026: children from about eight | both. The younger ones see Forge, the older ones read the kernel |
| On what it stands | November: on top of the K2's kernel | since 31 December: in its place | in its place |
| Compiler | Mad Pascal; SuperPascal in Rust | our own, on the K2 | our own |
| Licence | the repository has the MIT licence, its README says "to be defined" | this repository: Apache 2.0 | **open** |

## 4. The requirements, one by one

**Yes**: in version 1. **Changed**: the goal stays, the way is another. **Later**: after version 1. **No**: dropped, with the reason.

### Memory

| | Wanted | Source | | Here |
| --- | --- | --- | --- | --- |
| M1 | All 2 MB can be used | talks | **Yes** | R2 |
| M2 | Each program has 64 KB of its own, with its own zero page and stack | README, November | **Yes** | 48 KB at a time, more in blocks it switches |
| M3 | Giving out and taking back is quick and needs no search | specification 02 | **Yes** | a list of free blocks |
| M4 | Memory is filled with zeros when it is given out or back | 02, 03, MemoryGuard | **Changed** | once, when it is given out: a program sees nothing of another, and the same mistake looks the same each time. By DMA if that is quick enough |
| M5 | Everything a program had is free again when it ends, in whatever way | 06, 07, 11 | **Yes** | R2 |
| M6 | Two programs share a block, if both want to | 02, MemoryGuard (`BankGrant`) | **Later** | needed for large messages |
| M7 | A pointer that the system checks at each use (`OSPointer`, MemoryGuard) | 03, 12, 16 to 22, 24 | **No**, for now | see below |
| M8 | The DDR3 as more memory | talks | **Later** | if a core opens it |
| M9 | Programs are put aside when memory is full | talks (DiscoBSD) | **Later** | the README says never; *BSD* does it, whole programs, not pages |

**Why no checked pointers.** They were the answer to a computer without a memory controller. There, any program reaches everything, so the compiler has to stand between. On the K2 each program has its own table, and a wild pointer hits the program itself. The price would be high, too: the specification counts on 10 to 40 cycles for each access. With our compiler a call with one number takes 176 cycles and a function 235, before anything is checked. What stays of the goal: indexes of arrays are checked as today, and the kernel checks the addresses and lengths it is given (C4).

Not covered by that, and to be said honestly: a program that writes to the memory tables at `$0000-$000F` can still bring everything down.

### Programs

| | Wanted | Source | | Here |
| --- | --- | --- | --- | --- |
| G1 | Several at a time, taking turns; first come, first served | all | **Yes** | R4; by the clock, *BSD* |
| G2 | A new program is started, never copied from a running one (`fork`) | README, 11, 25 | **Changed** | *BSD*: `fork` and `execve`, and `vfork`, which copies nothing |
| G3 | Each has a number, a name, a state: runs, ready, waits, ended | 11 | **Yes** | one record in Pascal |
| G4 | Whoever started it can wait for it, and gets a number back from it | 12 | **Yes** | the shell's `$?` and `&&` need it |
| G5 | A program starts another and gets the screen back afterwards | 10, talks | **Yes** | the shell's `run`; Forge and its games |
| G6 | It is noticed when all wait for each other | 11 | **Yes** | cheap: nobody is ready, and no device or clock can wake anybody. Then a sentence that names them |
| G7 | `parallel`, `forall` and channels in the language | 11 | **Later** | the compiler's [list](../docs/SUPERPASCAL.md) has them under "far out" |
| G8 | Priorities | 08, 25 | **Later** | *BSD* has them; turns are enough at first |

### Loading

| | Wanted | Source | | Here |
| --- | --- | --- | --- | --- |
| L1 | Programs are files on the card | 15, 17 | **Yes** | |
| L2 | Modules: a header with name, kind and size; can lie anywhere; one copy for many users; loaded when somebody asks | 10, 17, teaching paper, NitrOS-9 study | **Later** | decided. See below |
| L3 | Programs of today (`.pgz`) run as they are | talks | **Yes** | R9 |
| L4 | The file is checked before it runs | 05, 10, 17 | **Changed** | size and beginning, as Forge does. A sum over the whole file only for the kernel itself |

**About modules.** They solve two things: code that can lie at any address, and code that several programs share. The first the K2's tables do for nothing: each program begins at `$2000` of its own memory. The second would be worth something for us: our run-time is 7 KB at the same place in every program, so it could be one block for all of them. It has to move for that: today it lies in the same block as the zero page and the stack, which each program needs for itself. So **version 1 shares the run-time**, as BSD shares the unchanging part of a program, and has no modules.

### Calls

| | Wanted | Source | | Here |
| --- | --- | --- | --- | --- |
| C1 | One list of calls, in groups: programs, memory, files, messages, time, system | 12, both studies | **Yes** | |
| C2 | By a software interrupt (`COP`) with the number in A | 12 | **Changed** | a list of jumps at a fixed place, as in November. Quicker, and programs of today do it so |
| C3 | One set of numbers for mistakes, the same everywhere | 12, 16, 18 | **Yes** | and one sentence for each, in English and Bulgarian |
| C4 | The kernel checks what it is given | 12 | **Yes** | addresses, lengths, numbers of files |
| C5 | Pascal units for the calls, so that nobody needs numbers | 12 | **Yes** | `Folders` and `Streams` are the beginning |

### Files

| | Wanted | Source | | Here |
| --- | --- | --- | --- | --- |
| F1 | FAT32, as other computers can read it | 15 | **Yes** | R6 |
| F2 | One way for files, folders and devices: open, read, write, close | 16, Zeal study, DiscoBSD | **Yes** | *BSD*: devices are names in `/dev` |
| F3 | Each program has its own list of open files, at most 16, and its own folder | 16 | **Yes** | *BSD*: a new program inherits them |
| F4 | Every program begins with something to read from and something to write to, and who starts it may choose what | 16 | **Yes** | then the shell's `\|` and `>` work with every program, not only with its own commands |
| F5 | Letters for drives (`A:`), two parts on the card | 15, 16 | **No** | one tree with `/`, as Forge, the shell and the card have it today |
| F6 | No writing at some later time, unseen | teaching paper | **Yes** | the card may be pulled out after `close` |
| F7 | A file system of our own | teaching paper, Zeal study | **No** | |

### Devices

| | Wanted | Source | | Here |
| --- | --- | --- | --- | --- |
| D1 | Each driver is a unit of its own with the same few procedures: begin, open, read, write, control, close | 18 | **Yes** | [DEVICES.md](DEVICES.md) |
| D2 | The kernel reaches hardware only through such units (HAL) | 01 | **Changed** | yes, but as a rule for the source, not as a layer with tables. There is one machine. Whoever wants it on another exchanges the units |
| D3 | Drivers are loaded from the card while it runs | 10, 18 | **Later** | *BSD*: they are part of the kernel, in two tables |
| D4 | Interrupts do little and put things into a queue | 08, teaching paper | **Yes** | |
| D5 | 256 priorities for interrupts, handlers that programs register | 08 | **No** | one list in the source, read from top to bottom |
| D6 | Time in milliseconds with 16 bits, which begins anew after 65 seconds; the date in BCD | 13 | **Changed** | ticks of 1/60 second in a `longint`; the date as numbers |
| D7 | `sleep` lets the others run | 13 | **Yes** | |
| D8 | Serial line, printer | 18, 19 | **Later** | the serial line first, for the device with WiFi |

### Messages between programs

| | Wanted | Source | | Here |
| --- | --- | --- | --- | --- |
| I1 | Send and receive; who receives waits until something is there | all | **Changed** | *BSD*: pipes, and `select` to wait for several. In version 1 |
| I2 | A mailbox is a 64 KB bank in two halves, with up to 16 channels, locks and agreed borders | 21 | **No** | a whole bank for each pair of programs is an eighth of what the old K2 has. Locks are not needed when nobody is interrupted |
| I3 | Pipes | teaching paper | **Yes** | see I1 |

### When something goes wrong

| | Wanted | Source | | Here |
| --- | --- | --- | --- | --- |
| W1 | A failed program ends, its name, place and reason are shown, all others go on | 06, 07 | **Yes** | our run-time knows number and address already; with the program's list of lines, the line too |
| W2 | If the kernel itself fails: a page that says so, and a halt | 06, 07 | **Yes** | in plain words, with what to do next |
| W3 | A start with the least possible | 07 (safe mode) | **Yes** | a key held at the start: only kernel and shell, no Forge. And the way back to the K2's own kernel |
| W4 | A log | 14 | **Changed** | a list in memory with the last 2 KB; `log` shows it, and it goes to the card when something fails. No levels, filters or rotation |
| W5 | A watchdog that starts the machine anew | 07 | **No** | no such device found on the K2. RUN/STOP does it |
| W6 | `assert` | 06 | **Yes** | for the compiler: with the text of the line |
| W7 | A debugger: stop at a line, look into variables, one step | 23 | **Later** | wanted in the Editor, not over a serial line |

### The start

| | Wanted | Source | | Here |
| --- | --- | --- | --- | --- |
| S1 | From switching on to Forge in less than 1.5 seconds | 09 | **Yes** | to be measured; the card alone may need more |
| S2 | In fixed steps, each says that it is done | 09 | **Yes** | on the screen only when a key is held (W3), else in the log |
| S3 | A missing device is no reason to stop | 09 | **Yes** | without mouse, clock or network it goes on |
| S4 | The kernel lies on the card and can be exchanged like a file, the old one is kept | 05, 17 | **Yes** | the cartridge holds only a small loader and a kernel for emergencies. Then a new kernel needs no flashing |

S4 is new against the PRD before this page, which had the whole kernel on the cartridge.

### What comes with it

The specification (22) names ten programs as the least: shell, editor, show a file, copy, delete, rename, make and remove folders, date, help. **All ten exist** since today, in [psh](../docs/SHELL.md) and Forge's Editor. From its second list `procs`, `kill`, `free` and `ver` are missing; they need the kernel. Beyond that list there are the compiler, the assembler and Git.

### How it is built

| | Wanted | Source | | Here |
| --- | --- | --- | --- | --- |
| H1 | Parts can be left out by settings, with CMake and a file of 40 options | 04 | **No** | constants at the top of one unit. CMake does not run on a K2 (P3) |
| H2 | Tests on this computer, in a simulation, in the emulator, and on the real K2, without a person | November | **Yes** | the first three are there for Pascal. The fourth needs the K2's USB port: what it can do is not known yet |
| H3 | No C, no Rust in the system | 00 | **Yes** | tools on another computer may be in Python, as long as the K2 does not need them (P3) |

## 5. Numbers

The specifications have times for 14 MHz. Core2x has 12.6.

| | Goal there | In cycles on Core2x | What we know |
| --- | --- | --- | --- |
| Changing the program | less than 50 µs | 630 | step 1 measures it. Saving, changing a table and an empty procedure (55 cycles) leave room |
| In and out of a call | less than 20 µs | 250 | a jump, a change of table and back: possible, but tight when Pascal code is on the way |
| An interrupt, from beginning to end | less than 100 µs | 1260 | our `interrupt` procedures save everything; to be measured with the keyboard |
| Start to Forge | less than 1.5 s | | S1 |
| Filling 64 KB with zeros | 1 to 2 µs | 13 to 25 | **cannot be right**, no machine of this kind does that. Measured with DMA instead |

The PRD has a thousandth of a second as the point where we stop and think again. That stays as the limit, and 50 µs is the goal.

## 6. What this changes in the PRD

1. **Pipes** come into version 1 (I1), and something to read from and write to for each program (F4).
2. **The kernel lies on the card,** with a loader and a spare kernel on the cartridge (S4, W3).
3. **Failure** gets requirements of its own: W1, W2, W3, W4, G6.
4. **The run-time is shared** by all programs (L2).
5. **Times** to reach (section 5).
6. `INTERVENTIONS.md` begins with the first thing that had to be done by hand (P13). In step 0 there was none.

They are R12 to R17 there. R18, and changes in R3, R4 and R8, come from following BSD.

## 7. To be decided

| | Question | Proposal |
| --- | --- | --- |
| Q1 | Are checked pointers (MemoryGuard) dropped? | **decided:** yes, for now |
| Q2 | Modules in the manner of OS-9 | **decided:** a later version |
| Q3 | Kernel on the card, with a loader and a spare one on the cartridge | yes |
| Q4 | Licence: Apache 2.0 as here, or MIT as in the PascalOS repository | Apache 2.0, as everything around it |
| Q5 | Core2x only, or the K2's first core as well | Core2x only for version 1 |
| Q6 | The name on the screen | PascalOS at the start and in `ver`; children see Forge |
| Q7 | What becomes of the PascalOS repository | it stays as the archive of the older design, with a line that points here |
| Q8 | May the clock end a turn, as in BSD? The older papers were against it | **answered by step 1:** yes. It works, and without it one program can stop all others |

Nothing here stands in the way of step 2. Q5 and Q7 can wait; Q3, Q4 and Q6 as well.
