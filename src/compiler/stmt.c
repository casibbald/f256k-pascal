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
static void target(struct opnd* l) {    /* E is a variable: remember where; a computed address waits on the stack */
	copy_opnd(l, &E);
	if (E.k == O_IDX) {
		b1(0x5a);
		l->k = O_HWY;
		return;
	}
	if (E.k == O_ADR) {
		add_ax(E.v);
		push_ax(l);
	}
}
static void assign(void) {
	struct opnd l;
	target(&l);
	need(T_ASSIGN, 7);
	expr();
	conform(l.t);
	if (error) { return; }
	store(&l);
}
static struct sym* a_variable(u8 n) {   /* reads one: E;  mistake n if it is something else */
	struct sym* s;
	if (tok != T_ID) { err(41); return 0; }
	s = known();
	if (!s) { return 0; }
	if (s->kind != S_VAR && s->kind != S_REF && s->kind != S_FIELD) { err(n); return 0; }
	next();
	variable(s);
	return s;
}
static void a_string(void) {            /* a string variable */
	a_variable(41);
	if (error) { return; }
	if (cls(E.t) != K_STRING) { err(34); }
}
static void comma(void) { need(T_COMMA, 3); }
static void close(void) { need(T_RPAR, 5); }

/* ---- write and str ---- */
static u8 to_text;
static void out(u16 routine) {
	if (to_text) { jsr(RT_STRBEGIN); }
	jsr(routine);
}
static void item(void) {
	struct opnd l;
	u8 k, tmp, wide;
	if (tok == T_STR && !to_text) {         /* the most common: its letters behind the call */
		u8 i, n;
		n = tstr[0];
		next();
		if ((tok == T_COMMA || tok == T_RPAR) && n != 1) {
			jsr(RT_WLIT);
			b1(n);
			for (i = 0; i != n; ) {
				i++;
				b1(tstr[i]);
			}
			return;
		}
		rest_of_text();
	} else {
		expr();
	}
	if (error) { return; }
	k = cls(E.t);
	if (k == K_RECORD || (k == K_ARRAY && cls(types[E.t].base) != K_CHAR)) { err(62); return; }
	if (to_text && !is_number(E.t)) { err(26); return; }
	if (k == K_ENUM || k == K_SET || k == K_PTR) { err(66); return; }
	wide = tok == T_COLON;
	if (tok == T_ASSIGN) { err(41); return; }       /* (":=" is read as a width and "=") */
	if (k == K_STRING || k == K_ARRAY) {
		string_address();
		tmp = E.tmp;
		if (!wide) {
			drop(tmp);
			jsr(RT_WSTR);
			return;
		}
		push_ax(&l);
		next();
		whole(23);
		pair(&l, RT_R);
		drop(tmp);
		jsr(RT_WSTRW);
		return;
	}
	load();
	if (k == K_REAL) {
		jsr(RT_FPUSH);
		if (!wide) {
			const_to(RT_L, 18);
			ax_const(0xffff);
			out(RT_WREAL);
			return;
		}
		next();
		whole(23);
		load();
		if (tok == T_COLON) {
			push_ax(&l);
			next();
			whole(23);
			pair(&l, RT_L);
		} else {
			ax_to(RT_L);
			ax_const(0xffff);
		}
		out(RT_WREAL);
		return;
	}
	if (!wide) {
		out(k == K_INT ? RT_WINT : k == K_CHAR ? RT_WCHR : RT_WBOOL);
		return;
	}
	push_ax(&l);
	next();
	whole(23);
	pair(&l, RT_R);
	out(k == K_INT ? RT_WINTW : k == K_CHAR ? RT_WCHRW : RT_WBOOLW);
}

/* the word in hand is a device: read over it.  Its number + 1, or 0 */
static u8 device(void) {
	struct sym* s;
	if (tok != T_ID) { return 0; }
	s = tsym;
	if (!s) { return 0; }
	if (s->kind != S_DEV) { return 0; }
	next();
	if (tok == T_COMMA) { next(); } else if (tok != T_RPAR) { err(3); }
	return (u8) (s->val + 1);
}

static void read_items(u8 end) {
	struct opnd l;
	u8 k, dev = D_CON + 1, d;
	u8 any = 0;
	if (tok == T_LPAR) {
		next();
		d = device();
		if (d) { dev = d; }
		any = !d || tok != T_RPAR;
		if (!any) { next(); }
	}
	if (dev == D_CON + 1) {
		jsr(RT_RDLINE);
		if (end) { jsr(RT_NL); }
	}
	if (!any) { return; }
	for (;;) {
		a_variable(41);
		if (error) { return; }
		k = cls(E.t);
		if (dev == D_KBD + 1) {
			if (k != K_CHAR) { err(200); return; }
			target(&l);
			jsr(RT_RDKEY);
			set(O_AX, TY_CHAR, 0);
			store(&l);
		} else {
			if (k == K_STRING) {
				address();
				b2(0xa0, (u8) (types[E.t].hi));
				b2(0x84, RT_L);
				jsr(RT_RDSTR);
			} else {
				d = types[E.t].size == 1;
				if (k != K_INT && k != K_CHAR && k != K_REAL) { err(66); return; }
				address();
				jsr(k == K_REAL ? RT_RDREAL : k == K_CHAR ? RT_RDCHR : d ? RT_RDBYTE : RT_RDINT);
			}
		}
		if (tok != T_COMMA) { break; }
		next();
	}
	close();
}

/* ---- the built-in procedures ---- */
static void standard(u8 which) {
	struct opnd l, l2;
	u8 k, tmp;
	u16 size;

	switch (which) {
	case P_WRITE:
	case P_WRITELN:
		if (tok == T_LPAR) {
			next();
			k = device();
			if (!(k && tok == T_RPAR)) {
				for (;;) {
					item();
					if (tok != T_COMMA) { break; }
					next();
				}
			}
			close();
		}
		if (which == P_WRITELN) { jsr(RT_NL); }
		return;
	case P_READ: read_items(0); return;
	case P_READLN: read_items(1); return;
	case P_HALT: b3(0x4c, RT_HALT); return;
	case P_EXIT: chain(&exits); return;
	case P_RANDOMIZE: jsr(RT_RANDOMIZE); return;
	case P_CLRSCR: jsr(RT_P_CLRSCR); return;
	case P_CLREOL: jsr(RT_P_CLREOL); return;
	case P_LOWVIDEO:
	case P_NORMVIDEO: return;
	case P_NOTYET: err(200); return;
	}
	if (which >= P_FUNCTIONS) { err(41); return; }
	need(T_LPAR, 4);
	if (error) { return; }
	switch (which) {
	case P_STR:
		to_text = 1;
		item();
		to_text = 0;
		comma();
		a_string();
		if (error) { return; }
		k = (u8) (types[E.t].hi);
		address();
		ax_to(RT_R);
		b2(0xa9, k);
		b2(0x85, RT_L);
		jsr(RT_STREND);
		break;
	case P_VAL:
		expr();
		if (error) { return; }
		if (cls(E.t) != K_STRING && cls(E.t) != K_CHAR) { err(33); return; }
		string_address();
		tmp = E.tmp;
		push_ax(&l);
		comma();
		a_variable(27);
		if (error) { return; }
		k = (u8) (types[E.t].size);
		if (!is_number(E.t) || k == 1) { err(27); return; }
		address();
		push_ax(&l);
		comma();
		a_variable(24);
		if (error) { return; }
		if (cls(E.t) != K_INT || types[E.t].size != 2) { err(24); return; }
		address();
		pull_to(RT_L);
		pull_to(RT_R);
		drop(tmp);
		jsr(k == 2 ? RT_VALINT : RT_VALREAL);
		break;
	case P_DELETE:
		a_string();
		address();
		push_ax(&l);
		comma();
		whole(23);
		load();
		push_ax(&l2);
		comma();
		whole(23);
		pair(&l2, RT_R);
		pull_to(RT_L);
		jsr(RT_SDELETE);
		break;
	case P_INSERT:
		expr();
		if (error) { return; }
		if (cls(E.t) != K_STRING && cls(E.t) != K_CHAR) { err(33); return; }
		string_address();
		tmp = E.tmp;
		push_ax(&l);
		comma();
		a_string();
		if (error) { return; }
		k = (u8) (types[E.t].hi);
		address();
		push_ax(&l2);
		comma();
		whole(23);
		pair(&l2, RT_R);
		pull_to(RT_L);
		b2(0xa0, k);
		b2(0x84, RT_T);
		jsr(RT_SINSERT);
		drop(tmp);
		break;
	case P_NEW:
	case P_MARK:
		a_variable(28);
		if (error) { return; }
		if (cls(E.t) != K_PTR) { err(28); return; }
		target(&l);
		if (which == P_NEW) {
			ax_const(types[types[l.t].base].size);
			jsr(RT_NEW);
		} else {
			jsr(RT_MARK);
		}
		set(O_AX, l.t, 0);
		store(&l);
		break;
	case P_DISPOSE:
	case P_RELEASE:
		expr();
		if (error) { return; }
		if (cls(E.t) != K_PTR) { err(28); return; }
		size = types[types[E.t].base].size;
		load();
		if (which == P_DISPOSE) {
			const_to(RT_R, size);
			jsr(RT_DISPOSE);
		} else {
			jsr(RT_RELEASE);
		}
		break;
	case P_FILLCHAR:
	case P_MOVE:
		a_variable(41);
		if (error) { return; }
		address();
		push_ax(&l);
		comma();
		if (which == P_MOVE) {
			a_variable(41);
			if (error) { return; }
			address();
		} else {
			whole(23);
			load();
		}
		push_ax(&l2);
		comma();
		if (which == P_MOVE) {
			whole(23);
		} else {
			expr();
			if (cls(E.t) != K_INT && cls(E.t) != K_CHAR) { err(31); }
		}
		pair(&l2, RT_L);
		pull_to(RT_R);
		jsr(which == P_MOVE ? RT_MOVE : RT_FILLCHAR);
		break;
	case P_DELAY:
		whole(23);
		load();
		jsr(RT_P_DELAY);
		break;
	case P_GOTOXY:
		whole(23);
		load();
		push_ax(&l);
		comma();
		whole(23);
		pair(&l, RT_R);
		jsr(RT_P_GOTOXY);
		break;
	}
	close();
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
	next();
	condition();
	end = jump_false();
	need(T_DO, 13);
	statement();
	tick();
	b3(0x4c, top);
	patch(end, here);
}

static void repeat_(void) {
	u16 top = here, end;
	next();
	for (;;) {
		statement();
		if (tok != T_SEMI) { break; }
		next();
	}
	need(T_UNTIL, 1);
	tick();
	condition();
	end = jump_false();
	patch(end, top);
}

/* a variable once more, whose address was put into a hidden one if it had to be computed */
static void again(struct opnd* v) {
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
static void keep_address(struct opnd* v) {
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

static void for_(void) {
	struct opnd v, l, h;
	struct sym* s;
	u8 down, one;
	u16 none, top, end;

	next();
	if (tok != T_ID) { err(41); return; }
	s = known();
	if (!s) { return; }
	if (s->kind != S_VAR && s->kind != S_REF) { err(s->kind == S_FIELD ? 30 : 41); return; }
	next();
	if (tok == T_LBRA || tok == T_DOT || tok == T_CARET) { err(30); return; }
	variable(s);
	if (cls(E.t) < K_INT || cls(E.t) > K_ENUM) { err(30); return; }
	one = types[E.t].size == 1;
	keep_address(&v);
	need(T_ASSIGN, 7);
	expr();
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
	jsr(down ? RT_FORDOWN : RT_FORUP);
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
	statement();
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
			if (host(constant()) != host(t)) { err(46); }
			if (error) { return; }
			lo = (u16) tval;
			next();
			n = 1;
			if (tok == T_RANGE) {
				next();
				if (host(constant()) != host(t)) { err(46); }
				n = (u16) ((u16) tval - lo + 1);
				if (tval < (i16) lo) { n = 0; }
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

void number_name(void) {                /* the number in hand as a name, for labels */
	u16 v = (u16) tval;
	u8 n = 5, i;
	for (i = 5; i; ) {
		i--;
		tname[i] = (char) ('0' + (u8) (v % 10));
		v /= 10;
	}
	tname_len = n;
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
			next();
			standard((u8) s->val);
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
	case T_SEMI:
	case T_END:
	case T_UNTIL: break;
	default: err(tok == T_EOF ? 91 : 41);
	}
	deep -= 4;
}

void compound(void) {                   /* begin ... end */
	next();
	for (;;) {
		statement();
		if (tok != T_SEMI) { break; }
		next();
	}
	need(T_END, 1);
}
void statements_begin(void) {
	with_n = 0;
	to_text = 0;
	exits = 0;
	open_labels = 0;
}
