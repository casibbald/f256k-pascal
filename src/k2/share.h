/* What the shell and the compiler tell each other: k_par in src/run/k2.s, which always stays in its place. */
#ifndef SHARE_H
#define SHARE_H
#include "run.h"
#define PAR8(n)         (*(volatile unsigned char*) (RT_K_PAR + (n)))
#define PAR16(n)        (*(volatile unsigned int*) (RT_K_PAR + (n)))
#define P_REAL          0               /* 0: it was a real;  its six bytes behind it */
#define P_STOP          8               /* to the compiler: 0, or where to stop */
#define P_ERROR         10              /* and back: the number, 0 for none */
#define P_LINE          11              /* where to look */
#define P_COLUMN        13
#define P_FOUND         14              /* where it was noticed */
#define P_MAIN          16              /* the program: where it begins, ends, and where its variables are */
#define P_END           18
#define P_DATA          20

/* blocks of 8 KB: places that Forge's editor does not need while it has a program; see docs/EDITOR.md.  Also in src/run/k2.s. */
#define RUN_BLOCK       11              /* to 15: $2000 to $BFFF of a program that runs */
#define SOURCE_BLOCK    32              /* the program's text, up to 64 KB, a 0 at the end */
#define COMPILER_BLOCK  40              /* to 43 */
#define WORDS_BLOCK     44              /* the words that the compiler knows from the beginning */
#define NAMES_BLOCK     46
#define SLOT_A000       0x000d
#endif
