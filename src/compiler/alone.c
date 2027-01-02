/* alone.c: programs without the run-time: {$BARE}.
 *
 * What other programs call in the run-time lies in front of such a program, in pieces, and only those that are called.  Which these are is known when it has been
 * compiled once, so it is done several times, as for tight code (gen.c), which it is as well.  tools/make_bare.py makes the pieces and says how they lie there. */
#include "gen.h"
#include "rare.h"
#ifndef PARTS
u8 bare;
static u8 bare_may;                      /* bare_may: nothing was read yet but such words */
static u16 bare_first, bare_last;              /* where the code goes */
static u16 bare_data, bare_top;                /* the global variables, and what is behind them */
static u16 bare_stack, bare_behind;
u16 bare_base;                          /* where the code goes this time: first it is put where there is much room */
u16 bare_limit;
static u16 bare_user;                          /* the program itself begins here */
u16 code_shift;                         /* and so much lower it lies where the compiler keeps it */
u16 bare_failed;                        /* procedure failed, 0: there is none */
u16 bare_vector[3];                     /* what goes to $FFFA, $FFFC and $FFFE */
u8 bare_vectors;
static u8 bare_changed, bare_lacks;
#define LOWEST          M_CODE          /* (below it every address is one of the run-time: that is how rt() knows them) */
#define HIGHEST         0xfff9
/* tools/make_bare.py reads this list: */
static const u16 helpers[] = {
	RT_PUSH1, RT_PUSH2, RT_PUSHVAL, RT_COPY, RT_MOVE, RT_FILLCHAR, RT_NEGATE, RT_MUL, RT_DIV, RT_MOD, RT_UDIV, RT_UMOD, RT_SHL, RT_SHR,
	RT_INDEX, RT_INDEXB, RT_OPENIX, RT_ADDHW, RT_RANGE, RT_SWAPR, RT_FORUP, RT_FORDOWN, RT_UFORUP, RT_UFORDOWN, RT_LOCADR, RT_PUT1, RT_PUT2, RT_PUTR,
	RT_COUNT, RT_INC1, RT_INC2, RT_DEC1, RT_DEC2, RT_ENTER, RT_ENTER0, RT_ENTER2, RT_ENTERB, RT_ENTERW, RT_ENTERZ, RT_LEAVE, RT_LEAVE2, RT_LEAVEP,
	RT_LEAVESTR, RT_RTERROR, RT_ERR90, RT_HALT, RT_LLD, RT_LST, RT_LPUSH, RT_I2LPUSH, RT_U2LPUSH, RT_I2L, RT_U2L,
	RT_SPUSH, RT_SCHR, RT_SCAT, RT_SCATT, RT_SASG, RT_SCMP, RT_SLEN, RT_SCOPY, RT_SPOS, RT_SDELETE, RT_SINSERT, RT_SCHR1, RT_LITERAL, RT_SARR, RT_SCATC,
	RT_SPAR, RT_LCHR, RT_UPPER, RT_SETNEW, RT_SETADD, RT_SETRANGE, RT_SETLOAD, RT_SETSTORE, RT_SETIN, RT_SETUNI, RT_SETDIF, RT_SETINT, RT_SETEQ, RT_SETLE,
	RT_SETGE, RT_SETPAR
};
/* and how the pieces lie there */
#define AT_NAMES        2
#define MOST_PIECES     100
#define BEGINS          0
#define NOTHING         1
static u8 pieces_n, names_n;
static u8 there[MOST_PIECES];           /* this time it is in front of the program, */
static u8 calls_n[MOST_PIECES];         /* and so often it was called this time */
static u16 piece_at[MOST_PIECES];       /* and there it is */
static u16 word_from(u16 at) { return (u16) (piece_get(at) | (u16) piece_get((u16) (at + 1)) << 8); }
static u16 piece(u8 p) { return word_from((u16) (AT_NAMES + 3 * names_n + 2 * p)); }

ENTRY void lacks(void) {                /* this needs the run-time.  Whether it is used at all is known only later */
	if (!bare || tp_away) { return; }
	bare_lacks = 1;
	if (tight > 5) { err(231); }
}
static u8 rt_name(u16 to) {
	u8 i;
	for (i = 0; i != names_n; i++) {
		if (helpers[i] == to) { return i; }
	}
	return 255;
}
u16 rt(u16 to) {                        /* something in the run-time: where that is in this program */
	u8 n, p;
	u16 e;
	if (!bare || to >= LOWEST) { return to; }
	n = rt_name(to);
	if (n == 255) { lacks(); return LOWEST; }
	e = (u16) (AT_NAMES + 3 * n);
	p = piece_get(e);
	if (!tp_away && calls_n[p] != 255) { calls_n[p]++; }
	return (u16) (piece_at[p] + word_from((u16) (e + 1)));
}
void rt_not(u16 to) {                   /* that call was taken back */
	u8 p;
	if (!bare || tp_away) { return; }
	p = piece_get((u16) (AT_NAMES + 3 * rt_name(to)));
	if (calls_n[p] != 255) { calls_n[p]--; }
}
void bare_word(u8 which, u16 from, u16 to) {    /* {$BARE}, {$CODE from,to} and so on: it is the which-th */
	if (!bare_may) { err(232); return; }
	if (which && from >= to) { err(232); return; }
	bare = 1;
	if (which == 1) {
		if (from < LOWEST || to > HIGHEST) { err(232); return; }
		bare_first = from;
		bare_last = to;
	}
	if (which == 2) {
		bare_data = from;
		bare_top = (u16) (to + 1);
	}
	if (which == 3) {
		bare_stack = from;
		bare_behind = (u16) (to + 1);
	}
}
void bare_begin(void) {                 /* before the first word is read */
	bare = 0;
	bare_may = 1;
	bare_first = M_CODE;
	bare_last = M_BARE_LAST;
	bare_data = M_BARE_DATA;
	bare_top = M_BARE_STACK;
	bare_stack = M_BARE_STACK;
	bare_behind = M_BARE_BEHIND;
	code_shift = 0;
	bare_failed = 0;
	bare_vectors = 0;
	bare_vector[0] = 0;
	bare_vector[1] = 0;
	bare_vector[2] = 0;
	bare_changed = 0;
	bare_lacks = 0;
}
static u8 over(u16 from, u16 behind, u16 from2, u16 behind2) { return from < behind2 && from2 < behind; }
void bare_pieces(void) {                /* and behind it: room for those that are needed, as far as is known */
	u8 i;
	bare_may = 0;
	if (!bare || error) { return; }
	if (over(bare_first, (u16) (bare_last + 1), bare_data, bare_top) || over(bare_first, (u16) (bare_last + 1), bare_stack, bare_behind)
		|| over(bare_data, bare_top, bare_stack, bare_behind) || (u16) (bare_behind - bare_stack) < 1024) { err(232); return; }
	names_n = piece_get(0);
	pieces_n = piece_get(1);
	if (tight > 3) {
		bare_base = bare_first;
		bare_limit = bare_last;
	} else {
		bare_base = LOWEST;
		bare_limit = 0xbfff;
	}
	code_shift = (u16) (bare_base - RT_CODE);
	here = bare_base;
	data_top = bare_top;
	for (i = 0; i != pieces_n; i++) {
		if (tight < 2) { there[i] = 0; }
		if (i <= NOTHING) { there[i] = 1; }
		calls_n[i] = 0;
		piece_at[i] = here;
		if (there[i]) { here += word_from(piece(i)); }
	}
	bare_user = here;
}
u16 bare_halt(void) {                   /* where it ends up, 0: it never does */
	u8 p = piece_get((u16) (AT_NAMES + 3 * rt_name(RT_HALT)));
	return there[p] ? piece_at[p] : 0;
}
static u16 filled_in(u8 p, u16 to) {
	if (p != 255) { return (u16) (piece_at[p] + to); }
	switch ((u8) to) {
	case 0: return code_main;
	case 1: return data_top;
	case 2: return bare_top;
	case 3: return bare_stack;
	case 4: return bare_behind;
	case 5: return bare_failed ? bare_failed : rt(RT_HALT);
	case 6: return bare_user;
	}
	return here;
}
void bare_ends(void) {                  /* now it is known which ones are needed; and those that are there are written */
	u8 i, n, more_ = 1, p;
	u16 at_, to, long_, k;
	if (!bare || error) { return; }
	calls_n[BEGINS] = 1;
	calls_n[NOTHING] = 1;
	while (more_) {                         /* and those that these need */
		more_ = 0;
		for (i = 0; i != pieces_n; i++) {
			if (calls_n[i]) {
				at_ = (u16) (piece(i) + 2);
				n = piece_get(at_);
				at_++;
				while (n) {
					p = piece_get((u16) (at_ + 2));
					if (p != 255 && !calls_n[p]) {
						calls_n[p] = 1;
						more_ = 1;
					}
					at_ += 5;
					n--;
				}
			}
		}
	}
	for (i = 0; i != pieces_n; i++) {
		if (there[i]) {
			at_ = piece(i);
			long_ = word_from(at_);
			n = piece_get((u16) (at_ + 2));
			at_ += 3;
			to = (u16) (at_ + 5 * n);
			for (k = 0; k != long_; k++) { code_put((u16) (piece_at[i] + k), piece_get((u16) (to + k))); }
			while (n) {
				to = filled_in(piece_get((u16) (at_ + 2)), word_from((u16) (at_ + 3)));
				k = (u16) (piece_at[i] + word_from(at_));
				code_put(k, (u8) to);
				code_put((u16) (k + 1), (u8) (to >> 8));
				at_ += 5;
				n--;
			}
		}
		p = calls_n[i] != 0;
		if (p != there[i]) {
			if (p || tight < 5) {           /* (later it only gets more, so this ends) */
				there[i] = p;
				bare_changed = 1;
			}
		}
	}
	if (!bare_vectors) { code_put(piece_at[BEGINS], 0xea); }        /* (the sei is for who has the machine: others would stop the clock of the system they run in) */
	for (i = 0; i != 3; i++) {
		if (!bare_vector[i]) { bare_vector[i] = piece_at[NOTHING]; }
	}
	if (bare_vector[1] == piece_at[NOTHING]) { bare_vector[1] = bare_base; }
}
u8 bare_done(void) { return tight > 6 && !tight_failed && !bare_changed && !bare_lacks; }
u16 bare_room(void) { return (u16) (data_top - bare_data); }
#endif
