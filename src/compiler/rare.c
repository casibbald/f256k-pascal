/* rare.c: what is not needed at every word, from scan.c, names.c and expr.c.  Others call it without the _ at the end: rare.h. */
#include "expr.h"
#include "scan.h"

ENTRY void unit_file_(struct sym* s) {  /* include_name: Math.Vector is in math/vector.pas */
	u8 i, n = s->len;
	char c;
	const char* pas = ".pas";
	if (n > 60) { n = 60; }
	for (i = 0; i != n; i++) {
		c = s->name[i];
		if (c == '.') { c = '/'; }
		if (c >= 'A' && c <= 'Z') { c = (char) (c + 32); }
		include_name[(u8) (i + 1)] = c;
	}
	for (i = 0; i != 4; i++) {
		n++;
		include_name[n] = pas[i];
	}
	include_name[0] = (char) n;
}

static void include(void) {             /* {$I name}: its lines come behind this one */
	u8 n = 0;
	char c;
	while (lin[at] == ' ') { at++; }
	for (;;) {
		c = lin[at];
		if (!c || c == '}' || c == '*' || c == ' ') { break; }
		if (n != 64) {
			n++;
			include_name[n] = c;
		}
		at++;
	}
	include_name[0] = (char) n;
	if (included) { err(201); return; }
	word_line = line;                       /* (if it is not there, this is the line) */
	word_col = 0;
	if (!src_include(include_name)) { err(90); return; }
	included = 2;
}

ENTRY void directive_(void) {           /* {$R+} and the like */
	char c;
	at++;
	for (;;) {
		c = upper(lin[at]);
		if (c == 'I' && lin[at + 1] != '+' && lin[at + 1] != '-') {
			at++;
			include();
			return;
		}
		if (c == 'I') { opt_io = lin[at + 1] == '+'; }
		if (c == 'B') { opt_short = lin[at + 1] == '-'; }
		if (c == 'R') {
			if (lin[at + 1] == '+') { opt_index = 1; opt_range = 1; }
			if (lin[at + 1] == '-') { opt_index = 0; opt_range = 0; }
		}
		if (!letter(c)) { return; }
		at++;
		if (lin[at]) { at++; }
		if (lin[at] != ',') { return; }
		at++;
	}
}

ENTRY void from_unit_(void) {           /* a name that is not known, but may be that of a unit, with one of its names behind it */
	struct sym* s;
	u8 from = word_col, first = at, end;
	for (;;) {
		s = find(UNITS);
		end = at;
		if (s && lin[at] == '.' && letter(lin[at + 1]) == 1) {
			if ((u8) s->val == unit_now || (sees[(u8) s->val] & unit_depth)) {
				at++;
				name_more(0);
				only_unit = (u8) s->val;
				tsym = find(0);
				if (tsym) { return; }
				only_unit = 255;
				at = from;
				name_more(0);
				while (at != end) { another(); }
			}
		}
		if (!another()) { break; }
	}
	at = from;                              /* it was nothing of that kind */
	name_more(0);
	at = first;
}

ENTRY void new_text_(void) {
	line = 0;
	at = 0;
	lin[0] = 0;
	ended = 0;
	word_line = 1;
	word_col = 0;
	opt_index = 1;
	opt_range = 0;
	opt_io = 1;
	opt_short = 0;
}

ENTRY u8 scan_away_(struct scan_place* p, struct sym* unit) {
	unit_file_(unit);
	if (!src_unit(include_name, &p->src)) { return 0; }
	p->line = line;
	p->word_line = word_line;
	p->at = at;
	p->word_col = word_col;
	p->index = opt_index;
	p->range = opt_range;
	p->io = opt_io;
	p->shorter = opt_short;
	new_text_();
	return 1;
}

ENTRY void scan_back_(struct scan_place* p) {
	src_return(&p->src);
	src_line(lin);
	line = p->line;
	word_line = p->word_line;
	before_line = word_line;
	at = p->at;
	word_col = p->word_col;
	before_col = word_col;
	opt_index = p->index;
	opt_range = p->range;
	opt_io = p->io;
	opt_short = p->shorter;
	ended = 0;
	tok = T_ID;
}

ENTRY void names_begin_(void) {
	u8 i, n;
	pool_n = 2;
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
ENTRY void times_(u8 t) {               /* E times the size of what a t points to */
	u16 size = types[types[t].base].size;
	if (size < 2) { return; }
	if (E.k == O_CONST) {
		E.v = (u16) (E.v * size);
		return;
	}
	load();
	const_to(RT_R, size);
	jsr(RT_MUL);
}

static void point_on(struct opnd* l) {
	if (cls(E.t) != K_INT) { err(23); return; }
	times_(l->t);
	E.t = TY_INT;
	whole_op(T_PLUS, l);
}

ENTRY void further_(void) {  /* pointer [ expression ] */
	struct opnd l;
	if (!types[E.t].base) { err(44); return; }
	load();
	copy_opnd(&l, &E);
	push_ax(&l);
	next();
	deeper(6);
	expr();
	deep -= 6;
	if (error) { return; }
	point_on(&l);
	set(O_ADR, types[l.t].base, 0);
	need(T_RBRA, 9);
}

ENTRY void set_of_(void) {              /* [a, b..c] */
	struct opnd l;
	u8 base = 0;
	next();
	jsr(RT_SETNEW);
	if (tok != T_RBRA) {
		for (;;) {
			expr();
			if (!plain(E.t) || cls(E.t) == K_PTR) { err(31); }
			if (base && host(E.t) != base) { err(44); }
			base = host(E.t);
			load();
			if (tok == T_RANGE) {
				push_ax(&l);
				next();
				expr();
				if (host(E.t) != base) { err(44); }
				pair(&l, RT_R);
				jsr(RT_SETRANGE);
			} else {
				jsr(RT_SETADD);
			}
			if (tok != T_COMMA) { break; }
			next();
		}
	}
	need(T_RBRA, 9);
	set(O_STK, TY_SET, 0);
	E.lev = base;
}

ENTRY u8 constant_(void) {
	struct sym* s;
	u8 minus = 0, sign = 0, i, k, t = TY_INT;
	u8* p;
	if (tok == T_MINUS || tok == T_PLUS) {
		minus = tok == T_MINUS;
		sign = 1;
		next();
	}
	if (tok == T_CARET) { control_text(); }
	if (tok == T_INT) {
		t = twide ? TY_WORD : TY_INT;
	} else if (tok == T_REAL) {
		t = TY_REAL;
	} else if (tok == T_STR) {
		t = TY_STR;
	} else if (tok == T_ID) {
		s = find(0);
		if (!s) { err(41); return t; }
		if (s->kind == S_STD && s->val == P_PI) {
			t = TY_REAL;
			for (i = 0; i != 6; i++) { treal[i] = pi_bytes[i]; }
		} else {
			if (s->kind != S_CONST) { err(41); return t; }
			t = s->type;
			tval = (i16) s->val;
			p = behind(s);
			if (t == TY_REAL) {
				for (i = 0; i != 6; i++) { treal[i] = p[i]; }
			} else if (t == TY_STR) {
				k = p[0];
				for (i = 0; i != k; ) {
					i++;
					tstr[i] = p[i];
				}
				tstr[0] = k;
			}
		}
	} else { err(41); return t; }
	if (t == TY_STR && tstr[0] == 1) {
		t = TY_CHAR;
		tval = tstr[1];
	}
	if (sign && t != TY_INT && t != TY_REAL && t != TY_WORD) { err(25); }
	if (minus) {
		if (t == TY_REAL) {
			if (treal[0]) { treal[5] ^= 0x80; }
		} else {
			if (t == TY_WORD && (u16) tval > 0x8000) { err(56); }
			t = TY_INT;
			tval = (i16) (0 - (u16) tval);
		}
	}
	return t;                               /* (the word itself is still the one in hand: the value lies where the next would go) */
}
