/* large.c: ansistring, a text of any length.  What does the work when the program runs is src/run/65c02/heap.s.
 *
 * A variable has two bytes: the number of a piece of the large heap, 0 for an empty text.  Several may have the same piece; it is copied when one of them changes
 * it.  E.tmp is 1 when E is a text in AX that no variable has: whoever uses it lets it go.
 *
 * All this has one door, as class.c has, and tables.c another one.  large_used is 0 until the word ansistring is read, so other programs do not come here. */
#include "expr.h"
#include "decl.h"
#include "rare.h"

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
static void widened(void) {             /* the letter E as a widechar */
	if (E.k == O_CONST) {
		if (E.v >= 192) { E.v += 0x410 - 192; }
		E.t = TY_WIDE;
		return;
	}
	load();
	big(RT_H_C2W);
	set(O_AX, TY_WIDE, 0);
}
static void uni_result(void) {
	set(O_AX, TY_UNI, 0);
	E.tmp = 1;
}
static void owned(void) {               /* E, a text of any kind, as one in AX that is nobody's */
	if (E.t == TY_WIDE) {
		load();
		big(RT_H_W2U);
		uni_result();
	}
	if (E.t == TY_UNI) {
		owns(in_hand());
		big(RT_H_U2A);
	} else if (E.t == TY_ANSI) {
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
static void own_uni(void) {             /* the same as a unicodestring */
	if (E.t == TY_WIDE) {
		load();
		big(RT_H_W2U);
	} else if (E.t == TY_UNI) {
		if (!in_hand()) { big(RT_H_DUP); }
	} else {
		owned();
		owns(1);
		big(RT_H_A2U);
	}
	uni_result();
}
static void lg_waits(struct opnd* l) {     /* the text E lg_waits for the right side */
	l->t = E.t;
	l->tmp = in_hand();
	if (!l->tmp) { big(RT_H_DUP); }    /* (or something there might change the variable) */
	push_ax(l);
}
static void both_(struct opnd* l) {      /* l and E, one of them such a text: AX, R, and L says who is nobody's */
	u8 second = 0, first = 1;
	if (l->t == TY_UNI || E.t == TY_UNI) {  /* then both are made one */
		own_uni();
		ax_to(RT_R);
		if (l->k == O_CONST) { ax_const(l->v); } else { pull(); }
		if (l->t == TY_WIDE) {
			big(RT_H_W2U);
		} else if (l->t != TY_UNI) {
			if (l->t == TY_CHAR) {
				big(RT_H_CHR);
			} else if (l->t != TY_ANSI) {
				big(RT_H_STR);
				drop(l->tmp);
			}
			owns(1);
			big(RT_H_A2U);
		}
		owns(3);
		return;
	}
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
	if (l->t == TY_UNI || E.t == TY_UNI) {
		if ((!letters(l->t) && l->t != TY_WIDE) || (!letters(E.t) && E.t != TY_WIDE)) { err(44); return; }
		both_(l);
		if (op == T_PLUS) {
			big(RT_H_JOIN);
			uni_result();
		} else if (op >= T_EQ && op <= T_LE) {
			big(RT_H_UCMP);
			by_order(op);
		} else { err(47); }
		return;
	}
	if (cls(l->t) == K_DYN || cls(E.t) == K_DYN) {
		if (l->t != E.t) { err(44); return; }
		if (op != T_PLUS) { err(47); return; }
		op = in_hand() ? 3 : 1;
		ax_to(RT_R);
		pull();
		owns(op);
		big(RT_H_JOIN);
		set(O_AX, l->t, 0);
		E.tmp = 1;
		return;
	}
	if (!letters(l->t) || !letters(E.t)) { err(44); return; }
	both_(l);
	if (op == T_PLUS) {
		big(RT_H_CAT);
		lg_result();
	} else if (op >= T_EQ && op <= T_LE) {
		big(RT_H_CMP);
		by_order(op);
	} else { err(47); }
}
static void behind_(void) {             /* the string on the stack, and E behind it */
	u8 m;
	if (!letters(E.t) && E.t != TY_WIDE) { err(44); return; }
	if (E.t == TY_UNI || E.t == TY_WIDE) { own_uni(); m = 2; } else { m = 0; }
	m |= in_hand();
	ax_to(RT_R);
	b2(0xa5, RT_SP);
	b2(0xa6, RT_SP + 1);
	b1(0xca);
	big(RT_H_STR);
	drop(1);
	if (m & 2) {
		owns(1);
		big(RT_H_A2U);
		owns(3);
		big(RT_H_JOIN);
		uni_result();
		return;
	}
	owns(m ? 3 : 1);
	big(RT_H_CAT);
	lg_result();
}
static void shorter(void) {             /* as a string of up to 255 letters, on the stack */
	if (!letters(E.t)) { err(44); return; }
	if (E.t == TY_UNI) { owned(); }
	owns(in_hand());
	big(RT_H_PUSH);
	set(O_ADR, TY_STR, 0);
	E.tmp = 1;
}
static void owned_array(void) {         /* the array E in AX, as one that is nobody's */
	u8 t = E.t;
	if (!in_hand()) { big(RT_H_DUP); }
	set(O_AX, t, 0);
	E.tmp = 1;
}
static void own_it(u8 t) { if (t == TY_ANSI) { owned(); } else if (t == TY_UNI) { own_uni(); } else { owned_array(); } }
static u8 store_large(struct opnd* l) {
	u16 table;
	if (l->k == O_FAR) {
		if (counted(l->t)) { own_it(l->t); }
		if (array_job_at(JOB_FAR_STORE, 0)) { return 1; }
	}
	if (counted(l->t)) {
		if (E.k == O_CONST && E.t == TY_CHAR) { load(); E.t = TY_CHAR; }
		own_it(l->t);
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
	if (counted(t)) {
		own_it(t);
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

static void text_made(void) {           /* str: what is in STRBUF goes to the variable E */
	struct opnd l;
	target(&l);
	b2(0x64, RT_OUTSTR);
	ax_const(RT_STRBUF);
	big(RT_H_STR);
	if (l.t == TY_UNI) {
		owns(1);
		big(RT_H_A2U);
	}
	variable_to(RT_R, &l);
	big(RT_H_SET);
}

/* Two doors: those of the first read no words.  (If they did, everything that uses them would be called within itself, for all that oscar64 knows, and it makes
 * much longer code of that.) */
ENTRY u8 large_job_at_(u8 job, u8 x) {
	struct opnd* l = job_l;
	switch (job) {
	case JOB_OWNED: own_it(x); break;
	case JOB_BOTH: both_(l); break;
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
	case JOB_WIDE: widened(); break;
	case JOB_AVAIL:
		big(RT_H_AVAIL);
		set(O_FAC, TY_LONG, 0);
		break;
	case JOB_NEXT_ONE:                      /* for ... in: the one number AX, from 0, of R */
		if (x) {
			array_job_at(JOB_THING, x);
		} else {
			add_ax(1);
			big(RT_H_CHAR);
			set(O_AX, TY_CHAR, 0);
		}
		break;
	default: record_at_ax(x, (u8) (job - JOB_RECORD));
	}
	return 0;
}
