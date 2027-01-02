# Machines

The language is the same everywhere. What differs lies here, one folder for each machine.

| | Processor | |
| --- | --- | --- |
| [f256k2](f256k2) | 65C02 | Foenix F256K2. Where it began, and the example to look at |
| [x16](x16) | 65C02 | Commander X16. A port exists, and has to move in here |
| [zeal](zeal) | Z80 | Zeal 8-bit Computer. Needs work in the compiler first |

`make` builds and tests the one for the F256K2, `make MACHINE=x16` another one. `build/` is for one machine at a time: `make clean` between them.

## Three rules

1. **Nobody has to change another machine's folder,** nor wait for it.
2. **A machine may have its own in place of any shared file** of the run-time or the units. So one begins by taking over what does not fit, and later gives back what can be shared.
3. **What all share must not get worse for the others.** Who changes `src/compiler/`, `src/run/` or `units/` runs `make test` for the F256K2 too. If only comments or names changed, the programs in `build/` must be the same, byte for byte.

## What is in such a folder

| | |
| --- | --- |
| `machine.mk` | **needed.** The processor (`CPU`), the parts of the run-time in their order (`RUN_PARTS`), and how the machine's own programs are made and tested |
| `machine.h` | **needed.** About fifteen numbers and names that the compiler has to know: where programs begin and end, which blocks or banks code may use, which part of the zero page belongs to the run-time, and what `{$IFDEF}` finds |
| `run/` | its own parts of the run-time. `run/core.s` here is taken in place of `src/run/65c02/core.s` |
| `units/` | its own units, in the same way |
| `program/` | the compiler as a program for that machine, and whatever one sees there |
| `tools/` | what makes files for it. `pack.py` has to have `pieces(run, head)`: where the parts of `build/run.bin` belong in its memory |
| `tests/` | its own tests. `memory.py` says to the simulator where a program lies. If the machine has chips that a program needs, `sim65.c`, `sim65.h` and `host.c` here are taken in place of those in `tests/` |
| `README.md` or the like | what one can do on it |

In the tools and tests `import machine` ([tools/machine.py](../tools/machine.py)) knows which machine it is, and finds its files.

## Another machine with a 65C02, step by step

1. Copy `f256k2/machine.h`, and put in its numbers.
2. Write `run/NAME.s` in place of [f256k2/run/k2.s](f256k2/run/k2.s): screen, keys, clock, beginning and end. The routines are those that begin with `p_`.
3. Take over what has to do with the F256K2's hardware. In the shared files that is:

   | | |
   | --- | --- |
   | `core.s` | `LINE`, `CODE`, where it begins; the multiplier and divider at `$DE00` (`MULA` and so on); which block is where (`SLOT1`, `SLOT5`) |
   | `real.s`, `long.s` | the multiplier and divider again |
   | `heap.s` | where the large heap lies, and how its pieces come in sight |
   | `gfx.s`, `farfiles.s` in `f256k2/run/` | pictures, sprites, sound; files |
   | `text.s`, `files.s`, `objects.s`, `consts.s`, `bare.s` | nearly nothing |

4. `tests/memory.py`, and `pieces` in `tools/pack.py`. Then `python tests/test_real.py`, `test_long.py` and `test_heap.py` say whether the run-time works, before there is a program.
5. `python tests/test_programs.py`: all of `programs/`. Most of them should work at once.
6. Last of all, the compiler on the machine itself: `program/`.

**To be shared better:** the multiplier and divider are written out in `core.s`, `real.s` and `long.s`. If they were called by name there (`umul`, `udivs`, as the port for the X16 does), a machine without them could take `real.s` and `long.s` as they are. That costs the F256K2 nothing if the assembler puts the few instructions in place.

## Another processor

This is not done by a folder alone. [The Zeal's page](zeal/README.md) says what is in the way, and in which order to go.

## What belongs to one machine only, for now

- **[pascalos/](../pascalos)**, the operating system, is for the F256K2.
- **[self/](../self)**, the compiler in its own Pascal, is made for the F256K2: `make self` takes its `machine.h`.
- **[shell/](../shell)** and **[tutor/](../tutor)** were made on it, too.

## Coming with a change

By a pull request, one matter at a time: first the machine's own folder, and separately whatever changes for all, such as a new kind of number. What is in there has to be yours or under a licence that goes with Apache 2.0, and be named. No old compilers, ROMs or manuals.
