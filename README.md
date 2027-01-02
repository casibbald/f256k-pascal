# Pascal for the Foenix F256K2, and for other small machines

A small Pascal for the F256K2, in the spirit of Turbo Pascal 3.0: write a program, press a key, and it runs. It is meant for beginners from about eight years up: first programs, sorting, listings from old magazines.

**Which machines:** the Foenix F256K2 is where it began, and this page is mostly about it. Since January 2027 each machine has a folder of its own: the [Commander X16](machines/x16) is next, and the [Zeal 8-bit Computer](machines/zeal), with a Z80, is to follow.

**Where it stands:** it works, on this computer and on a K2 in an emulator with the K2's real kernel. It has not been tried on a real K2 yet. Programs are written in the Editor of [Forge](https://github.com/casibbald/f256k-forge), the desktop for the K2: F5 runs them, and leads back to the mistake. [EDITOR.md](machines/f256k2/EDITOR.md) says how.

**Where it goes:** all of Turbo Pascal 3 that makes sense on a K2 is there. The first comforts of newer Pascals are there as well: `Result`, `break`, `+=`, `inc`, `var x := 5`, `'Hello {name}'`, procedures in variables, classes, operators for one's own types, and mistakes that a program catches itself. So are `asm ... end`, and units, with [a few to begin with](units), and with them programs of more than 100 KB. As much of SuperPascal as one pass on a K2 allows: [docs/SUPERPASCAL.md](docs/SUPERPASCAL.md).

**It compiles itself:** [self/](self) is the compiler in its own Pascal, and makes exactly itself from its own text: [docs/SELFHOST.md](docs/SELFHOST.md).

- It compiles to 65C02 machine code, about 230 lines a second, straight into memory.
- Turbo Pascal 3's language: whole numbers and reals, strings, arrays, records, sets, pointers, files, include files, procedures within procedures, recursion. Not there: `inline`, overlays, `chain`, and what calls CP/M.
- The K2's own: colours, windows, a picture of 320 by 240 dots, sprites, sound, joystick. [K2.md](machines/f256k2/K2.md) lists it all.
- A finished program goes onto the card as a `.pgz` of its own, which Forge starts like any other.
- `pascalc.pgz` on the card is the same compiler, written in this Pascal and compiled by itself. It makes programs about 11 % smaller: [docs/SELFHOST.md](docs/SELFHOST.md).
- `psh.pgz` is a shell like `sh`, with Git in it, in this Pascal as well: [docs/SHELL.md](docs/SHELL.md).
- It stops at the first mistake, shows the line, and says in a plain sentence what is wrong. An array index that is too large is noticed too.
- RUN/STOP stops a program, also one that never ends.

| | |
| --- | --- |
| ![The programs on the card](docs/images/list.png) | ![A sentence about a mistake](docs/images/mistake.png) |
| ![A small game: programs/catch.pas](docs/images/catch.png) | ![programs/picture.pas](docs/images/picture.png) |
| ![A program that asks](docs/images/birthday.png) | ![A mistake while it runs](docs/images/wrong_at_run.png) |

## How we know that it is right

The real Turbo Pascal 3.00A runs here on a simulated Z80 with a small CP/M, so any program can be put to it and to ours, and the answers compared: what is written, what is wrong and in which line.

| | |
| --- | --- |
| The programs in `programs/` | all the same |
| Those programs, with one word spoilt by chance | 97 to 98 of 100 give the same mistake in the same line; some are no mistake here any more |
| Files of records, read and written in any order, and lines, boxes and circles | beside a model of them: no difference |
| Programs made by chance, 100 to 300 lines each | of 6000, 5978 the same; 18 took too long to answer, 4 differ |
| Programs made by chance with the newer things, beside Free Pascal | of 4000, none differs |
| The compiler as the K2 runs it, beside the same C on this computer | no difference in several thousand programs |

What is done differently on purpose, and what is left: [docs/DESIGN.md](docs/DESIGN.md).

## Build it

You need Python 3 and a C compiler.

```sh
make toolchain                     # once: fetches and builds the compiler for the K2, oscar64
make                               # builds and tests
build/pascal programs/bubble.pas   # compile and run a program here
```

Then copy `build/card/Applications/Programming/Pascal` into `Applications/Programming` on the K2's SD card. `make help` lists the rest.

To compare with the real one you need your own copy of Turbo Pascal 3.0 for CP/M:

```sh
.venv/bin/python tools/disks.py YOUR_TURBO_DISK.dsk originals/turbo
make test-turbo
```

| | |
| --- | --- |
| `programs/` | test programs, right and wrong ones, each with what Turbo Pascal 3.00A answers (`.out`) and what is typed (`.in`) |
| `src/compiler/` | the compiler, in C: for this computer and for the machine itself; and its messages |
| `src/run/65c02/` | the run-time that all machines with a 65C02 share, in assembly: reals, strings, reading and writing, the large heap |
| [`machines/`](machines) | **one folder for each machine:** what the compiler has to know about it, its own part of the run-time, its units, programs, tools and tests. [How to add one](machines/README.md) |
| `units/` | units that work on all of them. A machine's own are in its folder |
| `self/` | the compiler in its own Pascal, made out of `src/compiler/` by `make self` |
| `tools/turbo.py`, `tools/check.py` | put programs to the real Turbo Pascal |
| `tutor/` | an idea being tried: a tutor for the Editor that teaches and does not do the work. [What it should be](tutor/PRD.md) |
| `docs/TODO.md` | what waits until a program can use all of the K2's 2 MB |
| [`pascalos/`](pascalos) | where this leads: an operating system for the K2 in this Pascal. [What it should be](pascalos/PRD.md). It runs already, up to a shell of its own |
| `docs/OLD_PASCALS.md` | the old Pascals we looked at, and what each can teach us |

No old compiler, manual or tutorial is in this repository, and none may be added: they belong to their owners.

What is here is under the Apache License 2.0. It is built with [oscar64](https://github.com/drmortalwombat/oscar64) by DrMortalWombat and the F256 library by Scott Duensing, which are fetched, not included. Turbo Pascal is a trademark of its owner; this project has nothing to do with them.
