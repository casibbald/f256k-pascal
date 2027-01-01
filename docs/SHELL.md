# A shell and Git, on the K2

`psh.pgz` is a shell in the manner of `sh` and `ksh`, with Git built in. All of it is written in our Pascal, in [shell/](../shell). Start it from Forge, or in SuperBASIC with `/-` and its name. `help` says what there is, `exit` ends it.

```
/ $ cd /Projects/game
/Projects/game $ git init
/Projects/game $ for f in *.pas; do wc -l $f; done | sort | tail -n 3
/Projects/game $ git add . && git commit -m "It moves"
```

It has to be started from the card, not in the Editor, for it uses memory that the Editor and the compiler need for themselves.

## The shell

| | |
| --- | --- |
| Files | `pwd cd ls [-l] cat cp mv rm [-r] mkdir rmdir touch` |
| Texts | `echo head tail wc grep [-i -v -n] sort tee date sleep clear` |
| Where it comes from and goes to | `a \| b`, `> file`, `>> file`, `< file`, also behind `done`, `fi` and `}` |
| One after the other | `a; b`, `a && b`, `a \|\| b`, `! a`, `# not this` |
| Values | `x=5`, `$x`, `${x}`, `$1`, `$#`, `$*`, `"$@"`, `$?`, `$(command)`, `$((x * 2))`, `"..."`, `'...'`, `\`, `*` and `?` in names |
| Choices | `if ... then ... elif ... else ... fi`, `[ -f x ]`, `[ -d x ]`, `[ -z "$x" ]`, `[ a = b ]`, `[ 3 -lt 5 ]` |
| Again and again | `while ... do ... done`, `until`, `for x in ...`, `break`, `continue` |
| Procedures | `name() { ...; }`, `return 1` |
| Scripts | `sh file`, `. file`, or just `name` when there is a `name.sh`. `/profile.sh` is done at the start |
| Programs | `run paint.pgz picture` starts a program. It takes the place of the shell and does not come back to it: that needs [PascalOS](../pascalos/PRD.md) |

Up and down bring back earlier lines, TAB completes a name. RUN/STOP ends the whole shell.

Different from `sh`: no `case`, no `&`, no `2>`, no here-texts; a value or a word has at most 255 letters, a word that is given to a command 100.

## Git

| | |
| --- | --- |
| `git init`, `git config user.name "Ana"`, `git config user.email a@b.c` | begin. `git config k2.zone +0200` says how far the K2's clock is from the time of Greenwich |
| `git status`, `git diff [file]` | what was changed |
| `git add file`, `git add .`, `git rm file` | for the next commit. `.gitignore` is heeded: names, `*.ext`, `folder/` |
| `git commit -m "..."`, `-a` | |
| `git log [--oneline] [-5]`, `git show HEAD~2:file` | what was kept, and a file as it was then |
| `git branch`, `git branch -d name`, `git switch name`, `git switch -c name`, `git restore file` | |

What lies in `.git` is the same as with the Git of any other computer. Put the card into one, and its Git goes on with it, and the other way round. `tests/test_git.py` lets both work in turn on one folder, and each has to find what the other did.

What is not there yet:

- **Packs.** Git puts older commits together into one file. This one does not read that. On the other computer: `mkdir ../packs; mv .git/objects/pack/* ../packs; for p in ../packs/*.pack; do git unpack-objects < $p; done`.
- **`push`, `pull`, `fetch`, `clone`.** Until then the card carries it from one computer to the other.
- **`merge`, `rebase`, tags that are made here.**
- Files of more than 64 KB. `git diff` takes files of up to 16 KB and 1200 lines.
- What is written is not made smaller. Git on other computers does that the next time it cleans up.

How long it takes, on an emulated K2 of today (6.29 MHz): `git add .` with eleven small files 11 seconds, the commit 3, `git status` after it 9. Most of that is the sum (SHA-1) over every file, and the card.

## Where Git could do its work

The K2 need not do all of it. Each of these jobs is behind a few procedures of its own, so that another way can take their place without a change in the rest:

| The job | Where it is now | What it takes | Who else could do it |
| --- | --- | --- | --- |
| The sum of every file and object, SHA-1 | `units/sha1.pas`: `sha_begin`, `sha_byte`, `sha_end` | about 650 cycles for a byte: 10 KB take one second, half of that with Core2x | the FPGA. 80 rounds are 80 clocks or so for 64 bytes: then the card is the slowest part |
| Unpacking and packing (zlib) | `shell/objects.pas`: `load`, `out_byte` | unpacking is done, packing is left out | the FPGA, or the device with the network |
| Reading and writing files | `units/streams.pas` | the kernel | PascalOS |
| Talking to a server | nothing yet | Git over `https` needs encryption, which is the hardest part for a 65C02 | the device with the network |

Three ways, which do not exclude each other:

1. **All on the K2**, as it is now. It works everywhere and needs nothing else. For a few dozen source files that is enough.
2. **The FPGA does sums and packing.** A small part with a few registers: where the bytes begin, how many, go, done, and 20 bytes of answer. `units/sha1.pas` would ask whether the core has it, and otherwise do it itself. It needs a core of our own, or a place in Core2x. For PascalOS the same part is useful to see whether a file is unharmed.
3. **The device with WiFi talks to the server.** The folder on the card stays the K2's, and commits are made on the K2. For `push` the K2 sends the objects that are missing over there through the serial line or the network chip, and a small program on that device does the encryption, the password and Git's protocol; for `pull` it sends unpacked objects back. Then no password or key lies on the card.

Proposal: 1 stays the base. 3 comes next, because without it there is no `push`. 2 waits until we make a core anyway.

To let the WiFi device do all of Git is possible too, but then it would need the files, and nothing would work without it. So we would rather not.

## How it is made

| | |
| --- | --- |
| `rooms.pas` | 160 KB in three rooms, from blocks of memory that nobody uses while the shell runs |
| `output.pas` | where commands read and write: screen, keys, file, or the text of a `$( )` |
| `commands.pas`, `scripts.pas` | the commands; the language around them |
| `objects.pas`, `index.pas`, `differ.pas`, `git.pas` | Git |
| `psh.pas` | the line that is typed |

`make build/psh.pgz` makes it here. On the K2, `pascalc` makes it too: in the simulation that takes 9.6 thousand million cycles for the small and quick form, so about 25 minutes at 6.29 MHz.

### The kernel, and opening what is not there

With the kernel of November 2025 a program must not try to open a file or a folder that does not exist. Its driver for the card then gives back the wrong number to the list of open files (`f256/fat32.asm`: `jsr kernel.stream.free` without `txa` before it). One number is lost each time, and after the second time two open files can get the same one. So `Folders` reads what is in a folder instead of trying, and `Streams` asks `Folders` first. The kernel's sources have it right since. That kernel does not say whether a name without length is a folder or an empty file, either. Newer ones do.

`reset` of the language itself still tries. With `{$I-}` and `ioresult` that is one lost number for each missing file, until the K2 is switched off. Use `exists` of the unit `Folders` before it: see [TODO.md](TODO.md).
