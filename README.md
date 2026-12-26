# Pascal for the Foenix F256K2

A small Pascal for the F256K2, in the spirit of Turbo Pascal 3.0: write a program, press a key, and it runs. It is meant for beginners from about eight years up: first programs, sorting, listings from old magazines.

**Where it stands:** the yardstick is ready, the compiler is not begun. The real Turbo Pascal 3.00A runs here on a simulated Z80 with a small CP/M, so any program can be put to it and to ours, and the answers compared.

```sh
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
.venv/bin/python tools/disks.py YOUR_TURBO_DISK.dsk originals/turbo
.venv/bin/python tools/turbo.py originals/turbo programs/bubble.pas
.venv/bin/python tools/check.py originals/turbo
```

| | |
| --- | --- |
| `programs/` | test programs, right and wrong ones, each with what Turbo Pascal 3.00A answers (`.out`) |
| `tools/turbo.py` | puts a program to the real Turbo Pascal |
| `tools/check.py` | does that with all of `programs/` |
| `tools/cpm.py` | the small CP/M |
| `tools/disks.py` | takes files from Coleco ADAM CP/M and Atari DOS 2 disk images |
| `docs/OLD_PASCALS.md` | the old Pascals we looked at, and what each can teach us |

No old compiler, manual or tutorial is in this repository, and none may be added: they belong to their owners. To run the comparison you need your own copy of Turbo Pascal 3.0 for CP/M.

What is here is under the Apache License 2.0. Turbo Pascal is a trademark of its owner; this project has nothing to do with them.
