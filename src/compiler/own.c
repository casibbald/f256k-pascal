/* own.c: the parameters in headings;  operators for one's own types.   operator + (a, b: vector): vector;
 *
 * Such a procedure's name is five signs that nobody can write: 1, which operator, the types of both sides, 1.  Its parameters are like const ones. */
#include "expr.h"
#include "stmt.h"
#include "decl.h"
#include "rare.h"

/* ---- headings ---- */
static u8 open_type(void) {             /* array of ..., behind "array": the same one each time, so that types can be compared by their number */
	u8 e, i;
	next();
	need(T_OF, 15);
	e = named_type();
	if (error) { return 0; }
	if (!types[e].size || cls(e) == K_FILE) { err(36); return 0; }
	for (i = TY_FIRST; i != type_n; i++) {
		if (types[i].kind == K_ARRAY && !types[i].size && types[i].base == e) { return i; }
	}
	i = new_type(K_ARRAY, e, 0, 0, 0);
	types[i].index = TY_INT;
	return i;
}
u8 own_heading;                         /* it is that of an operator */
ENTRY void parameters_(struct sym* self) {
	struct sym* s;
	u8 n, k, t, c;
	u16 to = params_size;                   /* (a method has something before them) */
	if (tok == T_LPAR) {
		do {
			next();
			k = S_VAR;
			if (tok == T_VAR) {
				k = S_REF;
				next();
			} else if (tok == T_CONST) {
				k = S_CVAL;
				next();
			}
			n = name_list(0, k, &s);
			if (error) { return; }
			self->n += n;
			need(T_COLON, 2);
			if (tok == T_ARRAY) {
				t = open_type();
				if (k == S_VAR) { k = S_CVAL; }         /* (not copied, so not to be changed) */
			} else { t = named_type(); }
			if (error) { return; }
			c = cls(t);
			if (own_heading && k == S_VAR) { k = S_CVAL; }
			if (k != S_REF && c == K_FILE) { err(67); return; }
			if (k == S_CVAL && (c == K_STRING || c == K_ARRAY || c == K_RECORD)) { k = S_CREF; }
			while (n) {
				s->type = t;
				s->kind = k;
				s->val = to;
				to += place_of(k, t);
				s = follow(s);
				n--;
			}
			next();
		} while (tok == T_SEMI);
		need(T_RPAR, 5);
	}
	params_size = to;
}

/* ---- operators ---- */
static u8 side(u8 t) { return cls(t) == K_STRING ? TY_STR : host(t); }

static struct sym* named(u8 op, u8 a, u8 b) {
	tname[0] = 1;
	tname[1] = op;
	tname[2] = a;
	tname[3] = b;
	tname[4] = 1;
	tname_len = 5;
	return find(0);
}

/* After the word operator: tname, for now without the types;  the one that waits for its body, 0: this is a new one.  When there are several, their bodies
 * must come in the order of their headings: the types are not read yet */
ENTRY u8 own_begins_(void) {
	struct sym* s = names_at(names_first);  /* (as a number in the program oscar64 makes 0 of its address) */
	struct sym* end = names_at(names_top());
	char* w;
	u8 i, op = tok;
	job_sym = 0;
	if (!(op >= T_PLUS && op <= T_LE) && op != T_DIV && op != T_MOD && op != T_AND && op != T_OR && op != T_XOR && op != T_SHL && op != T_SHR) {
		err(229);
		return 0;
	}
	if (level != 1) { err(229); }
	named(op, 0, 0);
	if (in_interface) { return 0; }
	while (s != end) {
		if (s->kind == S_PROC && s->unit == unit_now && (s->flag & F_FORWARD)) {
			w = s->name;
			if (w[0] == 1 && w[1] == op) {
				job_sym = s;
				return 1;
			}
		}
		i = s->kind == S_PROC ? s->n : 0;
		s = follow(s);
		while (i) {
			s = follow(s);
			i--;
		}
	}
	return 0;
}
/* its heading was read: job_sym gets its whole name */
ENTRY void own_named_(void) {
	struct sym* s = job_sym;
	struct sym* p = follow(s);
	char* w;
	u8 a, b = 0, op, n = s->n;
	if (error) { return; }
	if (!s->type || !n || n > 2) { err(229); return; }
	w = s->name;
	op = (u8) w[1];
	if (n == 1 && op != T_MINUS) { err(229); return; }
	a = side(p->type);
	if (n == 2) {
		p = follow(p);
		b = side(p->type);
	}
	p = named(op, a, b);
	if (p) {
		if (p->unit == unit_now) { err(43); }
	}
	w[2] = (char) a;
	w[3] = (char) b;
}

static struct opnd right;
static void give(u8 kind, u8 t) {       /* E as the next parameter */
	u8 k;
	if (kind == S_CREF) {
		address();
		jsr(RT_PUSH2);
		return;
	}
	conform(t);
	k = cls(t);
	if (k == K_STRING || error) { err(62); return; }
	load();
	if (k == K_REAL) {
		jsr(RT_FPUSH);
	} else if (k >= K_LONG) {
		jsr(RT_LPUSH);
	} else { jsr(types[t].size == 1 ? RT_PUSH1 : RT_PUSH2); }
}
static struct sym* fitting(u8 op, u8 a, u8 b) { /* a whole number does where a real or the like is wanted, and a real for a fixed point */
	static const u8 instead[] = { TY_LONG, TY_REAL, TY_Q8, TY_Q12 };
	struct sym* s = named(op, a, b);
	u8 i = a == TY_REAL || b == TY_REAL;
	while (!s && i != 4) {
		if (a == TY_INT || a == TY_REAL) { s = named(op, instead[i], b); }
		if (b == TY_INT || b == TY_REAL) { s = named(op, a, instead[i]); }
		i++;
	}
	return s;
}
/* l op E;  l->k O_LIST: only op E */
ENTRY void own_operator_(u8 op, struct opnd* l) {
	struct sym* s;
	struct heading h;
	u8 a, b, one = l->k == O_LIST, turned = 0, t;
	u16 to;
	if (error) { return; }
	if (fresh && E.k == O_ADR) { given_back(E.t); }
	b = side(E.t);
	a = side(l->t);
	if (one) {
		a = b;
		b = 0;
	}
	s = fitting(op, a, b);
	if (!s && op == T_NE) {
		s = fitting(T_EQ, a, b);
		turned = 1;
	}
	if (!s) { err(one ? 25 : 62); return; }
	to = s->val;
	t = s->type;
	heading_of(&h, s);
	param(&h);
	if (!one) {
		if (E.k <= O_LOC) {
			copy_opnd(&right, &E);
		} else if (E.k == O_ADR || E.k == O_IDX) {
			keep_address(&right);
		} else {
			hidden(&right, E.t);
			store(&right);
		}
		if (l->k == O_STK) {            /* it is where it must be */
			if (l->t != p_type) { err(62); return; }
		} else {
			if (l->k == O_HW) {
				t = l->t;
				b1(0x68);
				b1(0xfa);
				set(O_AX, t, 0);
				t = s->type;
			} else { again(l); }
			give(p_kind, p_type);
		}
		param(&h);
		again(&right);
	}
	give(p_kind, p_type);
	table_job_at(JOB_LAST, 0);
	if (error) { return; }
	jsr(to);
	given_back(t);
	if (turned) {
		load();
		b2(0x49, 1);
		set(O_AX, TY_BOOL, 0);
	}
}
