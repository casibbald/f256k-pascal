/* large.c: ansistring, a text of any length.  What does the work when the program runs is src/run/heap.s.
 *
 * A variable has two bytes: the number of a piece of the large heap, 0 for an empty text.  Several may have the same piece; it is copied when one of them changes
 * it.  E.tmp is 1 when E is a text in AX that no variable has: whoever uses it lets it go.
 *
 * All this has one door, as class.c has, and tables.c another one.  large_used is 0 until the word ansistring is read, so other programs do not come here. */
#include "expr.h"
#include "decl.h"
#include "rare.h"

static struct opnd reading;
static void big(u8 what) {
	b2(0xa0, what);
	jsr(RT_BIG);
}
static void owns(u8 which) {
	if (which) {
		b2(0xa0, which);
		b2(0x84, RT_L);
	} else { b2(0x64, RT_L); }
}
static void pull(void) { b2(0x68, 0xfa); }
static u8 its_table(u8 t) {          /* table_at;  0: there are no such texts in it */
	if (!table_job_at(JOB_HAS, t)) { return 0; }
	table_job_at(JOB_TABLE, t);
	return 1;
}

/* ---- values ---- */
static u8 mine(void) { return E.k == O_AX && E.tmp; }
static u8 in_hand(void) {               /* the text E to AX;  has nobody else got it? */
	u8 m = mine();
	load();
	return m;
}
static void lg_result(void) {
	set(O_AX, TY_ANSI, 0);
	E.tmp = 1;
}
static void owned(void) {               /* E, a text of any kind, as one in AX that is nobody's */
	if (E.t == TY_ANSI) {
		if (!in_hand()) { big(RT_H_DUP); }
	} else if (E.k == O_TEXT && !tstr[0]) {
		ax_const(0);
	} else if (E.t == TY_CHAR) {
		load();
		big(RT_H_CHR);
	} else {
		if (!letters(E.t)) { err(44); return; }
		string_address();
		drop(E.tmp);
		big(RT_H_STR);
	}
	lg_result();
}
static void lg_waits(struct opnd* l) {     /* the text E lg_waits for the right side */
	l->tmp = in_hand();
	if (!l->tmp) { big(RT_H_DUP); }    /* (or something there might change the variable) */
	push_ax(l);
	l->t = TY_ANSI;
}
static void lg_both(struct opnd* l) {      /* l and E, one of them such a text: AX, R, and L says who is nobody's */
	u8 second = 0, first = 1;
	if (l->t == TY_ANSI) {
		if (l->v == here && !l->tmp && !error && (E.k == O_GLOB || E.k == O_LOC || E.k == O_TEXT || E.k == O_CONST)) {
			here -= 7;              /* nothing happened meanwhile */
			push_ax(l);
			first = 0;
		}
		if (E.t == TY_ANSI) {
			if (in_hand()) { second = 2; }
		} else {
			owned();
			second = 2;
		}
		ax_to(RT_R);
		pull();
	} else {
		if (in_hand()) { second = 2; }
		ax_to(RT_R);
		if (l->k == O_CONST) { ax_const(l->v); } else { pull(); }
		if (l->t == TY_CHAR) {
			big(RT_H_CHR);
		} else {
			big(RT_H_STR);
			drop(l->tmp);
		}
	}
	owns(first | second);
}
static void joined_(u8 op, struct opnd* l) {
	if (error) { return; }
	if (!letters(l->t) || !letters(E.t)) { err(44); return; }
	lg_both(l);
	if (op == T_PLUS) {
		big(RT_H_CAT);
		lg_result();
	} else if (op >= T_EQ && op <= T_LE) {
		big(RT_H_CMP);
		by_order(op);
	} else { err(47); }
}
static void behind_(void) {             /* the string on the stack, and E behind it */
	u8 m = in_hand();
	ax_to(RT_R);
	b2(0xa5, RT_SP);
	b2(0xa6, RT_SP + 1);
	b1(0xca);
	big(RT_H_STR);
	drop(1);
	owns(m ? 3 : 1);
	big(RT_H_CAT);
	lg_result();
}
static void shorter(void) {             /* as a string of up to 255 letters, on the stack */
	owns(in_hand());
	big(RT_H_PUSH);
	set(O_ADR, TY_STR, 0);
	E.tmp = 1;
}
static u8 store_large(struct opnd* l) {
	u16 table;
	if (l->t == TY_ANSI) {
		if (E.k == O_CONST && E.t == TY_CHAR) { load(); E.t = TY_CHAR; }
		owned();
		variable_to(RT_R, l);
		big(RT_H_SET);
		return 1;
	}
	if (!its_table(l->t)) { return 0; }
	table = table_at;
	load();
	variable_to(RT_R, l);
	const_to(RT_L, types[l->t].size);
	const_to(RT_T, table);
	big(RT_H_RASG);
	return 1;
}
static u8 lg_given(u8 t) {                 /* E as a value parameter.  1: nothing more is to be done */
	u16 table;
	if (t == TY_ANSI) {
		owned();
		jsr(RT_PUSH2);
		return 1;
	}
	if (!its_table(t)) { return 0; }
	table = table_at;
	load();
	const_to(RT_R, table);
	owns(2);
	big(RT_H_REC);
	set(O_ADR, t, 0);
	return 0;
}
static void record_at_ax(u8 t, u8 job) {        /* AX, which stays, is where one begins or ends */
	if (!its_table(t)) { return; }
	const_to(RT_R, table_at);
	owns(job);
	big(RT_H_REC);
}

/* ---- E [ expression ] ---- */
static void lg_letter(u8 fixed) {
	struct opnd v, i;
	if (E.k > O_IDX) {
		hidden(&v, TY_ANSI);
		store_large(&v);
	} else { keep_address(&v); }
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
		b2(0x85, RT_L);
		again(&v);
		address();
		ax_to(RT_R);
		pull();
		big(RT_H_SETC);
		set(O_AX, TY_NONE, 0);
		return;
	}
	again(&v);
	load();
	ax_to(RT_R);
	pull();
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
	if (which == P_POS) {
		if (!letters(E.t)) { err(33); return 1; }
		if (E.t == TY_ANSI) {
			lg_waits(&l);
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
			lg_both(&l);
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
	if (E.t != TY_ANSI) { return 0; }
	if (which == P_LENGTH) {
		owns(in_hand());
		big(RT_H_LEN);
		set(O_AX, TY_INT, 0);
		return 1;
	}
	if (which == P_COPY) {
		lg_waits(&l);
		lg_comma();
		number_in_ax();
		push_ax(&i);
		lg_comma();
		number_in_ax();
		pull_to(RT_L);
		pull_to(RT_R);
		big(RT_H_COPY);
		lg_result();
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
	pull();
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
	a_variable(41);
	if (read_only) { err(213); }
	if (error) { return; }
	if (E.t != TY_ANSI && cls(E.t) != K_STRING) { err(34); return; }
	target(&l);
	lg_comma();
	number_in_ax();
	variable_to(RT_R, &l);
	if (l.t == TY_ANSI) { big(RT_H_SLEN); } else { b2(0x92, RT_R); }
	need(T_RPAR, 5);
}
static void text_made(void) {           /* str: what is in STRBUF goes to the variable E */
	struct opnd l;
	target(&l);
	b2(0x64, RT_OUTSTR);
	ax_const(RT_STRBUF);
	big(RT_H_STR);
	variable_to(RT_R, &l);
	big(RT_H_SET);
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

/* Two doors: those of the first read no words.  (If they did, everything that uses them would be called within itself, for all that oscar64 knows, and it makes
 * much longer code of that.) */
ENTRY u8 large_job_at_(u8 job, u8 x) {
	struct opnd* l = job_l;
	switch (job) {
	case JOB_WAITS: lg_waits(l); break;
	case JOB_JOINED: joined_(x, l); break;
	case JOB_BEHIND: behind_(); break;
	case JOB_SHORTER: shorter(); break;
	case JOB_STORE: return store_large(l);
	case JOB_GIVEN: return lg_given(x);
	case JOB_TEXT_MADE: text_made(); break;
	case JOB_WRITE:
		owns(in_hand());
		big(RT_H_WFIRST);
		l->v = label();
		big(RT_H_WNEXT);
		break;
	case JOB_WRITE_ON:
		big(RT_H_WMORE);
		l->v = jump(0xf0);
		break;
	case JOB_AVAIL:
		big(RT_H_AVAIL);
		set(O_FAC, TY_LONG, 0);
		break;
	default: record_at_ax(x, (u8) (job - JOB_RECORD));
	}
	return 0;
}
ENTRY u8 large_words_at_(u8 job, u8 x) {
	struct opnd* l = job_l;
	u8 r = 0;
	deeper(8);
	switch (job) {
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
