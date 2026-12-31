/* logic.c: pieces of expressions for which there is no room in the part that is always there: whether something is of the kind that is wanted, which operation belongs to two
 * operands, and "and" and "or" of what is true or false.  On the K2 they lie in what src/run/gfx.s leaves free behind it. */
#include "expr.h"
#include "rare.h"

static void check_range(u8 t) {
	struct type* p = &types[t];
	i16 lo = p->lo, hi = p->hi;
	if (E.k == O_CONST && E.t == TY_WORD && t != TY_WORD && E.v > 32767) { err(56); return; }
	if (!opt_range) { return; }
	if (t == TY_WORD) {                     /* (the check is one with signs) */
		if (types[E.t].lo >= 0 || E.k == O_CONST) { return; }
		hi = 32767;
	} else {
		if (E.t == TY_WORD && lo < 0) { lo = 0; }
		if (lo == -32767 - 1 && hi == 32767) { return; }
	}
	load();
	jsr(RT_RANGE);
	w2((u16) lo);
	w2((u16) hi);
}

ENTRY void conform_(u8 t) {
	u8 k = cls(t), e = cls(E.t), b;
	if (error) { return; }
	if (k != K_ARRAY && k != K_RECORD && (e == K_RECORD || (e == K_ARRAY && !letters(E.t)))) { err(62); return; }
	switch (k) {
	case K_REAL:
		if (!is_number(E.t)) { err(44); return; }
		convert(TY_REAL, 0);
		return;
	case K_LONG:
	case K_Q8:
	case K_Q12:
		if (!is_number(E.t)) { err(44); return; }
		convert(t, 0);
		return;
	case K_STRING:
		if (!letters(E.t)) { err(44); }
		return;
	case K_CHAR:
		if (e == K_STRING) {
			string_address();
			drop(E.tmp);
			jsr(RT_SCHR1);
			set(O_AX, TY_CHAR, 0);
		}
		/* fall through */
	case K_INT:
		if (e == K_LONG && k == K_INT) {
			convert(TY_INT, 0);
			e = K_INT;
		}
		/* fall through */
	case K_BOOL:
	case K_ENUM:
		if (host(E.t) != host(t) || cls(E.t) != k) { err(44); return; }
		check_range(t);
		return;
	case K_PTR:
		if (E.t != t && E.t != TY_NIL && t != TY_NIL) { err(44); }
		return;
	case K_SET:
		if (e != K_SET) { err(44); return; }
		b = set_base();
		if (b && b != host(types[t].base)) { err(44); }
		return;
	case K_ARRAY:
		if (E.k == O_TEXT && letters(t)) {
			if (tstr[0] != types[t].size) { err(44); return; }
			string_address();
			E.v = 1;
			E.t = t;
			return;
		}
		/* fall through */
	default:
		if (E.k == O_CONST || E.k == O_TEXT || E.k == O_FAC) { err(60); return; }
		if (E.t != t) { err(44); }
	}
}

ENTRY void binary_(u8 op, struct opnd* l) {
	u8 a = cls(l->t), b = cls(E.t), numbers = is_number(l->t) && is_number(E.t), base;
	if (error) { return; }
	one_unsigned(l);
	if (a == K_PTR && b == K_LONG) {
		convert(TY_INT, 0);
		b = K_INT;
	}
	if (a == K_PTR && b == K_INT && (op == T_PLUS || op == T_MINUS)) {
		times(l->t);
		E.t = TY_INT;
		whole_op(op, l);
		E.t = l->t;
		return;
	}
	if (a == K_PTR && l->t == E.t && op == T_MINUS) {       /* how many lie between them */
		whole_op(op, l);
		E.t = TY_INT;
		base = types[l->t].base;
		if (types[base].size > 1) {
			load();
			const_to(RT_R, types[base].size);
			jsr(RT_DIV);
		}
		return;
	}
	if (!numbers) {
		if (a == K_SET && b == K_SET) {
			base = set_base();
			if (base && l->lev && base != l->lev) { err(44); return; }
			if (!base) { base = l->lev; }
			load();
			if (op == T_PLUS) {
				jsr(RT_SETUNI);
			} else if (op == T_MINUS) {
				jsr(RT_SETDIF);
			} else if (op == T_STAR) {
				jsr(RT_SETINT);
			} else { err(47); }
			set(O_STK, TY_SET, 0);
			E.lev = base;
			return;
		}
		if (host(l->t) != host(E.t) && !(letters(l->t) && letters(E.t) && b != K_CHAR && a != K_CHAR)) { err(44); return; }
		if (a != K_BOOL || (op != T_AND && op != T_OR && op != T_XOR)) { err(47); return; }
		whole_op(op, l);
		return;
	}
	if (op == T_SLASH || a != K_INT || b != K_INT) {
		wide(op, l);
		return;
	}
	whole_op(op, l);
	E.t = unsigned_ ? TY_WORD : TY_INT;
}

/* ---- "and" and "or" of what is true or false ---- */
static void as_cond(void) {             /* true or false: in the processor's flags */
	if (E.k == O_COND) { return; }
	load();
	low_only();
	b1(0x4a);
	is_true(0xb0);
}
/* The left side of "and" (or_ 0) or "or" (1), of two that are true or false.
   With {$B-} the right one is jumped over if the left one is enough; otherwise the left one waits on the 65C02's stack, in one byte. */
ENTRY void one_side_(struct opnd* l, u8 or_) {
	u16 list = 0, others = 0;
	u8 when;
	if (!opt_short) {
		load();
		low_only();
		b1(0x48);
		l->v = here;
		return;
	}
	if (E.k == O_LIST) {
		if (E.lev == or_) { list = E.v; } else { others = E.v; }
		when = E.tmp;
	} else {
		as_cond();
		when = (u8) E.v;
	}
	l->v = jump(or_ ? when : when ^ 0x20);
	patch(l->v, list);
	chain_here(others);
}
ENTRY void other_side_(struct opnd* l, u8 or_) {
	u16 n, next_;
	u8 when;
	if (host(E.t) != TY_BOOL) { err(44); }
	if (error) { return; }
	if (!opt_short) {
		if (E.k == O_COND) {
			b2(or_ ? E.v ^ 0x20 : E.v, 5);
			b1(0x68);
			b2(0xa9, or_);
			b2(0x80, 1);
			b1(0x68);
		} else if (E.k == O_GLOB && l->v == here) {
			here--;
			b3(or_ ? 0x0d : 0x2d, E.v);
		} else {
			load();
			low_only();
			b1(0x7a);
			b2(0x84, RT_R);
			b2(or_ ? 0x05 : 0x25, RT_R);
		}
		x_zero();
		set(O_AX, TY_BOOL, 0);
		return;
	}
	n = l->v;
	if (E.k == O_LIST && E.lev == or_) {    /* two lists become one */
		when = E.tmp;
		n = E.v;
		for (;;) {
			next_ = (u16) (code_get(n) | (u16) code_get((u16) (n + 1)) << 8);
			if (!next_) { break; }
			n = next_;
		}
		patch(n, l->v);
		n = E.v;
	} else {
		as_cond();
		when = (u8) E.v;
	}
	set(O_LIST, TY_BOOL, n);
	E.tmp = when;
	E.lev = or_;
}
