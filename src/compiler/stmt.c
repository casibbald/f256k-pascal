/* stmt.c: statements. */
#include "expr.h"
#include "stmt.h"

u16 exits;                              /* the jumps of exit, which wait for the end */
u8 open_labels;

static void tick(void) {                /* each loop: now and then, was RUN/STOP pressed? */
	b2(0xc6, RT_TICK);
	b2(0xd0, 3);
	jsr(RT_POLL);
}

/* ---- the left side ---- */
static void assign(void) {
	struct opnd l;
	struct opnd v;
	u8 op = tok;
	if (cls(E.t) == K_FILE) { err(63); }
	if (op >= T_ADDTO && op <= T_DIVTO) {   /* the variable is asked for twice, but found only once */
		keep_address(&v);
		again(&v);
		target(&l);
		again(&v);
		next();
		apply((u8) (op - T_ADDTO + T_PLUS));
		conform(v.t);
		if (!error) { store(&l); }
		return;
	}
	target(&l);
	need(T_ASSIGN, 7);
	expr();
	conform(l.t);
	if (error) { return; }
	store(&l);
}
/* ---- loops, and out of them ---- */
static u16 breaks, continues;           /* the jumps of the innermost one that wait */
static u8 loops;                        /* how many there are around this place */
struct around { u16 breaks, continues; };

static void loop_in(struct around* a) {
	a->breaks = breaks;
	a->continues = continues;
	breaks = 0;
	continues = 0;
	loops++;
}
static void loop_out(struct around* a) {        /* here is where break leads to */
	chain_here(breaks);
	breaks = a->breaks;
	continues = a->continues;
	loops--;
}

/* ---- the statements ---- */
static void if_(void) {
	u16 no, end;
	next();
	condition();
	no = jump_false();
	need(T_THEN, 17);
	if (tok != T_ELSE) { statement(); }
	if (tok == T_ELSE) {
		next();
		end = jump(0);
		patch(no, here);
		statement();
		patch(end, here);
	} else {
		patch(no, here);
	}
}

static void while_(void) {
	u16 top = here, end;
	struct around a;
	next();
	condition();
	end = jump_false();
	need(T_DO, 13);
	loop_in(&a);
	statement();
	chain_here(continues);
	tick();
	b3(0x4c, top);
	patch(end, here);
	loop_out(&a);
}

static void repeat_(void) {
	u16 top = here, end, names = names_top();
	struct around a;
	next();
	loop_in(&a);
	for (;;) {
		statement();
		if (tok != T_SEMI) { break; }
		next();
	}
	need(T_UNTIL, 1);
	chain_here(continues);
	tick();
	condition();
	end = jump_false();
	patch(end, top);
	loop_out(&a);
	names_drop(names, 0);
}

/* P2: where the variable is; for a global one nothing is done, and 0 is the answer */
static u8 to_p2(struct opnd* v) {
	if (v->k == O_GLOB) { return 0; }
	if (v->k == O_LOC) {
		b2(0xa9, (u8) v->v);
		b2(0xa0, (u8) (v->v >> 8));
		b2(0xa2, fp_of(v->lev));
		jsr(RT_LOCADR);
	} else {
		again(v);
		ax_to(RT_P2);
	}
	return 1;
}

/* for v in a: the things in an array, or the letters of a string.  s: v is new, and becomes what they are */
static void for_in(struct opnd* v, struct sym* s, u16 names) {
	struct opnd p, n, l;                    /* where the next one is, and how many are left */
	struct around a;
	u8 t, k, off = 0;
	u16 top, end, size;
	next();
	if (tok != T_ID) { err(206); return; }
	a_variable(206);
	if (error) { return; }
	need(T_DO, 13);
	t = E.t;
	k = cls(t);
	if (k == K_STRING) { off = 1; } else if (k != K_ARRAY) { err(206); return; }
	address();
	hidden(&p, TY_NIL);
	set(O_AX, TY_NIL, 0);
	store(&p);
	if (off) {
		copy_opnd(&E, &p);
		load();
		set(O_ADR, TY_BYTE, 0);
	} else {
		k = types[t].index;
		set(O_CONST, TY_WORD, (u16) ((u16) types[k].hi - (u16) types[k].lo + 1));
	}
	hidden(&n, TY_WORD);
	store(&n);
	t = types[t].base;
	size = types[t].size;
	if (s) {
		hidden(v, whole_type(t));
		s->kind = S_VAR;
		s->type = v->t;
		s->val = v->v;
	}
	top = here;
	copy_opnd(&E, &n);
	load();
	b2(0x86, RT_L);
	b2(0x05, RT_L);
	end = jump(0xf0);
	again(v);
	target(&l);
	copy_opnd(&E, &p);
	load();
	set(O_ADR, t, off);
	conform(l.t);
	if (error) { return; }
	store(&l);
	copy_opnd(&E, &p);
	load();
	add_ax(size);
	store(&p);
	copy_opnd(&E, &n);
	load();
	add_ax(0xffff);
	store(&n);
	loop_in(&a);
	statement();
	chain_here(continues);
	tick();
	b3(0x4c, top);
	patch(end, here);
	loop_out(&a);
	names_drop(names, 0);
}

static void for_(void) {
	struct opnd v, l, h;
	struct sym* s;
	struct around a;
	u8 down, one;
	u16 none, top, end, names = names_top();

	next();
	if (tok == T_VAR) {                     /* one of its own, of the kind that the first value is */
		next();
		need_name();
		if (error) { return; }
		s = add(0, S_DEV, 0, 0);
		next();
		if (tok == T_IN) {
			for_in(&v, s, names);
			return;
		}
		need(T_ASSIGN, 7);
		expr();
		if (cls(E.t) < K_INT || cls(E.t) > K_ENUM) { err(30); return; }
		hidden(&v, whole_type(E.t));
		s->kind = S_VAR;
		s->type = v.t;
		s->val = v.v;
		one = types[v.t].size == 1;
		goto first;
	}
	if (tok != T_ID) { err(41); return; }
	s = known();
	if (!s) { return; }
	if (s->kind != S_VAR && s->kind != S_REF) { err(s->kind == S_FIELD ? 30 : 41); return; }
	next();
	if (tok == T_LBRA || tok == T_DOT || tok == T_CARET) { err(30); return; }
	variable(s);
	if (tok == T_IN) {
		keep_address(&v);
		for_in(&v, 0, names);
		return;
	}
	if (cls(E.t) < K_INT || cls(E.t) > K_ENUM) { err(30); return; }
	one = types[E.t].size == 1;
	keep_address(&v);
	need(T_ASSIGN, 7);
	expr();
first:
	conform(v.t);
	copy_opnd(&l, &E);
	if (E.k != O_CONST) {
		load();
		push_ax(&l);
	}
	down = tok == T_DOWNTO;
	if (!down && tok != T_TO) { err(18); return; }
	next();
	expr();
	conform(v.t);
	if (error) { return; }
	load();
	ax_to(RT_R);
	if (l.k == O_CONST) {
		ax_const(l.v);
	} else {
		b1(0x68);
		b1(0xfa);
	}
	if (v.t == TY_WORD) { jsr(down ? RT_UFORDOWN : RT_UFORUP); } else { jsr(down ? RT_FORDOWN : RT_FORUP); }
	none = jump(0x90);
	if (to_p2(&v)) {
		jsr(one ? RT_PUT1 : RT_PUT2);
	} else {
		b3(0x8d, v.v);
		if (!one) { b3(0x8e, v.v + 1); }
	}
	hidden(&h, TY_INT);
	if (to_p2(&h)) {
		jsr(RT_PUTR);
	} else {
		b2(0xa4, RT_R);
		b3(0x8c, h.v);
		b2(0xa4, RT_R + 1);
		b3(0x8c, h.v + 1);
	}
	top = here;
	need(T_DO, 13);
	loop_in(&a);
	statement();
	chain_here(continues);
	tick();
	if (to_p2(&h)) {
		jsr(RT_COUNT);
		end = jump(0xf0);
	} else {
		b3(0xad, h.v);
		b3(0x0d, h.v + 1);
		end = jump(0xf0);
		b3(0xad, h.v);
		b2(0xd0, 3);
		b3(0xce, h.v + 1);
		b3(0xce, h.v);
	}
	if (to_p2(&v)) {
		jsr(down ? (one ? RT_DEC1 : RT_DEC2) : (one ? RT_INC1 : RT_INC2));
	} else if (one) {
		b3(down ? 0xce : 0xee, v.v);
	} else if (down) {
		b3(0xad, v.v);
		b2(0xd0, 3);
		b3(0xce, v.v + 1);
		b3(0xce, v.v);
	} else {
		b3(0xee, v.v);
		b2(0xd0, 3);
		b3(0xee, v.v + 1);
	}
	b3(0x4c, top);
	patch(end, here);
	patch(none, here);
	loop_out(&a);
	names_drop(names, 0);
}

static void case_value(u8 t) {
	u8 c = constant();
	if (host(c) != host(t)) { err(46); }
	if (c == TY_WORD && t != TY_WORD) { err(56); }
}
static void case_(void) {
	u8 t, one, k;
	u16 body, no = 0, ends = 0, lo, n;
	next();
	expr();
	if (error) { return; }
	t = E.t;
	if (cls(t) == K_STRING) { err(46); return; }
	if (cls(t) < K_INT || cls(t) > K_ENUM) { err(31); return; }
	one = types[t].size == 1;
	load();
	ax_to(RT_L);                            /* AX has it whenever a new label is tried; L too, but only until then */
	need(T_OF, 15);
	for (;;) {
		body = 0;
		for (;;) {
			case_value(t);
			if (error) { return; }
			lo = (u16) tval;
			next();
			n = 1;
			if (tok == T_RANGE) {
				next();
				case_value(t);
				n = (u16) ((u16) tval - lo + 1);
				if (t == TY_WORD ? (u16) tval < lo : tval < (i16) lo) { n = 0; }
				next();
			}
			if (n == 1) {
				b2(0xc9, (u8) lo);
				if (!one) {
					b2(0xd0, 2);
					b2(0xe0, (u8) (lo >> 8));
				}
				b2(0xd0, 3);
			} else {
				b1(0x38);
				b2(0xe9, (u8) lo);
				b1(0xa8);
				b1(0x8a);
				b2(0xe9, (u8) (lo >> 8));
				b2(0xc0, (u8) n);
				b2(0xe9, (u8) (n >> 8));
				b2(0xa5, RT_L);
				b2(0xb0, 3);
			}
			chain(&body);
			if (tok != T_COMMA) { break; }
			next();
		}
		no = jump(0);
		need(T_COLON, 3);
		chain_here(body);
		if (tok != T_ELSE) { statement(); }
		chain(&ends);
		patch(no, here);
		if (tok != T_SEMI) { break; }
		next();
		if (tok == T_END || tok == T_ELSE || error) { break; }
	}
	k = 14;
	if (tok == T_ELSE) {
		k = 1;
		next();
		for (;;) {
			statement();
			if (tok != T_SEMI) { break; }
			next();
		}
	}
	need(T_END, k);
	chain_here(ends);
}

static void with_(void) {
	u8 before = with_n;
	for (;;) {
		next();
		a_variable(29);
		if (error) { return; }
		if (cls(E.t) != K_RECORD) { err(29); return; }
		if (with_n == MOST_WITH) { err(97); return; }
		keep_address(&withs[with_n]);
		with_n++;
		if (tok != T_COMMA) { break; }
	}
	need(T_DO, 13);
	statement();
	with_n = before;
}

static struct sym* a_label(void) {
	struct sym* s;
	if (tok == T_INT) { number_name(); } else if (tok != T_ID) { err(40); return 0; }
	s = find(0);
	if (!s) { err(40); return 0; }
	if (s->kind != S_LABEL || s->lev != level) { err(40); return 0; }
	next();
	return s;
}
static void goto_(void) {
	struct sym* s;
	next();
	s = a_label();
	if (!s) { return; }
	if (s->flag & F_PLACED) {
		tick();
		b3(0x4c, s->val);
	} else {
		if (!s->ext) { open_labels++; }
		chain(&s->ext);
	}
}
static void put_label(void) {
	struct sym* s = a_label();
	if (!s) { return; }
	if (s->flag & F_PLACED) { err(43); return; }
	if (s->ext) {
		open_labels--;
		chain_here(s->ext);
	}
	s->val = here;
	s->flag |= F_PLACED;
	need(T_COLON, 2);
}

void statement(void) {
	struct sym* s = 0;
	if (error) { return; }
	deeper(4);
	if (error) { return; }
	if (tok == T_INT) {
		number_name();
		if (!find(0)) { err(41); }
		put_label();
	}
	if (tok == T_ID) {
		s = known();
		if (s) {
			if (s->kind == S_LABEL) {
				put_label();
				if (tok == T_ID) { s = known(); }
			}
		}
	}
	switch (tok) {
	case T_ID:
		if (error) { break; }
		switch (s->kind) {
		case S_VAR:
		case S_REF:
		case S_FIELD:
			next();
			variable(s);
			assign();
			break;
		case S_PROC:
			next();
			if (s->type && tok == T_ASSIGN) {
				if (s->lev >= level || !(s->flag & F_OPEN)) { err(41); break; }
				set(O_LOC, s->type, s->ext);
				E.lev = (u8) (s->lev + 1);
				assign();
			} else {
				if (s->type) { err(s->flag & F_OPEN ? 7 : 41); break; }
				call(s);
			}
			break;
		case S_STD:
			if (s->val == P_BREAK || s->val == P_CONTINUE) {
				if (!loops) { err(203); break; }
				chain(s->val == P_BREAK ? &breaks : &continues);
				next();
				break;
			}
			next();
			deeper(4);
			do_standard((u8) s->val);
			deep -= 4;
			break;
		default: err(41);
		}
		break;
	case T_BEGIN: compound(); break;
	case T_IF: if_(); break;
	case T_WHILE: while_(); break;
	case T_REPEAT: repeat_(); break;
	case T_FOR: for_(); break;
	case T_CASE: case_(); break;
	case T_WITH: with_(); break;
	case T_GOTO: goto_(); break;
	case T_INLINE: err(200); break;
	case T_VAR: do_declare_here(); break;
	case T_SEMI:
	case T_END:
	case T_UNTIL: break;
	default: err(tok == T_EOF ? 91 : 41);
	}
	deep -= 4;
}

ENTRY void compound(void) {                   /* begin ... end */
	u16 names = names_top();
	next();
	for (;;) {
		statement();
		if (tok != T_SEMI) { break; }
		next();
	}
	need(T_END, 1);
	names_drop(names, 0);                   /* those of a var in it */
}
ENTRY void statements_begin(void) {
	with_n = 0;
	to_text = 0;
	exits = 0;
	open_labels = 0;
	loops = 0;
	in_function = 0;
}
