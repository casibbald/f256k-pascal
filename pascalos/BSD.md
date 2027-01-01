# As close to early BSD as the K2 allows

Decided on 1 January 2027: PascalOS follows early BSD, the systems for the PDP-11 from 1978 on (2BSD to 2.11BSD), and its present form for small computers, [DiscoBSD](https://github.com/chettrick/discobsd). OS-9 no longer leads the way. This page says what that means, point by point.

## Why it fits

**The K2 is like a PDP-11.** That machine, too, shows a program 64 KB, in eight pieces of up to 8 KB, each of which can lie anywhere in a larger memory. It changes from one program to another by changing that table. The K2 has the same eight places of 8 KB, and four tables. So early BSD needs less bending here than on the computers DiscoBSD runs on, which have no such tables at all. There, one program is in memory at a time, and the others wait on the card.

**What the PDP-11 has and the K2 has not:** a mode for the kernel that programs cannot enter, and pieces that are locked against writing. DiscoBSD's computers have no memory tables either, and it works. Nor do we have checked pointers: dropped for now, and to be thought about again when there is experience.

**And it began with Pascal.** The first Berkeley distribution, of 1978, was a Pascal system and an editor.

## Where OS-9 would have led elsewhere

Less far than it sounds, for OS-9 took much from Unix itself: programs with numbers, one way for files and devices, pipes, a shell.

| | Early BSD | OS-9 | PascalOS |
| --- | --- | --- | --- |
| A new program | `fork` copies the running one, `exec` puts another in its place | one call that starts a program | **BSD**, both calls |
| Parts that are loaded while it runs | none, the kernel is one piece | modules, its main idea | **BSD**. Modules are for a later version |
| Code that several use | the unchanging part of a program is there once | modules | **BSD**: our run-time, once for all programs |
| Devices | files in `/dev`; two tables of drivers in the kernel | files, with drivers and their descriptions as modules | **BSD** |
| Too little memory | whole programs go to the disk | programs are refused | **BSD**, after version 1 |
| Who is next | the clock may end a turn | the same | **BSD**, see below |

The older papers wanted something else in the last point: turns that end only where a program agrees. That was PascalOS's own idea, neither OS-9's nor BSD's.

## The clock ends a turn

In 2.11BSD the clock only notes that it is somebody else's turn. The change itself comes when the kernel goes back to the program, **never in the middle of the kernel**. So the kernel stays as simple as with agreed turns: nobody else gets in between, and it needs no locks. Only programs are interrupted, and each of them has its own memory, zero page and stack.

We do the same. Then a program with an endless loop no longer holds up the others, and RUN/STOP needs no trick of its own.

It costs something on the K2: what the hardware has only once has to be saved with each change.

| | |
| --- | --- |
| The unit that multiplies and divides, `$DE00` and on | its inputs are saved and put back |
| The memory table, which a program may have changed for itself | the kernel keeps what was in it |
| The I/O page in `$0001` | saved |
| DMA | the kernel's alone, or finished before a change |
| The picture and the sound | belong to the program in front |

Step 1 tries both: first agreed turns, then the clock. If the clock turns out too dear or too fragile, the agreed turns remain, and only this section changes.

## The calls

The names and meanings of BSD. Those of version 1, 36 in all:

| | |
| --- | --- |
| Programs | `fork` `vfork` `execve` `exit` `wait` `getpid` `getppid` |
| Signals | `kill` `sigaction` `setitimer` |
| Files | `open` `close` `read` `write` `lseek` `dup` `dup2` `pipe` `select` `ioctl` `stat` `fstat` `truncate` `unlink` `rename` `sync` |
| Folders | `mkdir` `rmdir` `chdir` `getdirentries` |
| System | `gettimeofday` `settimeofday` `sysctl` `reboot` |
| Not BSD | `getblock` `freeblock`, for more than 48 KB |

`sysctl` is what `ps`, `mem` and `ver` ask. `sleep`, `getcwd` and much else is made from these, in a Pascal unit, as in BSD's library.

**`fork`** copies up to six blocks. How long that takes with the DMA is measured in step 2. **`vfork`** copies nothing: the new program borrows the memory until it calls `execve`. The shell uses that one.

**Programs talk through pipes**, and wait for several things at once with `select`. So no messages of our own are needed.

**Left out**, as the card has FAT32 and the K2 one person: owners and rights (`chown`, `chmod`, `setuid`), links, `mount`, `chroot`. **Later:** sockets, for the device with WiFi; `ptrace`, for a debugger.

## Signals

| | |
| --- | --- |
| `INT` | RUN/STOP |
| `KILL` | ends it, cannot be caught |
| `TERM` | please end |
| `ALRM` | the time set with `setitimer` is over |
| `CHLD` | a program that it started has ended |
| `PIPE` | nobody reads what it writes |
| `TSTP`, `CONT` | put aside and go on: Forge over a running game |

A Pascal program catches one with a procedure of its own. Where it catches none, BSD's usual thing happens.

## Files

One tree with `/`. Beside what Forge has on the card there are

| | |
| --- | --- |
| `/bin` | programs for the shell |
| `/dev` | not on the card, the kernel makes it: `console`, `keys`, `mouse`, `joy0`, `joy1`, `null`, `mem`, `tty0` |
| `/etc` | `rc` is done at the start; `profile` by the shell |
| `/tmp` | emptied at the start |

### Which file system

**DiscoBSD uses the one of 2.11BSD**, the old Unix file system from before the Berkeley Fast File System:

| | |
| --- | --- |
| On the card | partitions of their own: type `b7` for files, `b8` for what is put aside (swap). Its example has 200 MB, 2 MB and 200 MB |
| A block | 1 KB |
| A file | an i-node of 64 bytes: owner, rights, times, links, four direct blocks and three indirect ones |
| A folder | names of up to 63 letters, each with the number of its i-node |
| What is free | a list of blocks, 200 at a time, one leading to the next. After a sudden end `fsck` has to look through everything |
| Its size in the kernel | 5,400 lines of C, with what goes before it (`ufs_*.c`, `vfs_*.c`) |

A Mac or a PC does not read it. So **our card stays FAT32**, and rights and links are not kept. The calls do not show which one it is, so a second partition in BSD's way can come later, for those who want the real thing.

Drivers stand in two tables in the kernel, as in BSD: devices that give and take single characters, and those with blocks. Each has `open`, `close`, `read`, `write`, `ioctl`, the second kind `strategy` in place of read and write.

## May we use its source?

DiscoBSD has a BSD licence with three clauses, and its files name the University of California. So its source may be read, followed, and even put into Pascal, if the notice comes along: quite unlike the K2's present kernel. Some of 2.11BSD goes back to AT&T, and that has a licence of its own, of 2002. Before a whole file is translated, its origin is looked up and written into `NOTICE`. See [BORROWED.md](BORROWED.md).

It is worth following in its structure: what is in `kern_synch.c`, `kern_fork.c`, `kern_exit.c`, `kern_sig.c`, `sys_pipe.c` and `kern_descrip.c` is what we need, 2650 lines of C. The whole of `sys/kern` has 18,400; most of the rest is the file system, terminals and things we leave out. Our kernel is written anew, for one machine and to be read by those who learn.

## What can be called BSD then

The test is small programs, each written once in our Pascal, and once in C for a real BSD: fork and wait, a pipe between two, a signal that is caught, who gets the open files after `execve`, what `read` says at the end of a pipe. Both must print the same.

## Sources

- [DiscoBSD](https://github.com/chettrick/discobsd), version 2.7, source of 27 December 2026
- [The memory tables of the PDP-11](https://gunkies.org/wiki/PDP-11_Memory_Management)
- [Twenty Years of Berkeley Unix](https://oreilly.com/catalog/opensources/book/kirkmck.html), by Marshall Kirk McKusick
- [OS-9](https://en.wikipedia.org/wiki/OS-9)
