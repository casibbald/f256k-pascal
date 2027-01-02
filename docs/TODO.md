# To do when the K2's 2 MB can be used

A K2 has 2 MB of fast memory. With the core it comes with, a program gets 512 KB. The core called Core2x opens all of it, and is twice as fast. In the emulator that works today, and the kernel and SuperBASIC of November 2025 start there unchanged (tried on 31 December 2026). So what is on this page is made and tried in the emulator. On a real K2 it waits until that K2 has the core.

## First of all

- [x] In the emulator: a value in each of the four quarters of the 2 MB, by the memory table, and copied there and back by the DMA
- [x] The kernel of today starts on the emulated Core2x
- [x] Everything there is today, tried on it unchanged: the Editor, the compiler, all test programs
- [x] Find out which core is there: bit 7 of `$D6A7` on I/O page 0 is set on Core2x
- [x] The kernel gives programs a memory table that reaches only the first 512 KB. With bit 3 of `$0000` the 65816 sees all of the SRAM without a table, so the large heap uses that
- [x] On a real Core2x: does the DMA work at any time, or only while no picture is drawn? Only then, says the community, so the large heap does without it since 31 December. The emulator does not show it: there the DMA is done at once
- [ ] Try the large heap on a real Core2x. Should its memory from `$080000` on not be found, the program takes 64 KB below as on today's core
- [ ] For whole blocks, if they are needed: table 0, whose blocks have ten bits: the first 512 KB are `$00` to `$3F` as today, the others `$100` to `$13F`, `$200` to `$23F` and `$300` to `$33F`; `$40` to `$7F` stay the flash
- [x] A program that uses nothing from this page stays the same and runs on every K2. One that uses the large heap runs there too, with 64 KB of it
- [x] `machines/f256k2/tests/k2.sh` takes either core: `K2CORE=--core2x`

The K2 also has 128 MB of slower memory (DDR3). Core2x does not let a program reach it: the wiki calls it planned, with a place kept for a window at `$200000` to `$9FFFFF`. Other cores do use it, so the board can. That is a matter of the core, not of the kernel, so nothing here counts on it. More in [the plan for PascalOS](../pascalos/PRD.md).

## The language

| | What it is | Why it waits |
| --- | --- | --- |
| Interfaces that count who uses them | an object goes when nobody needs it any more | The counting code in every assignment. The specification itself says "no reference counting", so whether we want it is open |
| `list` with values of different types | | Each entry has a type and a place on the heap |
| `async channel`, and channels that keep many messages | | Their messages are on the heap, and everything that runs beside the rest needs a stack of its own. Simple channels that take turns can come before |
| Regular expressions in the language | | About a part of the compiler and one of the run-time. As a unit they are possible today |
| Optimising over the whole program: leaving out what is never called, `{$UNROLL}`, choice of registers | | The program would have to be kept as a tree. More memory makes that possible, but it also means more than one pass, so it would be a second way to compile, for finished programs |

`ansistring` is done ([SUPERPASCAL.md](SUPERPASCAL.md)). So are `unicodestring` and arrays that can grow. Lists can use the same heap.

Still open with `ansistring`:

- [ ] `s := s + 'x'` and `s += 'x'` in place, without copying the whole text
- [ ] Constants with a type
- [ ] Functions that give back a record with such texts in it

And with arrays that can grow:

- [x] `push`, `pop`, `insert`, `delete`, joining with `+`
- [x] One of them for a parameter `a: array of integer`. When `raise` leaves such a call, its copy in the 40 KB is not given back yet
- [ ] Quicker access in loops: the piece found once, and a part of it kept in reach

## What the heap needs for that

- [x] A heap outside the 40 KB. A place there has two bytes, in steps of 32. The pointers of today stay as they are
- [x] A way to it: on Core2x the 65816's long addresses, otherwise two places of 8 KB. An assignment takes 2,100 cycles and 3,100, putting two texts together 5,800 and 8,400
- [x] Putting free pieces together again, and a clear sentence when nothing is left

## Limits that can go up

| | Now | |
| --- | --- | --- |
| A program with its variables, stack and heap | 40 KB; the code of its units may lie outside | The program's own procedures can go into blocks too, and large arrays |
| Units' code beside pictures and sprites | what the text leaves free of 64 KB | blocks of their own |
| One procedure | 8 KB | stays, as long as code is seen through a place of 8 KB |
| The program's text with all it includes | 64 KB, and one unit at a time | |
| Names in the program or unit that is being read | about 330, and 170 types | A second block, and a longer number for a type |
| Names of all units together | about 900 | |
| Units | 31, seven deep | |
| A file that is open; all of them together | 128 KB; 136 KB, and 8 KB beside a picture | |
| Units compiled once and kept | compiled again each time | They could stay in memory from one F5 to the next |
| The compiler | 82 of 96 KB used; each of its parts must fit in 8 KB | More parts |

## The compiler in Pascal

It is there, and compiles itself: [SELFHOST.md](SELFHOST.md). With 137 KB it does not fit beside a large program in the Editor, so it is a program of its own, `pascalc.pgz`. What is still to come stands there too.

## With the kernel of November 2025

- [ ] `reset` of a file that is not there costs one of the kernel's 15 places for open files, until the K2 is switched off ([why](SHELL.md#the-kernel-and-opening-what-is-not-there)). The run-time should look into the folder first, as the unit `Folders` does. With a newer kernel in the flash it does not matter

## The shell and Git

- [x] A shell, and Git without a network: [SHELL.md](SHELL.md)
- [ ] `push` and `pull` through the device with WiFi
- [ ] Read packs; write smaller objects
- [ ] Merge
- [ ] Come back to the shell after `run`: PascalOS

## What more memory does not change

- The processor still sees 64 KB at once, unless a program uses long addresses. Code and variables that are used all the time stay in the 40 KB.
- `string` stays as it is, with up to 255 letters. It is quicker, and it is what a child learns first.
- `case`, sets and array indexes with a `longint` are a question of the code, not of memory.

The Editor's part of this list, and that of Forge's other programs, is in [Forge's roadmap](https://github.com/casibbald/f256k-forge/blob/main/docs/ROADMAP.md).
