# The kernel, as it is

**Step 5, 1 January 2027:** memory, programs that start and end, signals, pipes, `select`, the keyboard, the card, to read and to write, and the calls of the K2's kernel before this one: **Forge runs, starts its programs, and they save.** 24 KB, 10 KB for those calls and for starting programs, and 11 KB for the FAT32 library:

| | |
| --- | --- |
| [kernel/door.pas](kernel/door.pas) | 2.4 KB at `$E000`, in the block that everybody sees: the way in and out, and who is next. Nearly all the assembly, about 230 instructions |
| [kernel/kernel.pas](kernel/kernel.pas) | what a call does: `work`; and what each picture brings: `picture` |
| [kernel/memory.pas](kernel/memory.pas) | blocks: given out, taken back, copied |
| [kernel/programs.pas](kernel/programs.pas) | who there is, who waits for what, signals |
| [kernel/files.pas](kernel/files.pas) | the numbers that programs read from and write to; pipes; `select` |
| [kernel/card.pas](kernel/card.pas), [devices/fat32.s](devices/fat32.s) | files and folders on the card: our part, and the library |
| [kernel/older.pas](kernel/older.pas) | the calls of the kernel before this one |
| [kernel/starter.pas](kernel/starter.pas) | makes a program out of a file on the card, one of ours or a `.pgz` |
| [kernel/keys.pas](kernel/keys.pas), [kernel/screen.pas](kernel/screen.pas) | the keyboards; letters on the screen |
| [kernel/shared.pas](kernel/shared.pas) | what the door and the rest both know, each at a fixed place |

All but the door lies in the kernel's own memory, from `$2000` on. There it has 24 KB, of which all but 160 bytes are used: what comes next needs another place, as `older.pas` has. To save room, many procedures have no variables of their own: those cost much more code. The library has two blocks of its own, which are seen only while it works, and so have `older.pas` and `starter.pas`, one each. These two are programs of their own for the compiler, like the door.

**Where it lies:** [kernel/shared.pas](kernel/shared.pas) says it. What changes is in the blocks 6 and 7, for these two the kernel before this one kept, and programs of today leave them alone. The code is in 40 to 46, until it can lie in the cartridge (step 7).

## What one sees

`build/os/step1.pgz` starts five programs, each in a line of its own:

| | |
| --- | --- |
| `watch` | says how many pictures the clock has counted, and whether the multiplier can be kept (below) |
| `polite` | counts, and gives its turn away each time |
| `greedy` | counts, and never lets go |
| `sums` | works out the same again and again, with all that could be spoiled: multiplication, division, the stacks, texts, recursion, tables. It counts what comes out wrong, and that must stay 0 |
| `sums` once more | the same |

On Core2x all but the first block of each lies behind the first 512 KB.

`build/os/step2.pgz` starts `births`. It starts 200 programs one after the other, every fourth of which becomes another one; then so many at once that there is no more room; then some that make a mistake, leave children behind, or ask for a program that is not there. After each it looks whether every block has come back.

`build/os/talk.pgz` looks at pipes, signals and `select`, eleven things in all. `build/os/typing.pgz` wants a person: RUN/STOP ends an endless loop; a second program catches it and says so, until the key is held for a second; then it writes what is typed.

## Memory

| | Programs | Kernel |
| --- | --- | --- |
| Table of the MMU | **0**, written anew at each change of program. It is the only one that reaches all 2 MB | **1**. It changes only for the window |
| `$0000-$1FFF` | its own zero page and stack | its own |
| `$2000-$BFFF` | the program | its code; from `$8000` on two windows, through which it sees any blocks of the first 512 KB |
| `$C000-$DFFF` | registers, or the letters of the screen: what `$0001` says | registers |
| `$E000-$FFFF` | the kernel: the same block for all, with its variables | |

The open question was whether each program should have a table of its own. It should not: writing the table takes about 6 of the 32 microseconds of a change, and there are only four of them.

The first block of a program, with its stack, lies in the first 512 KB, as the kernel looks into it. So there are two lists of free blocks, one below 512 KB and one above; taking and giving back is a few instructions, without a search. The processor copies, whole blocks for `fork` as well: with Core2x by the 65816's block move, which reaches all memory, from the door's block, for while it works only that one is seen at its place; with the first core through the two windows, for there long addresses stay within 64 KB.

**A program can have 56 KB.** Where others see the registers, `$C000-$DFFF`, it then has memory of its own, for `$0001` says so while it runs. It cannot look at the registers any more, which is what the kernel is for. Our routines that multiply and divide switch for a moment: `src/run/65c02/bare.s`.

**Code is shared.** After `fork` both programs have the same blocks of code; only what may change is copied. A shell of 56 KB needs 24 for a copy of itself. So nobody may change his own code, and that is also where Pascal's constants with a type lie.

Where a program has no memory it sees its own first block once more. What it spoils there is its own.

## Programs

| | |
| --- | --- |
| `fork` | copies all blocks, and two go on |
| `execute` (`execve`) | another program takes the place of this one. Its first block stays as it is, and there lies what it is told: words at `$0300`, and names with values at `$0800`. So nothing has to be copied |
| `quit` (`exit`) | gives everything back. Its number stays until somebody has asked for it |
| `wait` | who has ended, and how |
| `getpid`, `getppid` | numbers go up to 30000 and begin again, as in BSD |
| `blocks`, `images` | our own: how much is free |

Sixteen programs at most. Two are always there: **`idle`** runs when nobody else can; **`init`** starts the others, and adopts those whose parent has ended, as in Unix.

A mistake in a program, such as an index that is too large, ends this program, with the number of the mistake. The unit `Os` does that.

## Signals

`INT` 2, `KILL` 9, `PIPE` 13, `ALRM` 14, `TERM` 15 and `CHLD` 20, with BSD's numbers. What happens:

| | |
| --- | --- |
| Nothing was said | the program ends, and `wait` tells 128 and the number. `CHLD` does nothing |
| `signal(s_int, 1)` | nothing |
| `signal(s_int, word(@p))` | `p` is called, wherever the program is just then, and afterwards it goes on there. `p` is an `interrupt` procedure, for it may come in the middle of anything, also of a multiplication |

While `p` runs, no other signal is delivered but `KILL`. If the program was waiting in a call, this call comes back with `$FFFF`, and nothing was done: BSD's `EINTR`. After `execve` nothing has been said, after `fork` the same as before. `init` and `idle` cannot be ended.

**RUN/STOP** sends `INT` to the program in front, and `KILL` when it is held for a second. `to_front` says who that is; when it ends, it is the one that started it.

## Reading and writing

Each program has sixteen numbers, 0 to 15. `fork` gives the child the same ones, `execve` leaves them, `dup2` makes one lead where another one does: all that a shell needs for `a | b > c`. 0 is the keys, 1 and 2 the screen. Or a file on the card.

- **A pipe** holds 4096 bytes. What is not longer than that gets into it in one piece. Who reads gets what is there, and 0 when nobody can write any more. Who writes where nobody reads gets `PIPE`.
- **`select`** waits until one of several numbers has something to read, or for a time. `sleep` is made from it.
- **Keys** come one by one, as they are typed, without being shown, or, if somebody has said so with `terminal`, as whole lines that can be corrected and are seen, as in BSD. CONTROL D ends them.
- **`/dev/null`** and **`/dev/tty`** can be opened. They are not on the card.

## The card

`open`, `read`, `seek`, `close`, `stat`, `chdir`, `getcwd`, and `next_entry` for folders (BSD's `getdirentries`, one at a time). `errno` says why something did not work, with BSD's numbers. Names are as in Unix: `/one/two`, `../x`, long ones too, small and large letters mean the same. Each program has a folder that it is in; a child begins in that of its parent.

**Programs start from the card:** `execute` looks first among those in memory, and then takes the name as a path. Such a file is made by `tools/make_program.py`: `POS1`, how much memory it wants, how long its code is, and the code. What a program is given as a text it finds with `texts`.

**The FAT32 library** is that of Frank van den Hoef and Michael Steil, which the Commander X16 uses, under a BSD licence with two clauses: [NOTICE](NOTICE). It lies unchanged in [third_party/fat32](third_party/fat32). It is written for the assembler ca65; [tools/from_ca65.py](../tools/from_ca65.py) translates it into the language of ours, and makes our few changes: the K2's registers, eight open files in place of four, and without what belongs to the X16's own memory. ca65 makes the same of it, byte for byte. So it can be assembled on the K2 as well.

**Writing:** `create` makes a new file, in place of one that was there; `append` writes behind what is there; `unlink`, `rename`, `mkdir` and `rmdir` do what they do in Unix. After `dup2` what a program prints goes into a file. Each file gets the time of the K2's clock.

- **What is open is safe.** The library itself does not look. The kernel knows the path of each open file, and neither it nor a folder above it can be written anew, renamed or taken away meanwhile: error 26.
- **A folder keeps its place.** It can get another name, but not go into another folder: error 18. In FAT32 each folder also says where the one above it is, and the library does not change that.
- **When the card is full,** the file keeps what fitted, and the call gives error 28. Two things had to be caught for that, [devices/fat32_ours.s](devices/fat32_ours.s) and `put_` in `card.pas`. After a write for which there is no room the library does not know any more where it is, and the next byte would go into the table of all files. And a new folder would stand there, and lie nowhere.
- **What is being written can be read.** The library enters a file's size into its folder only when it is closed: a log that a program keeps open for days would be empty for everybody else, and after the power went off. So `take` in [devices/fat32_ours.s](devices/fat32_ours.s) has the sizes of all such files entered before something is opened or looked for. Who opens a file meanwhile reads what has been written until then.
- The library does not look at what the card answers to each block it gets. A card that is broken is noticed only when it is read.

**`tests/test_writing.py` tries it,** on cards of 34 to 70 MB that it makes by chance. A program under PascalOS works through a list, such as: a new file, 20,000 bytes, another one beside it, a new name, away with the first one. Then the card is looked at with the tools of Linux: is everything there that must be, byte for byte, nothing else, and does `fsck.fat` find nothing? A fifth of the cards has almost no room, and in another fifth the power goes off in the middle: then all files that had nothing to do with it must be as they were. On 2 January 2027: 2000 cards, 130,000 doings, **none wrong**, on both cores. One thing cannot be avoided on such a card: when the power goes off in the very moment of a `rename`, the file is there under both names, and they mean the same one. `fsck` or the Mac's First Aid sets that right; until then, do not take one of them away. The Mac's own `fsck_msdos` finds nothing on the five cards it was given.

| 200 KB onto the card, in the emulator | |
| --- | --- |
| Core2x | 125 pictures, 96 KB a second |
| The first core | 233 pictures, 51 KB a second |

`build/os/step5.pgz` tries it on a real K2, in a folder `Tried` of its own.

**On a real K2** with the first core, 1 January 2027: 2021 files in 112 folders of a card of 32 GB were seen in 1259 pictures, 200 KB read and right, and a program started from there. 128 KB took 103 pictures.

`tests/test_files.py` makes cards by chance, of 34 to 200 MB, with long names, folders in folders and files that lie in pieces. A program under PascalOS reads all of it, and every name, length and sum must be right.

| 128 KB from the card | PascalOS | The old kernel |
| --- | --- | --- |
| Core2x | 53 pictures, 150 KB a second | 57 |
| The first core | 104 | 114 |

Limits: eight files at a time, for all programs together. While the kernel reads, no other program runs; 512 bytes take about 3 ms. Names with letters from outside Western Europe, such as Bulgarian ones, show `?`. The card is asked before each `open` whether it is still the same; if not, what was open on the old one gives error 5.

## Programs of the kernel before this one

Forge, its games and the Editor know nothing of PascalOS. They call at `$FF00` what the K2's own kernel has there. [kernel/older.pas](kernel/older.pas) answers in the same way: events in a queue, files and folders, clock, timers, and `-`, which starts a `.pgz`. Nothing is taken from that kernel, which is under the GPL: its documentation says what each call does, and [steps/asks.pas](steps/asks.pas) asked it what it really says. `tests/test_older.py` runs that program under both and compares 256 answers, 365 more about writing, 216 keys, and what is on the card afterwards: **all the same, on both cores,** but for two things where ours is meant to be another one. Who opens a folder to write on it loses it there, with all that is in it; here it is refused. And a new name without a folder is taken as that kernel's documentation says: the file stays where it is. There its first letters get lost.

- **One at a time.** It has the processor's table 3, as today, and may change it as it likes. It may use all of the first 64 blocks that nobody else has. Beside it PascalOS's own programs go on.
- **`desk`** starts Forge, and starts it again when it, or a program that it has started, ends. So a game ends at once and not with a restart of the K2. For that Forge's programs have three bytes more: `jsr $FF1C`, a call that the old kernel has as "reserved", and which does nothing there. A program without them starts the K2 afresh, and then the old kernel is there again.
- **Nothing protects the kernel from them.** Pascal within the Editor uses nearly every block, also those where the kernel's code lies now. So that has to wait for step 7.
- **Not yet:** the mouse, joysticks, and the network.

`make os` makes `step4.pgz`. It looks for Forge at `/System/Forge/forge.pgz`.

## The keyboard

Two are asked once for each picture: the one that is built in, and one at the PS/2 socket. Built in is either the optical one, a queue at `$DDC0`, or the mechanical one, a grid of 8 by 9 at the second VIA, `$DB00`. The K2 says at `$DDC1` which. The letters are those of the keys, with shift, control and caps lock; a key that is held repeats after half a second. Arrows are 2, 6, 16 and 14, as with the old kernel, F1 to F8 are 129 to 136.

## In and out

There are two ways in, and for each of them something different lies on the program's stack while others run:

| | What is kept | |
| --- | --- | --- |
| It calls: `jsr $FE00`, the number in A | `$0001`, the flags, where it goes on | A, X, Y and the multiplier may change in a call, so nobody has to keep them. What it gives back is in A and X |
| The clock breaks in | also A, X, Y, and what stands in `$DE00-$DE07` | it expected nothing |

Who is next is found at the door, without the kernel's own memory and stack, and so are the answers to `getpid` and `ticks`. For all other calls these are put in place, and Pascal goes on: `work`. On the way out, table 0 is written only if it is another program's turn.

- **No other program interrupts the kernel.** Interrupts come while it works, but only leave a note, and it looks after that when it is done.
- **The clock** is the beginning of a picture, 60 or 70 times a second. Each time the kernel looks at the keys, and at who wanted to be woken; that takes about one hundredth of the time. After two of them a turn is over. Who gives its turn away leaves a whole turn to the next one.
- **A program that waits:** its call is made once more when it is woken. So the kernel needs only one stack, not one for each program as in BSD, and a program sees no difference.

## How long it takes

`programs/turns.pas` and `programs/calls.pas`, in the emulator. On a real K2: to be measured.

| | Goal (R16) | Core2x | The first core |
| --- | --- | --- | --- |
| Changing to another program, by a call | 50 µs | 33 µs | 66 µs |
| A quick call: `getpid`, `ticks` | 20 µs | 6 µs | 11 µs |
| A call into the kernel that changes nothing | 20 µs | **32 µs** | 65 µs |

The 32 µs are more than wanted. Most of it is Pascal looking for the right call one after the other; a table would do it. That waits until all calls are there.

Two programs that send two bytes to and fro through two pipes, 500 times, need 127 pictures with Core2x: 2 ms for each change, with four calls in it that copy something.

200 times `fork`, `quit` and `wait` take 738 pictures on a real K2 with the first core, 60 ms each, with programs of 40 KB: 12 ms for each block. With Core2x, in the emulator, 570. Until 1 January 2027 the DMA copied them, and in the emulator that was all right. A real K2 put two wrong bytes into the blocks, 1 KB behind their beginning, and the new program ran into nonsense. So the DMA is not used any more. What a shell does most is `fork` and at once `execve`: BSD has `vfork` for that, which copies nothing.

When the clock breaks in, about 90 cycles are added for what has to be kept: 7 µs, counted from the instructions and not measured.

## Agreed turns or the clock

Both were tried, as planned. `-d AGREED` builds the kernel without the clock:

| | By agreement | By the clock |
| --- | --- | --- |
| Two polite programs | take turns exactly | the same |
| One that never lets go | **the others stand still for ever** | everybody goes on |
| What must be kept | three bytes | fourteen |

So the clock ends a turn. That answers question Q8 of [REQUIREMENTS.md](REQUIREMENTS.md).

`-d SPOIL` builds one that forgets to put the multiplier back. `sums` then finds mistakes, which shows that it would notice.

## What only a real K2 can say

1. **Can what was written to `$DE00-$DE07` be read again?** Yes, seen there. The kernel relies on it.
2. Do the four quarters of the 2 MB lie behind one another? If not, the second `sums` does not come up.
3. The times. Of `fork` they are known, see above.
4. The mechanical keyboard: where each key lies is from MAME and k2lib. (The optical one works there, tried by typing.)

Seen there on 1 January 2027, with the first core: step 0, step 1 for seven minutes without a wrong sum, the optical keyboard, all of `births`, all of `talk`, and step 3. [machines/f256k2/tools/on_k2.py](../machines/f256k2/tools/on_k2.py) starts a program over the USB cable, and reads what `print` wrote.

## How it starts

The old kernel uses block 7 while it reads the card. So [kernel/loader.pas](kernel/loader.pas) is started first, with our door waiting in block 47. It switches interrupts off, copies it to its place and goes there. [tools/make_os.py](../tools/make_os.py) puts door, kernel, loader and programs into one file.

A program for it says `{$BARE}` and begins at `$2000`:

```pascal
{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Polite;
uses Os;
```

It has no screen of its own yet: all write into the same one.

## What is missing

- **Of step 2:** mouse, joystick and a finer timer; a page that says so when the kernel itself fails; putting a program aside and going on with it (`TSTP`, `CONT`).
- Programs that use the floating point unit of Core2x, or the adder at `$DE08`, must not be interrupted: that is not kept yet.
- The pipes are slower than they need be: each call copies its arguments with the routine that is made for large pieces.
