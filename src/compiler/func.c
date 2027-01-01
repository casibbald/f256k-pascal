/* func.c: the built-in functions. */
#include "expr.h"
#include "rare.h"

static const u16 real_functions[] = { RT_ARCTAN, RT_COS, RT_EXP, RT_FRAC, RT_INT, RT_LN, RT_SIN, RT_SQRT };
static const u8 real_which[] = { P_ARCTAN, P_COS, P_EXP, P_FRAC, P_INT, P_LN, P_SIN, P_SQRT };

ENTRY void function(u8 which) {
	struct opnd l;
	struct sym* s;
	u8 k, i;
	u16 at;

	switch (which) {                        /* those that may stand alone */
	case P_PI: real_constant((u8*) pi_bytes); return;
	case P_KEYPRESSED: jsr(RT_P_KEYHIT); set(O_AX, TY_BOOL, 0); return;
	case P_MEMAVAIL:
	case P_MAXAVAIL: jsr(RT_MEMAVAIL); set(O_AX, TY_INT, 0); return;
	case P_EOF:
	case P_EOLN:
	case P_FILEPOS:
	case P_FILESIZE:
		i = 0;                          /* 1: of a file */
		if (tok == T_LPAR) {
			next();
			if (tok != T_ID) { err(41); return; }
			s = known();
			if (!s) { return; }
			i = s->kind != S_DEV;
			if (i) {
				a_variable(202);
				if (error) { return; }
				if (cls(E.t) != K_FILE) { err(202); return; }
				if (which == P_EOLN && types[E.t].lo) { err(202); return; }
				if (which >= P_FILEPOS && !types[E.t].lo) { err(64); return; }
				address();
			} else { next(); }
			need(T_RPAR, 5);
		}
		if (which >= P_FILEPOS) {
			if (!i) { err(202); return; }
			jsr(which == P_FILEPOS ? RT_FFILEPOS : RT_FFILESIZE);
			set(O_AX, TY_INT, 0);
			return;
		}
		jsr(which == P_EOF ? (i ? RT_FEOF : RT_EOF) : (i ? RT_FEOLN : RT_EOLN));
		set(O_AX, TY_BOOL, 0);
		return;
	case P_GETDOTCOLOR:
	case P_JOYSTICK:
		need(T_LPAR, 4);
		if (which == P_JOYSTICK) { numbers(0x9c, 1); } else { numbers(0x8e, 2); }
		need(T_RPAR, 5);
		set(O_AX, TY_INT, 0);
		return;
	case P_KEYDOWN:
		need(T_LPAR, 4);
		expr();
		conform(TY_CHAR);
		if (error) { return; }
		load();
		jsr(RT_PUSH2);
		jsr(RT_GCALL);
		b1(0x9e);
		b1(1);
		need(T_RPAR, 5);
		set(O_AX, TY_BOOL, 0);
		return;
	case P_WHEREX:
	case P_WHEREY:
		lacks();
		b3(0xad, which == P_WHEREX ? RT_K_COLUMN : RT_K_ROW);
		b1(0x1a);
		b2(0xa2, 0);
		set(O_AX, TY_INT, 0);
		return;
	case P_EXITCODE: lacks(); set(O_GLOB, TY_BYTE, RT_EXCODE); return;
	case P_ERRORADDR: lacks(); set(O_GLOB, TY_WORD, RT_ERROR_AT); return;
	case P_IORESULT:
		jsr(RT_IORESULT);
		set(O_AX, TY_INT, 0);
		return;
	case P_RANDOM:
		if (tok != T_LPAR) {
			jsr(RT_FRANDOM);
			set(O_FAC, TY_REAL, 0);
			return;
		}
		break;
	case P_POP: large_words_at(JOB_POP, 0); return;
	case P_BIGAVAIL: large_job_at(JOB_AVAIL, 0); return;
	case P_NOTYET: err(200); return;
	}
	if (which != P_AT) { need(T_LPAR, 4); }
	if (which == P_SIZEOF) {
		at = here;
		if (tok != T_ID) { err(41); return; }
		s = known();
		if (!s) { return; }
		if (s->kind == S_TYPE) {
			next();
			k = s->type;
		} else if (IS_VARIABLE(s->kind)) {
			next();
			variable(s);
			k = E.t;
		} else { err(41); return; }
		if (!error) { here = at; }
		if (open_array(k)) { err(62); }
		set(O_CONST, TY_INT, types[k].size);
		need(T_RPAR, 5);
		return;
	}
	if (which == P_ADDR || which == P_AT) {
		if (tok != T_ID) { err(41); return; }
		s = known();
		if (!s) { return; }
		if (s->kind == S_PROC && !s->owner) {        /* (one that is only announced has a jump there) */
			next();
			set(O_CONST, TY_INT, s->val);
#ifndef PARTS
			tp_uses(E.v);
#endif
		} else {
			a_variable(41);
			if (E.k == O_FAR) { err(230); }
			if (error) { return; }
			address();
			set(O_AX, TY_INT, 0);
		}
		if (which == P_AT) {
			E.t = TY_NIL;
			return;
		}
		need(T_RPAR, 5);
		return;
	}
	if (which == P_LOW || which == P_HIGH) {        /* of a type, or of a variable's */
		at = here;
		if (tok != T_ID) { err(41); return; }
		s = known();
		if (!s) { return; }
		if (s->kind == S_TYPE) {
			next();
			k = s->type;
		} else {
			a_variable(41);
			k = E.t;
			if (cls(k) == K_DYN && which == P_HIGH && !error) {
				large_words_at(JOB_FUNCTION, which);
				need(T_RPAR, 5);
				return;
			}
		}
		if (error) { return; }
		here = at;
		if (open_array(k)) {
			if (which == P_LOW) { set(O_CONST, TY_INT, 0); } else { open_high(); }
			need(T_RPAR, 5);
			return;
		}
		if (cls(k) == K_DYN) {
			set(O_CONST, TY_INT, k == TY_UNI);
			need(T_RPAR, 5);
			return;
		}
		if (cls(k) == K_LONG) {
			limit(k, which == P_HIGH);
			need(T_RPAR, 5);
			return;
		}
		if (cls(k) == K_ARRAY) {
			k = types[k].index;
		} else if (cls(k) != K_STRING && (cls(k) < K_INT || cls(k) > K_ENUM)) { err(30); return; }
		set(O_CONST, cls(k) == K_STRING ? TY_INT : whole_type(k), (u16) (which == P_LOW ? types[k].lo : types[k].hi));
		need(T_RPAR, 5);
		return;
	}
	at = here;
	expr();
	if (error) { return; }
	if (large_used && large_words_at(JOB_FUNCTION, which)) {
		need(T_RPAR, 5);
		return;
	}
	k = cls(E.t);
	for (i = 0; i != 8; i++) {
		if (real_which[i] == which) {
			if (!is_number(E.t)) { err(26); return; }
			convert(TY_REAL, 0);
			load();
			jsr(real_functions[i]);
			need(T_RPAR, 5);
			return;
		}
	}
	if (k >= K_Q8) {
		if (of_wide(which)) {
			need(T_RPAR, 5);
			return;
		}
		k = cls(E.t);
	}
	switch (which) {
	case P_PTR:
		if (k != K_INT) { err(23); return; }
		if (E.k != O_CONST) { load(); }
		E.t = TY_NIL;
		break;
	case P_ABS:
	case P_SQR:
		if (!is_number(E.t)) { err(26); return; }
		load();
		if (k == K_REAL) {
			jsr(which == P_ABS ? RT_FABS : RT_SQR);
			break;
		}
		E.t = whole_type(E.t);
		if (which == P_ABS) {
			if (E.t == TY_WORD) { break; }
			b2(0xe0, 0x80);
			b2(0x90, 3);
			jsr(RT_NEGATE);
		} else {
			ax_to(RT_R);
			jsr(RT_MUL);
		}
		break;
	case P_ROUND:
	case P_TRUNC:
		if (!is_number(E.t)) { err(26); return; }
		convert(TY_REAL, 0);
		load();
		jsr(which == P_ROUND ? RT_ROUND : RT_TRUNC);
		set(O_AX, TY_INT, 0);
		E.tmp = 7;                      /* (a longint may still want more of it: wide.c, convert) */
		break;
	case P_PEEK:
	case P_PEEKW:
		if (k != K_INT) { err(23); return; }
		load();
		set(O_ADR, which == P_PEEK ? TY_BYTE : TY_WORD, 0);
		break;
	case P_CHR:
		if (k != K_INT) { err(23); return; }
		if (E.k == O_CONST) {
			E.v &= 255;
		} else {
			load();
			b2(0xa2, 0);
		}
		E.t = TY_CHAR;
		break;
	case P_ORD:
	case P_ODD:
	case P_HI:
	case P_LO:
	case P_SWAP:
	case P_RANDOM:
		if (which == P_ORD) {
			if (!plain(E.t)) { err(31); return; }
			if (E.k != O_CONST) { load(); }
			E.t = E.t == TY_WIDE ? TY_WORD : TY_INT;
			break;
		}
		if (k != K_INT) { err(23); return; }
		load();
		E.t = TY_INT;
		if (which == P_ODD) {
			b2(0x29, 1);
			b2(0xa2, 0);
			E.t = TY_BOOL;
		} else if (which == P_HI) {
			b1(0x8a);
			b2(0xa2, 0);
		} else if (which == P_LO) {
			b2(0xa2, 0);
		} else if (which == P_SWAP) {
			b2(0x85, RT_L);
			b1(0x8a);
			b2(0xa6, RT_L);
		} else {
			jsr(RT_RANDOM);
		}
		break;
	case P_PRED:
	case P_SUCC:
		if (!plain(E.t) || k == K_PTR) { err(31); return; }
		if (E.k == O_CONST) {
			E.v = (u16) (which == P_SUCC ? E.v + 1 : E.v - 1);
		} else {
			load();
			add_ax(which == P_SUCC ? 1 : 0xffff);
		}
		if (k == K_INT) { E.t = whole_type(E.t); }
		break;
	case P_UPCASE:
		if (!letters(E.t)) { err(44); return; }
		conform(TY_CHAR);
		load();
		jsr(RT_UPPER);
		break;
	case P_LENGTH:
		if (k == K_ARRAY && !letters(E.t)) {
			here = at;
			if (open_array(E.t)) {
				open_high();
				load();
				add_ax(1);
				break;
			}
			i = types[E.t].index;
			set(O_CONST, TY_INT, (u16) (types[i].hi - types[i].lo + 1));
			break;
		}
		if (!letters(E.t)) { err(33); return; }
		string_address();
		drop(E.tmp);
		jsr(RT_SLEN);
		set(O_AX, TY_INT, 0);
		break;
	case P_CONCAT:
		if (!letters(E.t) && cls(E.t) != K_DYN) { err(33); return; }
		if (!counted(E.t)) { first_string(); }
		while (tok == T_COMMA) {
			next();
			apply(T_PLUS);
		}
		break;
	case P_COPY:
		if (!letters(E.t)) { err(33); return; }
		first_string();
		need(T_COMMA, 3);
		whole(23);
		load();
		push_ax(&l);
		need(T_COMMA, 3);
		whole(23);
		pair(&l, RT_R);
		jsr(RT_SCOPY);
		set(O_STK, TY_STR, 0);
		break;
	case P_POS:
		if (!letters(E.t)) { err(33); return; }
		string_address();
		i = E.tmp;
		push_ax(&l);
		need(T_COMMA, 3);
		expr();
		if (!letters(E.t)) { err(33); return; }
		string_address();
		pull_to(RT_R);
		drop(E.tmp);
		drop(i);
		jsr(RT_SPOS);
		set(O_AX, TY_INT, 0);
		break;
	default: err(41);
	}
	need(T_RPAR, 5);
}

/* ---- comparisons: l op E ---- */
ENTRY void compare_(u8 op, struct opnd* l) {
	u8 a, b, base;
	if (l->t == TY_WIDE && E.t == TY_CHAR) { conform(TY_WIDE); }
	a = cls(l->t);
	b = cls(E.t);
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
