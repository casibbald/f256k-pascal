/* words.c: what belongs to large.c and arrays.c and reads on in the program: E [ expression ], and the built-in functions and procedures for texts of any length and
 * for arrays that can grow. */
#include "expr.h"
#include "decl.h"
#include "rare.h"

static struct opnd reading;
static void w_owns(u8 which) {
	if (which) {
		b2(0xa0, which);
		b2(0x84, RT_L);
	} else { b2(0x64, RT_L); }
}
static void w_pull(void) { b2(0x68, 0xfa); }
static u8 w_in_hand(void) {
	u8 m = E.k == O_AX && E.tmp;
	load();
	return m;
}
static void at_hand(struct opnd* v) {   /* the text or array E, to be asked for again */
	if (E.k > O_IDX && E.k != O_FAR) {
		hidden(v, E.t);
		store(v);
	} else { keep_address(v); }
}
static void things(void) {              /* E [ expression, ... ], of an array that can grow */
	struct opnd v, i;
	do {
		at_hand(&v);
		next();
		whole(23);
		if (error) { return; }
		if (v.t == TY_UNI) {            /* a letter, from 1 on; and what one changes is one's own */
			load();
			add_ax(0xffff);
			push_ax(&i);
			need(T_RBRA, 9);
			if (tok == T_ASSIGN) {
				again(&v);
				if (E.k == O_FAR) {
					array_job_at(JOB_BORROW, 1);
					copy_opnd(&v, &E);
				}
				address();
				ax_to(RT_R);
				big(RT_H_OWN);
			}
			again(&v);
			load();
			ax_to(RT_R);
			w_pull();
			array_job_at(JOB_THING, TY_WIDE);
			if (tok != T_ASSIGN) { load(); }
			return;
		}
		if (E.k == O_CONST || E.k == O_GLOB || E.k == O_LOC) {
			copy_opnd(&i, &E);
			again(&v);
			load();
			ax_to(RT_R);
			copy_opnd(&E, &i);
			load();
		} else {
			load();
			push_ax(&i);
			again(&v);
			load();
			ax_to(RT_R);
			w_pull();
		}
		array_job_at(JOB_THING, types[v.t].base);
	} while (tok == T_COMMA && cls(E.t) == K_DYN && !error);
	need(T_RBRA, 9);
}
static void lg_letter(u8 fixed) {
	struct opnd v, i;
	at_hand(&v);
	next();
	whole(23);
	load();
	push_ax(&i);
	need(T_RBRA, 9);
	if (tok == T_ASSIGN) {
		if (fixed) { err(213); }
		next();
		value_for(TY_CHAR);
		if (error) { return; }
		load();
		low_only();
		b1(0x48);
		again(&v);
		if (E.k == O_FAR) { array_job_at(JOB_BORROW, 1); }
		address();
		ax_to(RT_R);
		b1(0x68);
		b2(0x85, RT_L);
		w_pull();
		big(RT_H_SETC);
		set(O_AX, TY_NONE, 0);
		return;
	}
	again(&v);
	load();
	ax_to(RT_R);
	w_pull();
	big(RT_H_CHAR);
	set(O_AX, TY_CHAR, 0);
}

/* ---- the built-in functions and procedures ---- */
static void lg_comma(void) { need(T_COMMA, 3); }
static void number_in_ax(void) {
	whole(23);
	load();
}
static u8 of_texts(u8 which) {          /* the first one is E;  0: that is not for us */
	struct opnd l, i;
	u8 t;
	if (which == P_POS) {
		if (!letters(E.t)) { err(33); return 1; }
		if (counted(E.t)) {
			large_job(JOB_WAITS, 0, &l);
		} else {
			string_address();
			l.tmp = E.tmp;
			push_ax(&l);
			l.t = TY_STR;
		}
		lg_comma();
		expr();
		if (error) { return 1; }
		if (!letters(E.t)) { err(33); return 1; }
		if (counted(l.t) || counted(E.t)) {
			t = l.t == TY_UNI || E.t == TY_UNI;
			large_job(JOB_BOTH, 0, &l);
			big(t ? RT_H_UPOS : RT_H_POS);
		} else {
			string_address();
			pull_to(RT_R);
			drop(E.tmp);
			drop(l.tmp);
			jsr(RT_SPOS);
		}
		set(O_AX, TY_INT, 0);
		return 1;
	}
	if (!counted(E.t)) { return 0; }
	t = E.t;
	if (which == P_LENGTH || which == P_HIGH) {
		w_owns(w_in_hand());
		big(t == TY_ANSI ? RT_H_LEN : RT_H_ALEN);
		if (which == P_HIGH && t != TY_UNI) { add_ax(0xffff); }
		set(O_AX, TY_INT, 0);
		return 1;
	}
	if (which == P_COPY) {
		large_job(JOB_WAITS, 0, &l);
		if (t != TY_ANSI && tok == T_RPAR) {    /* all of it */
			const_to(RT_L, 0);
			ax_const(32767);
		} else {
			lg_comma();
			number_in_ax();
			if (t == TY_UNI) { add_ax(0xffff); }
			push_ax(&i);
			lg_comma();
			number_in_ax();
			pull_to(RT_L);
		}
		pull_to(RT_R);
		big(t == TY_ANSI ? RT_H_COPY : RT_H_SLICE);
		set(O_AX, t, 0);
		E.tmp = 1;
		return 1;
	}
	return 0;
}
static void delete_(void) {             /* E: the variable */
	struct opnd l, i;
	target(&l);
	lg_comma();
	number_in_ax();
	if (l.t == TY_UNI) { add_ax(0xffff); }
	push_ax(&i);
	lg_comma();
	number_in_ax();
	pull_to(RT_L);
	variable_to(RT_R, &l);
	big(l.t == TY_ANSI ? RT_H_DEL : RT_H_DELA);
}
static void insert_(struct opnd* l) {   /* l: what;  E: the variable it goes into */
	struct opnd v;
	target(&v);
	lg_comma();
	number_in_ax();
	ax_to(RT_T);
	variable_to(RT_R, &v);
	w_pull();
	if (l->t == TY_UNI) {
		w_owns(1);
		big(RT_H_U2A);
	} else if (l->t != TY_ANSI) {
		big(RT_H_STR);
		drop(l->tmp);
	}
	ax_to(RT_L);
	b2(0xa5, RT_T);
	b2(0xa6, RT_T + 1);
	big(RT_H_INS);
}
static void resize(u8 t) {              /* the array at R, a t, has AX things from now on */
	u8 e = types[t].base;
	u16 size = types[e].size;
	table_at = 0;
	if (table_job_at(JOB_HAS, e)) { table_job_at(JOB_TABLE, e); }
	const_to(RT_T, table_at);
	const_to(RT_L, size);
	big(RT_H_ASET);
}
/* ---- push, pop and insert for arrays ----  d: the array's variable, as keep_address leaves it */
static u8 an_array(struct opnd* d) {    /* reads one that will change;  what is in it, 0: it is none */
	a_variable(41);
	if (read_only) { err(213); }
	if (error) { return 0; }
	if (cls(E.t) != K_DYN) { err(34); return 0; }
	if (E.k == O_FAR) { array_job_at(JOB_BORROW, 1); }
	keep_address(d);
	return types[d->t].base;
}
static void array_to_r(struct opnd* d) {
	again(d);
	load();
	ax_to(RT_R);
}
static void how_many(struct opnd* d, u16 more) {
	again(d);
	load();
	w_owns(0);
	big(RT_H_ALEN);
	add_ax(more);
}
static void has_now(struct opnd* d) {   /* AX things */
	struct opnd i;
	push_ax(&i);
	again(d);
	address();
	ax_to(RT_R);
	w_pull();
	resize(d->t);
}
static void last_one(struct opnd* d, u8 e) {
	struct opnd i;
	how_many(d, 0xffff);
	push_ax(&i);
	array_to_r(d);
	w_pull();
	array_job_at(JOB_THING, e);
}
static void nothing_in(struct opnd* h) {
	if (!counted(h->t)) { return; }
	ax_const(0);
	variable_to(RT_R, h);
	big(RT_H_SET);
}
static void push_(void) {
	struct opnd d, h, l;
	u8 e = an_array(&d);
	if (!e) { return; }
	lg_comma();
	hidden(&h, e);
	value_for(e);
	if (error) { return; }
	store(&h);
	how_many(&d, 1);
	has_now(&d);
	last_one(&d, e);
	target(&l);
	copy_opnd(&E, &h);
	store(&l);
	nothing_in(&h);
	need(T_RPAR, 5);
}
static void pop_(void) {
	struct opnd d, h;
	u8 e;
	need(T_LPAR, 4);
	e = an_array(&d);
	if (!e) { return; }
	if (!counted(e)) { hidden(&h, e); }
	last_one(&d, e);
	if (counted(e)) {               /* it is nobody's then */
		load();
		big(RT_H_DUP);
		push_ax(&h);
	} else { store(&h); }
	how_many(&d, 0xffff);
	has_now(&d);
	need(T_RPAR, 5);
	if (counted(e)) {
		w_pull();
		set(O_AX, e, 0);
		E.tmp = 1;
	} else { copy_opnd(&E, &h); }
}
static void keep_it(struct opnd* l) {   /* E, whatever it is, in a variable l */
	u8 t = E.t, k = cls(t);
	if (t == TY_SET || k == K_FILE || !t) { err(44); return; }
	if (k >= K_INT && k <= K_ENUM && t != TY_WIDE) { t = whole_type(t); }
	hidden(l, t);
	store(l);
}
static void insert_thing(struct opnd* l) {      /* the value l goes into the array E, or the things of the array l */
	struct opnd d, h, one, i;
	u8 t = E.t, e = types[t].base, lent;
	if (E.k == O_FAR) { array_job_at(JOB_BORROW, 1); }
	keep_address(&d);
	if (t == TY_UNI) {
		if (counted(l->t)) {
			w_pull();
			set(O_AX, l->t, 0);
			E.tmp = 1;
		} else if (l->k == O_HW) {
			w_pull();
			set(O_ADR, TY_STR, 0);
			E.tmp = l->tmp;
		} else { copy_opnd(&E, l); }
		conform(TY_UNI);
		if (error) { return; }
		hidden(&one, TY_UNI);
		store(&one);
	} else if (l->t == t) {
		copy_opnd(&one, l);
	} else {
		hidden(&h, e);
		if (l->t == TY_ANSI) {
			w_pull();
			set(O_AX, TY_ANSI, 0);
			E.tmp = 1;
		} else if (l->k == O_HW) {
			w_pull();
			set(O_ADR, TY_STR, 0);
			E.tmp = l->tmp;
		} else { copy_opnd(&E, l); }
		conform(e);
		if (error) { return; }
		store(&h);
		hidden(&one, t);
		ax_const(1);
		has_now(&one);
		last_one(&one, e);
		target(&i);
		copy_opnd(&E, &h);
		lent = array_job_at(JOB_GIVE_BACK, 255);
		store(&i);
		array_job_at(JOB_GIVE_BACK, lent);      /* now, not at the end of the statement: the array moves on */
		nothing_in(&h);
	}
	lg_comma();
	number_in_ax();
	if (t == TY_UNI) { add_ax(0xffff); }
	push_ax(&i);
	copy_opnd(&E, &one);
	load();
	big(RT_H_DUP);
	push_ax(&h);
	again(&d);
	address();
	ax_to(RT_R);
	w_pull();
	ax_to(RT_T);
	w_pull();
	big(RT_H_INSA);
	nothing_in(&one);
}
/* An array for a parameter "array of": it is copied into the program's own memory, and back when that is over (arrays.c) */
static void opened(u8 var) {
	struct opnd h[3];
	u8 t = E.t, e = types[t].base;
	if (var && table_job_at(JOB_HAS, e)) { err(230); return; }
	hidden(&h[0], t);
	hidden(&h[1], TY_NIL);
	hidden(&h[2], TY_WORD);
	store(&h[0]);
	copy_opnd(&E, &h[0]);
	load();
	big(RT_H_BYTES);
	set(O_AX, TY_WORD, 0);
	store(&h[2]);
	copy_opnd(&E, &h[2]);
	load();
	jsr(RT_NEW);
	set(O_AX, TY_NIL, 0);
	store(&h[1]);
	array_to_r(&h[0]);
	copy_opnd(&E, &h[1]);
	load();
	big(RT_H_OUT);
	copy_opnd(&E, &h[1]);
	load();
	jsr(RT_PUSH2);
	how_many(&h[0], 0xffff);
	jsr(RT_PUSH2);
	array_job(JOB_OPENED, var, &h[0]);
}
static void set_length(void) {
	struct opnd l;
	a_variable(41);
	if (read_only) { err(213); }
	if (error) { return; }
	if (!counted(E.t) && cls(E.t) != K_STRING) { err(34); return; }
	if (E.k == O_FAR) { array_job_at(JOB_BORROW, 1); }
	target(&l);
	lg_comma();
	number_in_ax();
	variable_to(RT_R, &l);
	if (cls(l.t) == K_DYN) {
		resize(l.t);
	} else {
		if (l.t == TY_ANSI) { big(RT_H_SLEN); } else { b2(0x92, RT_R); }
	}
	need(T_RPAR, 5);
}
static void read_begins(void) {
	struct opnd l;
	keep_address(&reading);
	again(&reading);
	target(&l);
	ax_const(0);
	variable_to(RT_R, &l);
	big(RT_H_SET);
}
static void read_goes_on(u16 top) {     /* up to 255 letters, until there were less */
	jsr(RT_ROOM);
	b2(0xa5, RT_SP);
	b2(0xa6, RT_SP + 1);
	b2(0xa0, 255);
	b2(0x84, RT_L);
	jsr(RT_RDSTR);
	b2(0xa5, RT_SP);
	b2(0xa6, RT_SP + 1);
	big(RT_H_STR);
	b1(0x48);
	b1(0xda);
	again(&reading);
	address();
	ax_to(RT_R);
	b1(0xfa);
	b1(0x68);
	big(RT_H_APP);
	b1(0x4a);
	b2(0x90, 3);
	b3(0x4c, top);
	label();
}

ENTRY u8 large_words_at_(u8 job, u8 x) {
	struct opnd* l = job_l;
	u8 r = 0;
	deeper(8);
	switch (job) {
	case JOB_INDEX: things(); break;
	case JOB_LETTER: lg_letter(x); break;
	case JOB_FUNCTION: r = of_texts(x); break;
	case JOB_DELETE: delete_(); break;
	case JOB_INSERT: insert_(l); break;
	case JOB_READ: read_begins(); break;
	case JOB_READ_ON: read_goes_on(l->v); break;
	case JOB_SETLENGTH: set_length(); break;
	case JOB_KEEP_IT: keep_it(l); break;
	case JOB_INSERT_THING: insert_thing(l); break;
	case JOB_PUSH: push_(); break;
	case JOB_POP: pop_(); break;
	case JOB_OPEN: opened(x); break;
	}
	deep -= 8;
	return r;
}
