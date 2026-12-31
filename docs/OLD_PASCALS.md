# The old Pascals

| | For | Size | What it can teach us |
| --- | --- | --- | --- |
| **Turbo Pascal 3.00A** (Borland, 1985) | CP/M, Z80 | 30 KB, with editor | The language to follow, its error numbers, and how it feels: edit, run, and back at the mistake |
| **CLSN Pascal 1.1** (CLSN Software, 1989) | 8-bit Atari, 6502 | 32 KB | That a whole Pascal fits on a processor much like the K2's 65C02 |
| **Pascal/MT+** (MT MicroSYSTEMS, 1981; the disks say 5.6, the compiler 5.5) | CP/M, 8080 | many parts, with a linker | A professional system; little for us beyond reference |

## What the real one does

Found with `tools/turbo.py`, and done the same way here:

- `maxint` is 32767, and `maxint + 1` is -32768 without a word.
- `-7 div 2` is -3 and `-7 mod 2` is -1. `round(2.5)` is 3.
- Reals have 11 digits: `1 / 3` is written `3.3333333333E-01`, with one space before it.
- Booleans are written `TRUE` and `FALSE`.
- `case` has an `else`, which standard Pascal has not.
- It stops at the first mistake, with a number and the place: a missing bracket is error 5, an unknown name 41, the wrong type 44. Dividing by zero is run-time error 02.
- Reals have a fraction of 40 bits, and what lies behind is cut off, never rounded. To write one, it is divided by a power of ten guessed from its exponent.
- `for` counts how often before it begins, so changing the variable inside does not make it longer. Afterwards the variable keeps its last value.
- `and` and `or` always work out both sides (here only until `{$B-}`).
- Each `read` or `readln` takes a new line from the keyboard. Nothing typed leaves the variable as it was.
- Only once we do otherwise on purpose: `-5 mod 7` is 5 there. See [DESIGN.md](DESIGN.md).
