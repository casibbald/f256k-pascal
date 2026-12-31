/* unit.c: units, a file each.  Its text is read where a uses asks for it the first time, just as if it stood there; its names carry its number, and
 * only who names it in a uses of his own sees them. */
#include "expr.h"
#include "scan.h"
#include "stmt.h"
#include "decl.h"

static struct sym given;

/* Names that this unit gives to others go to the store: all from mark on */
static void to_store(u16 mark) {
	struct sym* s = names_at(mark);
	struct sym* end = names_at(names_top());
	struct sym* p;
	u8* w;
	u8* from;
	u8 n, i, r;
	u16 at, next_;
	while (s != end && !error) {
		tname_len = s->len;
		for (i = 0; i != tname_len; i++) { tname[i] = s->name[i]; }
		p = follow(s);
		n = 0;
		if (s->kind == S_PROC) {
			tstr[0] = s->n;
			for (i = s->n; i; i--) {
				n++;
				tstr[n] = p->kind;
				n++;
				tstr[n] = p->type;
				p = follow(p);
			}
			n++;
		} else if (s->kind == S_PROP) {
			n = 4;
			tstr[0] = (u8) s->ext;
			tstr[1] = (u8) (s->ext >> 8);
			tstr[2] = s->n;
			tstr[3] = s->lev;
		} else if (s->kind == S_CONST && (s->type == TY_LONG || s->type == TY_CARD)) {
			n = 2;
			tstr[0] = (u8) s->ext;
			tstr[1] = (u8) (s->ext >> 8);
		} else if (s->kind == S_CONST && (s->type == TY_REAL || s->type == TY_STR)) {
			from = (u8*) p;
			n = s->type == TY_REAL ? 6 : (u8) (from[0] + 1);
			i = n;
			while (i) {
				i--;
				tstr[i] = from[i];
			}
			p = (struct sym*) (void*) (from + (u8) (s->type == TY_REAL ? 6 : 0));
			if (s->type == TY_STR) { p = (struct sym*) (void*) (from + even(tstr[0]) + 2); }
		}
		given.owner = s->owner;
		given.kind = s->kind;
		given.type = s->type;
		given.val = s->val;
		given.flag = s->flag;
		given.slot = s->slot;
		r = row();
		w = store_in(r);
		at = (u16) (w[STORE_FREE] | (u16) w[STORE_FREE + 1] << 8);
		if (at > 8192 - 160 - 256) { err(99); }
		next_ = (u16) (at + STORE_LETTERS + tname_len + n);
		w[STORE_FREE] = (u8) next_;             /* (at the end of all this oscar64 forgets it) */
		w[STORE_FREE + 1] = (u8) (next_ >> 8);
		r = (u8) ((r & 15) << 1);
		from = w + at;
		from[0] = w[r];
		from[1] = w[(u8) (r + 1)];
		w[r] = (u8) at;
		w[(u8) (r + 1)] = (u8) (at >> 8);
		from[2] = given.owner;
		from[3] = given.kind;
		from[4] = given.type;
		from[5] = (u8) given.val;
		from[6] = (u8) (given.val >> 8);
		from[7] = unit_now;
		from[8] = given.flag;
		from[9] = given.slot;
		from[10] = tname_len;
		from += STORE_LETTERS;
		for (i = 0; i != tname_len; i++) { from[i] = (u8) tname[i]; }
		from += tname_len;
		for (i = 0; i != n; i++) { from[i] = tstr[i]; }
		words_out();
		s = p;
	}
}

/* from the word unit to the end behind its last end */
static void unit_text(void) {
	struct sym* self;
	u16 mark, first = names_top(), list;
	u8 types_before, units_before, labels;

	if (word != W_UNIT) { err(209); return; }
	next();
	need_name();
	if (error) { return; }
	dotted();
	if (!unit_sym) {                        /* it is compiled alone, to look whether it is right */
		unit_sym = add(UNITS, S_UNIT, 0, 0);
		unit_sym->flag = F_FORWARD;
	}
	self = unit_sym;
	if (find(UNITS) != self) { err(209); return; }
	next();
	need(T_SEMI, 1);
	if (word != W_INTERFACE) { err(211); return; }
	next();
	if (word == W_USES) { uses(); }
	in_interface = 1;
	do_declarations(0);
	in_interface = 0;
	if (error) { return; }
	if (word != W_IMPLEMENTATION) { err(211); return; }
	self->flag = 0;                         /* from now on others can use it */
	mark = names_top();
	types_before = type_n;
	units_before = unit_n;
	next();
	if (word == W_USES) { uses(); }
	do_declarations(0);
	if (error) { return; }
	if (open_forwards) { err(73); return; }
	if (tok == T_BEGIN || word == W_INITIALIZATION) {       /* one more piece that runs before the program: decl.c, value() */
		if (first_value) { patch(last_value, here); } else { first_value = here; }
		list = exits;
		labels = open_labels;
		exits = 0;
		open_labels = 0;
		do_compound();
		if (open_labels) { err(40); return; }
		chain_here(exits);
		exits = list;
		open_labels = labels;
		last_value = jump(0);
	} else {
		need(T_END, 14);
	}
	if (error) { return; }
	if (tok != T_DOT) { err(10); return; }
	names_drop(mark, 0);
	if (unit_n == units_before) { type_n = types_before; }  /* (else those of other units lie among them) */
	if (unit_now) {
		to_store(first);
		names_drop(first, 0);
	}
}

static struct sym* read_unit(void) {
	struct scan_place place;
	struct sym* s;
	struct sym* outer = unit_sym;
	u8 i, was = unit_now, was_depth = unit_depth, was_in = in_interface, was_forwards = open_forwards;

	if (included) { err(201); return 0; }
	unit_n++;
	if (unit_n == MOST_UNITS || unit_depth == 0x80) { err(99); return 0; }
	s = add(UNITS, S_UNIT, 0, unit_n);
	if (error) { return 0; }
	s->flag = F_FORWARD;
	if (!was) { unit_line = line; }
	if (!scan_away(&place, s)) { err(210); return 0; }
	if (unit_n == 1) {
		if (text_high >= FAR_TOP) { err(98); return 0; }
		store_begin();
	}
	unit_now = unit_n;
	unit_sym = s;
	unit_depth <<= 1;
	for (i = 0; i != MOST_UNITS; i++) { sees[i] &= (u8) ~unit_depth; }
	open_forwards = 0;
	in_interface = 0;
	deeper(12);
	next();
	unit_text();
	if (error) { return 0; }
	deep -= 12;
	in_interface = was_in;
	open_forwards = was_forwards;
	unit_depth = was_depth;
	unit_sym = outer;
	unit_now = was;
	scan_back(&place);
	return s;
}

ENTRY void uses(void) {
	struct sym* s;
	do {
		next();
		need_name();
		if (error) { return; }
		dotted();
		s = find(UNITS);
		if (!s) {
			s = read_unit();
			if (!s) { return; }
		} else if (s->flag & F_FORWARD) { err(208); return; }
		sees[(u8) s->val] |= unit_depth;
		next();
	} while (tok == T_COMMA);
	need(T_SEMI, 1);
}
ENTRY void unit_alone(void) { unit_text(); }

ENTRY void names_begin_(void) {
	u8 i, n;
	pool_n = 2;
	names_first = 2;
	own_heading = 0;
	pool_top = POOL_BYTES;
	known_n = 0;
	only_unit = 255;
	unit_now = 0;
	unit_n = 0;
	unit_depth = 1;
	in_interface = 0;
	unit_sym = 0;
	for (i = 0; i != MOST_UNITS; i++) { sees[i] = 0; }
	for (i = 0; i != 32; i++) { rows[i] = 0; }
	level = 0;
	type_n = 0;
	new_type(K_NONE, 0, 0, 0, 0);
	new_type(K_INT, TY_INT, 2, -32767 - 1, 32767);
	new_type(K_INT, TY_INT, 1, 0, 255);
	new_type(K_CHAR, TY_CHAR, 1, 0, 255);
	new_type(K_BOOL, TY_BOOL, 1, 0, 1);
	new_type(K_REAL, TY_REAL, 6, 0, 0);
	new_type(K_STRING, TY_CHAR, 256, 0, 255);
	new_type(K_PTR, 0, 2, 0, 0);
	new_type(K_SET, 0, 32, 0, 255);
	new_type(K_FILE, 0, FILE_SIZE, 0, 0);
	n = new_type(K_ARRAY, TY_BYTE, 0, 0, 0);        /* mem: all there is, from 0 to 65535 */
	types[n].index = TY_INT;
	new_type(K_INT, TY_INT, 2, 0, -1);              /* word: from 0 to 65535 */
	new_type(K_INT, TY_INT, 1, -128, 127);
	new_type(K_LONG, TY_LONG, 4, 0, 0);
	new_type(K_LONG, TY_CARD, 4, 0, 0);
	new_type(K_Q8, TY_Q8, 2, 0, 0);
	new_type(K_Q12, TY_Q12, 4, 0, 0);
	new_type(K_ANSI, TY_ANSI, 2, 0, 0);
	large_used = 0;
	variant = 0;
}

/* ---- the store ---- */
ENTRY void store_begin_(void) {
	u8 r, i;
	u8* w;
	for (r = 0; r != 32; r += 16) {
		w = store_in(r);
		for (i = 0; i != STORE_FREE; i++) { w[i] = 0; }
		w[STORE_FREE] = STORE_FIRST;
		w[STORE_FREE + 1] = 0;
	}
	words_out();
}

/* Addresses: E things further than l, a pointer that waits */
