/* expr.c: expressions.
 *
 * The left operand waits on the 65C02's stack (whole numbers, addresses) or on the program's own (reals, strings, sets) while the right one is
 * worked out.  When the right one turns out to be a constant or a simple variable, the waiting is taken back: see pair(). */
#include "expr.h"
#include "rare.h"

struct opnd withs[MOST_WITH];
u8 with_n;
static u8 with_hit;                     /* 1 and up: known() found a field of this one */
u8 ready;                        /* the first piece is read already */
static void simple(void);

/* ---- names ---- */
struct sym* in_function;
static struct sym result;               /* Result, as a variable */

static struct sym* field_of_with(void) {
	struct sym* s;
	u8 i = with_n;
	while (i) {
		s = find(types[withs[(u8) (i - 1)].t].index);
		if (s) {
			with_hit = i;
			return s;
		}
		i--;
	}
	with_hit = 0;
	return 0;
}
u8 in_with(void) { return field_of_with() != 0; }

struct sym* known(void) {
	struct sym* s = field_of_with();
	if (s) { return s; }
	s = find(0);
	if (!s) { err(41); return 0; }
	if (s->kind == S_STD && s->val == P_RESULT) {
		if (!in_function) { err(41); return 0; }
		result.kind = S_VAR;
		result.type = in_function->type;
		result.val = in_function->ext;
		result.lev = (u8) (in_function->lev + 1);
		result.flag = 0;
		return &result;
	}
	return s;
}

u8 plain(u8 t) {                 /* does it fit into AX? */
	u8 k = cls(t);
	return (k >= K_INT && k <= K_ENUM) || k == K_PTR;
}


static void parts(void) {    /* [..], .name and ^ behind a variable */
	struct type* t;
	struct sym* f;
	u8 k;
	for (;;) {
		t = &types[E.t];
		k = t->kind;
		if (tok == T_DOT && k == K_RECORD) {
			next();
			if (tok != T_ID) { err(41); return; }
			f = find(types[E.t].index);
			if (!f) { err(41); return; }
			E.v += f->val;
			E.t = f->type;
			next();
		} else if (tok == T_LBRA && k == K_ARRAY) {
			for (;;) {
				next();
				t = &types[E.t];
				index_into(types[t->index].lo, types[t->index].hi, types[t->base].size, t->base);
				if (tok != T_COMMA || cls(E.t) != K_ARRAY) { break; }
			}
			need(T_RBRA, 9);
		} else if (tok == T_LBRA && k == K_STRING) {
			next();
			index_into(0, t->hi, 1, TY_CHAR);
			need(T_RBRA, 9);
		} else if (tok == T_LBRA && k == K_PTR) {       /* p[i]: so many further on */
			further();
		} else if (tok == T_CARET && k == K_PTR) {
			k = t->base;
			if (!k) { err(44); return; }
			load();
			set(O_ADR, k, 0);
			next();
		} else { return; }
		if (error) { return; }
	}
}

void variable(struct sym* s) {
	if (with_hit) {
		copy_opnd(&E, &withs[(u8) (with_hit - 1)]);
		if (E.k == O_ADR) {             /* its address is kept in a hidden variable */
			E.k = E.tmp;
			E.tmp = 0;
			E.t = TY_NIL;
			load();
			set(O_ADR, 0, 0);
		}
		E.v += s->val;
		E.t = s->type;
	} else {
		E.lev = s->lev;
		set(s->lev == 1 || (s->flag & F_STATIC) ? O_GLOB : O_LOC, s->type, s->val);
		if (s->kind == S_REF) {
			E.t = TY_NIL;
			load();
			set(O_ADR, s->type, 0);
		}
	}
	parts();
}

/* ---- kinds ---- */
u8 letters(u8 t) {               /* a string, or what can pass for one */
	u8 k = cls(t);
	if (k == K_STRING || k == K_CHAR) { return 1; }
	return k == K_ARRAY && cls(types[t].base) == K_CHAR;
}
u8 set_base(void) { return E.t == TY_SET ? E.lev : host(types[E.t].base); }

static void conform_plain(void) {       /* no whole array or record */
	u8 e = cls(E.t);
	if (e == K_RECORD || (e == K_ARRAY && !letters(E.t))) { err(62); }
}
void whole(u8 n) {
	expr();
	conform_plain();
	if (cls(E.t) != K_INT) { err(n); }
}
void condition(void) {
	expr();
	conform_plain();
	if (cls(E.t) != K_BOOL) { err(20); }
}

/* ---- two operands ---- */
static void aside(struct opnd* l) {     /* the left one waits */
	u8 k = cls(E.t);
	copy_opnd(l, &E);
	if (letters(E.t) && k != K_CHAR) {
		string_address();
		l->tmp = E.tmp;
		push_ax(l);
		l->t = TY_STR;
		return;
	}
	if (k == K_ARRAY || k == K_RECORD) { err(62); return; }
	if (E.k == O_CONST) { return; }
	load();
	if (k == K_REAL) {
		jsr(RT_FPUSH);
		l->k = O_STK;
	} else if (k == K_SET) {
		l->k = O_STK;
		if (E.t != TY_SET) { l->lev = host(types[E.t].base); }
	} else {
		push_ax(l);
	}
}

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
		if (E.k == O_GLOB) {
			here -= 2;
			m_set(0x0d, E.v, types[E.t].size == 1);
			return 0;
		}
		if (E.k == O_LOC && local && E.v < 255) {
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

u8 unsigned_;                    /* one of the two is a word, so both are taken as from 0 to 65535 */
void one_unsigned(struct opnd* l) { unsigned_ = l->t == TY_WORD || E.t == TY_WORD; }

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

void one_bit(u8 right) {                /* AX: twice, or half of it */
	b1(right ? 0xa8 : 0x0a);
	if (!right) { b1(0xa8); }
	b1(0x8a);
	b1(right ? 0x4a : 0x2a);
	b1(0xaa);
	b1(0x98);
	if (right) { b1(0x6a); }
}
void whole_op(u8 op, struct opnd* l) {
	u8 turned, small_;
	u16 to;
	if (l->k == O_CONST && E.k == O_CONST) {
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
		if (m_k == 9 && (op == T_STAR ? m_v == 2 : m_v == 1 && !turned)) {
			one_bit(op == T_SHR);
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


void real_both(struct opnd* l) { /* the left one on the program's stack, the right one in hand */
	to_real();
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

void apply(u8 op) {
	struct opnd l;
	if (op == T_PLUS && letters(E.t)) {
		first_string();
		expr();
		if (!error) { one_more(); }
		return;
	}
	aside(&l);
	expr();
	binary(op, &l);
}

/* what the comparison is when the two change places */
static u8 mirror(u8 op) { return op == T_LT ? T_GT : op == T_GT ? T_LT : op == T_LE ? T_GE : op == T_GE ? T_LE : op; }

static u8 small(struct opnd* o) {       /* surely from 0 to 255 */
	if (o->k == O_CONST) { return o->v < 256; }
	return types[o->t].size == 1;
}

void is_true(u8 branch) { set(O_COND, TY_BOOL, branch); }

static void compare_whole(u8 op, struct opnd* l) {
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
		with_low(0xc0);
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

/* A is $FF, 0 or 1 now, as the left one is less, the same or greater */
static void by_order(u8 op) {
	switch (op) {
	case T_EQ: is_true(0xf0); break;
	case T_NE: is_true(0xd0); break;
	case T_LT: is_true(0x30); break;
	case T_GE: is_true(0x10); break;
	default:
		b2(0xc9, 1);
		is_true(op == T_GT ? 0xf0 : 0xd0);
	}
}

static void compare(u8 op, struct opnd* l) {
	u8 a = cls(l->t), b = cls(E.t), base;
	if (error) { return; }
	if (is_number(l->t) && is_number(E.t)) {
		if (a == K_INT && b == K_INT) {
			compare_whole(op, l);
			return;
		}
		real_both(l);
		jsr(RT_FCMP);
		by_order(op);
		return;
	}
	if (letters(l->t) && letters(E.t) && (a != K_CHAR || b != K_CHAR)) {
		base = a != K_CHAR && l->v == here && (E.k == O_GLOB || E.k == O_LOC || E.k == O_TEXT) && !error;
		if (base) {                     /* nothing happened meanwhile (as in pair) */
			here -= 2;
			ax_to(RT_R);
		}
		string_address();
		if (a == K_CHAR) {
			if (l->k == O_CONST) {
				b2(0xa0, (u8) l->v);
			} else {
				pull_to(RT_R);
				b2(0xa4, RT_R);
			}
			jsr(RT_LCHR);
		} else {
			if (!base) { pull_to(RT_R); }
			drop(l->tmp);
		}
		drop(E.tmp);
		jsr(RT_SCMP);
		by_order(op);
		return;
	}
	if (a == K_SET && b == K_SET) {
		base = set_base();
		if (base && l->lev && base != l->lev) { err(44); return; }
		load();
		switch (op) {
		case T_EQ: jsr(RT_SETEQ); break;
		case T_NE: jsr(RT_SETEQ); b2(0x49, 1); break;
		case T_LE: jsr(RT_SETLE); break;
		case T_GE: jsr(RT_SETGE); break;
		default: err(47);
		}
		set(O_AX, TY_BOOL, 0);
		return;
	}
	if (cls(E.t) == K_ARRAY || cls(E.t) == K_RECORD) { err(62); return; }
	if (a == K_PTR && b == K_PTR) {
		if (l->t != E.t && l->t != TY_NIL && E.t != TY_NIL) { err(44); return; }
	} else if (a != b || host(l->t) != host(E.t)) { err(44); return; }
	compare_whole(op, l);
}

/* ---- the smallest pieces ---- */
static void text_or_letter(void) {
	if (tstr[0] == 1) { set(O_CONST, TY_CHAR, tstr[1]); } else { set(O_TEXT, TY_STR, 0); }
}
void rest_of_text(void) {
	text_or_letter();
	ready = 1;
	expr();
}
void real_constant(u8* v) {
	u8 i;
	jsr(RT_FLIT);
	for (i = 0; i != 6; i++) { b1(v[i]); }
	set(O_FAC, TY_REAL, 0);
}


static void factor(void) {
	struct sym* s;
	u8 minus, i, k, to;
	u8* p;

	if (error) { return; }
	if (ready) {
		ready = 0;
		return;
	}
	deeper(8);
	if (error) { return; }
	switch (tok) {
	case T_INT:
		set(O_CONST, twide ? TY_WORD : TY_INT, (u16) tval);
		next();
		break;
	case T_REAL:
		real_constant(treal);
		next();
		break;
	case T_CARET:
		control_text();
		/* fall through */
	case T_STR:
		text_or_letter();
		next();
		break;
	case T_LPAR:
		next();
		expr();
		need(T_RPAR, 5);
		if (cls(E.t) == K_PTR) { parts(); }
		break;
	case T_PLUS:
	case T_MINUS:
		minus = tok == T_MINUS;
		next();
		if (tok == T_PLUS || tok == T_MINUS || tok == T_NOT) { err(41); break; }
		factor();
		k = cls(E.t);
		if (error) { break; }
		if (k != K_INT && k != K_REAL) { err(25); break; }
		if (!minus) { break; }
		if (E.k == O_CONST) {
			if (E.t == TY_WORD && E.v > 0x8000) { err(56); }
			E.v = (u16) (0 - E.v);
			E.t = TY_INT;
			break;
		}
		load();
		jsr(k == K_INT ? RT_NEGATE : RT_FNEG);
		if (k == K_INT) { E.t = TY_INT; }
		break;
	case T_NOT:
		next();
		if (tok == T_NOT) { err(41); break; }
		factor();
		k = cls(E.t);
		if (error) { break; }
		if (k == K_BOOL) {
			if (E.k == O_LIST) {
				E.lev ^= 1;
				E.tmp ^= 0x20;
				break;
			}
			if (E.k == O_CONST || E.k == O_COND) {
				E.v ^= E.k == O_CONST ? 1 : 0x20;
				break;
			}
			load();
			b2(0x49, 1);
		} else if (k == K_INT) {
			if (E.k == O_CONST) {
				E.v = (u16) ~E.v;
				break;
			}
			load();
			b2(0x49, 0xff);
			b1(0xa8);
			b1(0x8a);
			b2(0x49, 0xff);
			b1(0xaa);
			b1(0x98);
			if (E.t != TY_WORD) { E.t = TY_INT; }
		} else { err(47); }
		break;
	case T_AT:
		next();
		deeper(4);
		do_function(P_AT);
		deep -= 4;
		break;
	case T_LBRA:
		set_of();
		break;
	case T_NIL:
		set(O_CONST, TY_NIL, 0);
		next();
		break;
	case T_ID:
		s = known();
		if (!s) { break; }
		switch (s->kind) {
		case S_CONST:
			if (s->type == TY_REAL) {
				real_constant(behind(s));
			} else if (s->type == TY_STR) {
				p = behind(s);
				k = p[0];
				for (i = 0; i != k; ) {
					i++;
					tstr[i] = p[i];
				}
				tstr[0] = k;
				text_or_letter();
			} else {
				set(O_CONST, s->type, s->val);
			}
			next();
			break;
		case S_VAR:
		case S_REF:
		case S_FIELD:
			next();
			variable(s);
			break;
		case S_PROC:
			if (!s->type) { err(41); break; }
			next();
			call(s);
			break;
		case S_STD:
			if (s->val < P_FUNCTIONS) { err(41); break; }
			next();
			deeper(4);
			do_function((u8) s->val);
			deep -= 4;
			break;
		case S_TYPE:                    /* integer(x) */
			to = s->type;           /* (s itself is not there for long: names.c, known_ones) */
			if (!plain(to)) { err(30); break; }
			next();
			need(T_LPAR, 4);
			expr();
			if (!plain(E.t)) { err(31); break; }
			if (E.k != O_CONST) { load(); }
			E.t = to;
			need(T_RPAR, 5);
			if (cls(E.t) == K_PTR) { parts(); }
			break;
		default: err(41);
		}
		break;
	default: err(41);
	}
	deep -= 8;
}

static u8 logical(void) { return !error && host(E.t) == TY_BOOL && E.k != O_CONST; }
static void term(void) {
	struct opnd l;
	u8 op;
	factor();
	while (tok == T_STAR || tok == T_SLASH || tok == T_DIV || tok == T_MOD || tok == T_AND || tok == T_SHL || tok == T_SHR) {
		op = tok;
		if (op == T_AND && logical()) {
			one_side(&l, 0);
			next();
			factor();
			other_side(&l, 0);
			continue;
		}
		aside(&l);
		next();
		factor();
		binary(op, &l);
	}
}

/* a string for what comes behind it: onto the stack */
void first_string(void) {
	if (cls(E.t) == K_CHAR) {
		load();
		jsr(RT_SCHR);
	} else {
		string_address();
		if (!E.tmp) { jsr(RT_SPUSH); }
	}
	set(O_STK, TY_STR, 0);
}
void one_more(void) {
	if (!letters(E.t)) { err(44); return; }
	if (cls(E.t) == K_CHAR) {
		load();
		jsr(RT_SCATC);
	} else {
		string_address();
		jsr(E.tmp ? RT_SCATT : RT_SCAT);
	}
	set(O_STK, TY_STR, 0);
}

static void simple(void) {
	struct opnd l;
	u8 op;
	term();
	while (tok == T_PLUS || tok == T_MINUS || tok == T_OR || tok == T_XOR) {
		op = tok;
		if (op == T_PLUS && letters(E.t)) {
			first_string();
			next();
			term();
			if (error) { return; }
			one_more();
		} else if (op == T_OR && logical()) {
			one_side(&l, 1);
			next();
			term();
			other_side(&l, 1);
		} else {
			aside(&l);
			next();
			term();
			binary(op, &l);
		}
	}
}

void expr(void) {
	struct opnd l;
	u8 op, base;
	simple();
	op = tok;
	if (op >= T_EQ && op <= T_LE) {
		aside(&l);
		next();
		simple();
		compare(op, &l);
	} else if (op == T_IN) {
		if (!plain(E.t) || cls(E.t) == K_PTR) { err(31); return; }
		base = host(E.t);
		load();
		push_ax(&l);
		next();
		simple();
		if (error) { return; }
		if (cls(E.t) != K_SET) { err(44); return; }
		op = set_base();
		if (op && op != base) { err(44); return; }
		load();
		pull_to(RT_R);
		jsr(RT_SETIN);
		set(O_AX, TY_BOOL, 0);
	}
}

/* ---- calls ---- */
static void argument(u8 kind, u8 t) {
	u8 k = cls(t);
	struct type* y = &types[t];
	struct sym* s;
	if (kind == S_REF) {
		if (tok != T_ID) { err(41); return; }
		s = known();
		if (!s) { return; }
		if (s->kind != S_VAR && s->kind != S_REF && s->kind != S_FIELD) { err(41); return; }
		next();
		variable(s);
		if (E.t != t && !(k == K_STRING && cls(E.t) == K_STRING && y->hi == types[E.t].hi)) { err(44); return; }
		address();
		jsr(RT_PUSH2);
		return;
	}
	expr();
	conform(t);
	if (error) { return; }
	if (k == K_STRING) {
		string_address();
		drop(E.tmp);
		b2(0xa0, (u8) y->hi);
		jsr(RT_SPAR);
		return;
	}
	load();
	if (k == K_REAL) {
		jsr(RT_FPUSH);
	} else if (k == K_SET) {
		b2(0xa9, (u8) y->size);
		b2(0xa2, (u8) ((u16) y->lo >> 3));
		jsr(RT_SETPAR);
	} else if (k == K_ARRAY || k == K_RECORD) {
		const_to(RT_R, y->size);
		jsr(RT_PUSHVAL);
	} else {
		jsr(y->size == 1 ? RT_PUSH1 : RT_PUSH2);
	}
}

void call(struct sym* s) {
	struct sym* p = follow(s);
	u8 n = s->n, k = s->type, row = 0, kind, t;
	u16 to = s->val, at = 0;
	u8* w;
	if (from_store(s)) {
		row = n;
		at = s->ext;
		w = store_in(row);
		n = w[at];
		words_out();
		at++;
	}
	if (n) {
		need(T_LPAR, 4);
		for (;;) {
			deeper(6);
			if (at) {
				w = store_in(row) + at;
				kind = w[0];
				t = w[1];
				words_out();
				at += 2;
			} else {
				kind = p->kind;
				t = p->type;
				p = follow(p);
			}
			argument(kind, t);
			deep -= 6;
			if (error) { return; }
			n--;
			if (!n) { break; }
			need(T_COMMA, 3);
		}
		need(T_RPAR, 5);
	}
	jsr(to);
	if (!k) { return; }
	n = cls(k);
	set(n == K_REAL ? O_FAC : n == K_STRING ? O_STK : O_AX, n == K_STRING ? TY_STR : k, 0);
}

/* ---- variables that are given a value ---- */
void target(struct opnd* l) {    /* E is a variable: remember where; a computed address waits on the stack */
	u8 n;
	copy_opnd(l, &E);
	if (E.k == O_IDX) {
		b1(0x5a);
		l->k = O_HWY;
		return;
	}
	if (E.k == O_ADR) {
		n = (u8) E.v;
		if (!plain(E.t) || E.v > 254) {
			add_ax(E.v);
			n = 0;
		}
		push_ax(l);
		l->lev = n;                     /* how far behind the address on the stack */
	}
}
struct sym* a_variable(u8 n) {   /* reads one: E;  mistake n if it is something else */
	struct sym* s;
	if (tok != T_ID) { err(41); return 0; }
	s = known();
	if (!s) { return 0; }
	if (s->kind != S_VAR && s->kind != S_REF && s->kind != S_FIELD) { err(n); return 0; }
	next();
	variable(s);
	return s;
}

/* a variable once more, whose address was put into a hidden one if it had to be computed */
void again(struct opnd* v) {
	u8 t;
	copy_opnd(&E, v);
	if (E.k == O_ADR) {
		t = E.t;
		E.k = E.tmp;
		E.tmp = 0;
		E.t = TY_NIL;
		load();
		set(O_ADR, t, 0);
	}
}
void keep_address(struct opnd* v) {
	struct opnd h;
	u8 t = E.t;
	if (E.k == O_IDX) { address(); }
	copy_opnd(v, &E);
	if (E.k != O_ADR) { return; }
	address();
	hidden(&h, TY_NIL);
	set(O_AX, TY_NIL, 0);
	store(&h);
	v->k = O_ADR;
	v->t = t;
	v->tmp = h.k;
	v->lev = h.lev;
	v->v = h.v;
}

void numbers(u8 what, u8 n) {
	u8 i;
	for (i = 0; i != n; i++) {
		if (i) { need(T_COMMA, 3); }
		whole(23);
		load();
		jsr(RT_PUSH2);
	}
	jsr(RT_GCALL);
	b1(what);
	b1(n);
}

/* ---- constants ---- */
const u8 pi_bytes[6] = { 0x82, 0x21, 0xa2, 0xda, 0x0f, 0x49 };

void whole_to_real(i16 v, u8 wide) {
	u16 n = (u16) v;
	u8 e = 0x90, i;
	for (i = 0; i != 6; i++) { treal[i] = 0; }
	if (!n) { return; }
	if (wide) { v = 0; }
	if (v < 0) { n = (u16) (0 - n); }
	while (n < 0x8000) {
		n = (u16) (n << 1);
		e--;
	}
	treal[0] = e;
	treal[4] = (u8) n;
	treal[5] = (u8) ((n >> 8) & 127);
	if (v < 0) { treal[5] |= 128; }
}
void expr_begin(void) {
	label();
	x_at = 0;
	narrow = 0;
	ready = 0;
}

