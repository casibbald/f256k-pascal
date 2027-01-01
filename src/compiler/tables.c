/* tables.c: where a program has texts of any length (large.c): its variables, the fields of records and classes.  Every procedure's variables of this kind, and
 * records and arrays with such in them, are noted here, and at its end a table of them is made: what its beginning empties and its end lets go. */
#include "expr.h"
#include "decl.h"
#include "rare.h"
#include "scan.h"
#include "stmt.h"


struct place { u8 lev, t; u16 at; };
struct field { u8 lev, owner, t; u16 at; };
#define MOST_PLACES     72
#define MOST_FIELDS     32
#define MOST_TABLES     6
static struct place lg_places[MOST_PLACES];        /* the variables */
static struct field fields[MOST_FIELDS];        /* the fields of records and classes */
static struct { u8 t, block, n; u16 at, first; } tables[MOST_TABLES];
static u8 lg_places_n, fields_n, tables_n, table_next;
static u8 count;                        /* of the table that is being made */
static u16 node;                        /* the seven bytes of the procedure that ends now, 0: it needs none */

static void begin(void) {
	large_used = 2;
	lg_places_n = 0;
	fields_n = 0;
	tables_n = 0;
	table_next = 0;
}
static u8 has(u8 t) {                   /* are there such texts in a t? */
	u8 i;
	while (cls(t) == K_ARRAY) { t = types[t].base; }
	if (counted(t)) { return 1; }
	if (cls(t) != K_RECORD) { return 0; }
	for (i = 0; i != fields_n; i++) {
		if (fields[i].owner == t) { return 1; }
	}
	return 0;
}

/* ---- tables ---- */
static void entries(u8 t, u16 at, u16 n, u16 apart) {   /* n of the type t from at on */
	struct type* y = &types[t];
	u16 i, many, size;
	u8 e;
	if (error) { return; }
	if (counted(t)) {
		if (count > 100) { err(98); return; }
		count++;
		w2(at);
		w2(n);
		w2(apart);
		return;
	}
	if (y->kind == K_ARRAY) {
		e = y->base;
		size = types[e].size;
		if (!size) { return; }
		many = (u16) (y->size / size);
		if (n == 1 || apart == y->size) {
			entries(e, at, (u16) (many * n), size);
			return;
		}
		for (i = 0; i != n && !error; i++) {
			entries(e, at, many, size);
			at += apart;
		}
		return;
	}
	for (e = 0; e != fields_n; e++) {
		if (fields[e].owner == t) { entries(fields[e].t, (u16) (at + fields[e].at), n, apart); }
	}
}
static u16 table_begins(void) {
	count = 0;
	b1(0);
	return (u16) (here - 1);
}
static void table_ends(u16 at) {
	label();
	if (!error) { code_put(at, count); }
}
static u16 table_of_type(u8 t) {        /* among the code, so a jump leads over it.  It is used again, if it can be seen */
	u16 at, over;
	u8 i;
	for (i = 0; i != tables_n; i++) {
		at = tables[i].at;
		if (tables[i].t != t || (tables[i].block && tables[i].block != far_now)) { continue; }
		if (code_get(at) != tables[i].n) { continue; }  /* (that code may have been taken back) */
		over = (u16) (code_get((u16) (at + 1)) | (u16) code_get((u16) (at + 2)) << 8);
		if (over == tables[i].first) { return at; }
	}
	over = jump(0);
	at = table_begins();
	entries(t, 0, 1, 0);
	table_ends(at);
	land(over, here);
	i = table_next;
	table_next++;
	if (table_next == MOST_TABLES) { table_next = 0; }
	if (tables_n < MOST_TABLES) { tables_n++; }
	tables[i].t = t;
	tables[i].block = far_now;
	tables[i].n = count;
	tables[i].at = at;
	if (!error) { tables[i].first = (u16) (code_get((u16) (at + 1)) | (u16) code_get((u16) (at + 2)) << 8); }
	return at;
}
static u8 grows(u8 e) {                 /* array of e: always the same one, so that types can be compared by their number */
	u8 i;
	if (!large_used) { begin(); }
	if (cls(e) == K_FILE) { err(68); }
	for (i = TY_FIRST; i != type_n; i++) {
		if (types[i].kind == K_DYN && types[i].base == e) { return i; }
	}
	return new_type(K_DYN, e, 2, 0, 0);
}
static void note(struct opnd* v) {
	struct place* p;
	if (!has(v->t)) { return; }
	if (lg_places_n == MOST_PLACES) { err(98); return; }
	p = &lg_places[lg_places_n];
	p->lev = level;
	p->t = v->t;
	p->at = v->v;
	lg_places_n++;
}
static void a_field(u8 owner) {         /* E: what it is, and where */
	struct field* p;
	if (!has(E.t)) { return; }
	if (fields_n == MOST_FIELDS) { err(98); return; }
	if (variant) { err(229); return; }
	p = &fields[fields_n];
	p->lev = level;
	p->owner = owner;
	p->t = E.t;
	p->at = E.v;
	fields_n++;
}

/* ---- where a procedure ends ----  What its beginning has to do is known only now: it jumps here for that, and back */
static u8 of_this(void) {
	u8 i = lg_places_n;
	if (!i) { return 0; }
	i--;
	return lg_places[i].lev == level;
}
static void leaves(struct sym* self) {  /* AX is what a function gives back;  its own variables are let go */
	struct opnd v;
	struct sym* s = follow(self);
	u8 i, n = self->n, any = of_this();
	node = 0;
	if (self->type) {
		if (has(self->type)) {
			any = 1;
			if (!counted(self->type)) { err(48); return; }
			set(O_LOC, self->type, self->ext);
			copy_opnd(&v, &E);
			note(&v);
			big(RT_H_DUP);
		}
	}
	for (i = 0; i != n; i++) {
		if (s->kind != S_REF && s->kind != S_CREF) { any |= has(s->type); }
		s = follow(s);
	}
	if (any) {
		if (self->slot == SLOT_INTERRUPT) { err(218); }
		node = room_for(7);
		big(RT_H_LEAVE);
	}
}
/* ---- the beginning and the end of a procedure ----
 * How many bytes its variables need is known only at its end: hidden ones may be made until then.  en_n: how long the code of its beginning is. */
static u16 en_at, en_params;
static u8 en_n, en_hand;
/* The last parameter, when it is plain, is given in A or AX.  p_kind, p_type: what it is;  how many bytes, 0: it is on the stack like the others */
static u8 in_ax(void) {
	u8 t = p_type, k = cls(t);
	u16 size;
	if (p_kind == S_REF || p_kind == S_CREF) { return open_array(p_type) ? 0 : 2; }
	if (counted(p_type) || k < K_INT || (k > K_ENUM && k != K_PTR && k != K_Q8)) { return 0; }
	size = types[t].size;
	return (u8) size;
}
static void hand_over(void) {            /* it was put there just now: not that */
	u8 n = in_ax();
	u16 to = n == 1 ? RT_PUSH1 : RT_PUSH2;
	if (!n || error) { return; }
	to = rt(to);
	if (code_get((u16) (here - 3)) != 0x20 || code_get((u16) (here - 2)) != (u8) to || code_get((u16) (here - 1)) != (u8) (to >> 8)) {
		if (!far_over) { err(99); }     /* (when the block was full just now, this code is for nobody) */
		return;
	}
	here -= 3;
	rt_not(n == 1 ? RT_PUSH1 : RT_PUSH2);
	rt_not(n == 1 ? RT_PUSH1 : RT_PUSH2);   /* (looking for it was no call, too) */
}
static void en_all(u16 locals) {
	if (en_hand) { jsr(en_hand == 1 ? RT_PUSH1 : RT_PUSH2); }
	jsr(RT_ENTER);
	b1(fp_of(level));
	w2(en_params);
	w2(locals);
}
static void en_away(void) {             /* the beginning goes on here, and then comes back */
	code_put(en_at, 0x4c);
	patch((u16) (en_at + 1), here);
}
static void lg_enters(struct sym* self) {
	struct sym* s = self;
	u8 i;
	en_params = E.v;
	en_hand = 0;
	if (self->n && !self->owner) {
		for (i = 0; i != self->n; i++) { s = follow(s); }
		p_kind = s->kind;
		p_type = s->type;
		en_hand = in_ax();
	}
	en_at = here;
	if (level != 2 || en_params > 250 || (u16) (local_n - en_params) > 250) {
		en_all(0);
		en_at = (u16) (here - 8);
		en_hand = 0;
	} else if (en_hand == 1) {
		b2(0xa2, (u8) (en_params - 1));
		b2(0xa0, 0);
		jsr(RT_ENTERB);
	} else if (en_hand) {
		b2(0x92, RT_SP);
		b2(0xa9, (u8) (en_params - 2));
		b2(0xa0, 0);
		jsr(RT_ENTERW);
	} else if (en_params) {
		b2(0xa9, (u8) en_params);
		b2(0xa0, 0);
		jsr(RT_ENTER2);
	} else {
		b2(0xa0, 0);
		jsr(RT_ENTER0);
	}
	en_n = (u8) (here - en_at);
}
static void lg_left(struct sym* self, u8 k) {   /* k: K_STRING: it gives one of these */
	u16 locals = local_n - en_params, at;
	u8 p = (u8) en_params;
	if (k == K_STRING || en_n == 8) {
		jsr(k == K_STRING ? RT_LEAVESTR : RT_LEAVE);
		b1(fp_of(level));
		w2(en_params);
		if (k == K_STRING) { w2(self->ext); }
	} else if (!p && locals == 2) {
		b1(0x60);
		if (!error) {
			code_put(en_at, 0x20);
			patch((u16) (en_at + 1), rt(RT_ENTERZ));
			code_put((u16) (en_at + 3), 0x80);
			code_put((u16) (en_at + 4), 0);
		}
		return;
	} else {
		ldy(p);
		b3(0x4c, rt(k ? RT_LEAVE2 : RT_LEAVEP));
	}
	at = (u16) (en_at + en_n);
	if (en_n == 8) {
		patch((u16) (at - 2), locals);
	} else if (locals > 253) {
		if (!error) { en_away(); }
		en_all(locals);
		b3(0x4c, at);
	} else if (!error) { code_put((u16) (at - 4), (u8) locals + en_hand); }
}
static void lg_ended(struct sym* self) {
	struct sym* s = follow(self);
	u16 at, table;
	u8 i, n = self->n, f = fp_of(level);
	if (node && !error) {
		table = here;
		b1(f);
		w2(node);
		b1(0);
		at = table_begins();
		for (i = 0; i != n; i++) {
			if (s->kind != S_REF && s->kind != S_CREF) { entries(s->type, s->val, 1, 0); }
			s = follow(s);
		}
		if (error) { return; }
		code_put((u16) (at - 1), count);
		for (i = 0; i != lg_places_n; i++) {
			if (lg_places[i].lev == level) { entries(lg_places[i].t, lg_places[i].at, 1, 0); }
		}
		table_ends(at);
		if (error) { return; }
		en_away();
		en_all((u16) (local_n - en_params));
		ax_const(table);
		big(RT_H_ENTER);
		b3(0x4c, (u16) (en_at + en_n));
	}
	while (of_this()) { lg_places_n--; }
	while (fields_n) {
		i = (u8) (fields_n - 1);
		if (fields[i].lev < level) { break; }
		fields_n = i;
	}
	tables_n = 0;
	table_next = 0;
}
static void program_ends(void) {
	u16 table, at, list = 0;
	u8 i, k, c;
	if (error) { return; }
	table = here;
	b1(0);
	w2(0);
	b1(0);
	at = table_begins();
	for (i = 0; i != lg_places_n; i++) { entries(lg_places[i].t, lg_places[i].at, 1, 0); }
	table_ends(at);
	for (i = 0; i != fields_n; i++) {       /* classes: each once */
		c = hi_of(fields[i].owner);
		if (!c) { continue; }
		for (k = 0; k != i; k++) {
			if (fields[k].owner == fields[i].owner) { break; }
		}
		if (k != i) { continue; }
		at = here;
		w2(list);
		w2(table_of(c));
		list = at;
		at = table_begins();
		entries(fields[i].owner, 0, 1, 0);
		table_ends(at);
	}
	at = here;
	ax_const(table);
	big(RT_H_ENTER);
	if (list) {
		ax_const(list);
		big(RT_H_CLASS);
	}
	b3(0x4c, code_main);
	code_main = at;
}

/* stmt.c: "if c then", and then only exit, break or continue: the condition jumps there itself.  1: that was so, and is done */
static u16 last_of(u16 list) {
	u16 to;
	for (;;) {
		to = next_in(list);
		if (!to) { return list; }
		list = to;
	}
}
static u8 at_once(void) {
	u8 i = at, which;
	u16 a, *list = &exits;
	if (error || tok != T_ID || !tsym || tsym->kind != S_STD || (E.k != O_COND && E.k != O_LIST)) { return 0; }
	which = (u8) tsym->val;
	if (which == P_EXIT) {
		while (lin[i] == ' ') { i++; }
		if (lin[i] == '(' || tries) { return 0; }
	} else if (which == P_BREAK || which == P_CONTINUE) {
		if (!loops || tries != loop_tries) { return 0; }
		list = which == P_BREAK ? &breaks : &continues;
	} else { return 0; }
	a = jump(E.k == O_COND ? (u8) E.v : E.tmp);
	chained(a, *list);
	*list = a;
	if (E.k == O_LIST) {
		if (E.lev) {                    /* "or": those before jump there too */
			chained(last_of(E.v), *list);
			*list = E.v;
		} else { chain_here(E.v); }
	}
	label();
	next();
	return 1;
}
ENTRY u8 table_job_at_(u8 job, u8 x) {
	if (job == JOB_AT_ONCE) { return at_once(); }
	if (large_used == 1) { begin(); }
	switch (job) {
	case JOB_NOTE: note(x ? job_l : &E); break;     /* (oscar64 leaves out job_l = &E) */
	case JOB_FIELD: a_field(x); break;
	case JOB_HAS: return has(x);
	case JOB_TABLE: table_at = table_of_type(x); break;
	case JOB_GROWS: return grows(x);
	case JOB_LEAVES: leaves(job_sym); break;
	case JOB_ENDED: lg_ended(job_sym); break;
	case JOB_ENTERS: lg_enters(job_sym); break;
	case JOB_LAST: hand_over(); break;
	case JOB_LEFT: lg_left(job_sym, x); break;
	default: program_ends();
	}
	return 0;
}

/* var ... absolute: what is behind it.  (Here because there is room.)  job_sym: the variable, t: its type */
ENTRY void absolute_(u8 t) {
	struct sym* s = job_sym;
	struct sym* o;
	next();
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
}

