/* terms.c: pieces of expressions that are not needed often: constants, sets, and pointers that go a step on.  Others call them without the _: rare.h. */
#include "expr.h"
#include "scan.h"

ENTRY void times_(u8 t) {               /* E times the size of what a t points to */
	u16 size = types[types[t].base].size;
	if (size > 1 && E.k != O_CONST) { load(); }
	if (size > 1 || types[E.t].size != 1) { E.t = TY_INT; } /* (else a variable of one byte stays one) */
	if (size < 2) { return; }
	if (E.k == O_CONST) {
		E.v = (u16) (E.v * size);
		return;
	}
	const_to(RT_R, size);
	jsr(RT_MUL);
}

static void point_on(struct opnd* l) {
	if (cls(E.t) != K_INT) { err(23); return; }
	times_(l->t);
	whole_op(T_PLUS, l);
}

ENTRY void further_(void) {  /* pointer [ expression ] */
	struct opnd l;
	if (!types[E.t].base) { err(44); return; }
	load();
	copy_opnd(&l, &E);
	push_ax(&l);
	next();
	deeper(6);
	expr();
	deep -= 6;
	if (error) { return; }
	point_on(&l);
	set(O_ADR, types[l.t].base, 0);
	need(T_RBRA, 9);
}

ENTRY void set_of_(void) {              /* [a, b..c] */
	struct opnd l;
	u8 base = 0;
	next();
	jsr(RT_SETNEW);
	if (tok != T_RBRA) {
		for (;;) {
			expr();
			if (!plain(E.t) || cls(E.t) == K_PTR) { err(31); }
			if (base && host(E.t) != base) { err(44); }
			base = host(E.t);
			load();
			if (tok == T_RANGE) {
				push_ax(&l);
				next();
				expr();
				if (host(E.t) != base) { err(44); }
				pair(&l, RT_R);
				jsr(RT_SETRANGE);
			} else {
				jsr(RT_SETADD);
			}
			if (tok != T_COMMA) { break; }
			next();
		}
	}
	need(T_RBRA, 9);
	set(O_STK, TY_SET, 0);
	E.lev = base;
}

ENTRY u8 constant_(void) {
	struct sym* s;
	u8 minus = 0, sign = 0, i, k, t = TY_INT;
	u8* p;
	if (tok == T_MINUS || tok == T_PLUS) {
		minus = tok == T_MINUS;
		sign = 1;
		next();
	}
	if (tok == T_CARET) { control_text(); }
	if (tok == T_INT) {
		t = twide ? TY_WORD : tlong ? tlong : TY_INT;
	} else if (tok == T_REAL) {
		t = TY_REAL;
	} else if (tok == T_STR) {
		t = TY_STR;
	} else if (tok == T_ID) {
		s = find(0);
		if (!s) { err(41); return t; }
		if (s->kind == S_STD && s->val == P_PI) {
			t = TY_REAL;
			for (i = 0; i != 6; i++) { treal[i] = pi_bytes[i]; }
		} else {
			if (s->kind != S_CONST) { err(41); return t; }
			t = s->type;
			tval = (i16) s->val;
			thigh = s->ext;
			p = behind(s);
			if (t == TY_REAL) {
				for (i = 0; i != 6; i++) { treal[i] = p[i]; }
			} else if (t == TY_STR) {
				k = p[0];
				for (i = 0; i != k; ) {
					i++;
					tstr[i] = p[i];
				}
				tstr[0] = k;
			}
		}
	} else { err(41); return t; }
	if (t == TY_STR && tstr[0] == 1) {
		t = TY_CHAR;
		tval = tstr[1];
	}
	if (sign && !is_number(t)) { err(25); }
	if (minus) {
		if (t == TY_REAL) {
			if (treal[0]) { treal[5] ^= 0x80; }
		} else {
			c_lo = (u16) tval;
			c_hi = thigh;
			constant_to(t, t == TY_CARD ? TY_CARD : TY_LONG);
			if (c_hi > 0x8000 || (c_hi == 0x8000 && c_lo)) { err(56); }
			c_lo = (u16) (0 - c_lo);
			c_hi = (u16) ~c_hi;
			if (!c_lo) { c_hi++; }
			t = c_hi == (c_lo & 0x8000 ? 0xffff : 0) ? TY_INT : TY_LONG;
			tval = (i16) c_lo;
			thigh = c_hi;
		}
	}
	return t;                               /* (the word itself is still the one in hand: the value lies where the next would go) */
}
