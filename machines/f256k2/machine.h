/* machine.h: what the compiler has to know about the F256K2.  Each machine has such a file; machines/README.md says what belongs in it. */
#ifndef MACHINE_H
#define MACHINE_H

/* ---- the memory as a program sees it ---- */
#define M_CODE          0x2000          /* programs begin here.  Every address below is one of the run-time */
#define M_TOP           0xc000          /* and this is where their memory ends: global variables lie below it.  What is above may be a chip, and change by itself */
#define M_TOP_FAR       0xa000          /* the same for a program whose units' code lies in blocks: */
#define M_FAR_AT        0xa000          /* they are seen here while they run, */
#define M_FAR_END       0xc000          /* up to here */
#define FAR_TOP         38              /* the program's text, and code behind it, go up to the block before this one, when there are units: then 38 and 39 are the store of names */
#define M_FAR_LAST      64              /* a very large program may have the blocks from 40 to the one before this, */
#define M_FAR_TAKEN(b)  ((b) == 46 || (b) == 51 || (b) == 54 || (b) == 55 || (b) == 58)         /* but for those of the run-time */
#define M_PICTURES_SHARE                /* pictures and sprites lie in blocks that code could have: a program has the one or the other there */

/* ---- {$BARE}, if the program does not say where ---- */
#define M_BARE_LAST     0x9fff          /* the last byte for code, which begins at M_CODE */
#define M_BARE_DATA     0xa000
#define M_BARE_STACK    0xb000          /* behind the variables */
#define M_BARE_BEHIND   0xc000          /* behind the stack */

/* ---- the zero page ---- */
#define M_ZP_FIRST      0x10            /* what the run-time has of it, and a procedure for interrupts has to put aside */
#define M_ZP_N          88

/* ---- for {$IFDEF}: each name with its length before it ---- */
#define M_DEFINED       4, 'F', '2', '5', '6', 6, 'F', '2', '5', '6', 'K', '2'

/* ---- the run-time's parts, and where the room for each ends ---- */
#define M_RUN_TOO_LONG  (RT_LOW_END > 0x2000 || RT_FAR_END > 0x4000 || RT_GFX_END > 0x4000 || RT_LONG_END > 0x4000 || RT_HEAP_END > 0x4000)
#endif
