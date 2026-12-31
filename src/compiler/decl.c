/* decl.c: constants, types, variables, procedures, and the program as a whole. */
#include "expr.h"
#include "stmt.h"
#include "decl.h"

u16 code_main;
static u8 pending;                      /* pointers to types that are not known yet */
u8 open_forwards;
static u8 type_spec(void);
static void block(struct sym* self);

static u8 ordinal(u8 t) { return cls(t) >= K_INT && cls(t) <= K_ENUM; }

/* ---- types ---- */
static u8 enumeration(void) {
	u8 t = new_type(K_ENUM, type_n, 1, 0, 0);
	i16 n = 0;
	do {
		next();
		need_name();
		if (error) { return t; }
		add(0, S_CONST, t, (u16) n);
		n++;
		next();
	} while (tok == T_COMMA);
	types[t].hi = (i16) (n - 1);
	need(T_RPAR, 5);
	return t;
}

/* names that share a type: how many; the first in *first */
static u8 name_list(u8 owner, u8 kind, struct sym** first) {
	u8 n = 0;
	struct sym* s;
	for (;;) {
		need_name();
		if (error) { return 0; }
		s = add(owner, kind, 0, 0);
		if (!n) { *first = s; }
		n++;
		next();
		if (tok != T_COMMA) { return n; }
		next();
	}
}

static u8 more(void) {                  /* does this list of declarations go on? */
	if (error || word) { return 0; }
	if (unit_sym && tok == T_END) { return 0; }
	return tok != T_BEGIN && tok != T_LABEL && tok != T_CONST && tok != T_TYPE && tok != T_VAR && tok != T_PROCEDURE && tok != T_FUNCTION
		&& tok != T_OVERLAY;
}

static u16 fields(u8 owner, u16 at) {   /* the size so far; also what a variant has in its brackets */
	struct sym* s;
	u8 n, t;
	u16 most, part;
	while (tok != T_CASE && tok != T_END && tok != T_RPAR && !error) {
		n = name_list(owner, S_FIELD, &s);
		need(T_COLON, 2);
		t = type_spec();
		if (error) { return at; }
		while (n) {
			s->type = t;
			s->val = at;
			at += types[t].size;
			s = follow(s);
			n--;
		}
		if (tok != T_SEMI) { return at; }
		next();
	}
	if (tok != T_CASE) { return at; }
	next();
	need_name();
	if (error) { return at; }
	s = find(0);
	if (s && s->kind == S_TYPE) {
		t = s->type;
		next();
	} else {                                /* the choice is a field itself */
		s = add(owner, S_FIELD, 0, at);
		next();
		need(T_COLON, 2);
		t = type_spec();
		s->type = t;
		at += types[t].size;
	}
	if (!ordinal(t)) { err(30); return at; }
	need(T_OF, 15);
	most = at;
	while (tok != T_END && tok != T_RPAR && !error) {
		for (;;) {
			if (host(constant()) != host(t)) { err(44); }
			next();
			if (tok == T_RANGE) {
				next();
				constant();
				next();
			}
			if (tok != T_COMMA) { break; }
			next();
		}
		need(T_COLON, 2);
		need(T_LPAR, 4);
		part = fields(owner, at);
		if (part > most) { most = part; }
		need(T_RPAR, 5);
		if (tok != T_SEMI) { break; }
		next();
	}
	return most;
}

static u8 array_of(void) {              /* behind "[", or the comma in it */
	u8 i, t, e;
	u16 n, each;
	next();
	if (tok != T_ID && tok != T_INT && tok != T_STR && tok != T_MINUS && tok != T_PLUS && tok != T_LPAR) { err(30); return 0; }
	i = type_spec();
	if (error) { return 0; }
	if (!ordinal(i)) { err(30); return 0; }
	if (i == TY_WORD) { err(98); return 0; }
	t = new_type(K_ARRAY, 0, 0, 0, 0);
	if (tok == T_COMMA) {
		e = array_of();
	} else {
		need(T_RBRA, 9);
		need(T_OF, 15);
		e = type_spec();
	}
	if (error) { return t; }
	n = (u16) (types[i].hi - types[i].lo + 1);
	each = types[e].size;
	if (each) {
		if (!n || n > (u16) (40000 / each)) { err(98); }
	}
	types[t].base = e;
	types[t].index = i;
	types[t].size = (u16) (n * each);
	return t;
}

static u8 type_spec(void) {
	struct sym* s = 0;
	u8 t, k;
	i16 lo;

	if (error) { return 0; }
	if (tok == T_PACKED) { next(); }
	switch (tok) {
	case T_ID:
		s = find(0);
		if (!s) { err(36); return 0; }
		if (s->kind == S_TYPE) {
			next();
			return s->type;
		}
		break;
	case T_LPAR: return enumeration();
	case T_CARET:
		next();
		t = new_type(K_PTR, 0, 2, 0, 0);
		need_name();
		if (error) { return t; }
		s = find(0);
		if (!s) {                       /* it comes later in the same list */
			k = new_type(K_NONE, 0, 0, 0, 0);
			s = add(0, S_TYPE, k, 0);
			s->flag = F_FORWARD;
			pending++;
		}
		if (s->kind != S_TYPE) { err(36); return t; }
		types[t].base = s->type;
		next();
		return t;
	case T_STRING:
		next();
		if (tok != T_LBRA) { return TY_STR; }   /* as long as one can be */
		next();
		if (constant() != TY_INT) { err(22); }
		if (tval < 1 || tval > 255) { err(49); }
		lo = tval;
		next();
		need(T_RBRA, 9);
		return new_type(K_STRING, TY_CHAR, (u16) (lo + 1), 0, lo);
	case T_ARRAY:
		next();
		if (tok != T_LBRA) { err(8); return 0; }
		return array_of();
	case T_RECORD:
		next();
		t = new_type(K_RECORD, 0, 0, 0, 0);
		types[t].index = t;
		types[t].size = fields(t, 0);
		need(T_END, 14);
		return t;
	case T_SET:
		next();
		need(T_OF, 15);
		k = type_spec();
		if (error) { return 0; }
		if (!ordinal(k)) { err(30); return 0; }
		if (types[k].lo < 0 || types[k].hi > 255 || k == TY_WORD) { err(70); }
		t = new_type(K_SET, k, 0, types[k].lo, types[k].hi);
		types[t].size = (u16) ((types[k].hi >> 3) - (types[k].lo >> 3) + 1);
		return t;
	case T_FILE:
		next();
		k = 0;
		lo = 128;                       /* without a type: the blocks of CP/M */
		if (tok == T_OF) {
			next();
			k = type_spec();
			if (error) { return 0; }
			if (cls(k) == K_FILE) { err(68); return 0; }
			lo = (i16) (types[k].size);
		}
		return new_type(K_FILE, k, FILE_SIZE, lo, 0);
	}
	/* a part of the whole numbers, or of something else that can be counted */
	if (tok != T_INT && tok != T_REAL && tok != T_STR && tok != T_MINUS && tok != T_PLUS && tok != T_ID && tok != T_CARET) { err(36); return 0; }
	if (tok == T_ID && s->kind != S_CONST) { err(36); return 0; }
	t = constant();
	lo = tval;
	if (error) { return 0; }
	if (!ordinal(t)) { err(51); return 0; }
	next();
	need(T_RANGE, 11);
	k = constant();
	if (error) { return 0; }
	if (host(k) != host(t)) { err(44); return 0; }
	if (t == TY_WORD || k == TY_WORD) { err(56); return 0; }
	if (tval < lo) { err(52); return 0; }
	k = new_type(cls(t), host(t), cls(t) == K_INT && (lo < 0 || tval > 255) ? 2 : 1, lo, tval);
	next();
	return k;
}

/* ---- blocks for code ---- */
static u8 far_block;                    /* the one that is not full yet */
static u16 far_at;                      /* and where in it */
static u8 far_next(void) {
	if (!(far_mode & 8) && !pictures && far_pic != 16) {
		far_pic++;
		return (u8) (15 + far_pic);
	}
	if (far_low < (u8) (text_high + 3)) { return 0; }       /* (some room for the texts of units that are still to come) */
	far_low--;
	return far_low;
}
static void stub(struct sym* self) {    /* what stands for a procedure whose body comes later, or lies elsewhere */
	self->val = here;
	self->flag |= F_PLACED | F_JUMP;
	if (far_mode && unit_now && self->lev == 1) {
		self->flag |= F_FAR;
		jsr(RT_FARCALL);
		b1(0);
		w2(0);
	} else {
		b3(0x4c, 0);
	}
}
static u8 go_far(struct sym* self) {     /* 0: there is no block left, so it stays here */
	u16 room = (u16) (0xc000 - far_at), wanted = (u16) (512 << (far_mode & 7));
	u8 i;
	if (!far_block || room < wanted) {
		i = far_next();
		if (!i) { return 0; }
		far_block = i;
		far_at = 0xa000;
	}
	if (!(self->flag & F_JUMP)) { stub(self); }
	code_put((u16) (self->val + 3), far_block);
	near_here = here;
	here = far_at;
	far_now = far_block;
	return 1;
}
static void go_near(void) {
	far_at = here;
	here = near_here;
	far_now = 0;
}

/* ---- constants, plain ones and those with a type ---- */
static void typed(u8 t) {               /* the value of a variable that has one from the beginning, as bytes at here */
	struct type* p = &types[t];
	struct sym* s;
	u8 k = p->kind, c, i, b, any = 0;
	u16 at = here, n;
	i16 v;
	if (error) { return; }
	switch (k) {
	case K_ARRAY:
		c = p->base;
		n = (u16) (types[p->index].hi - types[p->index].lo + 1);
		if (cls(c) == K_CHAR && tok != T_LPAR) {
			b = constant();
			if (b == TY_CHAR) {
				tstr[0] = 1;
				tstr[1] = (u8) tval;
				b = TY_STR;
			}
			if (b != TY_STR) { err(32); return; }
			if (tstr[0] != n) { err(50); return; }
			for (i = 1; i <= tstr[0] && i; i++) { b1(tstr[i]); }
			next();
			return;
		}
		need(T_LPAR, 4);
		for (;;) {
			typed(c);
			n--;
			if (!n || error) { break; }
			need(T_COMMA, 3);
		}
		need(T_RPAR, 5);
		return;
	case K_RECORD:
		for (n = 0; n != p->size && !error; n++) { b1(0); }
		n = here;
		need(T_LPAR, 4);
		for (;;) {
			if (tok != T_ID) { err(41); return; }
			s = find(p->index);
			if (!s) { err(41); return; }
			next();
			need(T_COLON, 2);
			if (error) { return; }
			here = (u16) (at + s->val);
			typed(s->type);
			if (tok != T_SEMI) { break; }
			next();
		}
		here = n;
		need(T_RPAR, 5);
		return;
	case K_SET:
		n = p->size;
		for (i = 0; i != (u8) n; i++) { b1(0); }
		need(T_LBRA, 8);
		for (; !error; next()) {
			if (tok == T_RBRA && !any) { break; }
			any = 1;
			c = constant();
			v = tval;
			if (host(c) != host(p->base)) { err(44); return; }
			next();
			if (tok == T_RANGE) {
				next();
				constant();
				next();
			}
			for (; v <= tval && !error; v++) {
				n = (u16) (at + (u8) ((u8) ((u8) v >> 3) - (u8) ((u8) p->lo >> 3)));
				code_put(n, code_get(n) | (u8) (1 << (v & 7)));
			}
			if (tok != T_COMMA) { break; }
		}
		need(T_RBRA, 9);
		return;
	case K_STRING:
		c = constant();
		if (error) { return; }
		if (c == TY_CHAR) {
			tstr[0] = 1;
			tstr[1] = (u8) tval;
			c = TY_STR;
		}
		if (c != TY_STR) { err(32); return; }
		b = tstr[0];
		if (b > (u8) p->hi) { b = (u8) p->hi; }
		b1(b);
		for (i = 1; i <= (u8) p->hi && i; i++) { b1(i <= b ? tstr[i] : 0); }
		next();
		return;
	case K_REAL:
		c = constant();
		if (error) { return; }
		if (c == TY_INT || c == TY_WORD) {
			whole_to_real(tval, c == TY_WORD);
			c = TY_REAL;
		}
		if (c != TY_REAL) { err(25); return; }
		for (i = 0; i != 6; i++) { b1(treal[i]); }
		next();
		return;
	case K_PTR:
	case K_FILE:
		err(61);
		return;
	}
	c = constant();
	if (error) { return; }
	if (host(c) != host(t)) { err(44); return; }
	if (c == TY_WORD && t != TY_WORD) { err(56); return; }
	b1((u8) tval);
	if (p->size == 2) { b1((u8) ((u16) tval >> 8)); }
	next();
}

static void constants(void) {
	struct sym* s;
	u16 at;
	u8 block_;
	u8 t, i, n;
	u8* p;
	next();
	do {
		need_name();
		if (error) { return; }
		s = add(0, S_CONST, TY_INT, 0);
		next();
		if (tok == T_ASSIGN) { err(36); }
		if (tok == T_COLON) {
			next();
			t = type_spec();
			need(T_EQ, 6);
			if (error) { return; }
			s->kind = S_VAR;
			s->type = t;
			at = here;
			block_ = far_now;
			if (block_) {           /* its value stays in sight: other procedures may get its address */
				here = near_here;
				far_now = 0;
			}
			s->val = here;
			s->flag = F_STATIC;
			typed(t);
			if (block_) {
				near_here = here;
				here = at;
				far_now = block_;
			}
		} else {
			need(T_EQ, 2);
			if (tok == T_ID) {      /* (only here a name that is no constant is a missing semicolon) */
				p = 0;
				if (find(0)) { p = &find(0)->kind; }
				if (!p) { err(1); return; }
				if (*p != S_CONST && *p != S_STD) { err(1); return; }
			} else if (tok != T_INT && tok != T_REAL && tok != T_STR && tok != T_MINUS && tok != T_PLUS && tok != T_CARET) { err(1); return; }
			t = constant();
			if (error) { return; }
			s->type = t;
			s->val = (u16) tval;
			p = behind(s);
			if (t == TY_REAL) {
				for (i = 0; i != 6; i++) { p[i] = treal[i]; }
				reserve(6);
			} else if (t == TY_STR) {
				n = tstr[0];
				p[0] = n;
				for (i = 0; i != n; ) {
					i++;
					p[i] = tstr[i];
				}
				reserve(n);
				reserve(1);
			}
			next();
		}
		need(T_SEMI, 1);
	} while (more());
}

static void type_list(void) {
	struct sym* s;
	struct type* a;
	struct type* b;
	u8 t;
	next();
	do {
		need_name();
		if (error) { return; }
		s = find(0);
		if (!s || s->lev != level || !(s->flag & F_FORWARD) || s->kind != S_TYPE) { s = add(0, S_TYPE, 0, 0); }
		next();
		need(T_EQ, 6);
		t = type_spec();
		if (error) { return; }
		if (s->flag & F_FORWARD) {      /* pointers to it exist already */
			a = &types[s->type];
			b = &types[t];
			a->kind = b->kind;
			a->base = b->base;
			a->index = b->index;
			a->size = b->size;
			a->lo = b->lo;
			a->hi = b->hi;
			s->flag = 0;
			pending--;
		} else {
			s->type = t;
		}
		need(T_SEMI, 1);
	} while (more());
	if (pending) { err(42); }
}

/* Values that variables have from the beginning.  A var stands before the begin of its block, where nothing runs.  So the code for it is a piece on
 * its own: begin jumps to the first one, each of them to the next, and the last one back. */
u16 first_value, last_value;     /* where the first is, 0: none;  and the last one's jump */

static void value_begins(u8 here_) {
	if (here_) { return; }
	if (first_value) { patch(last_value, here); } else { first_value = here; }
}
static void value_ends(u8 here_) {
	if (!here_) { last_value = jump(0); }
}

static u8 type_of_value(void) {         /* what a variable is that is made for E; 0: that cannot be */
	u8 k = cls(E.t);
	if (E.k == O_TEXT || k == K_STRING) { return TY_STR; }
	if (k >= K_INT && k <= K_ENUM) { return whole_type(E.t); }
	if (E.t == TY_SET || k == K_FILE || k == K_NONE) { return 0; }
	return E.t;
}

/* = or := is in hand;  t: of which type, 0: that has to be found */
static void value(struct sym* s, u8 t, u8 here_) {
	struct opnd v;
	u16 over, at;
	u8 k = cls(t);
	next();
	if (k == K_FILE) { err(61); return; }
	if (tok == T_LPAR && (k == K_ARRAY || k == K_RECORD)) { /* its bytes, and then they are copied */
		over = here_ ? jump(0) : 0;
		at = here;
		typed(t);
		if (error) { return; }
		if (here_) { patch(over, here); }
		value_begins(here_);
		set(O_GLOB, t, at);
	} else {
		value_begins(here_);
		s->kind = S_DEV;                /* (it cannot be used in its own value) */
		expr();
		if (error) { return; }
		if (!t) { t = type_of_value(); }
		if (!t) { err(61); return; }
		conform(t);
		if (error) { return; }
	}
	hidden(&v, t);
	s->kind = S_VAR;
	s->type = t;
	s->val = v.v;
	store(&v);
	value_ends(here_);
}

static void group_of(u8 here_) {        /* some names, and what they are;  here_: among the statements */
	struct sym* s;
	struct sym* o;
	u8 n, t;
	n = name_list(0, S_VAR, &s);
	if (tok == T_ASSIGN && !error) {
		if (n != 1) { err(61); return; }
		value(s, 0, here_);
		return;
	}
	need(T_COLON, 2);
	t = type_spec();
	if (error) { return; }
	if (tok == T_EQ || tok == T_ASSIGN) {
		if (n != 1) { err(61); return; }
		value(s, t, here_);
		return;
	}
	if (tok == T_ABSOLUTE) {        /* in the place of another one */
		next();
		if (n != 1) { err(75); return; }
		if (tok == T_INT) {
			s->type = t;
			s->val = (u16) tval;
			s->flag = F_STATIC;
			next();
			return;
		}
		if (tok != T_ID) { err(75); return; }
		o = find(0);
		if (!o) { err(41); return; }
		if (o->kind != S_VAR && o->kind != S_REF) { err(75); return; }
		s->type = t;
		s->kind = o->kind;
		s->val = o->val;
		s->flag = o->flag;
		if (o->lev == 1) { s->flag = F_STATIC; } else if (o->lev != level) { err(75); }
		next();
		n = 0;
	}
	while (n) {
		s->type = t;
		s->val = room_for(types[t].size);
		s = follow(s);
		n--;
	}
}
/* (oscar64: a continue in a do ... while goes back to the do, and does not ask whether to go on) */
static void variables(void) {
	next();
	do {
		group_of(0);
		need(T_SEMI, 1);
	} while (more());
}
ENTRY void declare_here(void) {
	next();
	group_of(1);
}

/* ---- procedures ---- */
static u16 params_size;

static u8 named_type(void) {            /* only its name can stand here, or string;  its word stays in hand */
	struct sym* y;
	if (tok == T_STRING) { return TY_STR; }
	if (tok != T_ID) { err(36); return 0; }
	y = find(0);
	if (!y) { err(36); return 0; }
	if (y->kind != S_TYPE) { err(36); return 0; }
	return y->type;
}

static void parameters(struct sym* self) {
	struct sym* s;
	u8 n, k, t;
	u16 at = 0;
	if (tok == T_LPAR) {
		do {
			next();
			k = S_VAR;
			if (tok == T_VAR) {
				k = S_REF;
				next();
			} else if (tok == T_CONST) { next(); }
			n = name_list(0, k, &s);
			if (error) { return; }
			self->n += n;
			need(T_COLON, 2);
			t = named_type();
			if (error) { return; }
			if (k != S_REF && cls(t) == K_FILE) { err(67); return; }
			while (n) {
				s->type = t;
				s->val = at;
				at += k == S_REF ? 2 : types[t].size;
				s = follow(s);
				n--;
			}
			next();
		} while (tok == T_SEMI);
		need(T_RPAR, 5);
	}
	params_size = at;
}

static void procedure(struct sym* outer, u8 is_function) {
	struct sym* self;
	struct sym* p;
	struct sym* q;
	u16 mark, outer_locals = local_n, outer_exits = exits, outer_first = first_value, outer_last = last_value;
	struct sym* outer_function = in_function;
	u8 types_before, n, i, outer_labels = open_labels, outer_forwards = open_forwards, keep, k;

	if (outer) {                            /* its own body comes later: until then a jump stands for it */
		if (!(outer->flag & F_PLACED)) {
			stub(outer);
		}
	}
	next();
	need_name();
	if (error) { return; }
	self = find(0);
	keep = 0;
	if (self) {
		if (self->kind == S_PROC && self->unit == unit_now && self->lev == level && (self->flag & F_FORWARD)) { keep = 1; }
	}
	if (keep) {                             /* the heading was there already */
		next();
		self->flag ^= F_FORWARD;
		open_forwards--;
		outer_forwards--;
		level++;
		mark = names_top();
		p = follow(self);
		if (tok == T_LPAR || tok == T_COLON) {  /* and here it is again: the same, but for the names */
			n = self->n;
			self->n = 0;
			parameters(self);
			if (error) { return; }
			if (self->n != n) { err(207); return; }
			q = names_at(mark);
			while (n) {
				if (p->kind != q->kind || p->type != q->type) { err(207); return; }
				p = follow(p);
				q = follow(q);
				n--;
			}
			k = 0;
			if (tok == T_COLON) {
				next();
				k = named_type();
				next();
			}
			if (error) { return; }
			if (k != self->type) { err(207); return; }
			n = 0;
		} else {
			n = self->n;
			params_size = 0;
			while (n) {
				for (i = 0; i != p->len; i++) { tname[i] = p->name[i]; }
				tname_len = p->len;
				params_size = (u16) (p->val + (p->kind == S_REF ? 2 : types[p->type].size));
				add(0, p->kind, p->type, p->val);
				p = follow(p);
				n--;
			}
		}
		n = 0;
	} else {
		self = add(0, S_PROC, 0, 0);
		next();
		mark = names_top();
		level++;
		if (level > 8) { err(99); }
		parameters(self);
		n = self->n;
		if (is_function) {
			need(T_COLON, 2);
			if (error) { return; }
			types_before = named_type();
			if (error) { return; }
			k = cls(types_before);
			if (k == K_ARRAY || k == K_RECORD || k == K_SET || k == K_FILE) { err(48); return; }
			self->type = types_before;
			next();
		}
	}
	need(T_SEMI, 1);
	if (error) { return; }
	types_before = type_n;
	if (tok == T_FORWARD || in_interface) {
		if (tok == T_FORWARD) {
			next();
			need(T_SEMI, 1);
		}
		stub(self);
		self->flag |= F_FORWARD;
		open_forwards++;
		outer_forwards++;
	} else if (tok == T_EXTERNAL || tok == T_OVERLAY) {
		err(200);
	} else {
		local_n = (u16) (params_size + 2);
		if (self->type) {
			self->ext = local_n;
			local_n += types[self->type].size;
		}
		exits = 0;
		open_labels = 0;
		open_forwards = 0;
		first_value = 0;
		if (self->type) { in_function = self; }
		deeper(5);
		k = far_mode && unit_now && level == 2;
		if (k && !(far_mode & 16) && (u16) (data_top - here) > 16384) { k = 0; }
		if (k) { k = go_far(self); }
		block(self);
		if (k) { go_near(); }
		deep -= 5;
		need(T_SEMI, 1);
	}
	if (error) { return; }
	names_drop(mark, n);
	type_n = types_before;
	level--;
	local_n = outer_locals;
	exits = outer_exits;
	first_value = outer_first;
	last_value = outer_last;
	in_function = outer_function;
	open_labels = outer_labels;
	open_forwards = outer_forwards;
}

ENTRY void declarations(struct sym* self) {
	for (;;) {
		if (error) { return; }
		switch (tok) {
		case T_LABEL:
			do {
				next();
				if (tok == T_INT) { number_name(); } else { need_name(); }
				if (error) { return; }
				add(0, S_LABEL, 0, 0);
				next();
			} while (tok == T_COMMA);
			need(T_SEMI, 1);
			continue;
		case T_CONST: constants(); continue;
		case T_TYPE: type_list(); continue;
		case T_VAR: variables(); continue;
		case T_PROCEDURE: procedure(self, 0); continue;
		case T_FUNCTION: procedure(self, 1); continue;
		case T_OVERLAY: err(200); return;
		}
		return;
	}
}

static void block(struct sym* self) {
	u16 params = params_size, size_at = 0;
	u8 f, k;

	declarations(self);
	if (error) { return; }
	if (tok != T_BEGIN) { err(12); return; }
	if (open_forwards) { err(73); return; }
	f = fp_of(level);
	if (self) {
		if ((self->flag & F_FAR) && far_now) {
			patch((u16) (self->val + 4), here);
		} else if (self->flag & F_FAR) {        /* there was still room for it here */
			code_put(self->val, 0x4c);
			patch((u16) (self->val + 1), here);
		} else if (self->flag & F_JUMP) { patch((u16) (self->val + 1), here); } else { self->val = here; }
		self->flag |= F_PLACED | F_OPEN;
		jsr(RT_ENTER);
		b1(f);
		w2(params);
		size_at = here;
		w2(0);
	} else {
		code_main = here;
	}
	if (first_value) {
		b3(0x4c, first_value);
		patch(last_value, here);
	}
	do_compound();
	if (open_labels) { err(40); return; }
	chain_here(exits);
	if (!self) {
		b3(0x4c, RT_HALT);
		return;
	}
	patch(size_at, (u16) (local_n - params));
	self->flag &= (u8) ~F_OPEN;
	if (self->type) {
		k = cls(self->type);
		if (k == K_STRING) {
			jsr(RT_LEAVESTR);
			b1(f);
			w2(params);
			w2(self->ext);
			return;
		}
		set(O_LOC, self->type, self->ext);
		E.lev = level;
		load();
	}
	jsr(RT_LEAVE);
	b1(f);
	w2(params);
}

u8 compile(u16 first, u16 stop) {
	here = first;
	data_top = far_mode ? 0xa000 : 0xc000;
	far_now = 0;
	far_low = FAR_TOP;
	far_pic = 0;
	far_over = 0;
	far_block = 0;
	pictures = 0;
	stop_at = stop;
	names_begin();
	level = 1;
	pending = 0;
	open_forwards = 0;
	params_size = 0;
	first_value = 0;
	code_main = 0;
	do_statements_begin();
	expr_begin();
	scan_begin();
	next();
	if (word == W_UNIT) {
		do_unit_alone();
		if (error) { return error; }
		code_main = here;
		if (first_value) {
			b3(0x4c, first_value);
			patch(last_value, here);
		}
		b3(0x4c, RT_HALT);
		return error;
	}
	if (tok == T_PROGRAM) {
		next();
		need_name();
		next();
		if (tok == T_LPAR) {
			do {
				next();
				if (tok != T_ID) { err(41); }
				next();
			} while (tok == T_COMMA);
			need(T_RPAR, 5);
		}
		need(T_SEMI, 1);
	}
	if (word == W_USES) { do_uses(); }
	block(0);
	if (!error && tok != T_DOT) { err(10); }
	return error;
}

ENTRY u8 compile_all(u16 first, u16 stop, u8 block_, u8 mode) {
	u8 e;
	far_mode = mode;
	stop_block = block_;
	if (mode != 255) {
		src_begin();
		return compile(first, stop);
	}
	far_mode = 0;
	for (;;) {
		src_begin();
		e = compile(first, stop);
		if (!unit_n || (e && e != 98)) { return e; }
		if (!e) {
			if (far_mode || (u16) (data_top - here) > 1024) { return 0; }
			far_mode = 1;           /* nothing would be left for the program to work with */
		} else if (pictures && far_pic) {
			far_mode |= 8;
		} else if (!far_mode) {
			far_mode = 1;
		} else if (far_over && (far_mode & 7) != 4) {
			far_mode++;
		} else if (!(far_mode & 16)) {
			far_mode |= 16;
		} else { return e; }
	}
}
