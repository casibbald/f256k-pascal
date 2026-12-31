# To do when the K2's 2 MB can be used

A K2 has 2 MB of fast memory. With the core it comes with, and the kernel for it, a program gets 512 KB. The core called Core2x lets a program use all of it, and is twice as fast. What is on this page waits for that core **and a kernel that runs on it**. Nothing here holds up the steps in [SUPERPASCAL.md](SUPERPASCAL.md).

## First of all

- [ ] A kernel for Core2x that reads the card, starts a `.pgz` and gives a program its blocks of memory
- [ ] Everything there is today, tried on it unchanged: the Editor, the compiler, all test programs
- [ ] Find out which core is there: bit 7 of `$D6A7` on I/O page 0 is set on Core2x
- [ ] Numbers of blocks need ten bits there: the first 512 KB are blocks `$00` to `$3F` as today, the others `$100` to `$13F`, `$200` to `$23F` and `$300` to `$33F`; `$40` to `$7F` stay the flash. The upper two bits go to `$0002` and `$0003`, and the short specification of August 2025 has them for the first of the four memory tables only. The run-time's `far.s` and the compiler's changing of blocks have to know that
- [ ] Decide what a program does on a K2 with 512 KB when it uses something from this page. Proposal: the compiler makes the same program as today as long as nothing from here is used, so it runs on every K2; one that needs more says so in a sentence when it starts
- [ ] The test that `k2emu --core1x` and `--core2x` both pass, for every change

The K2 also has 128 MB of slower memory (DDR3). No core we know of lets a program reach it: the wiki calls it planned, with a place kept for a window at `$200000` to `$9FFFFF`. That is a matter of the core, not of the kernel, so nothing here counts on it.

## The language

| | What it is | Why it waits |
| --- | --- | --- |
| `ansistring` | a text of any length, on the heap | Every `+`, assignment and parameter makes, copies and gives back memory. The heap shares 40 KB with the program and its variables, and is soon in pieces |
| `unicodestring` | the same with two bytes a letter (UTF-16) | Twice the memory. It also needs tables for large and small letters, and a way to Forge's letters, which have 256 signs |
| Dynamic arrays: `array of integer` with `setlength`, `push`, `pop`, `insert`, joining with `+` | an array that grows | As with `ansistring`: growing means having the old and the new one at once |
| Interfaces that count who uses them | an object goes when nobody needs it any more | The counting code in every assignment. The specification itself says "no reference counting", so whether we want it is open |
| `list` with values of different types | | Each entry has a type and a place on the heap |
| `async channel`, and channels that keep many messages | | Their messages are on the heap, and everything that runs beside the rest needs a stack of its own. Simple channels that take turns can come before |
| Regular expressions in the language | | About a part of the compiler and one of the run-time. As a unit they are possible today |
| Optimising over the whole program: leaving out what is never called, `{$UNROLL}`, choice of registers | | The program would have to be kept as a tree. More memory makes that possible, but it also means more than one pass, so it would be a second way to compile, for finished programs |

`ansistring` first: `unicodestring`, dynamic arrays and lists can use the same heap.

## What the heap needs for that

- [ ] A heap outside the 40 KB. A pointer there needs three bytes, or two and a block. The pointers of today stay as they are
- [ ] A way to it: long addresses of the 65816 (`lda [p],y`), or a place of 8 KB that is switched. To be measured
- [ ] Putting free pieces together again, and a clear sentence when nothing is left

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
| The compiler | 62 of 68 KB used; each of its parts must fit in 8 KB | More parts |

## The compiler in Pascal

[SELFHOST.md](SELFHOST.md) says that it would take 85 to 115 KB, which does not fit beside a large program in the Editor. With 2 MB it does. It does not have to wait for that: it can compile itself without the Editor before.

## What more memory does not change

- The processor still sees 64 KB at once, unless a program uses long addresses. Code and variables that are used all the time stay in the 40 KB.
- `string` stays as it is, with up to 255 letters. It is quicker, and it is what a child learns first.
- `case`, sets and array indexes with a `longint` are a question of the code, not of memory.

The Editor's part of this list, and that of Forge's other programs, is in [Forge's roadmap](https://github.com/casibbald/f256k-forge/blob/main/docs/ROADMAP.md).
