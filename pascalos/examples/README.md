# Examples

Scripts for [the shell](../SHELL.md), from short to longer. On the card they lie in `/PascalOS/Examples`:

```
/ $ cd /PascalOS/Examples
/PascalOS/Examples $ sh hello.sh Ana Ben
```

To change one, copy it first: `cp hello.sh /Documents`, and open it in Forge's Editor.

| | What it does | What one sees in it |
| --- | --- | --- |
| [hello.sh](hello.sh) | says hello to all names | `$#`, `"$@"`, `for`, `exit` |
| [count.sh](count.sh) | counts down | `$1` and what to do without it, `while`, `$(( ))` |
| [table.sh](table.sh) | a times table | `seq`, `$( )` |
| [quiz.sh](quiz.sh) | asks five sums, for children | `random`, `read`, `if` and `else` |
| [guess.sh](guess.sh) | a number has to be found | `until`, `elif`, `2> /dev/null` |
| [menu.sh](menu.sh) | a menu that starts commands | `while true`, `break`, a procedure |
| [notes.sh](notes.sh) | a notebook: `add`, `find`, `count` | `shift`, `"$*"`, `>>`, `grep` |
| [backup.sh](backup.sh) | copies a folder into a new one with the next free number | `[ -d ]`, `[ -e ]`, `"$from"/*` |
| [words.sh](words.sh) | which words are in a text, and how often | `while read`, pipes with loops in them |
| [tree.sh](tree.sh) | a folder, with all folders in it | a procedure that calls itself, `( )` |
| [together.sh](together.sh) | two things at once | `&`, `$!`, `wait`, `kill`, `$?` |
| [tools.sh](tools.sh) | procedures for other scripts | `return`, `. tools.sh` |
| [clean.sh](clean.sh) | takes files away, and asks each time | uses `tools.sh`; `/dev/tty` |
| [clock.sh](clock.sh), [units/clock](units/clock), [units/welcome](units/welcome) | the time, each minute, without anybody typing | units: [INIT.md](../INIT.md) |

`tests/test_examples.py` carries them out on a K2 in an emulator, and beside it with the `sh` of a Linux. But for `random` and `/dev/tty` they work on a Mac, too.
