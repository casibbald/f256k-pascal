# Commander X16

**There is a port:** [X16-pascal](https://github.com/ahenry3068/X16-pascal) by ahenry3068, with an editor, units for VERA, the KERNAL and DOS, and numbers worked out by the ROM. It was made before this folder was here, so it takes the place of the files for the F256K2. This page says how it can move in.

**Tried on 2 January 2027:** with its files laid out as below, and **not a letter changed in `src/compiler/`**, the run-time is built, its tests of numbers find no mistake, and 74 of 74 programs in `programs/` give what they should on the simulated X16. Not tried: the editor, the compiler on the X16 itself, and its own tests. Its files are not here yet; they are for their author to bring.

## Where its files go

| There | Here |
| --- | --- |
| `src/run/x16.s` `cbm.s` `loader.s`, and its `core` `real` `long` `heap` `far` `farfiles` `gfx` `text` `files` `objects` | `run/`. Its `consts.s` is the shared one. `bare.s` is taken from the shared ones too, which is newer |
| `src/x16/` | `program/`, but for `messages.txt` and `messages_bg.txt`: they are those in `src/compiler/` |
| `ide/` | `program/ide/` |
| `units/x16` `cbm` `cbmserial` `images` `folders` `streams` | `units/` |
| `tools/pack` `x16prg` `make_ide` `make_examples` | `tools/` |
| `tests/host.c` `sim65.c` `sim65.h` `cmdrdos.h` `rommath.h`, and what has x16, cbm, images or native in its name | `tests/` |
| `docs/X16.md` `X16_UNIT.md` `CBM.md` `IMAGES.md` | here |
| programs that need the X16 | `programs/` here |
| the rules in its `Makefile` | `machine.mk` |

In `tests/host.c`, `#include "pas.h"` without a folder, and `src_unit` from ours: it looks for units in two folders now.

## machine.mk, to begin with

```make
CPU         := 65c02
RUN_PARTS   := core x16 files text objects real far farfiles consts gfx long cbm heap loader
MACHINE_ALL   :=
MACHINE_NEEDS :=
MACHINE_TESTS :=
```

## machine.h

As [that of the F256K2](../f256k2/machine.h), with these:

```c
#define M_CODE          0x2600
#define M_TOP           0x9f00
#define M_TOP_FAR       0x9f00
#define M_FAR_AT        0xa000
#define M_FAR_END       0xc000
#define FAR_TOP         38
#define M_FAR_LAST      48
#define M_FAR_TAKEN(b)  0
#define M_BARE_LAST     0x7fff
#define M_BARE_DATA     0x8000
#define M_BARE_STACK    0x9000
#define M_BARE_BEHIND   0x9f00
#define M_ZP_FIRST      0x02
#define M_ZP_N          102
#define M_DEFINED       3, 'X', '1', '6', 4, 'C', 'X', '1', '6'
#define M_RUN_TOO_LONG  (RT_LOW_END > 0x2600 || RT_FAR_END > 0xc000 || RT_GFX_END > 0xb000 || RT_LONG_END > 0xc000 || RT_HEAP_END > 0xc000 || RT_LOAD_END > 0x0700)
```

`M_PICTURES_SHARE` is left out: pictures lie in VERA's memory, and take no bank away from code.

## tests/memory.py

```python
import ctypes
MORE=[('vram',ctypes.c_uint8*131072),('vadr',ctypes.c_uint32*2),('vstep',ctypes.c_uint8*2)]
STACK,TOP,END=0x4000,0x9E00,0x9EF0
def begins(m,at): m.banks=64; m.mem[at['BANKS']]=64; m.mem[0]=16
def place(m,a): return m.mem,a
```

## What it changed in the compiler, for all

These are not about the X16 alone, and belong in pull requests of their own:

- **`CBMFloat` and `{$CBMREAL ON}`**: numbers of five bytes. They touch ten files of `src/compiler/`. Other machines need to be able to leave them out.
- **Arrays with a fixed index above `$8000`**, such as `mem[$9F20]`: shorter code. Good for everybody.
- **Parts of the compiler that stay in memory** (`#pragma code` in `begin.c`, `little.c`, `headings.c`, `unit.c`): as names in `machine.h`, since each machine divides its memory differently.
