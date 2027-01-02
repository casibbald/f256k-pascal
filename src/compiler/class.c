/* class.c: classes, their properties, and what is done with objects;  try and raise.
 *
 * A variable of a class is a pointer whose lo is 2.  What it points to is a record of its own: base is that of the ancestor, lo how many virtual methods there
 * are, hi the type of the pointer.  The pointer's hi is where the class's table lies (src/run/65c02/objects.s). */
#include "expr.h"
#include "scan.h"
#include "stmt.h"
#include "decl.h"
#include "rare.h"

static u8 is_word(const char* w) {
	u8 i = 0;
	while (w[i]) {
		if (i == tname_len || tname[i] != w[i]) { return 0; }
		i++;
	}
	return i == tname_len;
}
static u8 table_word(u16 at_, u8 high) { return code_get((u16) (at_ + high)); }

/* The table of a class whose names begin at mark */
static void class_table(u8 t, u16 mark) {
	u8 r = types[t].base, old = 0, n = lo_of(r), i, high;
	u16 from = 0, at_ = here;
	struct sym* s;
	struct sym* end;
	i = types[r].base;
	if (i) {
		old = lo_of(i);
		i = hi_of(i);
		from = table_of(i);
	}
	label();
	types[t].hi = (i16) at_;
	w2(from);
	w2(types[r].size);
	for (i = 1; i <= n; i++) {
		if (i <= old) {
			from += 2;
			high = table_word((u16) (from + 2), 1);
			b1(table_word((u16) (from + 2), 0));
			b1(high);
		} else { w2(RT_NODESTROY); }
	}
	s = names_at(mark);
	end = names_at(names_top());
	while (s != end && !error) {
		i = 0;
		if (s->kind == S_PROC) {
			i = s->n;
			if (s->owner == r && s->slot) { patch((u16) (at_ + 2 + 2 * s->slot), s->val); }
		}
		s = follow(s);
		while (i) {
			s = follow(s);
			i--;
		}
	}
	label();
}

/* class(ancestor) ... end;  job_sym: the name it gets, 0: none */
static u8 class_type_(void) {
	struct sym* own = job_sym;
	u8 t, r, y;
	u16 mark, size = 2;
	next();
	if (!own || level != 1 || far_now) { err(224); return 0; }
	t = own->type;
	if (!t) {
		t = new_type(K_PTR, 0, 2, 2, 0);
		own->type = t;
	}
	types[t].kind = K_PTR;
	types[t].size = 2;
	types[t].lo = 2;
	types[t].hi = 0;
	if (tok == T_SEMI) {
		class_waits = 1;
		return t;
	}
	r = new_type(K_RECORD, 0, 2, 1, 0);
	types[r].index = r;
	types[r].hi = (i16) t;
	types[t].base = r;
	if (tok == T_LPAR) {
		next();
		y = named_type();
		if (error) { return 0; }
		if (!is_class(y) || y == t) { err(223); return 0; }
		y = types[y].base;
		if (!y) { err(223); return 0; }
		size = types[y].size;
		types[r].base = y;
		types[r].lo = types[y].lo;
		next();
		need(T_RPAR, 5);
	}
	mark = names_top();
	if (tok != T_SEMI) {
		size = class_fields(r, size);
		need(T_END, 14);
	}
	types[r].size = size;
	class_table(t, mark);
	return t;
}

/* A method in a record or a class: what its name means to the ancestors, before anything behind the name is read ... */
static struct heading old_heading;
static u8 old_slot;
static void method_before_(u8 owner) {
	struct sym* f = 0;
	old_slot = 0;
	owner = types[owner].base;
	if (owner) { f = find_member(owner); }
	if (f) {
		if (f->kind == S_PROC) {
			old_slot = f->slot;
			heading_of(&old_heading, f);
		}
	}
}
/* ... and virtual, override, abstract at the end.  slot: 1 for a destructor;  1: it is abstract */
static u8 method_ends_(u8 slot, u8 owner) {
	struct heading now;
	u8 abstract = 0;
	while (word >= W_VIRTUAL && word <= W_ABSTRACT && !error) {
		if (!types[owner].hi) { err(224); }
		if (word == W_ABSTRACT) {
			abstract = 1;
		} else if (word == W_VIRTUAL) {
			if (!slot) {
				types[owner].lo++;
				slot = lo_of(owner);
			}
		} else if (!slot) {
			slot = old_slot;
			if (!slot) { err(228); return 0; }
			heading_of(&now, job_sym);
			if (!alike(&old_heading, &now)) { err(207); return 0; }
		}
		next();
		if (tok != T_END) { need(T_SEMI, 1); }
	}
	job_sym->slot = slot;
	return abstract;
}

/* property name: type read this write that */
static void property_spec_(u8 owner) {
	struct sym* s;
	struct sym* f;
	struct heading h;
	u8 t, w;
	next();
	need_name();
	if (error) { return; }
	s = add(owner, S_PROP, 0, 0);
	s->flag = PROP_NO_READ | PROP_NO_WRITE;
	next();
	need(T_COLON, 2);
	t = named_type();
	if (error) { return; }
	s->type = t;
	next();
	while (tok == T_ID && !error) {
		w = is_word("WRITE");
		if (!w && !is_word("READ")) { err(1); return; }
		next();
		if (tok != T_ID) { err(41); return; }
		f = find_member(owner);
		if (!f) { err(41); return; }
		s->flag &= (u8) (w ? ~PROP_NO_WRITE : ~PROP_NO_READ);
		if (f->kind == S_PROC) {
			heading_of(&h, f);
			if (w) {
				if (h.n != 1 || h.gives) { err(216); return; }
				param(&h);
				if (p_type != t) { err(216); return; }
				s->lev = p_kind;
				s->slot = f->slot;
				s->flag |= PROP_SETS;
			} else {
				if (h.n || h.gives != t) { err(216); return; }
				s->n = f->slot;
				s->flag |= PROP_GETS;
			}
		} else if (f->kind != S_FIELD || f->type != t) { err(44); return; }
		if (w) { s->ext = f->val; } else { s->val = f->val; }
		next();
	}
	if (tok != T_END) { need(T_SEMI, 1); }
}

/* class.Create(...): a new object;  the dot is in hand */
static void construct_(u8 t) {
	struct sym* f;
	struct opnd l;
	u8 k;
	next();
	if (tok != T_ID) { err(41); return; }
	k = types[t].base;
	f = find_member(k);
	k = 0;
	if (f) {
		if (f->kind == S_PROC) { k = f->flag & F_CREATE; }
		if (!k) { err(41); return; }
	} else if (!is_word("CREATE")) { err(41); return; }
	next();
	ax_const(table_of(t));
	jsr(RT_NEWOBJ);
	set(O_AX, t, 0);
	if (k) {
		push_ax(&l);
		jsr(RT_PUSH2);
		direct = 1;
		call(f);
		b1(0x68);
		b1(0xfa);
		set(O_AX, t, 0);
	} else { no_arguments(); }
}
/* obj.Free, and obj.Destroy from outside: E is the object */
static void free_object_(void) {
	address();
	jsr(RT_FREEOBJ);
	set(O_AX, TY_NONE, 0);
	no_arguments();
}
static u8 is_free_(void) { return is_word("FREE") || is_word("DESTROY"); }

/* does an object of the class u do where one of t is wanted? */
static u8 class_fits_(u8 t, u8 u) {
	t = types[t].base;
	u = types[u].base;
	while (u) {
		if (u == t) { return 1; }
		u = types[u].base;
	}
	return 0;
}
/* a statement that begins with (object as class) or class(object);  1: it goes on with := */
static u8 object_first_(void) {
	called = 0;
	starts_here = 1;
	factor();
	if (called) {
		if (E.t) { err(7); }
		return 0;
	}
	if (E.k == O_AX) { err(7); }
	if (E.k != O_ADR && E.k != O_IDX) { err(41); }
	return 1;
}
static u8 class_named(void) {           /* the name of a class must come; it is read over */
	u8 y = named_type();
	if (error) { return 0; }
	if (!is_class(y)) { err(223); return 0; }
	next();
	return y;
}
static void ask(u8 y) {                 /* is AX one of the class y?  A and the flags */
	const_to(RT_R, table_of(y));
	jsr(RT_ISOBJ);
}
/* E is class, E as class */
static void class_test_(u8 as) {
	struct opnd l;
	u8 y;
	if (!is_class(E.t)) { err(223); return; }
	load();
	if (as) { push_ax(&l); }
	next();
	y = class_named();
	if (error) { return; }
	ask(y);
	if (!as) {
		set(O_AX, TY_BOOL, 0);
		return;
	}
	b1(0xa8);
	b2(0xd0, 5);
	b2(0xa9, 151);
	jsr(RT_RTERROR);
	b1(0x68);
	b1(0xfa);
	set(O_AX, y, 0);
}
/* inherited, inherited name(...) */
static void inherited_(void) {
	struct sym* f = 0;
	u8 r, i, bare, known_, t = 0;
	if (!self_t) { err(41); return; }
	r = types[self_t].base;
	next();
	bare = tok != T_ID;
	if (bare) {
		tname_len = self_method->len;
		for (i = 0; i != tname_len; i++) { tname[i] = self_method->name[i]; }
		if (self_method->n) { err(4); return; }
	}
	known_ = is_word("CREATE") || is_word("DESTROY");
	if (r) { f = find_member(r); }
	if (!f && !known_) { err(41); return; }
	if (!bare) { next(); }
	if (f) {
		if (f->kind != S_PROC) { err(41); return; }
		t = f->type;
		set(O_LOC, TY_WORD, 0);
		E.lev = self_lev;
		load();
		jsr(RT_PUSH2);
		direct = 1;
		call(f);
	} else { no_arguments(); }
	if (!t) { set(O_AX, TY_NONE, 0); }
}

/* ---- try and raise ---- */
u8 tries, left_try;                     /* so many are open here;  one was left by exit, break or continue */
static u8 handling;                     /* within except: what was caught is in caught_object and caught_number */
static struct opnd caught_object, caught_number;

static void class_begin_(void) {
	tries = 0;
	left_try = 0;
	handling = 0;
	direct = 0;
	self_t = 0;
}
static void what_was_caught(void) {     /* into those two */
	label();
	set(O_GLOB, TY_WORD, RT_EXCOBJ);
	load();
	set(O_AX, TY_WORD, 0);
	store(&caught_object);
	set(O_GLOB, TY_BYTE, RT_EXCODE);
	load();
	set(O_AX, TY_BYTE, 0);
	store(&caught_number);
}
static void once_more(void) {
	copy_opnd(&E, &caught_object);
	load();
	b3(0x8d, RT_EXCOBJ);
	b3(0x8e, RT_EXCOBJ + 1);
	copy_opnd(&E, &caught_number);
	load();
	b3(0x8d, RT_ERROR_CODE);
	jsr(RT_RAISE);
}
static void away_with_it(void) {
	copy_opnd(&E, &caught_object);
	load();
	jsr(RT_FREEOBJ);
}
static void some_statements(void) {
	for (;;) {
		do_statement();
		if (tok != T_SEMI) { break; }
		next();
	}
}
static void goes_to(u16 at_) {          /* the address that lda # and ldx # at at_ bring is here */
	if (error) { return; }
	code_put((u16) (at_ + 1), (u8) here);
	code_put((u16) (at_ + 3), (u8) (here >> 8));
}
static void on_classes(void) {          /* on name: class do ... */
	struct sym* s;
	struct opnd v;
	u8 t, k;
	u16 no, ends = 0, names;
	while (word == W_ON && !error) {
		next();
		need_name();
		if (error) { return; }
		names = names_top();
		s = find(0);
		k = 0;
		if (s) { k = s->kind == S_TYPE; }
		if (!k) {
			s = add(0, S_DEV, 0, 0);
			next();
			need(T_COLON, 2);
		}
		t = class_named();
		if (error) { return; }
		if (!k) {
			hidden(&v, t);
			s->kind = S_VAR;
			s->type = t;
			s->val = v.v;
		}
		need(T_DO, 13);
		copy_opnd(&E, &caught_object);
		load();
		ask(t);
		set(O_AX, TY_BOOL, 0);
		no = jump_false();
		if (!k) {
			copy_opnd(&E, &caught_object);
			load();
			set(O_AX, t, 0);
			store(&v);
		}
		do_statement();
		away_with_it();
		chain(0, &ends);
		chain_here(no);
		names_drop(names, 0);
		if (tok == T_SEMI) { next(); }
	}
	if (tok == T_ELSE) {
		next();
		some_statements();
		away_with_it();
	} else { once_more(); }
	chain_here(ends);
}
static void try_block_(void) {
	struct opnd object, number_;
	u8 outer = left_try, was = handling;
	u16 at_, over;
	copy_opnd(&object, &caught_object);
	copy_opnd(&number_, &caught_number);
	left_try = 0;
	next();
	at_ = here;
	b2(0xa9, 0);
	b2(0xa2, 0);
	jsr(RT_TRYIN);
	tries++;
	some_statements();
	tries--;
	jsr(RT_TRYOUT);
	hidden(&caught_object, TY_WORD);
	hidden(&caught_number, TY_BYTE);
	if (word == W_EXCEPT) {
		over = jump(0);
		goes_to(at_);
		what_was_caught();
		handling = 1;
		next();
		if (word == W_ON) {
			on_classes();
		} else {
			some_statements();
			away_with_it();
		}
		land(over, here);
	} else if (word == W_FINALLY) {
		if (left_try) { err(219); return; }
		set(O_CONST, TY_WORD, 0);
		store(&caught_object);
		set(O_CONST, TY_BYTE, 0);
		store(&caught_number);
		over = jump(0);
		goes_to(at_);
		what_was_caught();
		land(over, here);
		handling = 0;
		next();
		some_statements();
		copy_opnd(&E, &caught_object);          /* did something go wrong?  Then on with it */
		load();
		b2(0x86, RT_L);
		b2(0x05, RT_L);
		b2(0x85, RT_L);
		copy_opnd(&E, &caught_number);
		load();
		b2(0x05, RT_L);
		over = jump(0xf0);
		once_more();
		land(over, here);
	} else { err(222); return; }
	need(T_END, 14);
	left_try |= outer;
	handling = was;
	copy_opnd(&caught_object, &object);
	copy_opnd(&caught_number, &number_);
}
static void raise_(void) {
	next();
	if (tok == T_SEMI || tok == T_END || tok == T_ELSE || tok == T_UNTIL) {
		if (!handling) { err(225); return; }
		once_more();
		return;
	}
	expr();
	if (error) { return; }
	if (!is_class(E.t)) { err(223); return; }
	load();
	b3(0x8d, RT_EXCOBJ);
	b3(0x8e, RT_EXCOBJ + 1);
	jsr(RT_RAISE);
}

/* all of this part goes through one door, which saves room where everything is always there */
ENTRY u8 object_job_(u8 job, u8 x, u8 y) {
	switch (job) {
	case 0: assembly(); break;
	case 1:
		if (x == P_ASSERT) { assert_(); } else { takeover_(); }
		break;
	case 2: interrupt_begins_(); break;
	case 3: free_object_(); break;
	case 4: inherited_(); break;
	case 5: class_begin_(); break;
	case 6: try_block_(); break;
	case 7: raise_(); break;
	case 8: return class_type_();
	case 9: return is_free_();
	case 10: property_spec_(x); break;
	case 11: construct_(x); break;
	case 12: class_test_(x); break;
	case 13: method_before_(x); break;
	case 14: return method_ends_(x, y);
	case 16: return object_first_();
	case 15: return class_fits_(x, y);
	}
	return 0;
}
