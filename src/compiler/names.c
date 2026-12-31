/* names.c: what the names mean, and the types.
 *
 * The names lie one behind the other in pool[], each linked to the one before it in the same of 32 rows.  At the end of a procedure its own
 * names are the newest, so they can simply be cut off. */
#include "names.h"

#ifndef POOL_BYTES
#define POOL_BYTES 8192
#endif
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
static u16 pool_n;                      /* 0 is never used */
static u16 rows[32];
#define SYM(at) ((struct sym*) (void*) (pool + (at)))
#define FIXED 14                        /* the bytes of a name's entry before the name itself */

static u8 row(void) { return (u8) ((u8) (tname[0] + tname[tname_len - 1] * 3 + tname_len) & 31); }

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
#define words_out()
#endif

static struct sym known_ones[4];        /* the last ones of them that were asked for: whoever goes on reading words must not keep one */
static u8 known_n;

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
	s->unit = 255;
	s->len = n;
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
	if (only_unit != 255 && owner && owner != UNITS) { return 0; }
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
	if (owner || only_unit != 255) { return 0; }
	return from_beginning();
}

static u16 even(u16 n) { return (u16) ((n + 1) & 0xfffe); }

struct sym* add(u8 owner, u8 kind, u8 type, u16 val) {
	struct sym* s = find(owner);
	u8 r, i;
	if (s) {
		if (s->lev == level && s->unit == unit_now) { err(43); }
	}
	if (pool_n > POOL_BYTES - 300) {
		err(99);
		pool_n = POOL_BYTES - 300;
	}
	s = SYM(pool_n);
	r = row();
	s->link = rows[r];
	rows[r] = pool_n;
	s->owner = owner;
	s->kind = kind;
	s->type = type;
	s->val = val;
	s->ext = 0;
	s->lev = level;
	s->n = 0;
	s->flag = 0;
	s->unit = owner == UNITS ? 255 : unit_now;
	s->len = tname_len;
	for (i = 0; i != tname_len; i++) { s->name[i] = tname[i]; }
	pool_n = even((u16) (pool_n + FIXED + tname_len));
	return s;
}
void reserve(u8 bytes) { pool_n = even((u16) (pool_n + bytes)); }
u8* behind(struct sym* s) { return (u8*) s + even((u16) (FIXED + s->len)); }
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

void names_hide(u16 mark, u8 unit) {
	u8 r;
	u16 a, before;
	struct sym* s;
	for (r = 0; r != 32; r++) {
		a = rows[r];
		before = 0;
		while (a >= mark && a) {
			s = SYM(a);
			a = s->link;
			if (s->unit != unit) {
				before = (u16) ((u8*) s - pool);
			} else if (before) {
				SYM(before)->link = a;
			} else {
				rows[r] = a;
			}
		}
	}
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

void names_begin(void) {
	u8 i, n;
	pool_n = 2;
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
}
