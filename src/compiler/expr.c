/* expr.c: expressions.
 *
 * The left operand waits on the 65C02's stack (whole numbers, addresses) or on the program's own (reals, strings, sets) while the right one is
 * worked out.  When the right one turns out to be a constant or a simple variable, the waiting is taken back: see pair(). */
#include "expr.h"
#include "rare.h"
#include "decl.h"
#include "stmt.h"

struct opnd withs[MOST_WITH];
u8 with_n;
static u8 with_hit;                     /* 1 and up: known() found a field of this one */
u8 ready;                        /* the first piece is read already */
static void simple(void);

/* ---- names ---- */
struct sym* in_function;
static struct sym result;               /* Result, as a variable */

/* In a method: of which record, and at which level it is itself.  What it belongs to is its first parameter, an address */
u8 self_t, self_lev, direct, starts_here;
struct sym* self_method;
struct sym* job_sym;
struct sym* find_member(u8 owner) {
	struct sym* s;
	while (owner) {
		s = find(owner);
		if (s) { return s; }
		owner = types[owner].base;
	}
	return 0;
}
#define HIT_SELF 255
static struct sym* of_self(void) {
	struct sym* s;
	if (!self_t) { return 0; }
	s = find_member(self_t);
	if (s) { with_hit = HIT_SELF; }
	return s;
}

static struct sym* field_of_with(void) {
	struct sym* s;
	u8 i = with_n;
	while (i) {
		s = find_member(types[withs[(u8) (i - 1)].t].index);
		if (s) {
			with_hit = i;
			return s;
		}
		i--;
	}
	with_hit = 0;
	return 0;
}
u8 in_with(void) { return field_of_with() != 0 || of_self() != 0; }

struct sym* known(void) {
	struct sym* s = field_of_with();
	if (s) { return s; }
	s = find(0);
	if (self_t && (!s || s->lev < self_lev || from_store(s))) {     /* nothing of its own has that name: is it the record's? */
		s = of_self();
		if (s) { return s; }
		s = find(0);
	}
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
	return (k >= K_INT && k <= K_ENUM) || k == K_PTR || k == K_Q8;
}


u8 read_only;                           /* the variable read last must not be changed */
u8 open_lev;                            /* the open array read last: where its highest index is */
u16 open_at;
u8 withs_fixed[MOST_WITH];
u8 called;                              /* what variable() read ended with the call of a method: E is what that gives back, or a TY_NONE */
static void method(struct sym* f) {     /* of the record E;  the word behind its name is in hand */
	u8 t = f->type;
	if (f->slot == 1) {                     /* destroy, from outside */
		do_job(JOB_FREE_OBJECT);
		return;
	}
	address();
	jsr(RT_PUSH2);
	call(f);
	if (!t) { set(O_AX, TY_NONE, 0); }
}
static u8 property_of(struct sym* f) {  /* the property f of the record E;  1: by a method, and E is what that gives back, or a TY_NONE */
	property(f);
	return E.k > O_IDX;
}
static void parts(u8 fixed, u8 was) {        /* [..], .name and ^ behind a variable;  fixed: it must not be changed */
	struct type* t;
	struct sym* f;
	u8 k;
	for (;;) {
		t = &types[E.t];
		k = t->kind;
		if (tok == T_DOT && is_class(E.t)) {
			k = t->base;
			load();
			set(O_ADR, k, 0);
			fixed = 0;
			k = K_RECORD;
		}
		if (tok == T_DOT && k == K_RECORD) {
			next();
			if (tok != T_ID) { err(41); return; }
			f = find_member(types[E.t].index);
			if (!f) {
				if (!types[E.t].hi || !do_job(JOB_IS_FREE)) { err(41); return; }
				next();
				do_job(JOB_FREE_OBJECT);
				was = 1;
				continue;
			}
			k = f->kind;
			if (k == S_FIELD) { E.v += f->val; }
			if (k == S_FIELD) { E.t = f->type; }
			next();
			was = k != S_FIELD;
			if (k == S_PROC) { method(f); }
			if (k == S_PROP) { was = property_of(f); }
			if (was) { fixed = 1; }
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
			fixed = 0;
		} else if (tok == T_CARET && k == K_PTR) {
			k = t->base;
			if (!k) { err(44); return; }
			load();
			set(O_ADR, k, 0);
			fixed = 0;
			was = 0;
			next();
		} else { break; }
		if (error) { return; }
	}
	read_only = fixed;
	called = was;
}

void open_high(void) {
	set(O_LOC, TY_INT, open_at);
	E.lev = open_lev;
}
static u8 with_base(void) {             /* the record that known() found the name in: E;  its address, if E.k is O_ADR.  Must it not be changed? */
	u8 i = with_hit - 1;
	if (with_hit == HIT_SELF) {
		set(O_LOC, TY_NIL, 0);
		E.lev = self_lev;
		load();
		set(O_ADR, self_t, 0);
		return 0;
	}
	copy_opnd(&E, &withs[i]);
	if (E.k == O_ADR) {                     /* its address is kept in a hidden variable */
		E.k = E.tmp;
		E.tmp = 0;
		E.t = TY_NIL;
		load();
		set(O_ADR, withs[i].t, 0);
	}
	return withs_fixed[i];
}
void call_known(struct sym* s) {        /* a procedure or a method, whose name is read over */
	if (s->owner) {
		with_base();
		method(s);
	} else { call(s); }
}
void variable(struct sym* s) {
	u8 fixed = s->kind == S_CVAL || s->kind == S_CREF;
	if (with_hit) {
		fixed = with_base();
		if (s->kind == S_PROP) {
			fixed = property_of(s);
			parts(fixed, fixed);
			return;
		}
		E.v += s->val;
		E.t = s->type;
	} else {
		E.lev = s->lev;
		set(s->lev == 1 || (s->flag & F_STATIC) ? O_GLOB : O_LOC, s->type, s->val);
		if (s->kind == S_REF || s->kind == S_CREF) {
			if (open_array(s->type)) {
				open_lev = E.lev;
				open_at = (u16) (s->val + 2);
			}
			E.t = TY_NIL;
			load();
			set(O_ADR, s->type, 0);
		}
	}
	parts(fixed, 0);
}

/* ---- kinds ---- */
u8 open_array(u8 t) { return cls(t) == K_ARRAY && !types[t].size; }
u8 letters(u8 t) {               /* a string, or what can pass for one */
	u8 k = cls(t);
	if (open_array(t)) { return 0; }
	if (k == K_STRING || k == K_CHAR) { return 1; }
	return k == K_ARRAY && cls(types[t].base) == K_CHAR;
}
u8 a_heading(u8 t) { return cls(t) == K_PTR && types[t].lo == 1; }
u8 is_class(u8 t) { return cls(t) == K_PTR && types[t].lo == 2; }
u8 hi_of(u8 t) {
	i16 v = types[t].hi;
	return (u8) v;
}
u8 lo_of(u8 t) {
	i16 v = types[t].lo;
	return (u8) v;
}
u16 table_of(u8 t) {
	i16 v = types[t].hi;
	return (u16) v;
}
u8 gives_back(u8 t) {
	i16 v = types[t].hi;
	return (u8) v;
}
u8 pointers_fit(u8 t) {
	if (E.t == t || E.t == TY_NIL || t == TY_NIL) { return 1; }
	if (is_class(t) && is_class(E.t)) { return class_fits(t, E.t); }        /* what descends from it will do */
	if (!a_heading(t) || !a_heading(E.t)) { return 0; }
	return same_heading(t, E.t);
}
void value_for(u8 t) {
	if (a_heading(t)) { a_procedure(t); return; }
	expr();
	conform(t);
}
u8 set_base(void) { return E.t == TY_SET ? E.lev : host(types[E.t].base); }

static void conform_plain(void) {       /* no whole array or record */
	u8 e = cls(E.t);
	if (e == K_RECORD || (e == K_ARRAY && !letters(E.t))) { err(62); }
}
void whole(u8 n) {
	expr();
	conform_plain();
	if (cls(E.t) == K_LONG) { convert(TY_INT, 0); }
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
	if (E.k == O_CONST && k < K_LONG) { return; }
	if (E.k == O_FAC && here == x_at && x_n == 9) { l->tmp = 9; }   /* a real just as it stands in the program: wide.c */
	load();
	if (k == K_REAL || k >= K_LONG) {
		jsr(k == K_REAL ? RT_FPUSH : RT_LPUSH);
		l->k = O_STK;
		l->v = here;
	} else if (k == K_SET) {
		l->k = O_STK;
		if (E.t != TY_SET) { l->lev = host(types[E.t].base); }
	} else {
		push_ax(l);
	}
}

u8 unsigned_;                    /* one of the two is a word, so both are taken as from 0 to 65535 */
void one_unsigned(struct opnd* l) { unsigned_ = l->t == TY_WORD || E.t == TY_WORD; }

void real_both(struct opnd* l) { /* the left one on the program's stack, the right one in hand */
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
void is_true(u8 branch) { set(O_COND, TY_BOOL, branch); }

/* A is $FF, 0 or 1 now, as the left one is less, the same or greater */
void by_order(u8 op) {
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
		wide(op, l);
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
		if (!pointers_fit(l->t)) {
			base = E.t;
			E.t = l->t;
			if (!pointers_fit(base)) { err(44); return; }
			E.t = base;
		}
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
	x_at = here;                            /* (so that it can be taken back: wide.c, literal) */
	x_n = 9;
	set(O_FAC, TY_REAL, 0);
}

void call_or_not(void) {                /* E is a variable.  When there is a function in it, is that called, or itself the value? */
	u8 n, to;
	if (!a_heading(E.t) || error) { return; }
	n = types[E.t].index;
	to = gives_back(E.t);
	if (tok != T_LPAR && (n || !to || tok == T_EQ || tok == T_NE)) { return; }
	if (!to) { err(41); return; }
	call_value();
}

void factor(void) {
	struct sym* s;
	u8 minus, i, k, to, first = starts_here;
	u8* p;

	if (error) { return; }
	if (ready) {
		ready = 0;
		return;
	}
	starts_here = 0;
	deeper(8);
	if (error) { return; }
	switch (tok) {
	case T_INT:
		set(O_CONST, twide ? TY_WORD : tlong ? tlong : TY_INT, (u16) tval);
		E.lev = (u8) thigh;
		E.tmp = (u8) (thigh >> 8);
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
		if (mixed) {
			deeper(6);
			do_text_with_values();
			deep -= 6;
			break;
		}
		text_or_letter();
		next();
		break;
	case T_LPAR:
		next();
		expr();
		need(T_RPAR, 5);
		break;
	case T_PLUS:
	case T_MINUS:
		minus = tok == T_MINUS;
		next();
		if (tok == T_PLUS || tok == T_MINUS || tok == T_NOT) { err(41); break; }
		factor();
		k = cls(E.t);
		if (error) { break; }
		if (!is_number(E.t)) { err(25); break; }
		if (minus) { negative(); }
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
		} else if (k == K_LONG) {
			load();
			b2(0xa0, RT_L_NOT);
			jsr(RT_FAR);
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
				E.lev = (u8) s->ext;
				E.tmp = (u8) (s->ext >> 8);
			}
			next();
			break;
		case S_VAR:
		case S_REF:
		case S_CVAL:
		case S_CREF:
		case S_FIELD:
		case S_PROP:
			next();
			variable(s);
			if (called && !E.t) { err(41); }
			call_or_not();
			break;
		case S_PROC:
			if (!s->type) { err(41); break; }
			next();
			call_known(s);
			break;
		case S_STD:
			if (s->val < P_FUNCTIONS) { err(41); break; }
			next();
			deeper(4);
			do_function((u8) s->val);
			deep -= 4;
			break;
		case S_WORD:
			if (word != W_INHERITED) { err(41); break; }
			do_job(JOB_INHERITED);
			if (!E.t) { err(41); }
			break;
		case S_TYPE:                    /* integer(x) */
			to = s->type;           /* (s itself is not there for long: names.c, known_ones) */
			k = is_number(to);
			if (!plain(to) && !k) { err(30); break; }
			next();
			if (tok == T_DOT && is_class(to)) {
				construct(to);
				break;
			}
			need(T_LPAR, 4);
			expr();
			if (is_number(E.t) && (k || cls(E.t) == K_LONG)) { convert(k ? to : TY_INT, 1); }
			if (!plain(E.t) && !k) { err(31); break; }
			if (E.k != O_CONST) { load(); }
			E.t = to;
			need(T_RPAR, 5);
			break;
		default: err(41);
		}
		break;
	default: err(41);
	}
	if ((tok == T_DOT || tok == T_CARET || tok == T_LBRA) && cls(E.t) == K_PTR) {
		parts(0, 0);
		if (called && !E.t && !first) { err(41); }
	}
	deep -= 8;
}

static u8 logical(void) { return !error && host(E.t) == TY_BOOL && E.k != O_CONST; }
static void term(void) {
	struct opnd l;
	u8 op;
	factor();
	while (tok == T_ID && word == W_AS && !error) {
		class_test(1);
		parts(0, 0);
	}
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
	if (op == T_ID && word == W_IS && !error) {
		class_test(0);
		return;
	}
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

void no_arguments(void) {
	if (tok != T_LPAR) { return; }
	next();
	need(T_RPAR, 5);
}
void leave_tries(u8 n) {
	if (n) { left_try = 1; }
	while (n) {
		jsr(RT_TRYOUT);
		n--;
	}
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
	if (!IS_VARIABLE(s->kind)) { err(n); return 0; }
	next();
	variable(s);
	if (called) { err(n); }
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

void expr_begin(void) {
	label();
	x_at = 0;
	narrow = 0;
	ready = 0;
}

/* ---- pieces of headings, for decl.c and calls.c ---- */
u8 name_list(u8 owner, u8 kind, struct sym** first) {
	u8 n = 0;
	struct sym* s;
	for (;;) {
		need_name();
		if (error) { return 0; }
		s = add(owner, kind, 0, 0);
		if (!n) { *first = s; }
		n++;
		next();
		if (tok != T_COMMA) { return n; }
		next();
	}
}

u16 place_of(u8 kind, u8 t) {           /* how much of the stack a parameter takes */
	if (kind != S_REF && kind != S_CREF) { return types[t].size; }
	return open_array(t) ? 4 : 2;
}

u8 named_type(void) {            /* only its name can stand here, or string;  its word stays in hand */
	struct sym* y;
	if (tok == T_STRING) { return TY_STR; }
	if (tok != T_ID) { err(36); return 0; }
	y = find(0);
	if (!y) { err(36); return 0; }
	if (y->kind != S_TYPE) { err(36); return 0; }
	return y->type;
}

/* ---- headings (names.h) ---- */
u8 p_kind, p_type;
void heading_of(struct heading* h, struct sym* s) {
	u8* w;
	h->n = s->n;
	h->gives = s->type;
	h->t = 0;
	h->at = 0;
	if (from_store(s)) {
		h->row = s->n;
		h->at = s->ext;
		w = store_in(h->row);
		h->n = w[h->at];
		words_out();
		h->at++;
	} else { h->p = follow(s); }
}
u8* listed(u8 first, u8 i) {     /* where the i-th is in the types */
	u8* w = (u8*) &types[(u8) (first + (i >> 2))];
	return w + (u8) (((i & 3) << 1) + 1);
}
void heading_type(struct heading* h, u8 t) {
	struct type* y = &types[t];
	h->n = y->index;
	h->gives = (u8) y->hi;
	h->t = (u8) ((u16) y->hi >> 8);
	h->at = 0;
	h->row = 0;
}
void param(struct heading* h) {  /* the next one: p_kind, p_type */
	u8* w;
	if (h->t) {
		w = listed(h->t, h->row);
		h->row++;
		p_kind = w[0];
		p_type = w[1];
	} else if (h->at) {
		w = store_in(h->row) + h->at;
		p_kind = w[0];
		p_type = w[1];
		words_out();
		h->at += 2;
	} else {
		p_kind = h->p->kind;
		p_type = h->p->type;
		h->p = follow(h->p);
	}
}
