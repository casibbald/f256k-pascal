# Running a program from Forge's editor with F5

Forge itself is not changed here. This is what its editor would need.

## The short way: start Pascal as a program

1. F5 saves the text, as F3 does.
2. The editor starts `Applications/Programming/Pascal/pascal.pgz` as Forge starts any program, with the path of the text as the first argument behind the program's own path.

Pascal then runs just that program, shows a mistake with its line or the program's output, waits for a key, and leaves through a reset, which leads back to Forge. This works: `make test-card` starts Pascal in just this way (`tests/start.c`).

What is missing is the way back to the same place in the text. For that, Pascal would start the editor again instead of leaving, with the path of the text and the line and letter of the mistake; and the editor would need to take a line and a letter as further arguments.

## The better way: the compiler as a part of the editor

The compiler is a part of its own (`build/compiler.pgz`, 30 KB) that knows nothing of files and screen:

| | |
| --- | --- |
| It wants | the run-time in `$0280` to `$1FFF` of block 0 and at the start of block 12; itself in blocks 8 to 11; the text from block 18 on, with a 0 behind it |
| Call | `K_COMPILE` in the run-time, from a program that has `$2000` to `$BFFF` in blocks 1 to 5 |
| It answers | in `K_PAR` (`src/k2/share.h`): the number of the mistake or 0, its line and letter, and where the program begins and ends |
| To run it | write those into the first bytes of the run-time, as `run_it()` in `src/k2/shell.c` does, and call `K_RUN` |

The editor keeps its text in far memory already, so it would only have to copy it, or tell the compiler another block. In the way is that the editor uses `$0280` to `$1FFF` itself: it would have to begin at `$2000`, or put that part aside while the compiler works.

`src/k2/messages.txt` has a sentence for every mistake.
