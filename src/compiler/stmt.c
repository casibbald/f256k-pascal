/* stmt.c: statements. */
#include "expr.h"
#include "rare.h"
#include "stmt.h"

u16 exits;                              /* the jumps of exit, which wait for the end */
u8 open_labels;

static void tick(void) {                /* each loop: now and then, was RUN/STOP pressed? */
#ifndef PARTS
	if (bare) { return; }
#endif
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
	if (open_array(E.t)) { err(62); }
	if (read_only) { err(213); }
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
	value_for(l.t);
	if (error) { return; }
	store(&l);
}
/* ---- loops, and out of them ---- */
u16 breaks, continues;           /* the jumps of the innermost one that wait */
u8 loops;                        /* how many there are around this place */
struct around { u16 breaks, continues; u8 tries; };
u8 loop_tries;                   /* and how many try were open where it begins */

static void loop_in(struct around* a) {
	a->breaks = breaks;
	a->continues = continues;
	a->tries = loop_tries;
	loop_tries = tries;
	breaks = 0;
	continues = 0;
	loops++;
}
static void loop_out(struct around* a) {        /* here is where break leads to */
	chain_here(breaks);
	breaks = a->breaks;
	continues = a->continues;
	loop_tries = a->tries;
	loops--;
}

/* ---- the statements ---- */
static void if_(void) {
	u16 no, end;
	next();
	condition();
	need(T_THEN, 17);
	if (table_job_at(JOB_AT_ONCE, 0)) {
		if (tok == T_ELSE) {
			next();
			statement();
		}
		return;
	}
	no = jump_false();
	if (tok != T_ELSE) { statement(); }
	if (tok == T_ELSE) {
		next();
		end = jump(0);
		chain_here(no);
		statement();
		land(end, here);
	} else {
		chain_here(no);
	}
}

static void while_(void) {
	u16 top = label(), end;
	struct around a;
	next();
	condition();
	end = jump_false();
	need(T_DO, 13);
	loop_in(&a);
	statement();
	chain_here(continues);
	tick();
	jump_back(top);
	chain_here(end);
	loop_out(&a);
}

static void repeat_(void) {
	u16 top = label(), end, names = names_top();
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
	if (E.k == O_COND && here - top < 124) {
		b2(E.v ^ 0x20, (u8) (0xfe - (u8) (here - top)));
	} else {
		end = jump_false();
		chain_to(end, top);
	}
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
	struct opnd p, n, l, all;               /* where the next one is, and how many are left;  all: in the large heap, and p is its number */
	struct around a;
	struct sym* other;
	u8 t, k, off = 0, large;
	u16 top, end, size;
	next();
	if (tok != T_ID) { err(206); return; }
	other = known();
	if (!other) { return; }
	if (other->kind == S_PROC) { factor(); } else { a_variable(206); }
	if (error) { return; }
	need(T_DO, 13);
	t = E.t;
	k = cls(t);
	large = counted(t);
	if (large) {
		hidden(&all, t);
		store(&all);
		set(O_CONST, TY_INT, 0);
	} else {
		if (k == K_STRING) { off = 1; }
		if ((!off && k != K_ARRAY) || E.k > O_ADR) { err(206); return; }
		address();
		set(O_AX, TY_NIL, 0);
	}
	hidden(&p, TY_NIL);
	store(&p);
	if (large) {
		copy_opnd(&E, &all);
		large_words_at(JOB_FUNCTION, P_LENGTH);
		E.t = TY_WORD;
	} else if (off) {
		copy_opnd(&E, &p);
		load();
		set(O_ADR, TY_BYTE, 0);
	} else if (open_array(t)) {
		open_high();
		load();
		add_ax(1);
		E.t = TY_WORD;
	} else {
		k = types[t].index;
		set(O_CONST, TY_WORD, (u16) (types[k].hi - types[k].lo + 1));
	}
	hidden(&n, TY_WORD);
	store(&n);
	t = t == TY_ANSI ? TY_CHAR : types[t].base;
	size = large ? 1 : types[t].size;
	if (s) {
		hidden(v, whole_type(t));
		s->kind = S_VAR;
		s->type = v->t;
		s->val = v->v;
	}
	top = label();
	copy_opnd(&E, &n);
	load();
	b2(0x86, RT_L);
	b2(0x05, RT_L);
	end = jump(0xf0);
	again(v);
	target(&l);
	if (large) {
		copy_opnd(&E, &all);
		load();
		ax_to(RT_R);
		copy_opnd(&E, &p);
		load();
		large_job_at(JOB_NEXT_ONE, all.t == TY_ANSI ? 0 : t);
	} else {
		copy_opnd(&E, &p);
		load();
		set(O_ADR, t, off);
	}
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
	jump_back(top);
	land(end, here);
	loop_out(&a);
	names_drop(names, 0);
}

/* two bytes in the zero page (or one) to the variable v; 0: that needs P2 */
static u8 zp_to(struct opnd* v, u8 zp, u8 one) {
	u8 f = fp_of(v->lev);
	if (v->k == O_GLOB) {
		b2(0xa4, zp);
		b3(0x8c, v->v);
		b2(0xa4, zp + 1);
		b3(0x8c, v->v + 1);
		return 1;
	}
	if (v->k != O_LOC || v->v > 253) { return 0; }
	b2(0xa0, (u8) v->v);
	b2(0xa5, zp);
	b2(0x91, f);
	if (!one) {
		b1(0xc8);
		b2(0xa5, zp + 1);
		b2(0x91, f);
	}
	return 1;
}
static u8 never;
ENTRY static u16 how_often(u16 a, u16 b, u8 t) {        /* from a to b, less one; never: b is below a */
	u16 n = (u16) (b - a);
	if (t != TY_WORD) {                     /* (compared without a sign: that is what oscar64 gets right) */
		a ^= 0x8000;
		b ^= 0x8000;
	}
	never = b < a;
	return n;
}
static void for_(void) {
	struct opnd v, l, h;
	struct wide_for w;
	struct sym* s;
	struct around a;
	u8 down, one;
	u16 none, top, end, n, names = names_top();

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
	if (!IS_VARIABLE(s->kind) || s->kind == S_FIELD) { err(s->kind == S_FIELD ? 30 : 41); return; }
	next();
	if (tok == T_LBRA || tok == T_DOT || tok == T_CARET) { err(30); return; }
	variable(s);
	if (read_only) { err(213); return; }
	if (tok == T_IN) {
		keep_address(&v);
		for_in(&v, 0, names);
		return;
	}
	if (cls(E.t) == K_LONG) {
		keep_address(&w.v);
		need(T_ASSIGN, 7);
		for_wide(&w);
		if (error) { return; }
		need(T_DO, 13);
		loop_in(&a);
		statement();
		chain_here(continues);
		tick();
		end_wide(&w);
		loop_out(&a);
		names_drop(names, 0);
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
	if (l.k == O_CONST && E.k == O_CONST && v.k != O_ADR) {         /* it is known now how often */
		if (down) { n = how_often(E.v, l.v, v.t); } else { n = how_often(l.v, E.v, v.t); }
		none = never ? jump(0) : 0;
		set(O_CONST, v.t, l.v);
		store(&v);
		hidden(&h, n < 256 && (level == 1 || local_n < 255) ? TY_BYTE : TY_INT);
		set(O_CONST, h.t, n);
		store(&h);
	} else {
		if (E.k == O_CONST) {
			const_to(RT_R, E.v);
		} else {
			load();
			ax_to(RT_R);
		}
		if (l.k == O_CONST) {
			ax_const(l.v);
		} else {
			b1(0x68);
			b1(0xfa);
		}
		if (v.t == TY_WORD) { jsr(down ? RT_UFORDOWN : RT_UFORUP); } else { jsr(down ? RT_FORDOWN : RT_FORUP); }
		none = jump(0x90);
		if (v.k == O_GLOB) {
			b3(0x8d, v.v);
			if (!one) { b3(0x8e, v.v + 1); }
		} else if (!zp_to(&v, RT_L, one)) {
			to_p2(&v);
			jsr(one ? RT_PUT1 : RT_PUT2);
		}
		hidden(&h, TY_INT);
		if (!zp_to(&h, RT_R, 0)) {
			to_p2(&h);
			jsr(RT_PUTR);
		}
	}
	top = label();
	need(T_DO, 13);
	loop_in(&a);
	statement();
	chain_here(continues);
	tick();
	n = types[h.t].size;
	if (h.k == O_GLOB) {
		b3(0xad, h.v);
		if (n == 2) {
			b2(0xd0, 8);
			b3(0xad, h.v + 1);
			b2(0xf0, 0);
			end = here;
			b3(0xce, h.v + 1);
		} else {
			b2(0xf0, 0);
			end = here;
		}
		b3(0xce, h.v);
	} else if (n == 1 && h.v < 255) {
		n = fp_of(h.lev);
		ldy((u8) h.v);
		b2(0xb1, (u8) n);
		b2(0xf0, 0);
		end = here;
		b1(0x3a);
		b2(0x91, (u8) n);
	} else {
		to_p2(&h);
		jsr(RT_COUNT);
		b2(0xf0, 0);
		end = here;
	}
	if (v.k == O_LOC && v.v < 254 && (one || !down)) {
		n = fp_of(v.lev);
		ldy((u8) v.v);
		b2(0xb1, (u8) n);
		b1(down ? 0x3a : 0x1a);
		b2(0x91, (u8) n);
		if (!one) {
			b2(0xd0, 6);
			b1(0xc8);
			b2(0xb1, (u8) n);
			b1(0x1a);
			b2(0x91, (u8) n);
		}
	} else if (to_p2(&v)) {
		jsr(down ? (one ? RT_DEC1 : RT_DEC2) : (one ? RT_INC1 : RT_INC2));
	} else { one_more_or_less(v.v, one ? 1 : 2, down); }
	jump_back(top);
	if (!error) { code_put((u16) (end - 1), (u8) (here - end)); }
	label();
	if (none) { land(none, here); }
	loop_out(&a);
	names_drop(names, 0);
}

static void case_value(u8 t) {
	u8 c = constant();
	if (host(c) != host(t)) { err(46); }
	if (c == TY_WORD && t != TY_WORD) { err(56); }
}
static void case_(void) {
	u8 t, one, k, when;
	u16 body, no = 0, ends = 0, lo, n;
	next();
	expr();
	if (error) { return; }
	t = E.t;
	if (cls(t) == K_STRING) { err(46); return; }
	if (cls(t) < K_INT || cls(t) > K_ENUM) { err(31); return; }
	one = types[t].size == 1 && types[t].lo >= 0;
	load();
	if (one) {
		low_only();
		b2(0x85, RT_L);
	} else { ax_to(RT_L); }                 /* AX has it whenever a new label is tried; L too, but only until then */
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
				when = 0xf0;
			} else if (one && lo < 256 && n < 256 && lo + n <= 256) {
				b1(0x38);
				b2(0xe9, (u8) lo);
				b2(0xc9, (u8) n);
				b2(0xa5, RT_L);
				when = 0x90;
			} else {
				if (one) { b2(0xa2, 0); }
				b1(0x38);
				b2(0xe9, (u8) lo);
				b1(0xa8);
				b1(0x8a);
				b2(0xe9, (u8) (lo >> 8));
				b2(0xc0, (u8) n);
				b2(0xe9, (u8) (n >> 8));
				b2(0xa5, RT_L);
				when = 0x90;
			}
			chain(when, &body);
			if (tok != T_COMMA) { break; }
			next();
		}
		no = jump(0);
		need(T_COLON, 3);
		chain_here(body);
		if (tok != T_ELSE) { statement(); }
		chain(0, &ends);
		land(no, here);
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
	u8 before = with_n, k;
	for (;;) {
		next();
		a_variable(29);
		if (error) { return; }
		if (is_class(E.t)) {
			load();
			k = types[E.t].base;
			set(O_ADR, k, 0);
			read_only = 0;
		}
		if (cls(E.t) != K_RECORD) { err(29); return; }
		if (with_n == MOST_WITH) { err(97); return; }
		withs_fixed[with_n] = read_only;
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
	if (tries) { err(219); }
	if (s->flag & F_PLACED) {
		tick();
		b3(0x4c, s->val);
	} else {
		if (!s->ext) { open_labels++; }
		chain(0, &s->ext);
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
	s->val = label();
	s->flag |= F_PLACED;
	need(T_COLON, 2);
}

/* ---- something out of an array: a piece of expressions, here because there is room ---- */
ENTRY void index_into_(i16 lo, i16 hi, u16 size, u8 element) {  /* E [ expression ] */
	struct opnd l;
	u16 off, n;
	u8 in = cls(E.t) == K_STRING ? TY_INT : types[E.t].index, checks, low;
	u8 open_ = open_array(E.t), high_lev = open_lev;
	u16 high_at = open_at;

	if (open_) { lo = 0; }
	if (E.k == O_IDX) { address(); }
	off = E.v;
	copy_opnd(&l, &E);
	if (l.k == O_ADR) { push_ax(&l); }
	deeper(8);
	expr();
	deep -= 8;
	if (in == TY_INT && element == TY_CHAR && size == 1 && !lo && cls(E.t) != K_INT && cls(E.t) != K_LONG) { err(23); }
	checks = opt_range;                     /* (an index too large is a mistake of its own) */
	opt_range = 0;
	if (E.t == TY_WORD && lo == -32767 - 1) { E.t = TY_INT; }       /* mem[] */
	conform(in);
	opt_range = checks;
	if (E.k == O_CONST && !open_) {
		if ((i16) E.v >= lo && (i16) E.v <= hi && (l.k != O_HW || l.v == here)) {
			off += (u16) ((u16) (E.v - (u16) lo) * size);
			if (l.k == O_HW) {
				here -= 2;
				l.k = O_ADR;
			}
			copy_opnd(&E, &l);
			E.t = element;
			E.v = off;
			return;
		}
	}
	load();
	n = (u16) ((u16) hi - (u16) lo + 1);
	low = 0;
	if (!n) {                               /* mem[..] */
		set(O_ADR, element, (u16) (off - (u16) lo));
		return;
	}
	low = x_is_zero() && (u16) lo < 256 && hi < 256;                /* the index is not above 255 */
	if (!open_ && (opt_index || low) && (size == 1 || size == 2) && plain(element) && n && n <= (u16) (size == 1 ? 256 : 128)
		&& (l.k == O_GLOB || (l.k == O_LOC && off + n * size <= 256))) {
		if (low) { low_only(); }
		if (lo) {                       /* few enough: the place fits into Y */
			b1(0x38);
			b2(0xe9, (u8) lo);
		}
		b1(0xa8);
		if (!low) {
			b1(0x8a);
			if (lo) { b2(0xe9, (u8) ((u16) lo >> 8)); }
		}
		if (!opt_index) {
			low = 1;
			n = 256;
		}
		if (n == 256) {
			if (!low) { b2(0xf0, 3); }
		} else {
			if (!low) { b2(0xd0, 4); }
			b2(0xc0, (u8) n);
			b2(0x90, 3);
		}
		if (n != 256 || !low) { jsr(RT_ERR90); }
		if (l.k == O_LOC || size == 2) {
			b1(0x98);
			if (size == 2) { b1(0x0a); }
			if (l.k == O_LOC && off) {
				b1(0x18);
				b2(0x69, (u8) off);
			}
			b1(0xa8);
		}
		set(O_IDX, element, l.k == O_LOC ? 0 : off);
		E.lev = l.k == O_LOC ? l.lev : 0;
		return;
	}
	if (open_ && opt_index) {               /* how many there are is only known when it runs */
		jsr(RT_OPENIX);
		b1(fp_of(high_lev));
		w2(high_at);
	}
	if ((open_ || !opt_index) && (size == 1 || size == 2)) {   /* nobody looks whether it is there: so it is only added */
		if (size == 2) {
			one_bit(0);
			lo *= 2;
		}
		off -= (u16) lo;
	} else {
	jsr(l.k == O_GLOB ? RT_INDEXB : RT_INDEX);
	w2((u16) lo);
	w2(opt_index && !open_ ? n : 0xffff);
	w2(size);
	if (l.k == O_GLOB) {
		w2(off);
		off = 0;
	}
	}
	if (l.k == O_FAR) {
		n = array_job_at(JOB_STEP, l.lev);
		set(O_FAR, element, off);
		E.lev = (u8) n;
		return;
	}
	if (l.k == O_HW) { jsr(RT_ADDHW); }
	if (l.k == O_LOC) {
		n = fp_of(l.lev);
		b1(0x18);
		b2(0x65, (u8) n);
		b1(0xa8);
		b1(0x8a);
		b2(0x65, (u8) (n + 1));
		b1(0xaa);
		b1(0x98);
	}
	set(O_ADR, element, off);
}

void statement(void) {
	struct sym* s = 0;
	u8 serial = far_serial;
	fresh = 0;
	if (error) { return; }
	deeper(4);
	if (error) { return; }
	far_serial++;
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
		case S_CVAL:
		case S_CREF:
		case S_FIELD:
		case S_PROP:
			next();
			variable(s);
			if (called) {
				if (E.t) { err(7); }
				break;
			}
			if (a_heading(E.t) && tok != T_ASSIGN) {
				if (gives_back(E.t)) { err(7); break; }
				call_value();
				break;
			}
			assign();
			break;
		case S_PROC:
			if (is_class(s->type) && !(s->flag & F_OPEN)) { goto object; }  /* make(3).speak */
			next();
			if (s->type && tok == T_ASSIGN) {
				if (s->lev >= level || !(s->flag & F_OPEN)) { err(41); break; }
				read_only = 0;
				set(O_LOC, s->type, s->ext);
				E.lev = (u8) (s->lev + 1);
				assign();
			} else {
				if (s->type) { err(s->flag & F_OPEN ? 7 : 41); break; }
				call_known(s);
			}
			break;
		case S_STD:
			if (s->val == P_BREAK || s->val == P_CONTINUE) {
				if (!loops) { err(203); break; }
				leave_tries((u8) (tries - loop_tries));
				chain(0, s->val == P_BREAK ? &breaks : &continues);
				next();
				break;
			}
			next();
			deeper(4);
			do_standard((u8) s->val);
			deep -= 4;
			break;
		case S_TYPE:
		object:
			if (do_job(JOB_OBJECT_FIRST)) { assign(); }
			break;
		case S_WORD:
			if (word == W_ASM) {
				do_job(JOB_ASSEMBLY);
				break;
			}
			if (word == W_EXCEPT || word == W_FINALLY) { break; }
			if (word == W_TRY) {
				do_job(JOB_TRY_BLOCK);
				break;
			}
			if (word == W_RAISE) {
				do_job(JOB_RAISE);
				break;
			}
			if (word == W_INHERITED) {
				do_job(JOB_INHERITED);
				if (E.t) { err(7); }
				break;
			}
			/* fall through */
		default: err(41);
		}
		break;
	case T_LPAR: goto object;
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
	far_serial = serial;
	if (large_used && !error) { array_job_at(JOB_FAR_END, serial); }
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
	loop_tries = 0;
	do_job(JOB_CLASS_BEGIN);
}
