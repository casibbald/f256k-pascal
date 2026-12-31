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
	patch(over, here);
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
static void lg_ended(struct sym* self, u16 size_at) {
	struct sym* s = follow(self);
	u16 at, table, params;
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
		code_put((u16) (size_at - 6), 0x4c);
		patch((u16) (size_at - 5), here);
		params = (u16) (code_get((u16) (size_at - 2)) | (u16) code_get((u16) (size_at - 1)) << 8);
		jsr(RT_ENTER);
		b1(f);
		w2(params);
		w2((u16) (local_n - params));
		ax_const(table);
		big(RT_H_ENTER);
		b3(0x4c, (u16) (size_at + 2));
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
		to = (u16) (code_get(list) | (u16) code_get((u16) (list + 1)) << 8);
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
	patch(a, *list);
	*list = a;
	if (E.k == O_LIST) {
		if (E.lev) {                    /* "or": those before jump there too */
			patch(last_of(E.v), *list);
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
	case JOB_ENDED: lg_ended(job_sym, E.v); break;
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

