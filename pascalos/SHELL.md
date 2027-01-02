# The shell

What one types into PascalOS, and the language for scripts. It is close to the `sh` of Unix: who knows that one can begin at once, and read [what is different](#what-is-different-from-sh).

| | |
| --- | --- |
| [Starting](#starting) | |
| [Typing](#typing) | keys, earlier lines, TAB |
| [First steps](#first-steps) | |
| [The commands](#the-commands) | each with its switches |
| [Where it comes from and goes to](#where-it-comes-from-and-goes-to) | `|`, `>`, `<` |
| [Scripts](#scripts) | values, choices, loops, procedures |
| [Programs that work by themselves](#programs-that-work-by-themselves) | `&`, `wait`, `kill` |
| [What is different from sh](#what-is-different-from-sh), [Limits](#limits) | |
| [When something does not work](#when-something-does-not-work) | |
| [How it is made](#how-it-is-made), [A command of one's own](#a-command-of-ones-own) | |

Beside this: [INIT.md](INIT.md), what runs after the start; [examples/](examples), fourteen scripts to read and change. All samples on this page that begin with `$` are carried out by `tests/test_examples.py`, and have to give what stands here.

## Starting

`PascalOS/pascalos.pgz` on the card, from Forge's menu of applications or with `/-` in SuperBASIC. Then there is

```
PascalOS.  help says what there is
/ $
```

Before the `$` stands the folder that one is in. `forge` starts the desktop; choose Restart there, and the shell is back. `exit` ends a shell, and [init](INIT.md) starts a new one. Only switching off leads back to the kernel that the K2 came with.

## Typing

| | |
| --- | --- |
| Up and down | earlier lines, the last 24 |
| Left and right | in the line; what one types goes in there. CONTROL A and E: to its beginning and its end |
| TAB | the rest of a name: of a command at the beginning, else of a file. When there are several, as far as they are the same; TAB once more shows them |
| CONTROL U | the whole line away |
| CONTROL L | an empty screen, and the line again |
| RUN/STOP | ends the program in front; at the `$`, drops the line. Held for a second it ends a program that does not want to, too |
| CONTROL D | there comes no more: ends `cat > file`, and, in an empty line, the shell |
| ALT, or the Foenix key, with `-` `/` `=` `'` | <code>&#124;</code> `\` `~` `` ` ``, which the K2's keyboard has not |

A line that is not complete, such as a `for` without its `done`, goes on behind a `>`.

## First steps

```console
$ mkdir letters
$ cd letters
$ echo "Dear Ana," > ana.txt
$ echo "how are you?" >> ana.txt
$ cat ana.txt
Dear Ana,
how are you?
$ cp ana.txt ben.txt
$ ls *.txt | cat
ana.txt
ben.txt
$ grep -l Ana *.txt
ana.txt
ben.txt
$ rm ben.txt
$ cd ..
$ rm -r letters
```

- **Names** are as in Unix: `/Documents/ana.txt` from the top of the card on, `ana.txt` or `letters/ana.txt` from the folder one is in, `.` that folder, `..` the one above it. Small and large letters mean the same for the card, but not for `*`.
- **`*`** stands for any letters, **`?`** for one, in the last part of a name: `*.pas`, `src/?.txt`. Names that begin with a dot are left out. When nothing fits, it stays as it was typed.
- **A name with a space** needs quotes: `cat "my letter.txt"`.

## The commands

Each is a program of its own in `/bin`, but for those that the shell does itself. Several files may be given wherever `file` stands, and when none is given, most of them read what comes in.

### Files and folders

| | | |
| --- | --- | --- |
| `ls [-l] [-a] [what]` | what is in a folder, in order | `-l`: with size and time. `-a`: also what begins with a dot |
| `cd [folder]` | goes there. Alone: to `$HOME` | done by the shell |
| `pwd` | where one is | done by the shell |
| `cat file` | shows it; several: one behind the other | `-` is what comes in |
| `more file` | shows it a page at a time | space: next page, RETURN: next line, `q`: the end |
| `cp from to` | copies. Several files into a folder | `-r`: whole folders |
| `mv from to` | another name, or another folder. What was there under the new name is gone | a folder can get another name, but not go into another folder |
| `rm file` | away with it, for good | `-r`: folders with all that is in them. `-f`: not a word about what is not there |
| `mkdir folder` | a new folder | `-p`: also those above it, and it may be there already |
| `rmdir folder` | away with an empty one | |
| `touch file` | an empty file, if there is none | the time of one that is there does not change |

### Texts

| | | |
| --- | --- | --- |
| `echo words` | writes them | `-n`: without going to a new line |
| `head file`, `tail file` | the first or last ten lines | `-n 5` or `-5`: so many. `tail` looks at the last 8000 letters |
| `wc file` | how many lines, words and letters, all files together | `-l` `-w` `-c`: only these |
| `grep text file` | the lines with this text in them. `^` in front: at the beginning, `$` behind: at the end. No other patterns | `-i`: small or large. `-v`: those without it. `-n`: with the number of the line. `-c`: only how many. `-l`: only which files |
| `sort file` | the lines in order | `-r`: the other way round. `-n`: as numbers. `-u`: each only once. At most 1000 lines and 12,000 letters |
| `uniq file` | of equal lines that follow one another only the first | |
| `tee file` | what comes in goes on, and into the file as well | `-a`: behind what is there |
| `seq 5`, `seq 2 8`, `seq 10 -2 0` | numbers, one in each line | |

### Programs and the rest

| | |
| --- | --- |
| `ps` | which programs there are, with their numbers, and how much memory is free |
| `kill number` | ends it. `kill -9 number`: it is not asked |
| `sleep 5` | waits five seconds |
| `units` | what init has started: [INIT.md](INIT.md) |
| `date` | date and time, from the K2's clock |
| `random 6` | a number from 1 to 6 |
| `uname` | which machine, and which core |
| `clear`, `help`, `forge` | an empty screen; a page of help; the desktop |
| `sh file` | a script. `sh -c "words"`: these commands |

`/dev/null` takes everything and gives nothing. `/dev/tty` is the keys and the screen, even if what one reads and writes goes elsewhere.

## Where it comes from and goes to

Each program reads from 0, writes to 1, and complains to 2. At first these are the keys and the screen.

| | |
| --- | --- |
| `a > file` | what `a` writes goes into a new file |
| `a >> file` | behind what is in it |
| `a < file` | `a` reads the file |
| `a 2> file` | what it complains about goes there |
| `a 2>&1` | that goes where the rest goes |
| <code>a &#124; b</code> | what `a` writes, `b` reads, while both are running |

```console
$ seq 1 20 | grep 1 | tail -n 2
18
19
$ echo b > list
$ echo a >> list
$ sort < list
a
b
$ ls nothing 2> /dev/null || echo "There is none."
There is none.
$ for i in 3 1 2; do echo $i; done | sort > order
$ cat order
1
2
3
$ rm list order
```

## Scripts

A script is a text with commands, made with Forge's Editor or with `cat > name.sh`. `sh name.sh Ana Ben` carries it out. So does `./name.sh`, and, when it lies in `/bin`, its name alone. What stands behind a `#` is for people.

### Values

```console
$ name=Ana
$ echo "Hello, $name!"
Hello, Ana!
$ echo 'Hello, $name!'
Hello, $name!
$ n=5
$ n=$((n * 2 + 1))
$ echo $n ${n}th
11 11th
$ lines=$(seq 1 7 | wc -l)
$ echo "There are $lines."
There are 7.
```

No space may stand around the `=`. In `"..."` a `$` still works, in `'...'` nothing does, and a `\` takes away the meaning of the letter behind it. **Put `"$x"` in quotes** when there may be a space in it or nothing at all: without them it becomes several words, or none.

| | |
| --- | --- |
| `$1` ... `$9` | the words behind the script's name; `$0` is that name |
| `$#` | how many |
| `"$@"` | all, each one word. `"$*"`: all in one |
| `$?` | how the last command ended. 0: well |
| `$$`, `$!` | the number of this shell, and of the last program with `&` |
| `$PWD`, `$HOME`, `$PATH` | the folder, where `cd` goes alone, and where commands are looked for: folders with `:` between them |
| `$(command)` | what it writes |
| `$((1 + 2))` | sums, with `+ - * / %`, brackets, and `== != < > <= >=`, which give 1 or 0 |

`export x` or `export x=5` gives a value on to programs and scripts that are started. `shift` drops `$1`, and the others move up. `read a b` takes a line, its first word to `a` and the rest to `b`.

### Choices

Each command ends with a number: 0 is "well" or "true", all else is not. `if`, `while`, `&&` and `||` look at it.

```console
$ if [ 3 -lt 5 ]; then echo less; else echo more; fi
less
$ [ -d /bin ] && echo "a folder"
a folder
$ if echo one two | grep two > /dev/null; then echo found; fi
found
$ ! false && echo well
well
```

`[ ... ]` is a command, so there is a space on both sides of each word:

| | |
| --- | --- |
| `[ "$a" = "$b" ]`, `[ "$a" != "$b" ]` | texts: the same, or not |
| `[ $a -eq $b ]` | numbers: `-eq` equal, `-ne` not, `-lt` less, `-le` less or equal, `-gt` more, `-ge` more or equal |
| `[ -z "$a" ]`, `[ -n "$a" ]` | nothing in it, or something |
| `[ -f name ]`, `[ -d name ]`, `[ -e name ]`, `[ -s name ]` | there is such a file; such a folder; one of both; a file that is not empty |
| `[ ! ... ]` | the contrary |

For "and" and "or" take two: `[ -f x ] && [ -s x ]`.

### Again and again

```console
$ for animal in cat dog "polar bear"; do echo "a $animal"; done
a cat
a dog
a polar bear
$ i=3
$ while [ $i -gt 0 ]; do echo $i; i=$((i - 1)); done
3
2
1
$ until [ $i = 2 ]; do i=$((i + 1)); done
$ echo $i
2
$ seq 1 9 | while read n; do [ $n = 2 ] && continue; [ $n = 5 ] && break; echo $n; done
1
3
4
```

`for x; do` without `in` goes through `"$@"`. A `while read line; do ... done < file` goes through a file line by line.

### Procedures

```console
$ double() { echo $(($1 * 2)); }
$ double 21
42
$ small() { if [ $1 -lt 10 ]; then return 0; fi; return 1; }
$ small 5 && echo small
small
$ small 50 || echo large
large
```

Inside, `$1`, `$#` and so on are the words of the call. All other values are the same as outside. `( ... )` makes a new shell: what changes in there stays in there, also the folder. `{ ...; }` only holds commands together.

`. tools.sh` carries out a script in this shell, so its values and procedures stay. [examples/tools.sh](examples/tools.sh) is meant for that. `/etc/profile` is done in this way by each shell that one types into.

`exit 3` ends the script, with that number.

## Programs that work by themselves

```
/ $ sleep 60 && echo "The tea is ready" &
[12]
/ $ ps
/ $ kill 12
```

With a `&` behind it, a command works beside the shell. It reads nothing from the keys, but it writes to the screen: `&` is good together with `>`. `$!` is its number, `wait` waits for all of them, `wait $!` for this one. What shall run always belongs to [init](INIT.md).

`kill` asks a program to end, `kill -9` ends it. `$?` is then 128 and the number of the signal: 130 after RUN/STOP, 137 after `-9`, 143 after `kill`.

## What is different from sh

| | |
| --- | --- |
| Not there | `case`, here-texts (`<<`), `` `command` `` (take `$(command)`), `${x:-y}` and its like, `[a-z]` and `{a,b}` in names, `~`, `set`, `eval`, `printf`, `local`, `trap`, `-a` and `-o` in `[ ]` |
| `x=5 command` | sets `x` in this shell as well, and gives it on only if it was exported |
| `sh -c "..." a b` | `$1` is `a`, and not `b` |
| Sums | from -32768 to 32767. What is larger begins again at the other end, without a word |
| A mistake in the language | ends a script, as in `sh`, with 2 |
| `$(ls)` and the like | at most 255 letters; the rest is lost, and the shell says so. For more: <code>ls &#124; while read name; do ... done</code> |

The [older shell, psh](../docs/SHELL.md), is one single program for the K2's first kernel. It has Git, which this one has not yet.

## Limits

| | |
| --- | --- |
| A word, a value, a line of a script | 255 letters. A name for a value: 40 |
| One command, with all that belongs to it: a whole `for ... done` | 2300 letters, and all procedures together count as well. A script may be as long as it likes |
| All words of one command | 1200 letters. What `*` gives: 4000 |
| All values together | 2000 letters |
| Procedures | 10, with names of 20 letters |
| `|` in one line | 8 programs |
| Open files | 16 for each program, 8 on the card for all together |

**Memory is the limit that one meets first, on the first core.** It has 512 KB, and with a shell about 200 KB are free: `ps` says how much. A shell has 56 KB, each `|`, `( )`, `$( )` and `&` 24 KB more until the command is found, a command between 24 and 40. So lines with three or four `|` work, and scripts that start scripts that start scripts do not. With Core2x 1700 KB are free.

## When something does not work

| It says | |
| --- | --- |
| `sh: abc: is not there` | no such command in `/bin`. `$?` is 127 |
| `there is no room for one more program`, `there is no memory left` | see above: fewer at a time, or `units stop` for something |
| `somebody has it open` | a program reads or writes that file; or it is the folder from which something is open. Or a file is to be copied onto itself |
| `its folder is not there, or there can be no such name` | `: * ? " < > |` cannot be in a name on the card |
| `then is missing`, `a quote is missing` | the script ends before the command does |
| `test: what is that` | between `[` and `]` there is a word too few or too many: often a `$x` with nothing in it, without quotes |
| `too many words` | take <code>ls &#124; while read</code> in place of `*` |
| `run-time mistake FF` | the shell's stack is full: a procedure that calls itself too often |

## How it is made

- **[bin/sh.pas](bin/sh.pas) and [bin/language.pas](bin/language.pas)**, 39 KB. It carries out the text as it stands, without translating it. What is not to be carried out, such as the other half of an `if`, is read over in the same way.
- **<code>a &#124; b</code>, `( )`, `$( )` and `&`** are a `fork` each. A program takes the place of that copy, with `execve`. The shell's code is there only once.
- **[bin/line.pas](bin/line.pas)** is the line that one types. The shell has no room for it, so it is a program of its own, which the shell asks through two pipes. It is the `line` in `ps`.
- **A script is read one command after the other,** each as soon as it is complete.
- **Words and values for a program** lie in its first block of memory, which stays when another program takes its place: [programs/os.pas](programs/os.pas), `arg` and `getenv`.

**Tests.** `tests/test_shell_os.py` lets this shell and the `sh` of a Linux carry out 92 scripts, and both must write the same, on both cores. Then somebody types, with arrows, TAB, RUN/STOP and CONTROL D. `tests/test_examples.py` does the same with the examples, and with this page.

## A command of one's own

In Pascal, with the unit [Tool](bin/tool.pas) for words, lines and complaints. This one writes each line with its number:

```pascal
{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Lines;
uses Os, Tool;
var s: string; n: integer;
begin
  lines_from(1);                { the files that are given, or what comes in }
  n := 0;
  while next_line(s) do begin
    inc(n);
    line(number(n) + '  ' + s)
  end;
  finish(outcome)               { 0, or 1 when something was not there }
end.
```

`python tools/make_program.py build/lines pascalos/bin/lines.pas` makes it, and then it goes into `/bin` on the card. It sees the K2's registers only if its memory ends below `$C000`. Or write it as a script: a text in `/bin` is a command as well, as `forge` is.
