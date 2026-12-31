/* names.c: what the names mean, and the types.
 *
 * The names lie one behind the other in pool[], each linked to the one before it in the same of 32 rows.  At the end of a procedure its own
 * names are the newest, so they can simply be cut off. */
#include "names.h"

#ifndef MOST_TYPES
#define MOST_TYPES 120
#endif

#ifndef TYPES_AT
struct type types[MOST_TYPES];
#endif
u8 type_n, level;
u8 unit_now, unit_n, unit_depth, in_interface;
u16 unit_line;
struct sym* unit_sym;
u8 sees[MOST_UNITS];
#ifdef POOL_AT
#define pool ((u8*) POOL_AT)
#else
static uint16_t pool_words[POOL_BYTES / 2];
#define pool ((u8*) pool_words)
#endif
u16 names_first;                 /* where the first one is */
u16 pool_n;                      /* 0 is never used */
u16 pool_top;                    /* from here up: the units' own names, the newest first */
u16 rows[32];
#define SYM(at) ((struct sym*) (void*) (pool + (at)))
#define FIXED 15                        /* the bytes of a name's entry before the name itself */

u8 row(void) { return (u8) ((u8) (tname[0] + tname[tname_len - 1] * 3 + tname_len) & 31); }

u16 even(u16 n) { return (u16) ((n + 1) & 0xfffe); }

static u8 same(struct sym* s) {
	u8 i = 0;
	char* p = s->name;
	while (i != tname_len) {
		if (p[i] != tname[i]) { return 0; }
		i++;
	}
	return 1;
}

/* What is there from the beginning.  tools/make_words.py makes the table: for each row where it begins (two bytes), and where the last one ends;
 * then the words: what it is * 16 + how many letters, a number, the letters. */
#ifdef FAR_WORDS                                /* on the K2 it lies in a block of its own */
const u8* words_in(void);
void words_out(void);
#else
const u8 words[] = {
#include "words.h"
};
const u16 words_size = sizeof(words);
#define words_in() words
void words_out(void) { }
static u8 store[2][8192];
u8* store_in(u8 row) { return store[row >> 4]; }
#endif

static struct sym known_ones[4];        /* the last ones of them that were asked for: whoever goes on reading words must not keep one */
u8 known_n;

static struct sym* another_known(u8 unit) {
	struct sym* s;
	known_n = (u8) ((known_n + 1) & 3);
	s = &known_ones[known_n];
	s->link = 0;
	s->val = 0;
	s->ext = 0;
	s->owner = 0;
	s->type = 0;
	s->lev = 0;
	s->n = 0;
	s->flag = 0;
	s->slot = 0;
	s->unit = unit;
	s->len = tname_len;
	return s;
}

/* One of a unit that is done.  A constant's letters or real go to tstr: a name is the word in hand, so no string is */
static struct sym* store_find(u8 owner) {
	u8 r = row(), n, i, unit;
	u8* w = store_in(r);
	u8* p;
	struct sym* s;
	u16 a;
	p = w + (u8) ((r & 15) << 1);
	for (;;) {
		a = (u16) (p[0] | (u16) p[1] << 8);
		if (!a) { words_out(); return 0; }
		p = w + a;
		if (p[10] != tname_len || p[2] != owner) { continue; }
		unit = p[7];
		if (!owner) {
			if (only_unit != 255 ? unit != only_unit : !(sees[unit] & unit_depth)) { continue; }
		}
		i = 0;
		while (i != tname_len && p[(u8) (i + STORE_LETTERS)] == (u8) tname[i]) { i++; }
		if (i == tname_len) { break; }
	}
	s = another_known(unit);
	s->link = 0xffff;
	s->owner = owner;
	s->kind = p[3];
	s->type = p[4];
	s->val = (u16) (p[5] | (u16) p[6] << 8);
	s->flag = p[8];
	s->slot = p[9];
	s->lev = 1;
	if (s->kind == S_PROP) {
		p += (u8) (STORE_LETTERS + tname_len);
		s->ext = (u16) (p[0] | (u16) p[1] << 8);
		s->n = p[2];
		s->lev = p[3];
	} else if (s->kind == S_PROC) {
		s->n = r;
		s->ext = (u16) (a + STORE_LETTERS + tname_len);
	} else if (s->kind == S_CONST && (s->type == TY_LONG || s->type == TY_CARD)) {
		p += (u8) (STORE_LETTERS + tname_len);
		s->ext = (u16) (p[0] | (u16) p[1] << 8);
	} else if (s->kind == S_CONST && (s->type == TY_REAL || s->type == TY_STR)) {
		p += (u8) (STORE_LETTERS + tname_len);
		n = s->type == TY_REAL ? 6 : (u8) (p[0]);
		i = 0;
		for (;;) {
			tstr[i] = p[i];
			if (i == n) { break; }
			i++;
		}
	}
	words_out();
	return s;
}

static struct sym* from_beginning(void) {
	const u8* w = words_in();
	const u8* p;
	const u8* end;
	u8 r = row(), c, v, n, i;
	struct sym* s;
	r = (u8) (r << 1);
	p = w + (u16) (w[r] | (u16) w[(u8) (r + 1)] << 8);
	end = w + (u16) (w[(u8) (r + 2)] | (u16) w[(u8) (r + 3)] << 8);
	for (;;) {
		if (p == end) { words_out(); return 0; }
		c = p[0];
		n = c & 15;
		if (n == tname_len) {
			i = 0;
			while (i != n && p[(u8) (i + 2)] == (u8) tname[i]) { i++; }
			if (i == n) { break; }
		}
		p += (u8) (n + 2);
	}
	v = p[1];
	words_out();
	s = another_known(255);
	i = S_CONST;
	switch (c >> 4) {
	case 0: i = S_KEY; s->type = v; break;
	case 1: i = S_TYPE; s->type = v; break;
	case 2: i = S_STD; s->val = v; break;
	case 3: i = S_DEV; s->val = v; break;
	case 4: s->type = TY_BOOL; s->val = v; break;
	case 5: s->type = TY_INT; s->val = 32767; break;
	case 6: s->type = TY_INT; s->val = v; break;
	case 7: i = S_WORD; s->val = v; break;
	default:
		i = S_VAR;
		s->type = TY_MEM;
		s->val = 0x8000;
		s->flag = F_STATIC;
	}
	s->kind = i;
	return s;
}

struct sym* find(u8 owner) {
	u16 a;
	struct sym* s;
	struct sym* other = 0;                  /* one from a unit that is seen here: only if we have none ourselves */
	if (owner == UNITS) {
		a = pool_top;
		while (a != POOL_BYTES) {
			s = SYM(a);
			if (s->len == tname_len) {
				if (same(s)) { return s; }
			}
			a = (u16) (a + even((u16) (FIXED + s->len)));
		}
		return 0;
	}
	if (only_unit != 255 && owner) { return 0; }
	a = rows[row()];
	while (a) {
		s = SYM(a);
		if (s->len == tname_len && s->owner == owner) {
			if (same(s)) {
				if (owner) { return s; }
				if (only_unit != 255) {
					if (s->unit == only_unit) { return s; }
				} else {
					if (s->unit == unit_now) { return s; }
					if (!other && (sees[s->unit] & unit_depth)) { other = s; }
				}
			}
		}
		a = s->link;
	}
	if (other) { return other; }
	if (unit_n) {
		s = store_find(owner);
		if (s) { return s; }
	}
	if (owner || only_unit != 255) { return 0; }
	return from_beginning();
}

struct sym* add(u8 owner, u8 kind, u8 type, u16 val) {
	struct sym* s = find(owner);
	u8 r, i;
	if (s) {
		if (s->lev == level && s->unit == unit_now) { err(43); }
	}
	if (pool_n > (u16) (pool_top - 300)) {
		err(99);
		pool_n = 2;
	}
	if (owner == UNITS) {
		pool_top -= even((u16) (FIXED + tname_len));
		s = SYM(pool_top);
	} else {
		s = SYM(pool_n);
		r = row();
		s->link = rows[r];
		rows[r] = pool_n;
	}
	s->owner = owner;
	s->kind = kind;
	s->type = type;
	s->val = val;
	s->ext = 0;
	s->lev = level;
	s->n = 0;
	s->flag = 0;
	s->slot = 0;
	s->unit = owner == UNITS ? 255 : unit_now;
	s->len = tname_len;
	for (i = 0; i != tname_len; i++) { s->name[i] = tname[i]; }
	if (owner != UNITS) { pool_n = even((u16) (pool_n + FIXED + tname_len)); }
	return s;
}
void reserve(u8 bytes) { pool_n = even((u16) (pool_n + bytes)); }
u8* behind(struct sym* s) {
	if (from_store(s)) { return tstr; }
	return (u8*) s + even((u16) (FIXED + s->len));
}
struct sym* follow(struct sym* s) { return (struct sym*) (void*) behind(s); }

u16 names_top(void) { return pool_n; }
struct sym* names_at(u16 mark) { return SYM(mark); }
void names_drop(u16 mark, u8 keep) {
	u8 r;
	u16 a;
	struct sym* s;
	for (r = 0; r != 32; r++) {
		a = rows[r];
		while (a >= mark && a) { a = SYM(a)->link; }
		rows[r] = a;
	}
	while (keep) {
		s = SYM(mark);
		mark = (u16) (mark + even((u16) (FIXED + s->len)));
		keep--;
	}
	pool_n = mark;
}

u8 new_type(u8 kind, u8 base, u16 size, i16 lo, i16 hi) {
	struct type* t;
	u8 n = type_n;
	if (n == MOST_TYPES) { err(99); return TY_INT; }
	type_n++;
	t = &types[n];
	t->kind = kind;
	t->base = base;
	t->index = 0;
	t->size = size;
	t->lo = lo;
	t->hi = hi;
	return n;
}
u8 host(u8 t) {
	struct type* p = &types[t];
	return p->kind >= K_INT && p->kind <= K_ENUM ? p->base : t;
}

u8 whole_type(u8 t) { return t == TY_WORD ? TY_WORD : host(t); }

void number_name(void) {                /* the number in hand as a name, for labels */
	u16 v = (u16) tval;
	u8 n = 5, i;
	for (i = 5; i; ) {
		i--;
		tname[i] = (char) ('0' + (u8) (v % 10));
		v /= 10;
	}
	tname_len = n;
}
