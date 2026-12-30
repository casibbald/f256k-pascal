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
#ifdef POOL_AT
#define pool ((u8*) POOL_AT)
#else
static uint16_t pool_words[POOL_BYTES / 2];
#define pool ((u8*) pool_words)
#endif
static u16 pool_n;                      /* 0 is never used */
static u16 rows[32];
#define SYM(at) ((struct sym*) (void*) (pool + (at)))
#define FIXED 13                        /* the bytes of a name's entry before the name itself */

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

struct sym* find(u8 owner) {
	u16 a = rows[row()];
	struct sym* s;
	while (a) {
		s = SYM(a);
		if (s->len == tname_len && s->owner == owner) {
			if (same(s)) { return s; }
		}
		a = s->link;
	}
	return 0;
}

static u16 even(u16 n) { return (u16) ((n + 1) & 0xfffe); }

struct sym* add(u8 owner, u8 kind, u8 type, u16 val) {
	struct sym* s = find(owner);
	u8 r, i;
	if (s) {
		if (s->lev == level) { err(43); }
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
	s->len = tname_len;
	for (i = 0; i != tname_len; i++) { s->name[i] = tname[i]; }
	pool_n = even((u16) (pool_n + FIXED + tname_len));
	return s;
}
void reserve(u8 bytes) { pool_n = even((u16) (pool_n + bytes)); }
u8* behind(struct sym* s) { return (u8*) s + even((u16) (FIXED + s->len)); }
struct sym* follow(struct sym* s) { return (struct sym*) (void*) behind(s); }

u16 names_top(void) { return pool_n; }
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

/* All that is there from the beginning.  tools/make_words.py says how, and makes it. */
#ifdef FAR_WORDS                                /* on the K2 it lies in a block of its own */
u8 word_byte(u16 at);
#else
const char words[] =
#include "words.h"
;
const u16 words_size = sizeof(words);
#define word_byte(at) ((u8) words[at])
#endif

void names_begin(void) {
	u16 p = 0;
	u8 i, c, v, n;
	struct sym* s;
	pool_n = 2;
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
	for (;;) {
		c = word_byte(p);
		if (!c) { return; }
		p++;
		v = word_byte(p);
		p++;
		i = 0;
		for (;;) {
			tname[i] = (char) word_byte(p);
			p++;
			if (!tname[i]) { break; }
			i++;
		}
		tname_len = i;
		switch (c) {
		case 'K': add(0, S_KEY, v, 0); break;
		case 'T': add(0, S_TYPE, v, 0); break;
		case 'P': add(0, S_STD, 0, (u16) (v - 1)); break;
		case 'D': add(0, S_DEV, 0, (u16) (v - 1)); break;
		case 'B': add(0, S_CONST, TY_BOOL, v); break;
		case 'I': add(0, S_CONST, TY_INT, 32767); break;
		case 'C': add(0, S_CONST, TY_INT, v); break;
		default:
			s = add(0, S_VAR, TY_MEM, 0x8000);
			s->flag = F_STATIC;
		}
	}
}
