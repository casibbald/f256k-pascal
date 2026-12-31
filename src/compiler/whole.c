/* whole.c: arithmetic and comparison of two operands of two bytes. */
#include "expr.h"
#include "rare.h"

/* the right operand of an instruction: a constant, a variable, or something in the zero page */
static u8 m_k, m_b;                     /* 0x09, 0x0d, 0x05;  m_b: only one byte, the other is 0 */
static u16 m_v;
static void m_set(u8 k, u16 v, u8 b) {
	m_k = k;
	m_v = v;
	m_b = b;
}
static void with_low(u8 op) {
	if (m_k == 0x11) { b2(0xa0, (u8) (m_v >> 8)); }
	b1(op | m_k);
	b1((u8) m_v);
	if (m_k == 0x0d) { b1((u8) (m_v >> 8)); }
}
static void with_high(u8 op) {
	if (m_b) {
		b2(op | 9, 0);
	} else if (m_k == 9) {
		b2(op | 9, (u8) (m_v >> 8));
	} else if (m_k == 0x11) {
		b1(0xc8);
		b2(op | 0x11, (u8) m_v);
	} else {
		b1(op | m_k);
		b1((u8) (m_v + 1));
		if (m_k == 0x0d) { b1((u8) ((m_v + 1) >> 8)); }
	}
}
/* One operand into AX, the other as the instruction's.  1: they are the wrong way round, so AX is the right one. */
static u8 both(struct opnd* l, u8 local) {  /* local: it may be behind a frame, as m_k 0x11 */
	if (l->k == O_CONST) {
		load();
		m_set(9, l->v, 0);
		return 1;
	}
	if (l->v == here && !error) {
		if (E.k == O_CONST) {
			here -= 2;
			m_set(9, E.v, 0);
			return 0;
		}
		if (types[E.t].size == 1 && types[E.t].lo < 0) { local = 2; }   /* (its high half is not 0) */
		if (E.k == O_GLOB && local != 2) {
			here -= 2;
			m_set(0x0d, E.v, types[E.t].size == 1);
			return 0;
		}
		if (E.k == O_LOC && local == 1 && E.v < 255) {
			here -= 2;
			m_set(0x11, (u16) (E.v << 8) | fp_of(E.lev), types[E.t].size == 1);
			return 0;
		}
	}
	pair(l, RT_R);
	m_set(5, RT_R, 0);
	return 1;
}
static void turn(void) {                /* AX and the other change places */
	if (narrow) { b2(0x85, RT_L); } else { ax_to(RT_L); }
	if (m_k == 0x11 && !m_b && !narrow) {
		b2(0xa0, (u8) ((m_v >> 8) + 1));
		b2(0xb1, (u8) m_v);
		b1(0xaa);
		b1(0x88);
		b2(0xb1, (u8) m_v);
		m_set(5, RT_L, 0);
		return;
	}
	with_low(0xa0);
	if (narrow) { m_b = 1; }
	if (m_b) {
		b2(0xa2, 0);
	} else if (m_k == 9) {
		b2(0xa2, (u8) (m_v >> 8));
	} else if (m_k == 5) {
		b2(0xa6, (u8) (m_v + 1));
	} else {
		b3(0xae, m_v + 1);
	}
	m_set(5, RT_L, 0);
}
static void high_too(u8 op) {           /* the high byte by the same operation */
	u16 from = here;
	u8 y = m_k == 0x11;
	b1(y ? 0x48 : 0xa8);
	b1(0x8a);
	with_high(op);
	b1(0xaa);
	b1(y ? 0x68 : 0x98);
	x_tail(from);
}
/* the same if the other one has no high byte */
static void byte_too(u8 op) {
	u8 zero = x_was_zero();
	u16 from;
	if (op == 0x60) { b1(0x18); } else if (op == 0xe0) { b1(0x38); }
	with_low(op);
	from = here;
	if (zero) { b2(0xa2, 0); }
	if (op == 0x60) {
		b2(0x90, 1);
		b1(0xe8);
	} else if (op == 0xe0) {
		b2(0xb0, 1);
		b1(0xca);
	} else if (!zero) { return; }
	x_tail(from);
}
static void other_to_r(void) {
	if (m_k == 5 && (u8) m_v == RT_R) { return; }
	if (m_k == 9) {
		const_to(RT_R, m_v);
		return;
	}
	b1(m_k == 5 ? 0xa4 : 0xac);
	b1((u8) m_v);
	if (m_k == 0x0d) { b1((u8) (m_v >> 8)); }
	b2(0x84, RT_R);
	if (m_b) {
		b2(0x64, RT_R + 1);
		return;
	}
	b1(m_k == 5 ? 0xa4 : 0xac);
	b1((u8) (m_v + 1));
	if (m_k == 0x0d) { b1((u8) ((m_v + 1) >> 8)); }
	b2(0x84, RT_R + 1);
}


static u8 fold(u8 op, u16 a, u16 b) {   /* two constants; 0: leave it to the program */
	u16 v;
	switch (op) {
	case T_PLUS: v = (u16) (a + b); break;
	case T_MINUS: v = (u16) (a - b); break;
	case T_STAR: v = (u16) (a * b); break;
	case T_AND: v = a & b; break;
	case T_OR: v = a | b; break;
	case T_XOR: v = a ^ b; break;
	default: return 0;
	}
	E.v = v;
	return 1;
}

ENTRY void one_bit_(u8 right) {                /* AX: twice, or half of it */
	b1(right ? 0xa8 : 0x0a);
	if (!right) { b1(0xa8); }
	b1(0x8a);
	b1(right ? 0x4a : 0x2a);
	b1(0xaa);
	b1(0x98);
	if (right) { b1(0x6a); }
}
ENTRY void whole_op_(u8 op, struct opnd* l) {
	u8 turned, small_, fixed = E.t == TY_Q8;
	u16 to;
	if (l->k == O_CONST && E.k == O_CONST && !fixed) {
		if (fold(op, l->v, E.v)) { return; }
	}
	if (op == T_PLUS && l->k == O_HW && (l->v != here || (E.k != O_CONST && E.k != O_GLOB && E.k != O_LOC))) {
		load();
		jsr(RT_ADDHW);
		E.k = O_AX;
		return;
	}
	turned = both(l, op == T_PLUS || op == T_MINUS || op == T_AND || op == T_OR || op == T_XOR);
	small_ = m_b || (m_k == 9 && m_v < 256);
	switch (op) {
	case T_PLUS:
		if (m_k == 9) { add_ax(m_v); break; }
		if (m_b) {
			byte_too(0x60);
			break;
		}
		b1(0x18);
		with_low(0x60);
		high_too(0x60);
		break;
	case T_MINUS:
		if (turned) { turn(); }
		if (m_k == 9) { add_ax((u16) (0 - m_v)); break; }
		if (m_b) {
			byte_too(0xe0);
			break;
		}
		b1(0x38);
		with_low(0xe0);
		high_too(0xe0);
		break;
	case T_AND:
		if (small_) { low_only(); }
		with_low(0x20);
		if (small_) { x_zero(); } else { high_too(0x20); }
		break;
	case T_OR:
		if (small_) {
			byte_too(0x00);
			break;
		}
		with_low(0x00);
		high_too(0x00);
		break;
	case T_XOR:
		if (small_) {
			byte_too(0x40);
			break;
		}
		with_low(0x40);
		high_too(0x40);
		break;
	case T_STAR:
	case T_SHL:
	case T_SHR:
		if (!fixed && m_k == 9 && (op == T_STAR ? m_v == 2 : m_v == 1 && !turned)) {
			one_bit_(op == T_SHR);
			break;
		}
		if (m_k == 9 && op == T_SHR && m_v == 8 && !turned) {
			b1(0x8a);
			x_zero();
			break;
		}
		/* fall through */
	default:
		to = op == T_STAR ? RT_MUL : op == T_SHL ? RT_SHL : RT_SHR;
		if (op == T_DIV) { to = unsigned_ ? RT_UDIV : RT_DIV; }
		if (op == T_MOD) { to = unsigned_ ? RT_UMOD : RT_MOD; }
		if (fixed) { to = op == T_STAR ? RT_QMUL : RT_QDIV; }
		if (turned && op != T_STAR) {
			if (m_k == 9) {
				ax_to(RT_R);
				ax_const(m_v);
			} else {
				jsr(RT_SWAPR);
			}
		} else {
			other_to_r();
		}
		jsr(to);
	}
	E.k = O_AX;
}

static u8 mirror(u8 op) { return op == T_LT ? T_GT : op == T_GT ? T_LT : op == T_LE ? T_GE : op == T_GE ? T_LE : op; }

static u8 small(struct opnd* o) {       /* surely from 0 to 255 */
	if (o->k == O_CONST) { return o->v < 256; }
	return types[o->t].size == 1 && types[o->t].lo >= 0;
}

ENTRY void compare_whole_(u8 op, struct opnd* l) {
	u8 one = small(l) && small(&E), yes, keep;
	u16 a, b;
	one_unsigned(l);
	if (cls(E.t) == K_PTR) { unsigned_ = 1; }
	if (l->k == O_CONST && E.k == O_CONST) {
		a = l->v ^ 0x8000;              /* (so that they can be compared without a sign: that is what oscar64 gets right) */
		b = E.v ^ 0x8000;
		if (unsigned_) {
			a = l->v;
			b = E.v;
		}
		switch (op) {
		case T_EQ: yes = a == b; break;
		case T_NE: yes = a != b; break;
		case T_LT: yes = a < b; break;
		case T_GE: yes = a >= b; break;
		case T_GT: yes = a > b; break;
		default: yes = a <= b;
		}
		set(O_CONST, TY_BOOL, yes);
		return;
	}
	narrow = one;
	keep = !both(l, one || (op != T_EQ && op != T_NE));
	if (!keep) { op = mirror(op); }
	if (one) { low_only(); }
	keep = keep && still_had();
	if (op == T_EQ || op == T_NE) {
		if (!one || m_k != 9 || m_v || here != z_at) { with_low(0xc0); }
		if (!one) {
			b2(0xd0, m_k == 0x0d ? (m_b ? 2 : 3) : 2);
			if (m_b) {
				b2(0xe0, 0);
			} else if (m_k == 9) {
				b2(0xe0, (u8) (m_v >> 8));
			} else if (m_k == 5) {
				b2(0xe4, (u8) (m_v + 1));
			} else {
				b3(0xec, m_v + 1);
			}
		}
		narrow = 0;
		if (keep) { have_it(); }
		is_true(op == T_EQ ? 0xf0 : 0xd0);
		return;
	}
	if (op == T_GT || op == T_LE) {         /* only "less" and "not less" are easy */
		if (m_k == 9 && m_v != (one ? 255 : unsigned_ ? 65535 : 32767)) {
			m_v++;                  /* above 5: not less than 6 */
			op = op == T_GT ? T_GE : T_LT;
		} else {
			turn();
			op = mirror(op);
			keep = 0;
		}
	}
	narrow = 0;
	if (one) {
		with_low(0xc0);
		if (keep) { have_it(); }
		is_true(op == T_LT ? 0x90 : 0xb0);
		return;
	}
	with_low(0xc0);
	b1(0x8a);
	with_high(0xe0);
	if (unsigned_) {
		is_true(op == T_LT ? 0x90 : 0xb0);
		return;
	}
	b2(0x50, 2);
	b2(0x49, 0x80);
	is_true(op == T_LT ? 0x30 : 0x10);
}
