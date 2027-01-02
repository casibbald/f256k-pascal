# Init: what runs after the start

Init starts all that has to run, keeps it running, and puts it aside when something needs the whole machine. What that is stands in small texts on the card: **units**, one file for each.

It is made after BSD's `init` with its `/etc/rc`. That each thing has a file of its own, and that one can ask for an order, is from newer systems.

## From switching on to the `$`

| | | |
| --- | --- | --- |
| 1 | The kernel | takes over the K2, and starts number 1, its own `init`. That one only looks after programs whose parent has ended |
| 2 | [programs/login.pas](programs/login.pas) | comes with the kernel. It starts `/bin/boot` from the card. Is that not there, `/bin/sh` |
| 3 | [`/bin/boot`](bin/boot.pas) | **this is what these pages call init.** It empties `/tmp`, |
| 4 | | lets the shell carry out `/etc/rc`, and waits until that is done, |
| 5 | | reads all files in `/etc/units`, and starts the units in the order of their names, |
| 6 | | and then sleeps until one of them ends, or somebody asks for something |

If no unit has the keyboard, it starts a shell, so that nobody stands before a dark screen.

## `/etc/rc`

A [script](SHELL.md) for what is to be done once. It has the keys and the screen, and the units wait for its end. As it comes, it does nothing.

```
echo "Good morning.  It is $(date)"
mkdir -p /Documents/Today
```

## A unit

`/etc/units/clock`:

```
# Writes the time into /tmp/clock.log, each minute
run sh /etc/clock.sh
again failure
```

The name of the file, at most 20 letters, is the name of the unit. Each line is a word, and what belongs to it:

| | |
| --- | --- |
| `run sh /etc/clock.sh` | **the command,** as one would type it, at most 100 letters. Without this line there is nothing to start |
| `again always` | when it has ended, it begins once more |
| `again failure` | only when it did not end well: with another number than 0 |
| `again never` | so it is without this line |
| `after NAME` | it waits for that unit: until that one runs, if it has an `again`; else until it has ended well. So `after` may wait for a service as well as for a task |
| `keys` | it gets the keyboard, and writes to the screen. Only one should have it at a time |
| `alone` | it needs nearly all memory: the others end before it begins, and are started anew when it has ended |
| `off` | it is not started by itself, only by `units start` |
| `# ...` | for people |

- **Without `keys`** it reads nothing, and what it writes, complaints too, goes to `/tmp/NAME.log`. `tail /tmp/clock.log` shows what it did last. `/tmp` is emptied at each start. A log can be read while the unit is still writing it.
- **Who ends at once again and again,** five times within two seconds each, is left alone and counts as failed.
- There can be ten units.
- A unit that was changed on the card is read at the next start of the K2.

## The command `units`

```
/ $ units
clock         runs, number 8
forge         is stopped
shell         runs, number 10
/ $ units stop clock
```

| | |
| --- | --- |
| `units` | all, and how they are |
| `units start NAME` | starts it, also one that is `off` or has failed |
| `units stop NAME` | ends it, and it stays so until `start` or the next switching on |
| `units again NAME` | both: after its script was changed |

| How it is | |
| --- | --- |
| `runs, number 8` | 8 is the number that `ps` and `kill` know |
| `waits` | for the one behind `after`, or for memory |
| `is done` | it has ended well |
| `failed, ended with 3` | it has not; or it ended too often. Above 128: a signal ended it, 128 and its number |
| `is stopped` | by `units stop`, or it is `off` |
| `is aside` | one that is `alone` has the machine |
| `has no run` | the line with the command is missing |

Who has to end is asked with the signal `TERM`, and init waits until it has done so. A program that catches `TERM` must end soon after.

## The two that are there

**`shell`** keeps a shell on the screen. That is why `exit` leads to a new one:

```
run /bin/sh
keys
again always
```

**`forge`** is the desktop. It is a program for the K2's older kernel and wants the first 512 KB nearly for itself:

```
run /System/Forge/forge.pgz
keys
alone
off
```

The command `forge` is a script in `/bin` with one line, `units start forge`. Shell and clock then step aside, and come back when one chooses Restart in Forge's K2 menu. To have Forge first and the shell only when it ends, take away the line `off`.

## A unit of one's own, step by step

1. Write the script, and try it in the shell until it does what it should. It must not need keys:
   ```
   / $ cat > /etc/clock.sh
   while true; do date; sleep 60; done
   ```
   and CONTROL D.
2. Write the unit:
   ```
   / $ cat > /etc/units/clock
   run sh /etc/clock.sh
   again failure
   ```
3. Switch the K2 off and on, and start PascalOS.
4. `units` should say `runs`. If not, `cat /tmp/clock.log` says why.

Both files are in [examples/](examples).

On the first core think of the memory: a script that runs always has a shell of its own, 56 KB, and the command it waits for 24 more.

## When it does not come up

| | |
| --- | --- |
| A unit makes trouble | put the card into a Mac or PC, and take its file out of `/etc/units` |
| `/etc/rc` does not end | RUN/STOP ends it |
| `There is no /bin/boot and no /bin/sh on the card` | `tools/os_to_card.sh` puts them there. Or it is another card |
| No shell, but a blinking cursor | a unit with `keys` has the screen: RUN/STOP ends it |

`PascalOS/desk.pgz` is a PascalOS without init and shell: it starts Forge, and nothing else.

## How it is made

[bin/boot.pas](bin/boot.pas), 230 lines. Each unit is a `fork`; the child takes 0, 1 and 2 as the unit says, and becomes the command, through `sh -c "exec ..."` or, if it is a single path, directly. Then it all happens around one call, `wait`: it comes back when a unit has ended, or when a signal came.

The command `units` leaves a line in `/tmp/units.do` and sends the signal `ALRM`. Init does it, and takes the file away: then `units` knows that it is done. What `units` shows is the file `/tmp/units`, which init writes at each change. So two plain files are enough where others have sockets.

`tests/test_shell_os.py` starts four units: one that waits for another, one that fails for ever, one that is stopped, and the shell, in which somebody types `exit`.

**Not there yet:** reading the units again without a new start, a unit for a certain time of the day, and one that begins when a device is there.
