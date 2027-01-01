/* little.c: pieces of scan.c, names.c, expr.c and decl.c for which the part that is always there, or their own, has no room. */
#include "expr.h"
#include "scan.h"
#include "decl.h"
#include "rare.h"

static u8 hex(char c) {
	c = upper(c);
	if (c >= '0' && c <= '9') { return (u8) (c - '0'); }
	if (c >= 'A' && c <= 'F') { return (u8) (c - 'A' + 10); }
	return 255;
}

static u8 braces;
static u8 value_comes(void) {
	u8 i = at;
	if (lin[i] == '}') { return 0; }
	while (lin[i] && lin[i] != '\'') {
		if (lin[i] == '}') { return 1; }
		i++;
	}
	return 0;
}
ENTRY void text_(u8 inside) {           /* 'letters', #65, ^A, one behind the other;  inside: it goes on within the letters */
	u8 n = 0, v, c;
	if (inside) { goto letters_; }
	braces = 0;
	for (;;) {
		c = (u8) lin[at];
		if (c == '\'') {
			at++;
letters_:
			for (;;) {
				c = (u8) lin[at];
				if (!c) { err(55); return; }
				at++;
				if (c == '\'') {
					if (lin[at] != '\'') { break; }
					at++;
				} else if (c == '{') {
					if (lin[at] == '{') {
						at++;
						braces = 1;
					} else if (value_comes()) {
						mixed = 1;
						goto done;
					}
				} else if (c == '}' && braces && lin[at] == '}') { at++; }
				n++;
				tstr[n] = c;
			}
		} else if (c == '#') {
			at++;
			v = 0;
			if (letter(lin[at]) != 2 && lin[at] != '$') { err(41); return; }
			if (lin[at] == '$') {
				at++;
				while (hex(lin[at]) != 255) { v = (u8) (v << 4 | hex(lin[at])); at++; }
			} else {
				while (letter(lin[at]) == 2) { v = (u8) (v * 10 + (u8) (lin[at] - '0')); at++; }
			}
			n++;
			tstr[n] = v;
		} else if (c == '^') {
			at++;
			c = (u8) upper(lin[at]);
			if (c) { at++; }
			n++;
			tstr[n] = c ^ 64;
		} else { break; }
	}
done:
	tstr[0] = n;
	tok = T_STR;
}

/* names.c: one of the words that are there from the beginning */
ENTRY struct sym* from_beginning_(void) {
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
	case 1:
		i = S_TYPE;
		s->type = v;
		if (v >= TY_ANSI && !large_used) { large_used = 1; }
		break;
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

ENTRY u8 pointers_fit_(u8 t) {
	if (E.t == t || E.t == TY_NIL || t == TY_NIL) { return 1; }
	if (is_class(t) && is_class(E.t)) { return class_fits(t, E.t); }        /* what descends from it will do */
	if (!a_heading(t) || !a_heading(E.t)) { return 0; }
	return same_heading(t, E.t);
}

/* the n parameters that begin with p once more, for a body whose heading does not name them */
ENTRY void names_again_(struct sym* p, u8 n) {
	u8 i;
	while (n) {
		for (i = 0; i != p->len; i++) { tname[i] = p->name[i]; }
		tname_len = p->len;
		params_size = (u16) (p->val + place_of(p->kind, p->type));
		add(0, p->kind, p->type, p->val);
		p = follow(p);
		n--;
	}
}

/* logic.c: E is wanted as a t, and {$R+} asks whether it is one */
ENTRY void check_range_(u8 t) {
	struct type* p = &types[t];
	i16 lo = p->lo, hi = p->hi;
	if (E.k == O_CONST && E.t == TY_WORD && t != TY_WORD && E.v > 32767) { err(56); return; }
	if (!opt_range) { return; }
	if (t == TY_WORD) {                     /* (the check is one with signs) */
		if (types[E.t].lo >= 0 || E.k == O_CONST) { return; }
		hi = 32767;
	} else {
		if (E.t == TY_WORD && lo < 0) { lo = 0; }
		if (lo == -32767 - 1 && hi == 32767) { return; }
	}
	load();
	jsr(RT_RANGE);
	w2((u16) lo);
	w2((u16) hi);
}

/* expr.c: */
ENTRY void aside_(struct opnd* l) {     /* the left one waits */
	u8 k = cls(E.t);
	copy_opnd(l, &E);
	if (counted(E.t)) {
		large_job(JOB_WAITS, 0, l);
		return;
	}
	if (letters(E.t) && k != K_CHAR) {
		string_address();
		l->tmp = E.tmp;
		push_ax(l);
		l->t = TY_STR;
		return;
	}
	if (whole_thing(E.t)) {                 /* (an operator of one's own: own.c) */
		keep_address(l);
		return;
	}
	if (E.k == O_CONST && k < K_LONG) { return; }
	if (E.k == O_FAC && here == x_at && x_n == 9) { l->tmp = 9; }   /* a real just as it stands in the program: wide.c */
	load();
	if (k == K_REAL || k >= K_LONG) {
		jsr(k == K_REAL ? RT_FPUSH : RT_LPUSH);
		l->k = O_STK;
		l->v = here;
	} else if (k == K_SET) {
		l->k = O_STK;
		if (E.t != TY_SET) { l->lev = host(types[E.t].base); }
	} else {
		push_ax(l);
	}
}

/* decl.c: (red, green, blue) */
ENTRY u8 enumeration_(void) {
	u8 t = new_type(K_ENUM, type_n, 1, 0, 0);
	i16 n = 0;
	do {
		next();
		need_name();
		if (error) { return t; }
		add(0, S_CONST, t, (u16) n);
		n++;
		next();
	} while (tok == T_COMMA);
	types[t].hi = (i16) (n - 1);
	need(T_RPAR, 5);
	return t;
}

ENTRY void one_more_or_less_(u16 v, u8 size, u8 down) {
	label();
	if (size == 1) {
		b3(down ? 0xce : 0xee, v);
	} else if (down) {
		b3(0xad, v);
		b2(0xd0, 3);
		b3(0xce, v + 1);
		b3(0xce, v);
	} else {
		b3(0xee, v);
		b2(0xd0, 3);
		b3(0xee, v + 1);
	}
}
