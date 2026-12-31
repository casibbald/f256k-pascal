/* typed.c: constants with a type, such as (1, 2, 3): their bytes. */
#include "expr.h"

static void word_to_c(void) {           /* the constant in hand, for constant_to() */
	u8 i;
	c_lo = (u16) tval;
	c_hi = thigh;
	for (i = 0; i != 6; i++) { c_real[i] = treal[i]; }
}
ENTRY void typed_(u8 t) {               /* the value of a variable that has one from the beginning, as bytes at here */
	struct type* p = &types[t];
	struct sym* s;
	u8 k = p->kind, c, i, b, any = 0;
	u16 at = here, n;
	i16 v;
	if (error) { return; }
	switch (k) {
	case K_ARRAY:
		c = p->base;
		n = (u16) (types[p->index].hi - types[p->index].lo + 1);
		if (cls(c) == K_CHAR && tok != T_LPAR) {
			b = constant();
			if (b == TY_CHAR) {
				tstr[0] = 1;
				tstr[1] = (u8) tval;
				b = TY_STR;
			}
			if (b != TY_STR) { err(32); return; }
			if (tstr[0] != n) { err(50); return; }
			for (i = 1; i <= tstr[0] && i; i++) { b1(tstr[i]); }
			next();
			return;
		}
		need(T_LPAR, 4);
		for (;;) {
			typed_(c);
			n--;
			if (!n || error) { break; }
			need(T_COMMA, 3);
		}
		need(T_RPAR, 5);
		return;
	case K_RECORD:
		for (n = 0; n != p->size && !error; n++) { b1(0); }
		n = here;
		need(T_LPAR, 4);
		for (;;) {
			if (tok != T_ID) { err(41); return; }
			s = find(p->index);
			if (!s) { err(41); return; }
			if (s->kind != S_FIELD) { err(41); return; }
			next();
			need(T_COLON, 2);
			if (error) { return; }
			here = (u16) (at + s->val);
			typed_(s->type);
			if (tok != T_SEMI) { break; }
			next();
		}
		here = n;
		need(T_RPAR, 5);
		return;
	case K_SET:
		n = p->size;
		for (i = 0; i != (u8) n; i++) { b1(0); }
		need(T_LBRA, 8);
		for (; !error; next()) {
			if (tok == T_RBRA && !any) { break; }
			any = 1;
			c = constant();
			v = tval;
			if (host(c) != host(p->base)) { err(44); return; }
			next();
			if (tok == T_RANGE) {
				next();
				constant();
				next();
			}
			for (; v <= tval && !error; v++) {
				n = (u16) (at + (u8) ((u8) ((u8) v >> 3) - (u8) ((u8) p->lo >> 3)));
				code_put(n, code_get(n) | (u8) (1 << (v & 7)));
			}
			if (tok != T_COMMA) { break; }
		}
		need(T_RBRA, 9);
		return;
	case K_STRING:
		c = constant();
		if (error) { return; }
		if (c == TY_CHAR) {
			tstr[0] = 1;
			tstr[1] = (u8) tval;
			c = TY_STR;
		}
		if (c != TY_STR) { err(32); return; }
		b = tstr[0];
		if (b > (u8) p->hi) { b = (u8) p->hi; }
		b1(b);
		for (i = 1; i <= (u8) p->hi && i; i++) { b1(i <= b ? tstr[i] : 0); }
		next();
		return;
	case K_REAL:
		c = constant();
		if (error) { return; }
		if (!is_number(c)) { err(25); return; }
		word_to_c();
		constant_to(c, TY_REAL);
		for (i = 0; i != 6; i++) { b1(c_real[i]); }
		next();
		return;
	case K_LONG:
	case K_Q8:
	case K_Q12:
		c = constant();
		if (error) { return; }
		if (!is_number(c)) { err(25); return; }
		word_to_c();
		constant_to(c, t);
		if (error) { return; }
		w2(c_lo);
		if (p->size == 4) { w2(c_hi); }
		next();
		return;
	case K_PTR:
		if (a_heading(t)) {
			a_procedure(t);
			if (E.k != O_CONST) { err(61); return; }
			w2(E.v);
			return;
		}
		/* fall through */
	case K_FILE:
		err(61);
		return;
	}
	c = constant();
	if (error) { return; }
	if (cls(c) == K_LONG && k == K_INT) { err(56); return; }
	if (host(c) != host(t)) { err(44); return; }
	if (c == TY_WORD && t != TY_WORD) { err(56); return; }
	b1((u8) tval);
	if (p->size == 2) { b1((u8) ((u16) tval >> 8)); }
	next();
}
