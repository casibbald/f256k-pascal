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

/* All that is there from the beginning.  First a letter that says what it is, then a number (as a letter), then the name. */
#ifdef FAR_WORDS                                /* on the K2 it lies in a block of its own */
u8 word_byte(u16 at);
#else
const char words[] =
	"K\33ABSOLUTE\0K\34AND\0K\35ARRAY\0K\36BEGIN\0K\37CASE\0K\40CONST\0K\41DIV\0K\42DO\0K\43DOWNTO\0K\44ELSE\0K\45END\0K\46EXTERNAL\0"
	"K\47FILE\0K\50FOR\0K\51FORWARD\0K\52FUNCTION\0K\53GOTO\0K\54IF\0K\55IN\0K\56INLINE\0K\57LABEL\0K\60MOD\0K\61NIL\0K\62NOT\0K\63OF\0"
	"K\64OR\0K\65OVERLAY\0K\66PACKED\0K\67PROCEDURE\0K\70PROGRAM\0K\71RECORD\0K\72REPEAT\0K\73SET\0K\74SHL\0K\75SHR\0K\76STRING\0"
	"K\77THEN\0K\100TO\0K\101TYPE\0K\102UNTIL\0K\103VAR\0K\104WHILE\0K\105WITH\0K\106XOR\0"
	"T\1INTEGER\0T\2BYTE\0T\3CHAR\0T\4BOOLEAN\0T\5REAL\0T\11TEXT\0"
	"P\1WRITE\0P\2WRITELN\0P\3READ\0P\4READLN\0P\5STR\0P\6VAL\0P\7DELETE\0P\10INSERT\0P\11HALT\0P\12EXIT\0P\13NEW\0P\14DISPOSE\0"
	"P\15MARK\0P\16RELEASE\0P\17FILLCHAR\0P\20MOVE\0P\21RANDOMIZE\0P\22DELAY\0P\23CLRSCR\0P\24GOTOXY\0P\25CLREOL\0P\26LOWVIDEO\0"
	"P\27NORMVIDEO\0P\30ABS\0P\31ARCTAN\0P\32CHR\0P\33CONCAT\0P\34COPY\0P\35COS\0P\36EOF\0P\37EOLN\0P\40EXP\0P\41FRAC\0P\42HI\0P\43INT\0"
	"P\44KEYPRESSED\0P\45LENGTH\0P\46LN\0P\47LO\0P\50MEMAVAIL\0P\51ODD\0P\52ORD\0P\53POS\0P\54PRED\0P\55RANDOM\0P\56ROUND\0P\57SIN\0"
	"P\60SIZEOF\0P\61SQR\0P\62SQRT\0P\63SUCC\0P\64SWAP\0P\65TRUNC\0P\66UPCASE\0P\67PI\0"
	"P\70ASSIGN\0P\70RESET\0P\70REWRITE\0P\70CLOSE\0P\70ERASE\0P\70RENAME\0P\70SEEK\0P\70FLUSH\0P\70BLOCKREAD\0P\70BLOCKWRITE\0"
	"P\70GETMEM\0P\70FREEMEM\0P\70MAXAVAIL\0P\70PTR\0P\70ADDR\0P\70EXECUTE\0P\70CHAIN\0P\70BDOS\0P\70BIOS\0P\70BIOSHL\0P\70BDOSHL\0"
	"P\70FILEPOS\0P\70FILESIZE\0P\70PARAMCOUNT\0P\70PARAMSTR\0P\70INSLINE\0P\70DELLINE\0P\70CRTINIT\0P\70CRTEXIT\0"
	"D\1KBD\0D\2CON\0D\2TRM\0D\2INPUT\0D\2OUTPUT\0D\2LST\0D\2AUX\0D\2USR\0"
	"B\1TRUE\0B\0FALSE\0I\1MAXINT\0";

const u16 words_size = sizeof(words);
#define word_byte(at) ((u8) words[at])
#endif

void names_begin(void) {
	u16 p = 0;
	u8 i, c, v;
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
	new_type(K_FILE, 0, 2, 0, 0);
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
		default: add(0, S_CONST, TY_INT, 32767); break;
		}
	}
}
