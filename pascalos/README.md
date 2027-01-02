# PascalOS

A small operating system for the Foenix F256K2, in our own Pascal, that follows early BSD. It takes the place of the kernel the K2 comes with, opens all 2 MB of its fast memory, and runs several programs at once.

**The kernel has begun:** programs start others, take turns by the clock, and end. It has keys, signals and pipes, reads and writes the card, and has **a shell with its commands**, and an init. These pages say what it is to be:

| | |
| --- | --- |
| [REQUIREMENTS.md](REQUIREMENTS.md) | everything that was wanted so far, collected from all older papers, and the principles. **The questions to decide are in its section 7** |
| [BSD.md](BSD.md) | **early BSD is the guide:** what that means, the calls, and where the K2 sets limits |
| [PRD.md](PRD.md) | what it must do, how it is built, in which steps, and what is open |
| [DEVICES.md](DEVICES.md) | keyboard, mouse, card and the rest: where each driver comes from, and how much of it is assembly |
| [BORROWED.md](BORROWED.md) | what may be taken from others, how it comes in, and how they are named |
| [KERNEL.md](KERNEL.md) | **how it works**, as far as it is built, and how long things take |
| [SHELL.md](SHELL.md) | **what one types**: the commands, and the language for scripts |
| [INIT.md](INIT.md) | what runs after the start, and how to add something |
| [examples/](examples) | scripts to read and to change |
| [COMPILER.md](COMPILER.md) | what our Pascal had to learn first, and how a program without the run-time is written |

## Where it stands

| Step | | |
| --- | --- | --- |
| | Requirements and principles collected | done; what is open does not hold up the start |
| 0 | The compiler: programs without the run-time | done, also on a real K2 |
| 1 | Programs take turns, by the clock | done, also on a real K2 |
| 2 | Memory, `fork`, pipes, signals, keyboard, mouse, timer | nearly done: memory, programs, signals, pipes, `select` and the keyboard are there. Open: mouse, joystick, timer |
| 3 | The card, reading | done, in the emulator and on a K2 with the first core, with the FAT32 library of van den Hoef and Steil |
| 4 | The calls of the old kernel, for Forge and its programs | Forge, Chess, Paint and the Editor run in the emulator, on both cores; on a real K2 Chess went on with a game from the card, the others are to be tried there. Our own shell runs in the emulator. Open: Pascal within the Editor, the arcade games |
| 5 | The card, writing | done in the emulator, on a thousand cards made by chance; Chess and the Editor save. To be tried on a real K2 with `step5` |
| 6 | Pictures, sprites and sound, handed from one program to another | |
| 7 | From the cartridge and the card, and compiled on the K2 | version 1 |

## Where things will lie

```
pascalos/
  kernel/        the kernel: programs, memory, calls, interrupts
  devices/       one unit for each device
  third_party/   what comes from others, each with its licence
  NOTICE         who they are; goes out with the finished kernel, too
  programs/      the tests of each step, and the unit `Os` with the kernel's calls
  bin/           the shell and its commands
  card/          what belongs on the card beside them: /etc
  examples/      scripts
  steps/         step 0, which needs no kernel
  tests/         small programs for each step, also for the real K2
```

`kernel/`, `programs/` and `steps/` exist. A folder comes with its first file.

## Trying it

`make os` puts eight programs into `build/os`: `step0` to `step5`, `talk` and `typing`, and two files that `step3` needs: `big` and `hello`. `pascalos.pgz` is PascalOS with its shell, and `card` what it needs in `/bin` and `/etc`. On the card it goes into a folder `PascalOS`, and with it `step4` as `desk.pgz`, which starts Forge at once; Forge goes into `/System/Forge`. [tools/os_to_card.sh](../tools/os_to_card.sh) does all that. The others go into `PascalOS/Steps`. Only `step5` writes onto the card, and only into a folder `Tried` that it makes. Forge's own programs write what they save, as always. **Keep a copy of your card.** Put them on the card, and start them like any program. Only switching off ends them. `make test-card` tries everything on a K2 in an emulator.
