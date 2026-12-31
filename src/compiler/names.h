#ifndef NAMES_H
#define NAMES_H
#include "pas.h"
extern char tname[];
extern u8 tname_len;
extern struct sym* tsym;
extern u8 word;                         /* W_: the word in hand is one that only units have, and means that here;  0: no */
extern u8 only_unit;                    /* not 255: the name in hand was written with its unit, this one */
extern u8 opt_index, opt_range, opt_io;
void err(u8 n);
void next(void);
void need(u8 t, u8 n);
void need_name(void);
void control_text(void);
void scan_begin(void);
struct scan_place {                     /* where reading goes on, when the text of a unit comes between */
	struct src_place src;
	u16 line, word_line;
	u8 at, word_col, index, range, io;
};
u8 scan_away(struct scan_place* p, struct sym* unit);   /* from now on that unit's text;  0: it is not there */
void scan_back(struct scan_place* p);
void dotted(void);                      /* the name in hand may have more parts, with dots between */
void deeper(u8 n);                      /* one thing within another: only so far, for the K2's stacks are short.  Afterwards deep -= n */
extern u8 deep;

#ifdef TYPES_AT
#define types ((struct type*) TYPES_AT)
#else
extern struct type types[];
#endif
extern u8 type_n;
extern u8 level;                        /* 1: the program, 2 and up: procedures */
struct sym* find(u8 owner);             /* the name in tname; 0: unknown */
struct sym* add(u8 owner, u8 kind, u8 type, u16 val);   /* a new one with the name in tname; mistake 43 if it is there already */
struct sym* follow(struct sym* s);      /* the one that was made after it */
void reserve(u8 bytes);                 /* room behind the newest name */
u8* behind(struct sym* s);              /* what is there */
u8 in_with(void);                       /* is the name in tname a field of the record that a with is about?  expr.c */
u16 names_top(void);
struct sym* names_at(u16 mark);
void names_drop(u16 mark, u8 keep);     /* forget all names made since; keep: so many of them stay to be asked for, without their names */
void names_hide(u16 mark, u8 unit);     /* what is newer than mark and belongs to unit cannot be found any more */
void names_begin(void);
u8 new_type(u8 kind, u8 base, u16 size, i16 lo, i16 hi);
void number_name(void);                 /* the number in hand as a name, for labels */
u8 whole_type(u8 t);                    /* the same, but a word stays one */
u8 host(u8 t);                          /* of what it is a part, for whole numbers and the like */

/* the built-in ones */
enum {
	P_WRITE, P_WRITELN, P_READ, P_READLN, P_STR, P_VAL, P_DELETE, P_INSERT, P_HALT, P_EXIT, P_NEW, P_DISPOSE, P_MARK, P_RELEASE,
	P_FILLCHAR, P_MOVE, P_RANDOMIZE, P_DELAY, P_CLRSCR, P_GOTOXY, P_CLREOL, P_LOWVIDEO, P_NORMVIDEO,
	P_ASSIGN, P_RESET, P_REWRITE, P_APPEND, P_CLOSE, P_FLUSH, P_ERASE, P_RENAME, P_SEEK, P_BLOCKREAD, P_BLOCKWRITE, P_GETMEM, P_FREEMEM, P_INSLINE, P_DELLINE,
	P_GRAPHMODE, P_TEXTMODE, P_CLEARPICTURE, P_PLOT, P_DRAW, P_CIRCLE, P_FILLBOX, P_SETCOLOR, P_SPRITE, P_HIDESPRITE, P_SOUND, P_NOSOUND, P_WAITFRAME,
	P_TEXTCOLOR, P_TEXTBACKGROUND, P_WINDOW, P_LOADSPRITES,
	P_INC, P_DEC, P_BREAK, P_CONTINUE, P_POKE, P_POKEW,
	P_FUNCTIONS,
	P_ABS = P_FUNCTIONS, P_ARCTAN, P_CHR, P_CONCAT, P_COPY, P_COS, P_EOF, P_EOLN, P_EXP, P_FRAC, P_HI, P_INT, P_KEYPRESSED, P_LENGTH, P_LN, P_LO,
	P_MEMAVAIL, P_ODD, P_ORD, P_POS, P_PRED, P_RANDOM, P_ROUND, P_SIN, P_SIZEOF, P_SQR, P_SQRT, P_SUCC, P_SWAP, P_TRUNC, P_UPCASE, P_PI,
	P_FILEPOS, P_FILESIZE, P_IORESULT, P_MAXAVAIL, P_PTR, P_ADDR, P_GETDOTCOLOR, P_JOYSTICK, P_KEYDOWN, P_WHEREX, P_WHEREY, P_LOW, P_HIGH, P_PEEK, P_PEEKW, P_RESULT,
	P_AT,                                   /* no name of its own: the sign @ */
	P_NOTYET
};
enum { D_KBD, D_CON };
enum { W_NONE, W_UNIT, W_USES, W_INTERFACE, W_IMPLEMENTATION, W_INITIALIZATION, W_FINALIZATION };
#endif
