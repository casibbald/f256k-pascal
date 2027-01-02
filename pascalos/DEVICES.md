# The devices

What each one needs from PascalOS, where our driver comes from, and how much of it has to be assembly.

**The short answer:** none of it is copied from the K2's present kernel. Almost all of it is ours, in Pascal. Of assembly we expect 300 to 500 lines, an estimate that step 1 and step 3 will put right.

## Device by device

Addresses are those of I/O page 0. "Model" means: we read how the device is spoken to, and write our own.

| Device | Where | Model | Assembly | Step |
| --- | --- | --- | --- | --- |
| Changing from one program to another | the tables at `$0000-$000F` | none, our own | all of it, about 100 lines | 1 |
| Interrupts | `$D660-$D66D` | the list of bits | the door: save, call Pascal, restore, `rti`. `interrupt` procedures do that already | 1 |
| **Optical keyboard**, which the family's K2 has by what `$DDC1` says | `$DDC0`, `$DDC1` | k2lib, `k2_input.c` | none | 2 |
| Mechanical keyboard | the two VIAs, `$DC00` and `$DB00` | the K2's documentation | none expected | 2 |
| PS/2 keyboard and mouse | `$D640-$D644` | k2lib, `k2_input.c`; the emulator's `mouse.md` | none | 2 |
| Mouse pointer | `$D6E0-$D6E5` | k2lib, `k2_mouse.c` | none | 2 |
| Joysticks | `$DC00`, `$DC01` | k2lib | none | 2 |
| Timer | the picture's interrupt, 60 times a second | our own | none | 2 |
| Clock with the date | `$D690-$D69F` | the chip's data sheet (bq4802) | none | 2 |
| Card: single bytes | `$DD00` the outer one, `$DD20` the inner one | open, see below | the loop for 512 bytes, about 50 lines | 3 |
| Card: FAT32 | | borrowed: [devices/fat32.s](devices/fat32.s) | our own: none, or searches if they are slow | 3, 5 |
| Text, pictures, sprites | `$D000-$DAFF` | our run-time has it: `machines/f256k2/run/gfx.s`, `k2.s` | what is there | 1, 6 |
| Copying and filling (DMA) | `$DF00` | our run-time | none | 6 |
| Sound: PSG, SID, OPL3 | `$D600`, `$D400` and `$D500`, `$D580` | our run-time and k2lib | none | 6 |
| Serial line | | | | after version 1 |
| Network | | | | after version 1 |

Both drivers are there: [kernel/keys.pas](kernel/keys.pas). The mechanical one is at the second VIA, at `$DB00`.

## Keys, mouse and joystick

k2lib asks all three once for each picture, 60 times a second, and needs about 430 lines of C for that. We do the same: one interrupt, at the beginning of a picture, and everything is asked there. A key that is pressed and let go within a sixtieth of a second waits in the device, which has a queue of its own.

- **Which keyboard is built in:** bit 7 of `$DDC1` says it. 1 is the mechanical one.
- **The optical one** sends nothing until a key changes, and then all eight lines, 16 bytes. Seen on a real K2, where 752 old bytes lay in its queue at the start. [steps/finder.pas](steps/finder.pas) shows what comes from any keyboard.
- **Keyboards of other countries:** the table from keys to letters is a file on the card, not code. The Bulgarian one comes with version 1, for Forge has Bulgarian.
- **Who gets a key:** the program in front. RUN/STOP, held for a second, goes to the kernel.

The driver has two halves. The lower one, in the interrupt, puts bytes into a queue and does nothing else. The upper one makes keys and steps of them when a program asks.

## The card

It has three layers, and each can be exchanged:

1. **Bytes.** Through SPI to the card and back. Short, and the one place where speed is decided: 512 bytes in a loop.
2. **Sectors.** Start the card, read one, write one. Our own, from the public description of SD cards.
3. **FAT32.** Folders, long names, free space.

For the third there are two ways:

| | Our own in Pascal | The library of van den Hoef and Steil |
| --- | --- | --- |
| Can be read by who knows Pascal | yes | no, 65C02 assembly |
| Tried on many cards | no | yes: the Commander X16 and the K2's present kernel use it |
| Size | not known, 12 to 16 KB guessed | 8 KB of code, 5 KB of memory, by its own account |
| Work | reading some days, writing more, and long tests | bringing it into our assembler's way of writing, and a layer for the SPI bytes |
| Licence | ours | BSD with two clauses, by its README |
| Goal R10, built on the K2 from our source | fits | fits, when our assembler reads it |

**Decided on 1 January 2027: the library**, also for reading. It reads since step 3: [KERNEL.md](KERNEL.md). Since step 5 it also writes, tried on a thousand cards made by chance.

For both it holds: first on images in the emulator, checked with `fsck.fat` and a Mac; then on a spare card; the family's card only after a backup that a script makes.

k2lib has FAT32, too, under MIT. Its `sdcard.asm` names files of the GPL kernel as where it has its registers from. Nothing of that file is taken before somebody has laid both side by side.

## How a driver is tried

- **In the emulator:** PS/2 keyboard and mouse and the card can be played back from files. It knows no optical keyboard. With `--compat mame` it has the mechanical one.
- **On the K2:** `tests/` gets one small program for each device that shows what it sees, for a person to press keys at. It writes what it saw onto the card, so that nobody has to read it out.
- **Done** means: the same test passes on both, and Forge's programs notice no difference.

## 640 by 480 dots

Letters have that already: 80 by 60 of them, 8 by 8 dots each. Pictures, sprites and tiles of the cores that we know have 320 by 240, and each dot is shown four times. **Decided on 1 January 2027:** Forge, the Piano Coach and other programs to work with go to 640 by 480. Games that come from elsewhere keep their own size.

Pictures of that size are planned by the makers of the core, for the series 02.03, together with a copper, transparent colours, and rectangles and windows drawn by the chip. Work on it begins in 2027 with test versions, and much may change between them; the 02.02 of the end of 2026 does not have it. Needed for it: its registers, how many colours, and how a picture lies in memory. What we would ask for: 16 colours as well, as 640 by 480 is then 150 KB and not 300; windows and rectangles that take the chip's time and not the processor's; and DMA that can be told to copy at any time, and says reliably when it is done. 640 by 480 dots are 300 KB with a byte each, so it needs the 2 MB of Core2x. So everything in Forge that draws goes through a few procedures, and the size is a number there, not a habit. Until then, and on the first core: frames, icons and notes as letters of our own, two colours for each 8 by 8 dots.
