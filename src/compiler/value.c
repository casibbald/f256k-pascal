/* value.c: procedures as values, and their types. */
#include "expr.h"
#include "decl.h"

static u8 same_two(struct heading* a, struct heading* b) {
	u8 n = a->n, k, t;
	if (n != b->n || a->gives != b->gives) { return 0; }
	while (n) {
		param(a);
		k = p_kind;
		t = p_type;
		param(b);
		if (k != p_kind || t != p_type) { return 0; }
		n--;
	}
	return 1;
}
ENTRY u8 same_heading_(u8 t, u8 u) {
	struct heading a, b;
	heading_type(&a, t);
	heading_type(&b, u);
	return same_two(&a, &b);
}
ENTRY u8 heading_spec_(void) {          /* procedure(x: integer), function: real, as a type */
	struct sym* s;
	u8 is_function = tok == T_FUNCTION, t, i, n, gives = 0;
	u8* w;
	u16 mark = names_top(), outer = params_size;
	tname[0] = ' ';
	tname_len = 1;
	s = add(0, S_PROC, 0, 0);
	level++;
	params_size = 0;
	next();
	parameters(s);
	level--;
	if (is_function) {
		need(T_COLON, 2);
		gives = named_type();
		i = cls(gives);
		if (i == K_ARRAY || i == K_RECORD || i == K_SET || i == K_FILE) { err(48); }
		next();
	}
	params_size = outer;
	if (error) { return 0; }
	n = s->n;
	t = new_type(K_PTR, 0, 2, 1, (i16) (u16) (gives | (u16) type_n << 8));
	types[t].hi = (i16) (u16) (gives | (u16) type_n << 8);
	types[t].index = n;
	s = follow(s);
	for (i = 0; i != n; i++) {
		if (!(i & 3)) { new_type(K_NONE, 0, 0, 0, 0); }
		w = listed((u8) (t + 1), i);
		w[0] = s->kind;
		w[1] = s->type;
		s = follow(s);
	}
	names_drop(mark, 0);
	return t;
}

/* A value for something of the type t, which is one of procedures: the name of one, with or without @, or another variable */
ENTRY void a_procedure_(u8 t) {
	struct heading a, b;
	struct sym* s;
	u8 sign = tok == T_AT, lev, gives;
	if (sign) { next(); }
	if (tok == T_ID) {
		s = known();
		if (!s) { return; }
		if (s->kind == S_PROC) {
			lev = s->lev;
			gives = s->type;
			set(O_CONST, t, s->val);
			heading_of(&a, s);
			heading_type(&b, t);
			if (same_two(&a, &b)) {
				if (lev != 1 || s->owner) { err(215); return; }
				next();
				return;
			}
			if (sign || !a_heading(gives)) { err(216); return; }
			expr();                 /* a function that gives one back */
			conform(t);
			return;
		}
		if (IS_VARIABLE(s->kind) && !sign) {
			next();
			variable(s);
			if (error) { return; }
			if (a_heading(E.t) && tok == T_LPAR) { call_value(); }
			ready = 1;
		}
	}
	if (sign) { err(44); return; }
	expr();
	conform(t);
}
