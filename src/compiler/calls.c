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
	u16 to = params_size;                   /* (a method has something before them) */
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
	value_for(t);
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
static u16 bytes;                       /* of all that were given */
static void go(u16 to, u8 slot) {       /* call it.  slot: a virtual one, so the object knows where that is; its address lies below the parameters */
	if (slot) {
		if (bytes > 253) { err(99); }
		b2(0xa9, (u8) (bytes + 2));
		b2(0xa0, (u8) (2 * slot + 2));
		jsr(RT_VCALL);
	} else { jsr(to); }
}
static void arguments(struct heading* h) {
	u16 so_far = 0;
	u8 n = h->n;
	bytes = 0;
	if (!n) {
		no_arguments();
		return;
	}
	need(T_LPAR, 4);
	for (;;) {
		deeper(6);
		param(h);
		so_far += place_of(p_kind, p_type);
		argument(p_kind, p_type);
		deep -= 6;
		if (error) { return; }
		n--;
		if (!n) { break; }
		need(T_COMMA, 3);
	}
	bytes = so_far;
	need(T_RPAR, 5);
}
static void given_back(u8 t) {
	u8 k = cls(t);
	if (!t) { return; }
	set(k == K_REAL || k >= K_LONG ? O_FAC : k == K_STRING ? O_STK : O_AX, k == K_STRING ? TY_STR : t, 0);
}
ENTRY void call_(struct sym* s) {
	struct heading h;
	u8 before = temps, slot = s->slot;
	u16 to = s->val;
	if (direct) { slot = 0; }
	direct = 0;
	if (s->slot == SLOT_INTERRUPT) { err(218); return; }
	heading_of(&h, s);
	arguments(&h);
	go(to, slot);
	temps = before;
	given_back(h.gives);
}
/* E is a variable with a procedure in it.  When it is nil, the program stops.  (The jump is behind the call: the 65C02 has no jsr of that kind.) */
ENTRY void call_value_(void) {
	struct heading h;
	struct opnd l;
	u8 before = temps;
	u16 at = E.v;
	heading_type(&h, E.t);
	l.k = E.k;
	if (l.k != O_GLOB) {
		load();
		b2(0xe0, 0);
	} else { b3(0xad, at + 1); }
	b2(0xd0, 5);
	b2(0xa9, 147);
	jsr(RT_RTERROR);
	label();
	if (l.k != O_GLOB) {
		push_ax(&l);
		l.k = O_AX;
	}
	arguments(&h);
	if (l.k != O_GLOB) {
		at = RT_P1;
		pull_to(RT_P1);
	}
	jsr((u16) (here + 5));
	b2(0x80, 3);
	b3(0x6c, at);
	label();
	temps = before;
	given_back(h.gives);
}
/* The property f of the record E;  the word behind its name is in hand, and tells whether it gets a value.  A field: E is that.  By a method: E is what it
 * gives back, or a TY_NONE when it was written */
ENTRY void property_(struct sym* f) {
	u8 how = f->flag, t = f->type, k = f->lev, slot = f->n;
	u16 at = f->val;
	if (tok == T_ASSIGN || (tok >= T_ADDTO && tok <= T_DIVTO)) {
		if (how & PROP_NO_WRITE) { err(213); return; }
		at = f->ext;
		slot = f->slot;
		if (how & PROP_SETS) {
			if (tok != T_ASSIGN) { err(226); return; }
			address();
			jsr(RT_PUSH2);
			next();
			argument(k, t);
			bytes = place_of(k, t);
			go(at, slot);
			set(O_AX, TY_NONE, 0);
			return;
		}
	} else {
		if (how & PROP_NO_READ) { err(227); return; }
		if (how & PROP_GETS) {
			address();
			jsr(RT_PUSH2);
			bytes = 0;
			go(at, slot);
			given_back(t);
			return;
		}
	}
	E.v += at;
	E.t = t;
}
