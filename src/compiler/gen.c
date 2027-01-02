/* gen.c: machine code. */
#include "gen.h"

u16 here, data_top, stop_at, local_n, near_here;
u8 far_mode, far_now, far_low, far_pic, far_over, pictures, stop_block;
struct opnd E;
u16 x_at;
u8 x_n, narrow;
/* What need not be loaded again: */
static struct opnd had, in_p1;          /* had: AX has this variable.  tmp: how large it is, 1, 2, or 3: A has its high half and Y is there */
static u16 had_at, had_from;            /*      if we are still at had_at;  it was loaded from had_from on */
					/* in_p1: P1 has this one (k 0: none) */
static u16 step_at;                     /* if we are still there: AX is what had is, and one more, */
static u8 step_down;                    /* or less */
u16 z_at;                               /* here the processor knows whether A is 0: a byte was loaded just now */
#ifndef PARTS
static u16 y_from;                      /* below: b1 */
static u8 y_is;
static u16 dead_at;                     /* if we are still there, a jump stands just before, and nobody can come here */
#endif
u16 label(void) {
#ifndef PARTS
	dead_at = 0;
	y_from = 0;
#endif
	had_at = 0;
	step_at = 0;
	z_at = 0;
	in_p1.k = 0;
	return here;
}

#ifndef PARTS
extern u8 tight, tight_over, far_fresh;
/* What is in Y, so that it need not be loaded again.  y_from: since there;  0: nobody knows.  Every byte that could be an instruction that changes Y, or leads away
 * from here, ends that: it may be something else, but that does no harm */
static u8 y_ends(u8 a) {
	switch (a) {
	case 0x20: case 0x4c: case 0x60: case 0x7a: case 0x80: case 0x88: case 0xa0: case 0xa4: case 0xa8: case 0xac: case 0xb4: case 0xbc: case 0xc8: return 1;
	}
	return 0;
}
#endif
void b1(u8 a) {
#ifndef PARTS
	if (tight && (here < y_from || y_ends(a))) { y_from = 0; }
#endif
	if (!error) { code_put(here, a); }
	if (here < x_at) { x_at = 0; }          /* (something was taken back) */
	if (here < had_at) { had_at = 0; }
	if (here < step_at) { step_at = 0; }
	here++;
	if (far_now) {
		if (here < M_FAR_END) { return; }
		far_over = 1;
#ifndef PARTS
		if (tight && !far_fresh) {      /* go on, to see what else there is;  next time it gets a new block */
			here = M_FAR_AT;
			tight_over = 1;
			return;
		}
#endif
#ifndef PARTS
	} else if (bare) {
		if (here <= (u16) (bare_limit + 1)) { return; }
#endif
	} else if (here < data_top) { return; }
	err(98);
}
void b2(u8 a, u8 b) { b1(a); b1(b); }
void w2(u16 w) { b1((u8) w); b1((u8) (w >> 8)); }
void b3(u8 op, u16 w) { b1(op); w2(w); }
#ifndef PARTS
void y_step(u8 op) {                    /* iny or dey */
	u8 known = y_from != 0, y = y_is;
	b1(op);
	if (!known) { return; }
	if (op == 0xc8) { y_is = (u8) (y + 1); } else { y_is = (u8) (y - 1); }
	y_from = here;
}
void ldy(u8 n) {
	if (y_from && here >= y_from) {
		if (y_is == n) { return; }
		if ((u8) (y_is + 1) == n) { y_step(0xc8); return; }
		if ((u8) (n + 1) == y_is) { y_step(0x88); return; }
	}
	b2(0xa0, n);
	if (!tight) { return; }
	y_is = n;
	y_from = here;
}
#endif
#ifndef PARTS
/* ---- tight code ----
 * With tight_wanted the program is compiled several times (decl.c, compile_all), and each time more is known.
 * Jumps: each has a number.  The first time all of them are long; whoever goes only a short way gets a bit for that, and is a branch of two bytes the next
 * time.  The code only ever shrinks, so nearly always that stays true;  if not, the bit goes, and it is compiled once more.
 * Procedures: each has a number, and a bit when one that is there itself, or the program, uses it.  Without it, it is read and compiled, but its code is thrown away. */
#define MOST_JUMPS      32768
#define MOST_OPEN       1024
#define MOST_PROCS      1792
u8 tight_wanted, tight;                 /* tight: which time this is, 0: not that way, TIGHT_AGAIN: as the last time, and nothing is learnt */
u8 tight_changed, tight_failed, tight_over, far_fresh; /* the block was full before the procedure ended;  it began at the beginning of one */
u8 tp_away;               /* tp_away: this procedure's code will be thrown away */
static u16 tj_n, tp_n, to_n, to_last;
/* What is remembered lies elsewhere (note_get, note_put), from these places on: */
#define N_SHORT 0                       /* a bit for each jump */
#define N_USED  4096                    /* and for each procedure: used, as far as is known from the time before, */
#define N_NOW   4352                    /* and this time */
#define N_PROC  4608                    /* where the procedures are */
#define N_AT    8704                    /* the jumps of this procedure: where, */
#define N_NO    10752                   /* and which number */
#define N_SIZE  12800                   /* how long the procedures in blocks were the time before, 0: nobody knows */
static u8 bit_get(u16 from, u16 n) { return (u8) (note_get((u16) (from + (n >> 3))) & (u8) (1 << (n & 7))); }
static void bit_put(u16 from, u16 n, u8 on) {
	u8 b = (u8) (1 << (n & 7)), old;
	from += n >> 3;
	old = note_get(from);
	if (on) { note_put(from, old | b); } else { note_put(from, old & (u8) ~b); }
}
static u16 word_get(u16 from, u16 n) {
	from += 2 * n;
	return (u16) (note_get(from) | (u16) note_get((u16) (from + 1)) << 8);
}
static void word_put(u16 from, u16 n, u16 w) {
	from += 2 * n;
	note_put(from, (u8) w);
	note_put((u16) (from + 1), (u8) (w >> 8));
}
static u16 behind_it(u16 from, u16 n, u16 at_) { /* of the n in order: how many are not behind at_ */
	u16 low = 0, mid;
	while (low != n) {
		mid = (u16) ((low + n) >> 1);
		if (word_get(from, mid) <= at_) { low = (u16) (mid + 1); } else { n = mid; }
	}
	return low;
}
void tight_begins(void) {
	u16 i;
	tj_n = 0;
	tp_n = 0;
	to_n = 0;
	tp_away = 0;
	tight_failed = 0;
	tight_changed = 0;
	dead_at = 0;
	y_from = 0;
	if (tight == TIGHT_AGAIN) { return; }
	if (tight == 1) {
		for (i = 0; i != MOST_JUMPS / 8; i++) { note_put(N_SHORT + i, 0); }
	}
	for (i = 0; i != MOST_PROCS / 8; i++) {
		if (tight < 5) { note_put(N_USED + i, tight == 1 ? 255 : note_get(N_NOW + i)); }
		note_put(N_NOW + i, 0);
	}
}
void far_sizes_begin(void) {
	u16 i;
	for (i = N_SIZE; i != 16384; i++) { note_put(i, 0); }
}
u16 far_size(u16 n) { return n < MOST_PROCS ? word_get(N_SIZE, n) : 0; }
void far_was(u16 n, u16 size) {
	if (n >= MOST_PROCS || tight == TIGHT_AGAIN) { return; }
	if (word_get(N_SIZE, n) != size) { tight_changed = 1; }
	word_put(N_SIZE, n, size);
}
void tight_procedure(void) { to_n = 0; }
u8 tp_new(void) {                       /* one more, here;  0: nobody needs it */
	u16 n = tp_n;
	if (n == MOST_PROCS) { return 1; }
	word_put(N_PROC, n, here);
	tp_n++;
	return bit_get(N_USED, n);
}
u16 tp_last(void) { return (u16) (tp_n - 1); }
void tp_here(void) { if (tight && !tp_away && tp_n && tp_n < MOST_PROCS) { word_put(N_PROC, (u16) (tp_n - 1), here); } }   /* the last one begins only here */
u8 tp_is_used(u16 n) { return n >= MOST_PROCS || bit_get(N_USED, n); }
void tp_uses(u16 to) {                  /* the procedure at to is used, or so it seems */
	u16 n;
	if (!tight || tp_away || to < RT_CODE) { return; }
	n = behind_it(N_PROC, tp_n, to);        /* (several may be there, when those before have no code: the last one it is) */
	if (!n) { return; }
	n--;
	if (word_get(N_PROC, n) == to) { bit_put(N_NOW, n, 1); }
}
static u16 tight_jump(u8 when) {
	u8 op = when ? when : 0x80, k = when && had_at == here;
	u16 n = tj_n;
	if (!when && dead_at == here) { return 0; }
	tj_n++;
	if (n < MOST_JUMPS && bit_get(N_SHORT, n)) {
		b2(op, 0);
		to_last = (u16) (here - 1);
	} else {
		if (when) { b2(when ^ 0x20, 3); }
		b3(0x4c, 0);
		to_last = (u16) (here - 2);
	}
	while (to_n && word_get(N_AT, (u16) (to_n - 1)) >= to_last) { to_n--; }
	if (to_n < MOST_OPEN && n < MOST_JUMPS) {
		word_put(N_AT, to_n, to_last);
		word_put(N_NO, to_n, n);
		to_n++;
	}
	if (k) { had_at = here; }
	if (!when) { dead_at = here; }
	return to_last;
}
static void tight_bit(u16 at, u8 on) {
	u16 n = behind_it(N_AT, to_n, at);
	if (!n || far_over || tight == TIGHT_AGAIN) { return; }
	n--;
	if (word_get(N_AT, n) == at) { bit_put(N_SHORT, word_get(N_NO, n), on); }
}
void land(u16 at, u16 to) {             /* the jump at at goes to to */
	u16 way;
	if (!tight) { patch(at, to); return; }
	if (!at || error) { return; }
	if (to == here) { label(); }
	if (code_get((u16) (at - 1)) == 0x4c) {
		code_put(at, (u8) to);
		code_put((u16) (at + 1), (u8) (to >> 8));
		way = (u16) (to - at - 2 + 128);
		if (way < 256 && tight < 3) { tight_bit(at, 1); }
		return;
	}
	way = (u16) (to - at - 1 + 128);
	if (way < 256) { code_put(at, (u8) (way - 128)); return; }
	tight_bit(at, 0);
	tight_failed = 1;
}
void chained(u16 at, u16 to) {          /* for now it says which one is the next of its list */
	if (!tight) { patch(at, to); return; }
	if (error) { return; }
	if (code_get((u16) (at - 1)) == 0x4c) {
		code_put(at, (u8) to);
		code_put((u16) (at + 1), (u8) (to >> 8));
		return;
	}
	if (to) { to = (u16) (at - to); }
	if (to < 256) { code_put(at, (u8) to); return; }
	code_put(at, 0);
	tight_bit(at, 0);
	tight_failed = 1;
}
#endif
u16 next_in(u16 at) {                   /* the next one of the list, 0: that was the last */
#ifndef PARTS
	u8 way;
	if (tight && code_get((u16) (at - 1)) != 0x4c) {
		way = code_get(at);
		return way ? (u16) (at - way) : 0;
	}
#endif
	return (u16) (code_get(at) | (u16) code_get((u16) (at + 1)) << 8);
}
void jsr(u16 to) {                      /* (a run-time error is always in a call) */
	if (here == stop_at && far_now == stop_block
#ifndef PARTS
		&& !tp_away
#endif
		) { err(255); }
#ifndef PARTS
	to = rt(to);
	tp_uses(to);
#endif
	in_p1.k = 0;
	b3(0x20, to);
}
void big(u8 what) {
	b2(0xa0, what);
	jsr(RT_BIG);
}
void patch(u16 at, u16 to) {
	if (error) { return; }
	if (to == here) { label(); }
	code_put(at, (u8) to);
	code_put((u16) (at + 1), (u8) (to >> 8));
}
#ifndef PARTS
u16 jump_long(u8 always) {
	b3(0x4c, always);
	return (u16) (here - 2);
}
#endif
u16 jump(u8 when) {
	u8 k = when && had_at == here;
#ifndef PARTS
	if (tight) { return tight_jump(when); }
#endif
	if (when) { b2(when ^ 0x20, 3); }
	b3(0x4c, 0);
	if (k) { had_at = here; }
	return (u16) (here - 2);
}
void chain(u8 when, u16* list) {
	u16 at = jump(when);
#ifndef PARTS
	if (!at) { return; }
#endif
	chained(at, *list);
	*list = at;
}
void chain_here(u16 list) { chain_to(list, here); }
void chain_to(u16 list, u16 to) {
	u16 n;
	while (list && !error) {
		n = next_in(list);
		land(list, to);
		list = n;
	}
}

void x_tail(u16 from) {
	x_at = here;
	x_n = (u8) (here - from);
}
void x_zero(void) {
	b2(0xa2, 0);
	x_at = here;
	x_n = 2;
}
void low_only(void) {
	if (here != x_at || error) { return; }
	if (had_at == here && x_n == 2 && had.tmp == 1) { had_at -= 2; }
	here -= x_n;
	x_at = 0;
}
u8 x_is_zero(void) { return here == x_at && x_n == 2 && !error && !code_get((u16) (here - 1)); }
u8 x_was_zero(void) {
	u8 y = x_is_zero();
	if (y) { low_only(); }
	return y;
}
u8 still_had(void) { return here == had_at; }
void have_it(void) { had_at = here; }
void jump_back(u16 to) {
	u16 far_ = (u16) (here - to);
	if (far_ < 126) { b2(0x80, (u8) (0xfe - (u8) far_)); } else { b3(0x4c, to); }
}

u8 cls(u8 t) { return types[t].kind; }
u8 is_number(u8 t) {
	u8 k = types[t].kind;
	return k == K_INT || k == K_REAL || k >= K_Q8;
}
u8 fp_of(u8 lev) { return (u8) (RT_DISP + 2 * (lev - 1)); }

void set(u8 k, u8 t, u16 v) {
	E.k = k;
	E.t = t;
	E.v = v;
	E.tmp = 0;
}
void copy_opnd(struct opnd* to, struct opnd* from) {
	to->k = from->k;
	to->t = from->t;
	to->lev = from->lev;
	to->tmp = from->tmp;
	to->v = from->v;
}

static void sum_ax(u16 v) {
	u16 from;
	u8 zero;
	if (!v) { return; }
	if (v > 0xff00) {
		b1(0x38);
		b2(0xe9, (u8) -v);
		from = here;
		b2(0xb0, 1);
		b1(0xca);
		x_tail(from);
		return;
	}
	if (v < 256) {
		zero = x_was_zero();
		b1(0x18);
		b2(0x69, (u8) v);
		from = here;
		if (zero) { b2(0xa2, 0); }
		b2(0x90, 1);
		b1(0xe8);
		x_tail(from);
	} else {
		b1(0x18);
		b2(0x69, (u8) v);
		from = here;
		b1(0xa8);
		b1(0x8a);
		b2(0x69, (u8) (v >> 8));
		b1(0xaa);
		b1(0x98);
		x_tail(from);
	}
}
void add_ax(u16 v) {
	u8 one = here == had_at && had.k == O_GLOB && (u16) (v + 1) < 3;
	sum_ax(v);
	if (one && v) {
		step_at = here;
		step_down = v != 1;
	}
}
void ax_const(u16 v) {
	b2(0xa9, (u8) v);
	b2(0xa2, (u8) (v >> 8));
	x_at = here;
	x_n = 2;
}
void ax_to(u8 zp) {
	b2(0x85, zp);
	b2(0x86, zp + 1);
}
void const_to(u8 zp, u16 v) {
	u8 hi_ = (u8) (v >> 8), op = 0x84;
	if ((u8) v) { b2(0xa0, (u8) v); } else { op = 0x64; }
	b2(op, zp);
	if (hi_ != (u8) v) {
		op = 0x64;
		if (hi_) {
			b2(0xa0, hi_);
			op = 0x84;
		}
	}
	b2(op, zp + 1);
}

void address(void) {
	u8 f;
	if (E.k == O_FAR) { array_job_at(JOB_FAR_NEAR, 0); }
	switch (E.k) {
	case O_GLOB: ax_const(E.v); break;
	case O_LOC:
		f = fp_of(E.lev);
		b2(0xa5, f);
		b2(0xa6, f + 1);
		add_ax(E.v);
		break;
	case O_ADR: add_ax(E.v); break;
	case O_IDX:
		b1(0x98);
		b1(0x18);
		if (E.lev) {
			f = fp_of(E.lev);
			b2(0x65, f);
			b2(0xa6, f + 1);
		} else {
			b2(0x69, (u8) E.v);
			b2(0xa2, (u8) (E.v >> 8));
		}
		b2(0x90, 1);
		b1(0xe8);
		break;
	}
	E.k = O_ADR;
	E.v = 0;
}

/* lda, or sta: through the pointer zp */
static void indirect(u8 op, u8 zp, u16 v) {
	if (!v) {
		b2(op | 0x12, zp);
	} else {
		ldy((u8) v);
		b2(op | 0x11, zp);
	}
}

void truth(void) {
	u16 list = 0;
	u8 when = (u8) E.v;
	if (E.k == O_LIST) {
		list = E.v;
		when = E.tmp;
		E.tmp = 0;
	} else if (E.k != O_COND) { return; }
	b2(when, 4);
	if (!E.lev) { chain_here(list); }
	b2(0xa9, 0);
	b2(0x80, 2);
	if (E.lev) { chain_here(list); }
	b2(0xa9, 1);
	x_zero();
	E.k = O_AX;
}

/* AX to P1; if it is a variable's value, perhaps P1 is that already */
static void to_p1(void) {
	if (here == had_at && had.tmp == 2) {
		if (in_p1.k == had.k && in_p1.v == had.v && in_p1.lev == had.lev) {
			here = had_from;
			return;
		}
		copy_opnd(&in_p1, &had);
	} else { in_p1.k = 0; }
	ax_to(RT_P1);
}

static void byte_loaded(void) {         /* its high half to X */
	u16 from = here;
	b2(0xa2, 0);
	if (types[E.t].lo < 0) {
		b2(0xc9, 0x80);
		b2(0x90, 1);
		b1(0xca);
	} else { z_at = from; }
	x_tail(from);
}

void load(void) {
	u8 k = cls(E.t), zp, keep = 0;
	u16 size = types[E.t].size, v, from;

	if (E.k == O_FAR) { array_job_at(JOB_FAR_LOAD, 0); }
	if (E.k == O_TEXT || k == K_STRING) { string_address(); return; }
	if (E.k == O_COND || E.k == O_LIST) { truth(); return; }
	if (E.k >= O_AX) { return; }
	if (k == K_REAL || k >= K_LONG) {
		if (E.k == O_CONST) {
			ax_const(E.v);
			v = (u16) (E.lev | (u16) E.tmp << 8);
			if (!v) {
				jsr(RT_U2L);
			} else if (v == 0xffff && (E.v & 0x8000)) {
				jsr(RT_I2L);
			} else {
				ax_to(RT_LH);
				ax_const(v);
				ax_to(RT_LH + 2);
			}
			E.tmp = 0;
		} else {
			address();
			jsr(k == K_REAL ? RT_FLD : RT_LLD);
		}
		E.k = O_FAC;
		return;
	}
	if (k == K_SET) {
		address();
		b2(0xa0, (u8) size);
		b2(0x84, RT_L);
		b2(0xa0, (u8) ((u16) (types[E.t].lo) >> 3));
		b2(0x84, RT_L + 1);
		jsr(RT_SETLOAD);
		E.k = O_STK;
		return;
	}
	if (k == K_ARRAY || k == K_RECORD) { address(); return; }
	v = E.v;
	from = here;
	if (((E.k == O_GLOB && v < M_TOP) || E.k == O_LOC) && (size != 1 || types[E.t].lo >= 0)) {    /* (what is above that may be a chip, and change) */
		if (here == had_at && E.k == had.k && v == had.v && (E.k == O_GLOB || E.lev == had.lev) && (had.tmp == size || (size == 2 && had.tmp == 3))) {
			if (size == 1 && x_at != here) { x_zero(); }
			if (had.tmp == 3) {
				DEY;
				b2(0xb1, fp_of(E.lev));
				had.tmp = 2;
			}
			goto known_;
		}
		keep = 1;
		copy_opnd(&had, &E);
		had.tmp = (u8) size;
	}
	if (E.k == O_IDX) {
		if (E.lev) {
			zp = fp_of(E.lev);
			if (size == 2) {
				b1(0xc8);
				b2(0xb1, zp);
				b1(0xaa);
				b1(0x88);
			}
			b2(0xb1, zp);
		} else {
			if (size == 2) { b3(0xbe, v + 1); }
			b3(0xb9, v);
		}
		if (size == 1) { byte_loaded(); }
	} else if (E.k == O_CONST) {
		ax_const(v);
	} else if (E.k == O_GLOB) {
		b3(0xad, v);
		if (size == 2) {
			b3(0xae, v + 1);
			x_at = here;
			x_n = 3;
		} else { byte_loaded(); }
	} else {
		if (v > 254) {
			address();
			v = 0;
		}
		if (E.k == O_LOC) {
			zp = fp_of(E.lev);
		} else {
			zp = RT_P1;
			to_p1();
		}
		if (size == 2) {
			ldy((u8) (v + 1));
			b2(0xb1, zp);
			b1(0xaa);
			if (v) {
				DEY;
				b2(0xb1, zp);
			} else {
				b2(0xb2, zp);
			}
		} else {
			indirect(0xa0, zp, v);
			byte_loaded();
		}
	}
	if (keep) {
known_:
		had_at = here;
		had_from = from;
	}
	E.k = O_AX;
}

static void stack_top(void) {           /* AX: the string on top */
	b2(0xa5, RT_SP);
	b2(0xa6, RT_SP + 1);
	b1(0xca);
}
void string_address(void) {
	u8 k = cls(E.t), i, n;
	if (counted(E.t)) {
		large_job_at(JOB_SHORTER, 0);
	} else if (E.k == O_TEXT) {
		jsr(RT_LITERAL);
		n = tstr[0];
		b1(n);
		for (i = 0; i != n; ) {
			i++;
			b1(tstr[i]);
		}
		set(O_ADR, TY_STR, 0);
	} else if (k == K_CHAR) {
		load();
		jsr(RT_SCHR);
		stack_top();
		set(O_ADR, TY_STR, 0);
		E.tmp = 1;
	} else if (k == K_ARRAY) {      /* of letters */
		address();
		b2(0xa0, (u8) (types[E.t].size));
		jsr(RT_SARR);
		stack_top();
		set(O_ADR, TY_STR, 0);
		E.tmp = 1;
	} else if (E.k == O_STK) {
		stack_top();
		E.k = O_ADR;
		E.v = 0;
		E.tmp = 1;
	} else {
		address();
	}
}
void drop(u8 tmp) {
	if (tmp) { b2(0xc6, RT_SP + 1); }
}

void push_ax(struct opnd* l) {
	b1(0xda);
	b1(0x48);
	l->k = O_HW;
	l->v = here;
	l->lev = 0;
}
void pull_to(u8 zp) {
	b1(0x7a);
	b2(0x84, zp);
	b1(0x7a);
	b2(0x84, zp + 1);
}
void pair(struct opnd* l, u8 zp) {
	if (l->v == here && !error && (E.k == O_CONST || E.k == O_GLOB || E.k == O_LOC) && plain(E.t)) {
		here -= 2;                      /* nothing happened meanwhile: it need not go over the stack */
		if (narrow) {
			low_only();
			b2(0x85, zp);
		} else { ax_to(zp); }
		load();
		return;
	}
	load();
	if (narrow) { low_only(); }
	pull_to(zp);
}

void variable_to(u8 zp, struct opnd* l) {
	u8 f;
	if (l->k == O_GLOB) {
		const_to(zp, l->v);
	} else if (l->k == O_LOC) {
		f = fp_of(l->lev);
		b1(0xa8);
		b1(0x18);
		b2(0xa5, f);
		b2(0x69, (u8) l->v);
		b2(0x85, zp);
		b2(0xa5, f + 1);
		b2(0x69, (u8) (l->v >> 8));
		b2(0x85, zp + 1);
		b1(0x98);
	} else {
		pull_to(zp);
	}
}

static void now_had(struct opnd* l, u8 how) {
	if (how == 1 && types[l->t].lo < 0) { return; }
	copy_opnd(&had, l);
	had.tmp = how;
	had_at = here;
	had_from = here;
}

static u8 through;                      /* a pointer is in AX, and what goes there does not need P1 */
static void store_(struct opnd* l) {
	struct type* t = &types[l->t];
	u8 k = t->kind, zp, c;
	u16 v = l->v, n;

	if (large_used && large_job(JOB_STORE, 0, l)) { return; }
	if (k == K_STRING) {
		string_address();
		drop(E.tmp);
		variable_to(RT_R, l);
		b2(0xa0, (u8) t->hi);
		b2(0x84, RT_L);
		jsr(RT_SASG);
		return;
	}
	if (k == K_SET) {
		load();
		variable_to(RT_R, l);
		b2(0xa0, (u8) t->size);
		b2(0x84, RT_L);
		b2(0xa0, (u8) ((u16) t->lo >> 3));
		b2(0x84, RT_L + 1);
		jsr(RT_SETSTORE);
		return;
	}
	if (k == K_ARRAY || k == K_RECORD) {
		load();
		variable_to(RT_R, l);
		const_to(RT_L, t->size);
		jsr(RT_COPY);
		return;
	}
	if (k == K_REAL || k >= K_LONG) {
		load();
		if (l->k == O_HW) {
			b1(0x68);
			b1(0xfa);
		} else {
			copy_opnd(&E, l);
			address();
		}
		jsr(k == K_REAL ? RT_FST : RT_LST);
		return;
	}
	through = l->k == O_HW && l->v == here && !error && (E.k == O_CONST || E.k == O_GLOB || (E.k == O_LOC && E.v < 255));
	c = t->size == 2 && E.k == O_CONST;     /* the high half of a constant need not go through X */
	n = E.v;
	if (l->k == O_GLOB && E.k == O_AX && here == step_at && !error && had.k == O_GLOB && had.v == v && had.tmp == t->size) {
		here = had_from;                /* i := i + 1 */
		one_more_or_less(v, had.tmp, step_down);
		return;
	}
	if (l->k == O_HWY) {
		load();
		if (t->size == 1) { low_only(); }
		b1(0x7a);
		if (l->lev) {
			zp = fp_of(l->lev);
			b2(0x91, zp);
			if (t->size == 2) {
				b1(0xc8);
				b1(0x8a);
				b2(0x91, zp);
			}
		} else {
			b3(0x99, v);
			if (t->size == 2) {
				b1(0x8a);
				b3(0x99, v + 1);
			}
		}
		return;
	}
	if (l->k == O_HW) {
		v = l->lev;
		if (through) {
			here -= 2;
			to_p1();
			zp = RT_P1;
			load();
		} else {
			pair(l, RT_P2);
			zp = RT_P2;
		}
		if (t->size == 1 || c) { low_only(); }
	} else {
		if (l->k == O_GLOB && c && !n) {
			b3(0x9c, v);
			b3(0x9c, v + 1);
			return;
		}
		load();
		if (t->size == 1 || c) { low_only(); }
		if (l->k == O_GLOB) {
			b3(0x8d, v);
			if (c) {
				if ((u8) n != (u8) (n >> 8)) { b2(0xa9, (u8) (n >> 8)); }
				b3(0x8d, v + 1);
			} else {
				if (t->size == 2) { b3(0x8e, v + 1); }
				now_had(l, (u8) t->size);
			}
			return;
		}
		zp = fp_of(l->lev);
		if (v > 254) {
			variable_to(RT_P2, l);
			zp = RT_P2;
			v = 0;
		}
	}
	indirect(0x80, zp, v);
	if (t->size == 2) {
		if (v) { INY; } else { ldy(1); }
		if (!c) { b1(0x8a); } else if ((u8) n != (u8) (n >> 8)) { b2(0xa9, (u8) (n >> 8)); }
		b2(0x91, zp);
	}
	if (l->k == O_LOC && zp != RT_P2 && !c) { now_had(l, t->size == 2 ? 3 : 1); }
}

void store(struct opnd* l) {
	store_(l);
	if ((l->k == O_HW && !through) || l->k == O_HWY || (l->k == in_p1.k && (u16) (l->v + 1 - in_p1.v) < 3)) { in_p1.k = 0; }
}

u16 jump_false(void) {
	u16 at;
	if (E.k == O_COND) { return jump((u8) E.v ^ 0x20); }
	if (E.k == O_LIST) {
		at = jump(E.tmp ^ 0x20);
		if (E.lev) { chain_here(E.v); } else { chained(at, E.v); }
		return at;
	}
	load();
	low_only();
	b1(0x4a);
	return jump(0x90);
}

u16 data_room(void) {
#ifndef PARTS
	if (bare) { return bare_room(); }
#endif
	return (u16) (data_top - here);
}
u16 room_for(u16 size) {
	u16 at;
	if (level == 1) {
		if (data_room() < size) { err(98); return data_top; }
		data_top -= size;
		return data_top;
	}
	at = local_n;
	local_n += size;
	if (local_n > 30000 || size > 30000) { err(98); }
	return at;
}
void hidden(struct opnd* v, u8 t) {
	v->k = level == 1 ? O_GLOB : O_LOC;
	v->t = t;
	v->lev = level;
	v->tmp = 0;
	v->v = room_for(types[t].size);
	if (large_used) { table_job(JOB_NOTE, 1, v); }
}
