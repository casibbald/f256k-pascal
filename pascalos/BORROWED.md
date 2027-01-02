# What comes from others

PascalOS is to be free for everybody, under the Apache License 2.0 like the rest of this repository (to be confirmed: [PRD.md](PRD.md), section 11). This page says what may come in under that, and how. It is how we understand these licences, not a lawyer's advice.

## Who may come in

| Source | Licence | For us |
| --- | --- | --- |
| The K2's present kernel, [F256_MicroKernel](https://github.com/ghackwrench/F256_MicroKernel), by Jessie Oberreuter and others | GPL 3 | **No source of it.** A header that names the author does not help: with a part of it in ours, the whole would have to be given out under GPL 3 |
| its `kernel/api.asm` | GPL 3, with the remark that programs may include it without any effect on their own licence | The numbers and addresses of the calls, for programs of today. Written down anew |
| some of its files without a header, such as `interrupt_def.asm` | not clear | Treated like the rest: no |
| [wdb](https://github.com/mbrukner/wdb) by Matthias Brukner | MIT | Looked at: where keys can be put in over the debug cable. [machines/f256k2/tools/on_k2.py](../machines/f256k2/tools/on_k2.py) says so. Its way to the card over the cable needs a core of its own |
| [FPGA Manager](https://github.com/wildbitscomputing/fpga-manager) by Wildbits Computing | BSD, three clauses | To look at for step 7: how the K2 chooses its core and the part of the flash that belongs to it |
| [FAT32 library](https://github.com/X16Community/x16-rom/tree/master/fat32) by Frank van den Hoef and Michael Steil | BSD, two clauses: its own README says it, and `LICENSE.md` there | **It is in**, since step 3: [third_party/fat32](third_party/fat32). From where it is looked after today, not from the old kernel's copy, which may have changes under GPL |
| [k2lib](https://github.com/cmassat/k2lib) by Bill Massat | MIT | Possible, file by file. Not `src/fat/sdcard.asm` before it is compared with the kernel's |
| [DiscoBSD](https://github.com/chettrick/discobsd), from 2.11BSD | BSD, three clauses; its files name the University of California. Some of 2.11BSD comes from AT&T, under a licence of 2002 with an extra condition or two | **Our guide.** To be read and followed freely. Before a whole file is put into Pascal, its origin is looked up, and its notice comes along |
| OS-9 | its owner's | Ideas only |
| [AExp-K2](https://github.com/mbrukner/AExp-K2) | GPL 3 | No source |
| Data sheets, the wiki, the Core2x specification | | Facts: addresses, bits, times. In our own words, with a link |

## Knowing and copying

What a register does is a fact, and may be learned anywhere, also from the GPL kernel. How somebody has written it down is theirs. So that this stays clean:

- A driver is written from a description: a data sheet, the wiki, or a list of addresses and steps in [DEVICES.md](DEVICES.md).
- Nobody translates a GPL file line by line into Pascal. That would be a copy in another language.
- Where data sheets are silent and only the old kernel shows how a device wants to be treated, the fact goes into `DEVICES.md` in one sentence, with where it was seen. The driver is written from that sentence.

## How a file comes in

1. Its licence is read at its origin, and the exact version noted.
2. It goes to `third_party/NAME/`, **unchanged**, in a commit of its own, with its `LICENSE`.
3. Its own header stays. If it has none, it gets one:

   ```
   ; From NAME, https://..., version 1a2b3c4, file src/x.s
   ; Copyright (c) 2020 AUTHOR. SPDX-License-Identifier: BSD-2-Clause
   ```
4. Changes come in later commits, and a line under the header says what was changed. So one can always see what is theirs and what is ours.
5. `NOTICE` gets an entry: name, author, where from, licence in full.

**With the finished kernel, too.** BSD and MIT ask that the notice also goes with a program without its source. So `NOTICE` lies on the card beside the kernel, and the screen that says what PascalOS is names them.

## The check

With the tests runs a small program (R11), `tools/check_notice.py`. It stops when

- a folder in `third_party` has no `LICENSE`, or is not in `NOTICE`;
- a file anywhere in `pascalos` says GPL in its header;
- a source file in `third_party` does not say whose it is. (`fat32/main.s`, which we do not use, came without.)

It finds forgotten papers, not copied lines. For those there is only the rule above.
