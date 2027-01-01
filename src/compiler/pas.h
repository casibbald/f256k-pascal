/* A small Pascal: Turbo Pascal 3's language, compiled in one pass to 65C02 machine code.
 *
 * Plain C99, for this computer and for the K2 (oscar64).  That compiler has faults, so: one assignment at a time, no signed bytes, no
 * structures passed or copied whole.  What the compiler needs from outside is at the end of this file. */
#ifndef PAS_H
#define PAS_H
#include <stdint.h>
typedef uint8_t u8;
typedef uint16_t u16;
typedef int16_t i16;

/* ---- words and signs ---- */
enum {
	T_EOF, T_ID, T_INT, T_REAL, T_STR, T_PLUS, T_MINUS, T_STAR, T_SLASH, T_EQ, T_NE, T_LT, T_GE, T_GT, T_LE,
	T_LPAR, T_RPAR, T_LBRA, T_RBRA, T_COMMA, T_SEMI, T_COLON, T_ASSIGN, T_DOT, T_RANGE, T_CARET,
	T_ADDTO, T_SUBTO, T_MULTO, T_DIVTO,     /* += and so on, in the order of T_PLUS */
	T_AT,
	T_BAD,
	T_ABSOLUTE, T_AND, T_ARRAY, T_BEGIN, T_CASE, T_CONST, T_DIV, T_DO, T_DOWNTO, T_ELSE, T_END, T_EXTERNAL, T_FILE, T_FOR,
	T_FORWARD, T_FUNCTION, T_GOTO, T_IF, T_IN, T_INLINE, T_LABEL, T_MOD, T_NIL, T_NOT, T_OF, T_OR, T_OVERLAY, T_PACKED,
	T_PROCEDURE, T_PROGRAM, T_RECORD, T_REPEAT, T_SET, T_SHL, T_SHR, T_STRING, T_THEN, T_TO, T_TYPE, T_UNTIL, T_VAR,
	T_WHILE, T_WITH, T_XOR
};

/* ---- names ---- */
enum { S_KEY, S_CONST, S_TYPE, S_VAR, S_REF, S_CVAL, S_CREF, S_FIELD, S_PROP, S_PROC, S_STD, S_LABEL, S_DEV, S_UNIT, S_WORD };
/* S_REF: a var parameter, whose address was given;  S_CVAL and S_CREF: const ones, a value or an address, which must not be changed.  From S_VAR to S_PROP: variables */
#define IS_VARIABLE(k)  ((k) >= S_VAR && (k) <= S_PROP)
struct sym {
	u16 link;               /* the one before in the same row of the table */
	u16 val;                /* constant: its value;  variable, field, procedure: where;  S_STD, S_WORD: which;  S_UNIT: its number */
	u16 ext;                /* function: where its result is;  label: what waits for it */
	u8 owner;               /* field: its record's type;  a unit's own name: UNITS;  else 0 */
	u8 kind;
	u8 type;                /* S_KEY: the T_ */
	u8 lev;                 /* 0: there from the beginning, 1: the program's, 2...: a procedure's */
	u8 n;                   /* procedure: how many parameters, which follow it */
	u8 flag;                /* procedure: F_ */
	u8 unit;                /* which unit it belongs to, 0: the program */
	u8 slot;                /* procedure: SLOT_INTERRUPT, or which virtual method, from 1 */
	u8 len;
	char name[1];           /* and behind it, for constants: the real, or length and letters */
};
#define SLOT_INTERRUPT  255
#define UNITS           254
#define MOST_UNITS      32
#define FAR_TOP         38      /* the program's text, and code behind it, go up to the block before this one, when there are units: then 38 and 39 are the store of names */
#define FILE_SIZE       68      /* a file variable: src/run/files.s.  Its type's lo: 0 a text, else the bytes of a record; its base: of what, or 0 */
#define F_FORWARD       1       /* its body is still to come */
#define F_PLACED        2       /* it has an address */
#define F_OPEN          4       /* a function whose body is being read: its name can be given a value */
#define F_JUMP          8       /* a jump stands at its address, until its body comes */
#define F_FAR           32      /* what stands at its address leads to a block of its own */
#define F_STATIC        16      /* variable: not in what the procedure has, but at a fixed address */
#define F_CREATE        16      /* procedure: a constructor */
/* A property: val, ext: where the field or the method is that reads it, and the one that writes it;  n, slot: whether those are virtual;  lev: the kind of the
 * second one's parameter;  flag: */
#define PROP_GETS       1       /* it is read by a method, */
#define PROP_SETS       2       /* and written by one */
#define PROP_NO_READ    4
#define PROP_NO_WRITE   8

/* ---- types ---- */
enum { K_NONE, K_INT, K_CHAR, K_BOOL, K_ENUM, K_REAL, K_STRING, K_ARRAY, K_RECORD, K_SET, K_PTR, K_FILE, K_ANSI, K_DYN,
	K_Q8, K_LONG, K_Q12 };                  /* fixed point in two bytes;  whole, and fixed point, in four: like a real they are "in hand" (O_FAC) or on the stack (O_STK) */
struct type {
	u8 kind;
	u8 base;                /* subrange: of what;  array, set, pointer: what it is made of */
	u8 index;               /* array: the type of its index */
	u16 size;               /* 0 for an array: open, a parameter;  behind its address stands its highest index */
	i16 lo, hi;             /* the smallest and largest;  string: hi is its length */
};
enum { TY_NONE, TY_INT, TY_BYTE, TY_CHAR, TY_BOOL, TY_REAL, TY_STR, TY_NIL, TY_SET, TY_TEXT, TY_MEM, TY_WORD, TY_SHORT, TY_LONG, TY_CARD, TY_Q8, TY_Q12, TY_ANSI, TY_WIDE, TY_UNI, TY_FIRST };

/* ---- an operand ---- */
enum {
	O_CONST,                /* v;  of four bytes: v is the lower half, lev and tmp the upper one */
	O_GLOB,                 /* a variable at the address v */
	O_LOC,                  /* a variable at v in what the procedure at level lev has */
	O_ADR,                  /* a variable whose address is in AX, and v more */
	O_IDX,                  /* a variable whose place in a small array is in Y: behind v, or (lev not 0) in what a procedure has */
	O_AX,                   /* a value in AX */
	O_FAC,                  /* a real in hand */
	O_STK,                  /* a string or a set on the stack */
	O_COND,                 /* a comparison was made; v: the branch that is taken when it is true */
	O_LIST,                 /* the same with "and" or "or" before it: tmp is the branch, and the jumps in the list v were made already, lev: with 0 false, 1 true */
	O_TEXT,                 /* the string in tstr: only until the next word is read */
	O_HW,                   /* AX was put on the 65C02's stack, just before v */
	O_HWY,                  /* the same with an O_IDX's Y, and v is still the array's */
	O_FAR                   /* a thing in an array that can grow: lev says where four bytes tell which (arrays.c), and v more */
};
struct opnd {
	u8 k, t, lev;
	u8 tmp;                 /* a string: it is on the stack too, and must go */
	u16 v;
};
extern struct opnd E;           /* what expr() found */

/* ---- the state ---- */
extern u8 tok, tstr[];
extern i16 tval;
extern u16 thigh;                       /* the upper half of tval */
extern u8 tlong;                        /* TY_LONG or TY_CARD if it needs that, else 0 */
extern u8 twide;                 /* tval is above 32767, and meant without a sign */
extern u8 treal[6];
extern u8 mixed;                        /* the string in hand goes on with a value: scan.c */
extern u16 here;                /* where the next byte goes */
extern u16 data_top;            /* the global variables lie from here up */
extern u8 error;                /* Turbo Pascal's number */
extern u16 error_line;          /* where it was noticed, as Turbo Pascal counts */
extern u16 mistake_line;        /* the line to show: where the last word before that ended, or the wrong word itself */
extern u8 mistake_col;
extern u16 line;
extern u16 mistake_in;          /* not 0: the line is that of an {$I name}, and this one in that file is wrong; include_name: its name, the length first */
extern char include_name[];
extern u8 included;

/* Compiles what src_line() gives, to addresses from first on.  0, or the number of the mistake.  When stop is not 0, it ends as soon as the
 * code comes to that address: so the line of a run-time error is found. */
u8 compile(u16 first, u16 stop);
extern u16 code_main;

/* ---- the parts ----
 * On the K2 the compiler is larger than its place.  scan.c, names.c, gen.c and expr.c are always there; decl.c, stmt.c, std.c and func.c take
 * turns (src/k2/compiler.c).  Who calls from one of them, or from the first four, into another one of them does it by these. */
#ifdef PARTS
#define ENTRY __noinline         /* (or it would be written out in who calls it) */
void do_compound(void);
void do_statements_begin(void);
void do_standard(u8 which);
void do_text_with_values(void);
void do_statement(void);
void do_function(u8 which);
void do_declare_here(void);
void do_declarations(struct sym* self);
void do_uses(void);
void do_unit_alone(void);
#else
#define ENTRY
#define do_compound compound
#define do_statements_begin statements_begin
#define do_standard standard
#define do_text_with_values text_with_values
#define do_statement statement
void text_with_values(void);
#define do_function function
#define do_declare_here declare_here
#define do_declarations declarations
#define do_uses uses
#define do_unit_alone unit_alone
#endif

/* ---- units ---- */
extern u8 unit_now;                     /* the one that is being read, 0: the program itself */
extern u8 unit_n, unit_depth;           /* how many there are;  a bit: how many asked for one another */
extern u8 sees[];                       /* of each unit: who of those (bits, as unit_depth) has it in his uses */
extern u16 unit_line;                   /* the line of the program that led there */
extern struct sym* unit_sym;
extern u8 in_interface;
void uses(void);
void unit_alone(void);
void declarations(struct sym* self);
void declare_here(void);
struct src_place {                      /* the beginning of a line of the source */
	u16 at;
	u8 block, more;
#ifndef FAR_WORDS
	const char* text;
	long end;
#endif
};

/* ---- code in blocks of its own ----
 * When a program with units does not fit, it is compiled again, and then the procedures of its units lie in blocks that are seen at $A000 only while they
 * run.  In their place stays a stub of six bytes that leads there: farcall in src/run/core.s. */
extern u8 far_mode;                     /* 0: all in one piece;  1 to 4: a block is left when less than 1, 2, 4, 8 KB of it are free;  + 8: not where pictures are;
                                         * + 16: all of them, else only when 16 KB or less are left of the ordinary memory */
extern u8 far_now;                      /* the block that code goes to now, 0: none */
extern u8 far_low;                      /* the lowest one behind the text, or FAR_TOP */
extern u8 far_more;                     /* decl.c */
extern u8 far_pic;                      /* how many from 16 on */
extern u8 far_over;                     /* one was too small */
extern u8 pictures;                     /* the program has pictures or sprites */
extern u16 near_here;                   /* where the other code goes on */
extern u8 stop_block;                   /* belongs to compile()'s stop */
extern u8 text_high;                    /* from outside: the highest block in which there was text */
/* compile() until it fits;  mode: 255, or the far_mode with which the program was made that has now stopped */
u8 compile_all(u16 first, u16 stop, u8 block, u8 mode);
u8* store_in(u8 row);                   /* from outside: the store of names comes in sight, the half for this row;  words_out() when done */
void src_begin(void);                   /* from outside: to the beginning of the text */

/* ---- wanted from outside ---- */
u8 src_line(char* to);                          /* the next line, at most 255 letters and a 0;  0: there is none */
u8 src_include(const char* name);              /* length and letters: from now on src_line gives the lines of this file;  0: it is not there */
u8 src_unit(const char* name, struct src_place* p);    /* the same for a unit, but the line in hand is kept in p, and may be in a unit itself */
void src_return(struct src_place* p);           /* and back: src_line gives that line again */
void src_back(void);                            /* again those of the program, behind the {$I name} */
void code_put(u16 at, u8 b);
u8 code_get(u16 at);
#ifndef PARTS
/* programs without the run-time: alone.c */
u16 rt(u16 to);
void rt_not(u16 to);
void lacks(void);
void bare_word(u8 which, u16 from, u16 to);
void bare_begin(void);
void bare_pieces(void);
void bare_ends(void);
u16 bare_halt(void);
u8 bare_done(void);
u16 bare_room(void);
extern u8 bare, bare_vectors;
extern u16 bare_base, bare_limit, bare_failed, bare_vector[], code_shift;
u8 piece_get(u16 at);                   /* what tools/make_bare.py made: alone.c */
u8 note_get(u16 at);                    /* 16 KB for what is remembered from one time to the next, when a program is made tight: gen.c */
void note_put(u16 at, u8 b);
#endif
u8 text_to_real(const u8* text, u8* to);        /* length and letters;  0: it is too large */
#endif
