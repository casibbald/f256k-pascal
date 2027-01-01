# The kernel, as it is

**Step 2, first part, 1 January 2027:** memory, and programs that start and end. [kernel/kernel.pas](kernel/kernel.pas): 5.2 KB. Everything that is assembly stands in one procedure, `doors`, about 200 instructions; the rest is Pascal.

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

`build/os/step2.pgz` starts `births`. It starts 1000 programs one after the other, every fourth of which becomes another one; then so many at once that there is no more room; then some that make a mistake, leave children behind, or ask for a program that is not there. After each it looks whether every block has come back.

## Memory

| | Programs | Kernel |
| --- | --- | --- |
| Table of the MMU | **0**, written anew at each change of program. It is the only one that reaches all 2 MB | **1**. It changes only for the window |
| `$0000-$1FFF` | its own zero page and stack | its own |
| `$2000-$BFFF` | the program | `$A000`: a window, through which it sees any block of the first 512 KB |
| `$C000-$DFFF` | registers, or the letters of the screen: what `$0001` says | registers |
| `$E000-$FFFF` | the kernel: the same block for all, with its variables | |

The open question was whether each program should have a table of its own. It should not: writing the table takes about 6 of the 32 microseconds of a change, and there are only four of them.

The first block of a program, with its stack, lies in the first 512 KB, as the kernel looks into it. So there are two lists of free blocks, one below 512 KB and one above; taking and giving back is a few instructions, without a search. The DMA copies between blocks.

Where a program has no memory it sees its own first block once more. What it spoils there is its own.

## Programs

| | |
| --- | --- |
| `fork` | copies all blocks, and two go on |
| `execute` (`execve`) | another program takes the place of this one. Until there is a card, programs lie in memory ready to be started, and get a number as their argument instead of texts |
| `quit` (`exit`) | gives everything back. Its number stays until somebody has asked for it |
| `wait` | who has ended, and how |
| `getpid`, `getppid` | numbers go up to 30000 and begin again, as in BSD |
| `blocks`, `images` | our own: how much is free |

Sixteen programs at most. Two are always there: **`idle`** runs when nobody else can; **`init`** starts the others, and adopts those whose parent has ended, as in Unix.

A mistake in a program, such as an index that is too large, ends this program, with the number of the mistake. The unit `Os` does that.

## In and out

There are two ways in, and for each of them something different lies on the program's stack while others run:

| | What is kept | |
| --- | --- | --- |
| It calls: `jsr $FF00`, the number in A | `$0001`, the flags, where it goes on | A, X, Y and the multiplier may change in a call, so nobody has to keep them. What it gives back is in A and X |
| The clock breaks in | also A, X, Y, and what stands in `$DE00-$DE07` | it expected nothing |

Who is next is found at the door, without the kernel's own memory and stack, and so are the answers to `getpid` and `ticks`. For all other calls these are put in place, and Pascal goes on: `work`. On the way out, table 0 is written only if it is another program's turn.

- **Nobody interrupts the kernel.** For now interrupts are off while it works, which is never long. From step 2 on they come through, but only put something into a queue.
- **The clock** is the beginning of a picture, 60 or 70 times a second. After two of them a turn is over. Who gives its turn away leaves a whole turn to the next one.
- **A program that waits:** its call is made once more when it is woken. So the kernel needs only one stack, not one for each program as in BSD, and a program sees no difference.

## How long it takes

`programs/turns.pas` and `programs/calls.pas`, in the emulator. On a real K2: to be measured.

| | Goal (R16) | Core2x | The first core |
| --- | --- | --- | --- |
| Changing to another program, by a call | 50 µs | 32 µs | 64 µs |
| A quick call: `getpid`, `ticks` | 20 µs | 6 µs | 11 µs |
| A call into the kernel that changes nothing | 20 µs | **29 µs** | 58 µs |

The 29 µs are more than wanted. Most of it is Pascal looking for the right call one after the other; a table would do it. That waits until all calls are there.

A thousand times `fork`, `quit` and `wait` took 222 pictures, 3.7 ms each, with programs of 32 KB. **That is too good:** in the emulator the DMA needs no time, and on the K2 it is said to run only between two pictures. To be measured there; `births` shows it. If it is slow, the processor copies instead, which is about 5 ms for each block.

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

1. **Can what was written to `$DE00-$DE07` be read again?** The kernel relies on it, and it is so in the emulator. `watch` tries it and says yes or NO. If not, a turn must not end within a multiplication, and the compiler has to help.
2. Do the four quarters of the 2 MB lie behind one another? If not, the second `sums` does not come up.
3. The times, above all of `fork`.

## How it starts

The old kernel uses block 7 while it reads the card. So [kernel/loader.pas](kernel/loader.pas) is started first, with our kernel waiting in block 40. It switches interrupts off, copies the kernel to its place and goes there. [tools/make_os.py](../tools/make_os.py) puts kernel, loader and programs into one file.

A program for it says `{$BARE}` and begins at `$2000`:

```pascal
{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Polite;
uses Os;
```

It has no screen of its own yet: all write into the same one.

## What is missing

- **Of step 2:** keys, mouse and timer; signals, `kill` and pipes; interrupts that come through while the kernel works; and a page that says so when the kernel itself fails.
- **Room.** 5.2 of the 6 KB for code are used. What is not needed at the door moves into other blocks of the kernel's own memory before more is added.
- Programs that use the floating point unit of Core2x, or the adder at `$DE08`, must not be interrupted: that is not kept yet.
