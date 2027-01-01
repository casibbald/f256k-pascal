/* decl.c: constants, types, variables, procedures, and the program as a whole. */
#include "expr.h"
#include "stmt.h"
#include "rare.h"
#include "decl.h"
#include "scan.h"

u16 code_main;
static u8 pending;                      /* pointers to types that are not known yet */
u8 open_forwards;
static u8 type_spec(void);
static void method_heading(u8 owner);
u8 variant;
u8 class_waits;                  /* what was read is class; and nothing more: the rest comes later in the same list */
static struct sym* naming;               /* the name whose type is being read, 0: it has none */
static void block(struct sym* self);

static void tell(u8 job, u8 x, u8 t, u16 at) {  /* large.c: something that may have ansistrings in it */
	if (!large_used) { return; }
	set(O_GLOB, t, at);
	table_job_at(job, x);
}
static u8 ordinal(u8 t) { return cls(t) >= K_INT && cls(t) <= K_ENUM; }

/* ---- types ---- */
/* names that share a type: how many; the first in *first */
static u8 more(void) {                  /* does this list of declarations go on? */
	if (error || (word && word < W_ASM) || (word >= W_CONSTRUCTOR && word <= W_OPERATOR)) { return 0; }
	if (unit_sym && tok == T_END) { return 0; }
	return tok != T_BEGIN && tok != T_LABEL && tok != T_CONST && tok != T_TYPE && tok != T_VAR && tok != T_PROCEDURE && tok != T_FUNCTION
		&& tok != T_OVERLAY;
}

ENTRY u16 class_fields_(u8 owner, u16 at) {   /* the size so far; also what a variant has in its brackets */
	struct sym* s;
	u8 n, t;
	u16 most, part;
	while (tok != T_CASE && tok != T_END && tok != T_RPAR && !error) {
		if (word >= W_PRIVATE && word <= W_PUBLIC) {    /* (nobody looks whether it is kept) */
			next();
			if (tok == T_COLON) { next(); }
			continue;
		}
		if (tok == T_PROCEDURE || tok == T_FUNCTION || word == W_CONSTRUCTOR || word == W_DESTRUCTOR) {
			types[owner].size = at;         /* (one may have the whole record as a parameter) */
			method_heading(owner);
			if (types[owner].hi) { continue; }      /* (in a class more fields may follow) */
			if (tok != T_PROCEDURE && tok != T_FUNCTION && word != W_PROPERTY && (word < W_PRIVATE || word > W_PUBLIC)) { return at; }
			continue;
		}
		if (word == W_PROPERTY) {
			property_spec(owner);
			continue;
		}
		n = name_list(owner, S_FIELD, &s);
		need(T_COLON, 2);
		t = type_spec();
		if (t == owner) { err(36); }
		if (error) { return at; }
		while (n) {
			s->type = t;
			s->val = at;
			tell(JOB_FIELD, owner, t, at);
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
		variant++;
		part = class_fields_(owner, at);
		variant--;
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
	struct sym* own = naming;
	naming = 0;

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
		if (s->kind == S_WORD && word == W_CLASS) { 
			job_sym = own;
			lacks();
			return do_job(JOB_CLASS_TYPE);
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
		} else if (s->kind == S_TYPE && !s->type) {     /* a pointer in it to its own kind */
			s->type = new_type(K_NONE, 0, 0, 0, 0);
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
	case T_PROCEDURE:
	case T_FUNCTION: return heading_spec();
	case T_ARRAY:
		next();
		if (tok == T_OF) {              /* one that can grow */
			next();
			k = type_spec();
			return error ? 0 : table_job_at(JOB_GROWS, k);
		}
		if (tok != T_LBRA) { err(8); return 0; }
		return array_of();
	case T_RECORD:
		next();
		if (own && own->type) {         /* pointers to it exist already */
			t = own->type;
			types[t].kind = K_RECORD;
		} else {
			t = new_type(K_RECORD, 0, 0, 0, 0);
			if (own) { own->type = t; }     /* its methods and pointers may name it */
		}
		types[t].index = t;
		types[t].size = class_fields_(t, 0);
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
			if (cls(k) == K_FILE || (large_used && table_job_at(JOB_HAS, k))) { err(68); return 0; }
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
	if (!ordinal(t) && cls(t) != K_LONG) { err(51); return 0; }
	next();
	need(T_RANGE, 11);
	k = constant();
	if (error) { return 0; }
	if ((cls(t) == K_LONG || cls(k) == K_LONG) && is_number(t) && is_number(k)) {   /* (such a one is not a part, but all of them) */
		next();
		return TY_LONG;
	}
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
#ifndef PARTS
u8 far_more;                            /* 39: a very large program that is never started from the Editor may have the blocks from 40 on too.  (The K2's compiler lies there) */
static u8 far_further(void) {
	if (!far_more) { return 0; }
	do { far_more++; } while (far_more == 46 || far_more == 51 || far_more == 54 || far_more == 55 || far_more == 58);      /* those are the run-time's */
	return far_more < 64 ? far_more : 0;
}
#endif
static u8 far_next(void) {
	if (!(far_mode & 8) && !pictures && far_pic != 16) {
		far_pic++;
		return (u8) (15 + far_pic);
	}
#ifndef PARTS
	if (far_low < (u8) (text_high + 3)) { return far_further(); }
#endif
	if (far_low < (u8) (text_high + 3)) { return 0; }       /* (some room for the texts of units that are still to come) */
	far_low--;
	return far_low;
}
static void stub(struct sym* self) {    /* what stands for a procedure whose body comes later, or lies elsewhere */
#ifndef PARTS
	if (self->lev == 1) { tp_here(); }
#endif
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
static void stub_or_not(struct sym* self) {
#ifndef PARTS
	u8 wanted;
	if (tight && self->lev == 1) {
		wanted = tp_new();
		self->ext = tp_last();
		if (!wanted && !self->slot) {
			self->val = here;
			self->flag |= F_PLACED;
			return;
		}
	}
#endif
	stub(self);
}
#ifndef PARTS
static u16 tp_cur;                      /* the number of this procedure, of level 2 */
#endif
static u8 go_far(struct sym* self) {     /* 0: there is no block left, so it stays here */
	u16 room = (u16) (0xc000 - far_at), wanted = (u16) (512 << (far_mode & 7));
	u8 i;
#ifndef PARTS
	if (tight) {
		wanted = far_size(tp_cur);
		if (!wanted) { wanted = 1024; }
	}
#endif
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
#ifndef PARTS
	far_fresh = far_at == 0xa000;
	tight_over = 0;
#endif
	far_now = far_block;
	return 1;
}
static void go_near(void) {
#ifndef PARTS
	if (tight) { far_was(tp_cur, tight_over ? 0x2000 : (u16) (here - far_at)); }
#endif
	far_at = here;
	here = near_here;
	far_now = 0;
}

/* ---- constants, plain ones and those with a type ---- */
static void constants(void) {
	struct sym* s;
	struct sym* o;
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
				o = find(0);
				if (!o) { err(1); return; }
				if (o->kind != S_CONST && o->kind != S_STD) { err(1); return; }
			} else if (tok != T_INT && tok != T_REAL && tok != T_STR && tok != T_MINUS && tok != T_PLUS && tok != T_CARET) { err(1); return; }
			t = constant();
			if (error) { return; }
			s->type = t;
			s->val = (u16) tval;
			s->ext = thigh;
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
		naming = s;
		t = type_spec();
		if (error) { return; }
		if (class_waits) {
			class_waits = 0;
			if (!(s->flag & F_FORWARD)) { pending++; }
			s->flag = F_FORWARD;
		} else if (s->flag & F_FORWARD) {       /* pointers to it exist already */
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
	if (!here_) { last_value = jump_long(0); }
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
		if (here_) { land(over, here); }
		value_begins(here_);
		set(O_GLOB, t, at);
	} else {
		value_begins(here_);
		s->kind = S_DEV;                /* (it cannot be used in its own value) */
		if (t) {
			value_for(t);
		} else {
			expr();
			if (error) { return; }
			t = type_of_value();
			if (!t) { err(61); return; }
			conform(t);
		}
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
		if (n != 1) { err(75); return; }
		job_sym = s;
		absolute(t);
		return;
	}
	while (n) {
		s->type = t;
		s->val = room_for(types[t].size);
		tell(JOB_NOTE, 0, t, s->val);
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
u16 params_size;

static void rest_of_heading(struct sym* self, u8 is_function) {         /* behind the name */
	u8 t, k;
	parameters(self);
	if (!is_function) { return; }
	need(T_COLON, 2);
	if (error) { return; }
	t = named_type();
	if (error) { return; }
	k = cls(t);
	if (k == K_FILE) { err(48); return; }
	self->type = t;
	next();
}
static void method_heading(u8 owner) {  /* in a record: its body comes later */
	struct sym* self;
	u16 mark;
	u8 is_function = tok == T_FUNCTION, create = word == W_CONSTRUCTOR, slot = word == W_DESTRUCTOR, abstract;
	next();
	need_name();
	if (error) { return; }
	method_before(owner);
	self = add(owner, S_PROC, 0, 0);
	if ((slot || create) && !types[owner].hi) { err(224); }
	next();
	mark = names_top();
	level++;
	params_size = 2;
	rest_of_heading(self, is_function);
	level--;
	if (tok != T_END) { need(T_SEMI, 1); }
	job_sym = self;
	abstract = method_ends(slot, owner);
	if (error) { return; }
	names_drop(mark, self->n);
	if (abstract) {                         /* whoever calls that is told so */
		self->val = here;
		self->flag |= F_PLACED;
		b2(0xa9, 150);
		jsr(RT_RTERROR);
		return;
	}
	stub_or_not(self);
	self->flag |= F_FORWARD;
	if (create) { self->flag |= F_CREATE; }
	open_forwards++;
}

#ifndef PARTS
static u8 is_failed(void) {             /* the name in hand: failed */
	static const u8 letters_[] = { 'F', 'A', 'I', 'L', 'E', 'D' };
	u8 i;
	if (tname_len != 6) { return 0; }
	for (i = 0; i != 6; i++) {
		if (tname[i] != letters_[i]) { return 0; }
	}
	return 1;
}
#endif
static void procedure(struct sym* outer, u8 is_function) {
	struct sym* self;
	struct sym* p;
	struct sym* q;
#ifndef PARTS
	u16 start;
	u8 vector = 0, fails;
#endif
	u16 mark, outer_locals = local_n, outer_exits = exits, outer_first = first_value, outer_last = last_value;
	struct sym* outer_function = in_function;
	u8 types_before, n, outer_labels = open_labels, outer_forwards = open_forwards, keep, k, owner = 0, outer_self = self_t, outer_lev = self_lev;
	struct sym* outer_method = self_method;

	if (outer) {                            /* its own body comes later: until then a jump stands for it */
		if (!(outer->flag & F_PLACED)) {
			stub(outer);
		}
	}
	next();
#ifndef PARTS
	fails = bare && level == 1 && is_failed();
#endif
	own_heading = is_function == 2;
	if (own_heading) {
		if (own_begins()) { self = job_sym; } else { self = 0; }
	} else {
		need_name();
		if (error) { return; }
		self = find(0);
	}
	if (error) { return; }
	keep = 0;
	params_size = 0;
	if (self && self->kind == S_TYPE && lin[at] == '.') {   /* TVec2.Add */
		self_t = self->type;
		if (is_class(self_t)) { self_t = types[self_t].base; }
		next();
		next();
		if (tok != T_ID || cls(self_t) != K_RECORD) { err(217); return; }
		owner = types[self_t].index;
		self = find(owner);
		self_method = self;
		if (!self || !(self->flag & F_FORWARD) || self->unit != unit_now || self->lev != level) { err(217); return; }
		self_lev = (u8) (level + 1);
		params_size = 2;
	}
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
			names_again(p, n);
		}
		n = 0;
	} else {
		self = add(0, S_PROC, 0, 0);
		next();
		mark = names_top();
		level++;
		if (level > 8) { err(99); }
		rest_of_heading(self, is_function);
		n = self->n;
		if (own_heading) {
			job_sym = self;
			own_named();
		}
	}
	own_heading = 0;
	need(T_SEMI, 1);
	if (error) { return; }
	if (word == W_INTERRUPT) {              /* called by the machine */
		if (self->n || self->type || level != 2) { err(216); return; }
		self->slot = SLOT_INTERRUPT;
		next();
#ifndef PARTS
		if (bare && tok == T_INT) {     /* interrupt $FFFE: and there its address goes */
			vector = (u8) ((u8) ((u8) tval - 0xf8) >> 1);
			if ((u16) tval < 0xfffa || ((u8) tval & 1) || vector > 3) { err(233); return; }
			next();
		}
#endif
		need(T_SEMI, 1);
	}
	types_before = type_n;
	if (tok == T_FORWARD || in_interface) {
		if (tok == T_FORWARD) {
			next();
			need(T_SEMI, 1);
		}
		stub_or_not(self);
		self->flag |= F_FORWARD;
		open_forwards++;
		outer_forwards++;
	} else if (tok == T_EXTERNAL || tok == T_OVERLAY) {
		err(200);
	} else {
#ifndef PARTS
		start = here;
		if (tight && level == 2) {
			if (self->flag & (F_JUMP | F_PLACED)) {
				tp_cur = self->ext;
				k = tp_is_used(tp_cur);
			} else {
				k = tp_new();
				tp_cur = tp_last();
			}
			if (fails) {                    /* (the pieces in front of the program call it) */
				if (self->n != 2 || self->type) { err(216); return; }
				k = 1;
			}
			if (!k && !self->slot) { tp_away = 1; }
		}
#endif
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
		if (owner) {
			tname[0] = 'S';
			tname[1] = 'E';
			tname[2] = 'L';
			tname[3] = 'F';
			tname_len = 4;
			k = hi_of(self_t);
			if (k) { add(0, S_CVAL, k, 0); } else { add(0, S_REF, self_t, 0); }
		}
		deeper(5);
		k = far_mode && unit_now && level == 2 && self->slot != SLOT_INTERRUPT;
#ifndef PARTS
		if (tp_away) { k = 0; }
#endif
		if (k && !(far_mode & 16) && (u16) (data_top - here) > 16384) { k = 0; }
		if (k) { k = go_far(self); }
		block(self);
		if (k) { go_near(); }
#ifndef PARTS
		if (fails) { bare_failed = self->val; }
		if (vector) {
			bare_vector[vector - 1] = self->val;
			bare_vectors = 1;
		}
		if (level == 2 && tp_away) {
			tp_away = 0;
			if (!error) { here = start; }
			label();
		}
#endif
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
	self_t = outer_self;
	self_lev = outer_lev;
	self_method = outer_method;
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
		case T_ID:
			if (word == W_OPERATOR) {
				procedure(self, 2);
				continue;
			}
			if (word == W_CONSTRUCTOR || word == W_DESTRUCTOR) {
				procedure(self, 0);
				continue;
			}
		}
		return;
	}
}

static void block(struct sym* self) {
	u16 params = params_size;
	u8 k;

	calls_begin();
	declarations(self);
	if (error) { return; }
	calls_begin();
	if (tok != T_BEGIN) { err(12); return; }
	if (open_forwards) { err(73); return; }
	if (self) {
		if ((self->flag & F_FAR) && far_now) {
			patch((u16) (self->val + 4), here);
		} else if (self->flag & F_FAR) {        /* there was still room for it here */
			code_put(self->val, 0x4c);
			patch((u16) (self->val + 1), here);
		} else if (self->flag & F_JUMP) { patch((u16) (self->val + 1), here); } else {
			self->val = here;
#ifndef PARTS
			if (level == 2) { tp_here(); }
#endif
		}
		self->flag |= F_PLACED | F_OPEN;
		if (self->slot == SLOT_INTERRUPT) { do_job(JOB_INTERRUPT_BEGINS); }
		E.v = params;
		job_sym = self;
		table_job_at(JOB_ENTERS, 0);
#ifndef PARTS
		tight_procedure();
#endif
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
		b3(0x4c, rt(RT_HALT));
		if (large_used) { table_job_at(JOB_PROGRAM_ENDS, 0); }
		return;
	}
	calls_begin();
	k = 0;
	self->flag &= (u8) ~F_OPEN;
	if (self->type) {
		k = cls(self->type);
		set(O_LOC, self->type, self->ext);
		E.lev = level;
		if (k == K_ARRAY || k == K_RECORD || k == K_SET) { address(); } else if (k != K_STRING) { load(); }
	}
	job_sym = self;
	if (large_used) { table_job_at(JOB_LEAVES, 0); }
	table_job_at(JOB_LEFT, k);
	job_sym = self;
	if (large_used) { table_job_at(JOB_ENDED, 0); }
}

u8 compile(u16 first, u16 stop) {
	here = first;
	data_top = far_mode ? 0xa000 : 0xc000;
	far_now = 0;
	far_low = FAR_TOP;
	far_pic = 0;
	far_over = 0;
	far_block = 0;
#ifndef PARTS
	if (far_more) { far_more = 39; }
#endif
#ifndef PARTS
	if (tight) { tight_begins(); }
#endif
	pictures = 0;
	stop_at = stop;
	names_begin();
	level = 1;
	pending = 0;
	naming = 0;
	class_waits = 0;
	open_forwards = 0;
	params_size = 0;
	first_value = 0;
	code_main = 0;
	do_statements_begin();
	expr_begin();
	scan_begin();
#ifndef PARTS
	bare_begin();
#endif
	next();
#ifndef PARTS
	bare_pieces();
	if (error) { return error; }
#endif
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
#ifndef PARTS
	bare_ends();
#endif
	return error;
}

#ifndef PARTS
/* The same with tight code: again and again, until nothing changes any more */
static u8 compile_tight(u16 first) {
	u8 e, n = 0;
	far_mode = 0;
	tight = 0;
	for (;;) {
		n++;
		if (n == 60) { return 98; }
		if (!far_over || !tight) { tight++; }   /* (what did not fit gets more room, and the rest is as it was) */
		if (tight == 1 && !far_over) { far_sizes_begin(); }
		src_begin();
		e = compile(first, 0);
		if (bare) {
			if (e) { return e; }
			if (bare_done()) { return 0; }
			continue;
		}
		if (!e && !far_over && !far_mode && unit_n && (u16) (data_top - here) <= 1024) { e = 98; }
		if (!e && !far_over && far_mode && !(far_mode & 16) && (u16) (data_top - here) < 12288) { e = 98; }      /* rather more room for the stack */
		if (e) {
			if (e != 98 || !unit_n) { return e; }
			if (pictures && far_pic && !(far_mode & 8)) {
				far_mode |= 8;
			} else if (!far_mode) {
				far_mode = 1;
			} else if (!(far_mode & 16)) {
				far_mode |= 16;
			} else { return e; }
			tight = 0;
			far_over = 0;
		} else if (!far_over && tight > 2 && !tight_failed && (!tight_changed || tight_wanted == 2)) { return 0; }
	}
}
#endif
ENTRY u8 compile_all(u16 first, u16 stop, u8 block_, u8 mode) {
	u8 e;
#ifndef PARTS
	tight = 0;
	if (mode == 255) { bare = 0; }
	if (tight_wanted || bare) {
		if (mode == 255) { return compile_tight(first); }
		tight = TIGHT_AGAIN;
	}
#endif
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
#ifndef PARTS
		if (bare && (!e || e == 98)) { return compile_tight(first); }
#endif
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
