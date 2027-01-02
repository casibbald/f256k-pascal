/* What the shell and the compiler tell each other: k_par in machines/f256k2/run/k2.s, which always stays in its place. */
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
#define P_TEXT          0               /* for an included file: from where on to look for the end of the text; and back: where the file begins, block 0: nowhere */
#define P_MODE          24              /* how the units' code was laid out, back and, with P_STOP, to the compiler again: far_mode in pas.h */
#define P_FARLOW           25              /* back: far_low */
#define P_FARPIC           26              /* and far_pic */
#define P_STOPIN        27              /* to the compiler, with P_STOP: in which block */
#define P_IN            22              /* not 0: the mistake is in this line of an included file; its name is in STRBUF then */

/* blocks of 8 KB: places that Forge's editor does not need while it has a program; see docs/EDITOR.md.  Also in machines/f256k2/run/k2.s. */
#define RUN_BLOCK       11              /* to 15: $2000 to $BFFF of a program that runs */
#define SOURCE_BLOCK    32              /* the program's text, up to 64 KB, a 0 at the end */
#define COMPILER_BLOCK  40              /* to 42: what is always there, at $2000 */
#define DECL_BLOCK      43              /* its parts that take turns at $8000, in the order of their numbers in compiler.c */
#define STMT_BLOCK      52
#define STD_BLOCK       53
#define FUNC_BLOCK      54              /* only its lower half: the upper one is machines/f256k2/run/gfx.s.  55: src/run/65c02/far.s */
#define CALL_BLOCK      51              /* (the Editor has the last quarter of what was copied there: it copies no more than 24 KB while Pascal is in memory;  behind it src/run/65c02/long.s) */
#define WIDE_BLOCK      61              /* (the Editor used to remember more for "undo") */
#define OBJ_BLOCK       60              /* (and more for "undo") */
#define LAST_BLOCK      59              /* behind the words that the compiler knows */
#define LARGE_BLOCK     8               /* 8 and 9 belong to nobody: the kernel has 6 and 7, the Editor 0 to 5 and 10 */
#define GROW_BLOCK      9
#define LITTLE_BLOCK    50              /* (the Editor copies less while Pascal is in memory) */
#define WORDS_BLOCK     59              /* the words that the compiler knows from the beginning */
#define NAMES_BLOCK     46
#define SLOT_8000       0x000c
#define SLOT_A000       0x000d
#endif
