/* wide.c: numbers that are not simply two bytes: longint and cardinal (four bytes), Q8.8 (two, in 256ths) and Q12.12 (four, in 4096ths); how one kind becomes another; and
 * how numbers are read from the source.  What they do while the program runs is in src/run/65c02/long.s. */
#include "expr.h"
#include "scan.h"

static void real_both(struct opnd* l) { /* the left one on the program's stack, the right one in hand */
	if (cls(l->t) != K_REAL) {
		if (l->k == O_CONST) {
			ax_const(l->v);
		} else {
			b1(0x68);
			b1(0xfa);
		}
		jsr(l->t == TY_WORD ? RT_U2PUSH : RT_I2PUSH);
	}
}

/* ---- numbers in the source ---- */
static u8 four[4];
static u8 one_digit(u8 base, u8 d) {    /* four := four * base + d;  1: that is too much */
	u8 i;
	u16 x = d;
	for (i = 0; i != 4; i++) {
		x += (u16) ((u16) four[i] * base);
		four[i] = (u8) x;
		x = x >> 8;
	}
	return x != 0;
}
static u8 digit(char c) {
	c = upper(c);
	if (c >= '0' && c <= '9') { return (u8) (c - '0'); }
	if (c >= 'A' && c <= 'F') { return (u8) (c - 'A' + 10); }
	return 255;
}
static void whole_one(u8 base) {        /* it is in four */
	tval = (i16) (u16) (four[0] | (u16) four[1] << 8);
	thigh = (u16) (four[2] | (u16) four[3] << 8);
	twide = 0;
	tlong = 0;
	if (thigh) {
		tlong = four[3] > 127 ? TY_CARD : TY_LONG;
	} else if (base == 10 && four[1] > 127) { twide = 1; }          /* ($FFFF is -1) */
	tok = T_INT;
}
ENTRY void number_(void) {
	u8 from = at, n, c, d = 0, base = 10;
	for (n = 0; n != 4; n++) { four[n] = 0; }
	if (lin[at] == '$') { base = 16; }
	if (lin[at] == '%') { base = 2; }
	if (base != 10) { at++; }
	for (;;) {
		c = digit(lin[at]);
		if (c >= base) { break; }
		if (one_digit(base, c)) { d = 1; }      /* too large */
		at++;
	}
	if (base != 10) {
		if (d) { err(56); return; }
		whole_one(base);
		return;
	}
	if ((lin[at] != '.' || lin[at + 1] == '.' || lin[at + 1] == ')') && upper(lin[at]) != 'E') {
		if (d) { err(56); return; }
		whole_one(10);
		return;
	}
	if (lin[at] == '.') {
		at++;
		while (letter(lin[at]) == 2) { at++; }
	}
	if ((u8) (at - from) > 39) { err(57); return; }
	if (upper(lin[at]) == 'E') {
		at++;
		if (lin[at] == '+' || lin[at] == '-') { at++; }
		if (letter(lin[at]) != 2) { err(57); return; }
		at++;
		if (letter(lin[at]) == 2) { at++; }     /* two digits, not more */
	}
	if (lin[at] == '.' && lin[at + 1] != '.') { err(57); return; }
	n = 0;
	do {                                    /* (not as a for: oscar64 then forgets to load its first index) */
		c = (u8) lin[from];
		from++;
		n++;
		tstr[n] = c;
	} while (from != at);
	tstr[0] = n;
	if (!text_to_real(tstr, treal)) { err(57); return; }
	tok = T_REAL;
}

/* ---- constants ---- */
u16 c_lo, c_hi;                         /* the constant at work: four bytes, */
u8 c_real[6];                           /* or a real */

static void negate_c(void) {
	c_lo = (u16) (0 - c_lo);
	c_hi = (u16) ~c_hi;
	if (!c_lo) { c_hi++; }
}
static void half_c(void) {
	c_lo = c_lo >> 1;
	if (c_hi & 1) { c_lo |= 0x8000; }
	c_hi = c_hi >> 1;
}
static void twice_c(void) {
	c_hi = (u16) (c_hi << 1);
	if (c_lo & 0x8000) { c_hi++; }
	c_lo = (u16) (c_lo << 1);
}
static u8 is_two(void) {                /* does it fit into two bytes with a sign? */
	if (c_lo & 0x8000) { return c_hi == 0xffff; }
	return !c_hi;
}
ENTRY void constant_to_(u8 c, u8 t) {   /* it is a c, and shall be a t */
	u8 k = cls(t), n, neg;
	if (cls(c) == K_INT) {
		c_hi = 0;
		if (c != TY_WORD && (c_lo & 0x8000)) { c_hi = 0xffff; }
	}
	switch (k) {
	case K_INT:
		if (cls(c) == K_REAL) { err(44); }
		if (c_hi && !is_two()) { err(56); }
		return;
	case K_LONG:
		if (cls(c) == K_REAL) { err(44); }
		if ((c_hi & 0x8000) && (c == TY_CARD) != (t == TY_CARD)) { err(56); }
		return;
	case K_REAL:
		if (cls(c) == K_REAL) { return; }
		for (n = 0; n != 6; n++) { c_real[n] = 0; }
		neg = c != TY_CARD && (c_hi & 0x8000);
		if (neg) { negate_c(); }
		if (!(c_lo | c_hi)) { return; }
		n = 0xa0;
		while (!(c_hi & 0x8000)) {
			twice_c();
			n--;
		}
		c_real[0] = n;
		c_real[2] = (u8) c_lo;
		c_real[3] = (u8) (c_lo >> 8);
		c_real[4] = (u8) c_hi;
		c_real[5] = (u8) ((c_hi >> 8) & 127);
		if (neg) { c_real[5] |= 128; }
		return;
	}
	n = k == K_Q8 ? 8 : 12;
	if (cls(c) == K_REAL) {
		neg = c_real[5] & 128;
		c_lo = (u16) (c_real[2] | (u16) c_real[3] << 8);
		c_hi = (u16) (c_real[4] | (u16) (c_real[5] | 128) << 8);
		n = (u8) (160 - n);             /* so many bits are too many, and the last of them is for the nearest */
		if (!c_real[0] || c_real[0] < (u8) (n - 33)) {
			c_lo = 0;
			c_hi = 0;
			return;
		}
		if (c_real[0] >= n) { err(56); return; }
		n = (u8) (n - c_real[0] - 1);
		while (n) {
			half_c();
			n--;
		}
		c_lo++;
		if (!c_lo) { c_hi++; }
		half_c();
		if (neg) { negate_c(); }
	} else {
		if (c == TY_CARD && (c_hi & 0x8000)) { err(56); return; }
		if (k == K_Q8 ? (u16) (c_lo + 128) > 255 || !is_two() : (u16) (c_hi + 8) > 15) { err(56); return; }
		while (n) {
			twice_c();
			n--;
		}
	}
	if (k == K_Q8 && !is_two()) { err(56); }
}
static void e_to_c(void) {
	c_lo = E.v;
	c_hi = (u16) (E.lev | (u16) E.tmp << 8);
}
static void c_to_e(u8 t) {
	set(O_CONST, t, c_lo);
	E.lev = (u8) c_hi;
	E.tmp = (u8) (c_hi >> 8);
}
static void bytes_of_real(u16 from) {
	u8 i;
	for (i = 0; i != 6; i++) { c_real[i] = code_get((u16) (from + i)); }
}
static u8 literal(void) { return E.k == O_FAC && E.t == TY_REAL && here == x_at && x_n == 9 && !error; }

/* ---- one kind becomes another ---- */
static void far_(u8 what) {
	b2(0xa0, what);
	jsr(RT_FAR);
}
static void with_left(u8 what) {        /* the left one is on the program's stack */
	b2(0xa0, what);
	jsr(RT_LBIN);
}
ENTRY void convert_(u8 t, u8 cast) {    /* E, a number, to the kind of t.  cast: it was asked for, so what is behind the point may go */
	u8 k = cls(t), e = cls(E.t), was = E.t;
	u16 to;
	if (error || was == t) { return; }
	if (k == e && k != K_LONG) { return; }
	if (literal() && (k == K_Q8 || k == K_Q12)) {
		here -= 9;
		x_at = 0;
		bytes_of_real((u16) (here + 3));
		constant_to(TY_REAL, t);
		c_to_e(t);
		return;
	}
	if (!cast && (k == K_INT || k == K_LONG) && (e == K_REAL || e == K_Q8 || e == K_Q12)) { err(44); return; }
	if (E.k == O_CONST && k != K_REAL && (e == K_INT || e == K_LONG)) {
		e_to_c();
		if (k == K_INT && cast) {
			set(O_CONST, TY_INT, c_lo);
			return;
		}
		if (!cast || k != K_LONG || e == K_INT) { constant_to(was, cast && k == K_LONG ? TY_LONG : t); }
		c_to_e(t);
		if (k == K_INT) { E.t = !c_hi && (c_lo & 0x8000) ? TY_WORD : TY_INT; }
		return;
	}
	if (k == K_LONG && e == K_INT && E.k == O_AX && E.tmp == 7) {           /* trunc and round for the larger ones */
		to = (u16) (code_get((u16) (here - 2)) | (u16) code_get((u16) (here - 1)) << 8);
		here -= 3;
		far_(to == RT_ROUND ? RT_L_F2LR : RT_L_F2L);
		set(O_FAC, t, 0);
		return;
	}
	load();
	switch (k) {
	case K_REAL:
		if (e == K_INT) {
			jsr(was == TY_WORD ? RT_U2F : RT_I2F);
		} else { far_(e == K_LONG ? (was == TY_CARD ? RT_L_U2F : RT_L_2F) : e == K_Q12 ? RT_L_Q2F : RT_L_Q82F); }
		break;
	case K_INT:
		if (e == K_REAL) {
			jsr(RT_TRUNC);
		} else if (e == K_LONG) {
			b2(0xa5, RT_LH);
			b2(0xa6, RT_LH + 1);
		} else {
			if (e == K_Q8) { far_(RT_L_Q8TOQ); }
			far_(RT_L_QTRUNC);
		}
		set(O_AX, was == TY_CARD ? TY_WORD : TY_INT, 0);
		return;
	case K_LONG:
		if (e == K_INT) {
			jsr(was == TY_WORD ? RT_U2L : RT_I2L);
		} else if (e == K_REAL) {
			far_(RT_L_F2L);
		} else if (e != K_LONG) {
			if (e == K_Q8) { far_(RT_L_Q8TOQ); }
			far_(RT_L_QTRUNC);
		}
		break;
	case K_Q8:
		if (e == K_REAL) {
			far_(RT_L_F2Q8);
		} else if (e == K_Q12) {
			far_(RT_L_QTOQ8);
		} else {
			if (e == K_INT) { b1(0xaa); } else { b2(0xa6, RT_LH); }
			b2(0xa9, 0);
		}
		set(O_AX, t, 0);
		return;
	default:
		if (e == K_REAL) {
			far_(RT_L_F2Q);
		} else if (e == K_Q8) {
			far_(RT_L_Q8TOQ);
		} else {
			if (e == K_INT) { jsr(was == TY_WORD ? RT_U2L : RT_I2L); }
			far_(RT_L_ITOQ);
		}
	}
	set(O_FAC, t, 0);
}

/* ---- two operands, not both of two bytes and whole;  op may be a comparison ---- */
static const u16 real_ops[] = { RT_FADD, RT_FSUB, RT_FMUL, RT_FDIV };
static const u8 long_ops[] = { RT_L_ADD, RT_L_SUB, RT_L_MUL, 0, RT_L_QADD, RT_L_QSUB, RT_L_QMUL, RT_L_QDIV };
static void left_up(struct opnd* l) {   /* two bytes from the 65C02's stack, or a constant, become four on the program's */
	if (l->k == O_CONST) {
		ax_const(l->v);
	} else {
		b1(0x68);
		b1(0xfa);
	}
	jsr(l->t == TY_WORD ? RT_U2LPUSH : RT_I2LPUSH);
}
static void constant_up(struct opnd* l) {       /* four bytes of a constant go below what is in hand */
	ax_const(l->v);
	jsr(RT_PUSH2);
	ax_const((u16) (l->lev | (u16) l->tmp << 8));
	jsr(RT_PUSH2);
	l->k = O_STK;
}
ENTRY void wide_(u8 op, struct opnd* l) {
	u8 a = cls(l->t), b = cls(E.t), r, x, n, compares = op >= T_EQ && op <= T_LE, simple = op == T_PLUS || op == T_MINUS || op >= T_EQ;
	if (error) { return; }
	if (op > T_LE) { simple = 0; }
	if (a == K_REAL && l->tmp == 9 && (b == K_Q8 || b == K_Q12)) {          /* 2.5 * x: the 2.5 is meant in x's kind */
		bytes_of_real((u16) (l->v - 9));
		if (l->v == here) {
			here -= 12;
		} else {
			load();
			if (E.k == O_AX) { b1(0xda); b1(0x48); }
			jsr(RT_APOP);
			if (E.k == O_AX) { b1(0x68); b1(0xfa); }
		}
		l->t = b == K_Q8 && c_real[0] < 0x88 ? TY_Q8 : TY_Q12;
		constant_to(TY_REAL, l->t);
		l->k = O_CONST;
		l->v = c_lo;
		l->lev = (u8) c_hi;
		l->tmp = (u8) (c_hi >> 8);
		a = cls(l->t);
	}
	if (literal() && (a == K_Q8 || a == K_Q12)) {
		n = code_get((u16) (here - 6));
		convert(a == K_Q8 && n < 0x88 ? TY_Q8 : TY_Q12, 0);
	} else if (a == K_Q8 && b == K_INT && E.k == O_CONST && simple && (u16) (E.v + 128) < 256) {
		convert(TY_Q8, 0);
	} else if (b == K_Q8 && a == K_INT && l->k == O_CONST && simple && (u16) (l->v + 128) < 256) {
		l->v = (u16) (l->v << 8);
		l->t = TY_Q8;
	}
	a = cls(l->t);
	b = cls(E.t);
	if (a == K_Q12 || b == K_Q12 || a == K_Q8 || b == K_Q8) {
		r = a == K_Q8 && b == K_Q8 ? TY_Q8 : TY_Q12;
	} else { r = l->t == TY_CARD || E.t == TY_CARD ? TY_CARD : TY_LONG; }
	if (a == K_REAL || b == K_REAL || (op == T_SLASH && r <= TY_CARD)) { r = TY_REAL; }
	n = op == T_PLUS ? 0 : op == T_MINUS ? 1 : op == T_STAR ? 2 : op == T_SLASH ? 3 : 4;
	if (r >= TY_Q8 || r == TY_REAL) {
		if (n == 4 && !compares) { err(47); return; }
	}
	if (r == TY_REAL) {
		convert(TY_REAL, 0);
		load();
		if (a == K_REAL || a == K_INT) {
			real_both(l);
			jsr(compares ? RT_FCMP : real_ops[n]);
		} else {
			if (a == K_Q8) { left_up(l); }
			x = a == K_Q8 ? 3 : a == K_Q12 ? 2 : l->t == TY_CARD ? 1 : 0;
			b2(0xa2, (u8) (n * 4 + x));
			with_left(RT_L_MIX);
		}
	} else if (r == TY_Q8) {
		if (compares) {
			compare_whole(op, l);
			return;
		}
		whole_op(op, l);
		E.t = TY_Q8;
		return;
	} else {
		convert(r, 0);
		load();
		if (l->k == O_CONST && a >= K_LONG) { constant_up(l); }
		x = 0;
		if (l->k != O_STK) {
			left_up(l);
			if (r == TY_Q12) { x = a == K_Q8 ? 2 : 1; }
		} else if (r == TY_Q12 && a == K_LONG) { x = 1; }
		if (r == TY_Q12) {
			b2(0xa2, x);
			with_left(compares ? RT_L_QCMP : long_ops[(u8) (n + 4)]);
		} else if (compares) {
			b2(0xa2, r == TY_CARD);
			with_left(RT_L_CMP);
		} else {
			x = r == TY_CARD;
			switch (op) {
			case T_DIV: x = x ? RT_L_UDIV : RT_L_DIV; break;
			case T_MOD: x = x ? RT_L_UMOD : RT_L_MOD; break;
			case T_AND: x = RT_L_AND; break;
			case T_OR: x = RT_L_OR; break;
			case T_XOR: x = RT_L_XOR; break;
			case T_SHL: x = RT_L_SHL; break;
			case T_SHR: x = RT_L_SHR; break;
			default: x = long_ops[n];
			}
			with_left(x);
		}
	}
	if (compares) {
		by_order(op);
	} else { set(O_FAC, r, 0); }
}

/* ---- one operand ---- */
ENTRY void negative_(void) {               /* -E, whatever number it is */
	u8 k = cls(E.t), t = E.t;
	if (literal()) {
		if (code_get((u16) (here - 6))) { code_put((u16) (here - 1), code_get((u16) (here - 1)) ^ 0x80); }
		return;
	}
	if (E.k == O_CONST) {
		e_to_c();
		if (k == K_INT) { constant_to(t, TY_LONG); }
		if (t == TY_CARD && (c_hi > 0x8000 || c_lo)) { err(56); return; }
		negate_c();
		if (t == TY_CARD) { t = TY_LONG; }
		if (k == K_INT) { t = is_two() ? TY_INT : TY_LONG; }
		c_to_e(t);
		return;
	}
	load();
	if (k == K_REAL) {
		jsr(RT_FNEG);
	} else if (k >= K_LONG) {
		far_(RT_L_NEG);
	} else {
		jsr(RT_NEGATE);
		if (k == K_INT) { E.t = TY_INT; }
	}
}
/* the built-in functions of a number that is not two bytes and whole.  0: this is no such one, or the number was made one of two bytes */
ENTRY u8 of_wide_(u8 which) {
	u8 k = cls(E.t), t = E.t;
	if (k < K_Q8) { return 0; }
	if (which == P_ABS || which == P_SQR) {
		load();
		if (k == K_Q8) {
			if (which == P_ABS) {
				b2(0xe0, 0x80);
				b2(0x90, 3);
				jsr(RT_NEGATE);
			} else {
				ax_to(RT_R);
				jsr(RT_QMUL);
			}
		} else if (which == P_ABS) {
			if (t != TY_CARD) { far_(RT_L_ABS); }
		} else {
			jsr(RT_LPUSH);
			b2(0xa2, 0);
			with_left(k == K_LONG ? RT_L_MUL : RT_L_QMUL);
		}
		return 1;
	}
	if (k == K_LONG) {
		if (which == P_ORD || which == P_ROUND || which == P_TRUNC) {
			load();
			return 1;
		}
		convert(TY_INT, 1);
		return 0;
	}
	if (which == P_ROUND || which == P_TRUNC) {
		load();
		if (k == K_Q8) { far_(RT_L_Q8TOQ); }
		far_(which == P_ROUND ? RT_L_QROUND : RT_L_QTRUNC);
		if (k == K_Q8) { set(O_AX, TY_INT, 0); } else { set(O_FAC, TY_LONG, 0); }
		return 1;
	}
	return 0;
}

/* ---- longint in statements ---- */
static void again_pushed(struct opnd* v) {
	again(v);
	load();
	jsr(RT_LPUSH);
}
static void step_long(struct opnd* v, u8 down) {
	struct opnd l;
	again(v);
	target(&l);
	again(v);
	load();
	far_(down ? RT_L_DEC : RT_L_INC);
	store(&l);
}
ENTRY void inc_wide_(u8 down) {         /* inc and dec; E is the variable, read already */
	struct opnd l, v;
	u8 t = E.t;
	keep_address(&v);
	if (tok != T_COMMA) {
		if (cls(t) != K_LONG) { err(30); return; }
		step_long(&v, down);
		return;
	}
	again(&v);
	target(&l);
	again(&v);
	next();
	apply(down ? T_MINUS : T_PLUS);
	conform(t);
	if (!error) { store(&l); }
}
static void two_bounds(u8 op, struct opnd* v, struct opnd* h) {
	struct opnd l;
	again_pushed(v);
	l.k = O_STK;
	l.t = v->t;
	l.v = 0;
	l.lev = 0;
	l.tmp = 0;
	copy_opnd(&E, h);
	wide_(op, &l);
}
/* for with a longint.  Behind :=;  v: the variable.  The first half: up to do;  the second: behind the statement */
ENTRY void for_wide_(struct wide_for* w) {
	struct opnd l;
	u8 t = w->v.t;
	again(&w->v);
	target(&l);
	expr();
	conform(t);
	if (error) { return; }
	store(&l);
	w->down = tok == T_DOWNTO;
	if (!w->down && tok != T_TO) { err(18); return; }
	next();
	expr();
	conform(t);
	if (error) { return; }
	hidden(&w->h, t);
	store(&w->h);
	two_bounds(w->down ? T_GE : T_LE, &w->v, &w->h);
	w->none = jump_false();
	w->top = label();
}
ENTRY void end_wide_(struct wide_for* w) {
	u16 end;
	two_bounds(T_NE, &w->v, &w->h);
	end = jump_false();
	step_long(&w->v, w->down);
	jump_back(w->top);
	chain_here(end);
	chain_here(w->none);
}

/* ---- written and read ---- */
/* write: E is loaded.  Its width comes behind a colon, and for a fixed point how many digits */
ENTRY u8 write_wide_(void) {            /* what of long.s writes it;  X is ready, and the number is on the stack.  0: it is none of these */
	struct opnd l;
	u8 k = cls(E.t), t = E.t;
	if (k < K_Q8) { return 0; }
	if (k == K_Q8) { far_(RT_L_Q8TOQ); }
	jsr(RT_LPUSH);
	if (tok != T_COLON) {
		const_to(RT_R, 0);
	} else {
		next();
		whole(23);
		load();
		if (k != K_LONG && tok == T_COLON) {
			push_ax(&l);
			next();
			whole(23);
			pair(&l, RT_R);
			b2(0x09, 0x80);
			b1(0xaa);
			return RT_L_WQ;
		}
		ax_to(RT_R);
	}
	if (k == K_LONG) { return t == TY_CARD ? RT_L_WULONG : RT_L_WLONG; }
	b2(0xa2, k == K_Q8 ? 3 : 4);
	return RT_L_WQ;
}
/* read, into the variable v of such a kind (or shortint) */
ENTRY void read_wide_(struct opnd* v) { /* first: the variable's value to where it is read to, so that it stays if nothing comes */
	u8 t = v->t, h;
	struct opnd l;
	if (cls(t) == K_LONG) {
		again(v);
		target(&l);
		again(v);
		load();
		jsr(RT_RDLONG);
		store(&l);
		return;
	}
	h = cls(t) == K_INT ? TY_INT : TY_REAL;
	hidden(&l, h);
	again(v);
	convert(h, 0);
	store(&l);
	copy_opnd(&E, &l);
	address();
	jsr(h == TY_INT ? RT_RDINT : RT_RDREAL);
	again(v);
	target(v);
	copy_opnd(&E, &l);
	conform(t);
	store(v);
}
/* val: the string's address is on the 65C02's stack, E the variable (longint or cardinal) and tok behind the comma after it */
ENTRY void val_wide_(u8 tmp) {
	struct opnd l, v;
	u16 wrong;
	keep_address(&v);
	b1(0x68);
	b1(0xfa);
	drop(tmp);
	const_to(RT_R, RT_STRBUF);
	b2(0xa0, 255);
	b2(0x84, RT_L);
	jsr(RT_SASG);
	far_(RT_L_PARSE);
	b3(0x8d, RT_STRBUF);                    /* where it goes wrong: then the variable stays as it is */
	wrong = jump(0xd0);
	again(&v);
	target(&l);
	set(O_FAC, v.t, 0);
	store(&l);
	land(wrong, here);
}
ENTRY void limit_(u8 t, u8 high) {      /* low and high of longint and cardinal */
	c_lo = high ? 0xffff : 0;
	c_hi = t == TY_CARD ? c_lo : high ? 0x7fff : 0x8000;
	c_to_e(t);
}
