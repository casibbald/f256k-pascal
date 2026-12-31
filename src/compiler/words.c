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

/* ---- E [ expression ] ---- */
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
		if (E.t == TY_ANSI) {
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
		if (l.t == TY_ANSI || E.t == TY_ANSI) {
			large_job(JOB_BOTH, 0, &l);
			big(RT_H_POS);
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
		if (which == P_HIGH) { add_ax(0xffff); }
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
	push_ax(&i);
	lg_comma();
	number_in_ax();
	pull_to(RT_L);
	variable_to(RT_R, &l);
	big(RT_H_DEL);
}
static void insert_(struct opnd* l) {   /* l: what;  E: the variable it goes into */
	struct opnd v;
	target(&v);
	lg_comma();
	number_in_ax();
	ax_to(RT_T);
	variable_to(RT_R, &v);
	w_pull();
	if (l->t != TY_ANSI) {
		big(RT_H_STR);
		drop(l->tmp);
	}
	ax_to(RT_L);
	b2(0xa5, RT_T);
	b2(0xa6, RT_T + 1);
	big(RT_H_INS);
}
static void set_length(void) {
	struct opnd l;
	u8 e, over = 0;
	a_variable(41);
	if (read_only) { err(213); }
	if (error) { return; }
	if (!counted(E.t) && cls(E.t) != K_STRING) { err(34); return; }
	if (E.k == O_FAR) { array_job_at(JOB_BORROW, 1); }
	table_at = 0;
	e = types[E.t].base;
	if (cls(E.t) == K_DYN && table_job_at(JOB_HAS, e)) { over = 1; }
	target(&l);
	lg_comma();
	number_in_ax();
	variable_to(RT_R, &l);
	if (cls(l.t) == K_DYN) {
		if (over) { table_job_at(JOB_TABLE, e); }
		const_to(RT_T, table_at);
		const_to(RT_L, types[e].size);
		big(RT_H_ASET);
	} else if (l.t == TY_ANSI) { big(RT_H_SLEN); } else { b2(0x92, RT_R); }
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
	}
	deep -= 8;
	return r;
}
