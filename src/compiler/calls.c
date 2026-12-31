/* calls.c: procedures' parameters, in their headings and in calls. */
#include "expr.h"
#include "scan.h"
#include "decl.h"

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
ENTRY void parameters_(struct sym* self) {
	struct sym* s;
	u8 n, k, t, c;
	u16 to = 0;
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

/* ---- calls ---- */
/* A const string is given by its address.  One that was only just worked out has none: it gets a place of its own among the variables of who calls, which
 * is used again by the next call. */
#define MOST_TEMPS      6
static struct opnd places[MOST_TEMPS];
static u8 places_n, temps;              /* so many there are here, and are in use */
ENTRY void calls_begin_(void) {
	places_n = 0;
	temps = 0;
}
static void put_aside(u8 t) {           /* E into such a place, and that is E then */
	struct opnd h;
	if (t != TY_STR) {
		hidden(&h, t);
	} else {
		if (temps == MOST_TEMPS) { err(97); return; }
		if (temps == places_n) {
			hidden(&places[places_n], TY_STR);
			places_n++;
		}
		copy_opnd(&h, &places[temps]);
		temps++;
	}
	store(&h);
	copy_opnd(&E, &h);
}
static void open_argument(u8 t) {       /* the address of the array in E, and its highest index */
	u8 i;
	if (cls(E.t) != K_ARRAY || types[E.t].base != types[t].base) { err(44); return; }
	i = E.t;
	address();
	jsr(RT_PUSH2);
	if (open_array(i)) {
		open_high();
		load();
	} else {
		i = types[i].index;
		ax_const((u16) (types[i].hi - types[i].lo));
	}
	jsr(RT_PUSH2);
}
static void const_argument(u8 t) {
	u8 text = tok == T_STR || tok == T_CARET;
	expr();
	if (error) { return; }
	if (open_array(t)) {
		if (E.k > O_ADR) { err(44); return; }
		open_argument(t);
		return;
	}
	if (cls(t) == K_STRING) {
		if (!letters(E.t)) { err(44); return; }
		if (E.k == O_TEXT && !far_now) {
			string_address();       /* (code in a block of its own is not to be seen from everywhere) */
		} else if (cls(E.t) != K_STRING || E.k > O_ADR) { put_aside(TY_STR); }
	} else {
		conform(t);
		if (text && far_now && !error) { put_aside(t); }
	}
	if (error) { return; }
	address();
	jsr(RT_PUSH2);
}
static void argument(u8 kind, u8 t) {
	u8 k = cls(t);
	struct type* y = &types[t];
	struct sym* s;
	if (kind == S_REF) {
		if (tok != T_ID) { err(41); return; }
		s = known();
		if (!s) { return; }
		if (!IS_VARIABLE(s->kind)) { err(41); return; }
		next();
		variable(s);
		if (read_only) { err(213); }
		if (error) { return; }
		if (open_array(t)) {
			open_argument(t);
			return;
		}
		if (E.t != t && !(k == K_STRING && cls(E.t) == K_STRING && y->hi == types[E.t].hi)) { err(44); return; }
		address();
		jsr(RT_PUSH2);
		return;
	}
	if (kind == S_CREF) {
		const_argument(t);
		return;
	}
	expr();
	conform(t);
	if (error) { return; }
	if (k == K_STRING) {
		string_address();
		drop(E.tmp);
		b2(0xa0, (u8) y->hi);
		jsr(RT_SPAR);
		return;
	}
	load();
	if (k == K_REAL) {
		jsr(RT_FPUSH);
	} else if (k >= K_LONG) {
		jsr(RT_LPUSH);
	} else if (k == K_SET) {
		b2(0xa9, (u8) y->size);
		b2(0xa2, (u8) ((u16) y->lo >> 3));
		jsr(RT_SETPAR);
	} else if (k == K_ARRAY || k == K_RECORD) {
		const_to(RT_R, y->size);
		jsr(RT_PUSHVAL);
	} else {
		jsr(y->size == 1 ? RT_PUSH1 : RT_PUSH2);
	}
}
ENTRY void call_(struct sym* s) {
	struct sym* p = follow(s);
	u8 n = s->n, k = s->type, row = 0, kind, t, before = temps;
	u16 to = s->val, at = 0;
	u8* w;
	if (from_store(s)) {
		row = n;
		at = s->ext;
		w = store_in(row);
		n = w[at];
		words_out();
		at++;
	}
	if (n) {
		need(T_LPAR, 4);
		for (;;) {
			deeper(6);
			if (at) {
				w = store_in(row) + at;
				kind = w[0];
				t = w[1];
				words_out();
				at += 2;
			} else {
				kind = p->kind;
				t = p->type;
				p = follow(p);
			}
			argument(kind, t);
			deep -= 6;
			if (error) { return; }
			n--;
			if (!n) { break; }
			need(T_COMMA, 3);
		}
		need(T_RPAR, 5);
	}
	jsr(to);
	temps = before;
	if (!k) { return; }
	n = cls(k);
	set(n == K_REAL || n >= K_LONG ? O_FAC : n == K_STRING ? O_STK : O_AX, n == K_STRING ? TY_STR : k, 0);
}
