/* scan.c: the source as words. */
#include "pas.h"
#include "names.h"
#include "scan.h"

u8 tok, tstr[256], treal[6];
i16 tval;
u16 thigh;
u8 tlong, twide, error, mistake_col;
u16 error_line, mistake_line, line;
u8 opt_index, opt_range;                /* {$R-}, {$R+} */
u8 opt_io;                              /* {$I-}, {$I+} */
u8 opt_short;                           /* {$B+}, {$B-} */
char tname[128];
u8 tname_len;
u8 word, only_unit;
struct sym* tsym;                       /* what the name means, 0: nothing */

char lin[256];
u8 at;                           /* the next letter of it */
u16 before_line;                 /* where the word before ended */
u8 before_col, word_col, ended;
u16 word_line;
static u8 after_dot;                    /* the word before was a dot: this one is a field */
u8 included;                            /* 1: the lines come from an included file; 2: the next ones will */
static u16 main_line;                   /* and this is the line of the program that asked for it */
char include_name[66];                  /* its length first */
u16 mistake_in;                         /* the line in it that is wrong */


void err(u8 n) {
	if (error) { return; }
	error_line = line;
	if (ended && tok == T_EOF && n != 255) {
		n = 91;
		error_line++;
	}
	error = n;
	/* a word that is wrong in itself, or something is missing or does not fit before it */
	if (n == 41 || n >= 50 || word_line == before_line) {
		mistake_line = word_line;
		mistake_col = word_col;
	} else {
		mistake_line = before_line;
		mistake_col = before_col;
	}
	mistake_in = 0;
	if (included == 1 || unit_now) {        /* the line to show is the one that asked for the file */
		mistake_in = n == 255 ? error_line : mistake_line;
		mistake_line = unit_now ? unit_line : main_line;
		error_line = mistake_line;
		mistake_col = 0;
		if (included != 1) { unit_file(unit_sym); }
	}
	tok = T_EOF;
}

u8 letter(char c) {              /* what a name is made of: 1 letter, 2 digit */
	if (c >= 'a' && c <= 'z') { return 1; }
	if (c >= 'A' && c <= 'Z') { return 1; }
	if (c == '_') { return 1; }
	if (c >= '0' && c <= '9') { return 2; }
	return 0;
}
char upper(char c) { return c >= 'a' && c <= 'z' ? (char) (c - 32) : c; }

u8 next_line(void) {             /* 0: that was all */
	u8 more;
	if (included == 2) {
		included = 1;
		main_line = line;
		line = 0;
	}
	more = src_line(lin);
	if (!more && included) {
		included = 0;
		line = main_line;
		src_back();
		more = src_line(lin);
	}
	if (!more) {
		lin[0] = 0;
		at = 0;
		ended = 1;
		return 0;
	}
	line++;
	at = 0;
	return 1;
}


u8 in_star;
static void comment(u8 star) {          /* at is behind its beginning */
	if (lin[at] == '$') {
		in_star = star;
		directive();
		star = in_star;
	}
	for (;;) {
		if (!lin[at]) {
			if (!next_line()) { return; }
			continue;
		}
		if (star) {
			if (lin[at] == '*' && lin[at + 1] == ')') { at += 2; return; }
		} else if (lin[at] == '}') { at++; return; }
		at++;
	}
}

static void blanks(void) {
	char c;
	for (;;) {
		c = lin[at];
		if (!c) {
			if (ended) { return; }
			next_line();
		} else if (c == ' ' || c < ' ') {
			at++;
		} else if (c == '{') {
			at++;
			comment(0);
		} else if (c == '(' && lin[at + 1] == '*') {
			at += 2;
			comment(1);
		} else if (c == '/' && lin[at + 1] == '/') {
			while (lin[at]) { at++; }
		} else { return; }
	}
}

static u8 hex(char c) {
	c = upper(c);
	if (c >= '0' && c <= '9') { return (u8) (c - '0'); }
	if (c >= 'A' && c <= 'F') { return (u8) (c - 'A' + 10); }
	return 255;
}

/* Values in a text: 'Hello {name}'.  Then the letters before it are the word, mixed is 1, and the next word is the first of the value.  Behind its } goes on
 * text_on().  {{ is one {, and behind that }} one }.  A { without a } in the same text, or with nothing between, is only a letter. */
u8 mixed;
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
static void text(u8 inside) {           /* 'letters', #65, ^A, one behind the other;  inside: it goes on within the letters */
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
void control_text(void) {               /* the word was ^, and a string is wanted */
	at--;
	text(0);
}
void text_on(void) {                    /* the word is the } behind a value */
	mixed = 0;
	if (tok != T_BAD || lin[(u8) (at - 1)] != '}') { err(214); return; }
	text(1);
}
u8 text_alone(void) {                   /* does nothing but a comma or a bracket come behind the text with values in hand? */
	u8 i = at;
	for (;;) {
		if (!lin[i]) { return 0; }
		if (lin[i] == '\'') {
			i++;
			if (lin[i] != '\'') { break; }
		}
		i++;
	}
	while (lin[i] == ' ') { i++; }
	return lin[i] == ',' || lin[i] == ')';
}

void name_more(u8 n) {           /* the letters and digits that come now are tname from n on */
	while (letter(lin[at])) {
		if (n < 127) {
			tname[n] = upper(lin[at]);
			n++;
		}
		at++;
	}
	tname_len = n;
}
u8 another(void) {               /* a dot and a name come now: they too are tname */
	u8 n = tname_len;
	if (lin[at] != '.' || letter(lin[at + 1]) != 1 || n > 120) { return 0; }
	at++;
	tname[n] = '.';
	name_more((u8) (n + 1));
	return 1;
}
void dotted(void) {
	while (another()) { }
}

static void name(void) {
	u8 k;
	name_more(0);
	tok = T_ID;
	only_unit = 255;
	tsym = find(0);
	if (!tsym && (unit_n || unit_sym || tname[0] == 'Q') && lin[at] == '.' && !after_dot) {
		if (!in_with()) { from_unit(); }
	}
	if (tsym) {
		k = tsym->kind;
		if (k == S_KEY) { tok = tsym->type; }
		if (k == S_WORD) { word = (u8) tsym->val; }
	}
}

static u8 two(char c, u8 yes, u8 no) {  /* a sign of one letter or, when c follows, of two */
	at++;
	if (lin[at] == c) {
		at++;
		return yes;
	}
	return no;
}

void next(void) {
	char c;
	if (mixed) { err(214); }                /* no value can stand here */
	if (error) { tok = T_EOF; return; }
	before_line = word_line;
	before_col = word_col;
	after_dot = tok == T_DOT;
	word = 0;
	blanks();
	word_line = line;
	word_col = at;
	c = lin[at];
	if (!c) { tok = T_EOF; return; }
	if (letter(c) == 1) { name(); return; }
	if (letter(c) == 2 || c == '$' || c == '%') { number(); return; }
	switch (c) {
	case '\'':
	case '#': text(0); return;
	case '+': tok = two('=', T_ADDTO, T_PLUS); return;
	case '-': tok = two('=', T_SUBTO, T_MINUS); return;
	case '*': tok = two('=', T_MULTO, T_STAR); return;
	case '/': tok = two('=', T_DIVTO, T_SLASH); return;
	case '@': tok = T_AT; break;
	case '=': tok = T_EQ; break;
	case ')': tok = T_RPAR; break;
	case '[': tok = T_LBRA; break;
	case ']': tok = T_RBRA; break;
	case ',': tok = T_COMMA; break;
	case ';': tok = T_SEMI; break;
	case '^': tok = T_CARET; break;
	case '(': tok = two('.', T_LBRA, T_LPAR); return;
	case ':': tok = two('=', T_ASSIGN, T_COLON); return;
	case '>': tok = two('=', T_GE, T_GT); return;
	case '<':
		if (lin[at + 1] == '>') { at += 2; tok = T_NE; return; }
		tok = two('=', T_LE, T_LT);
		return;
	case '.':
		if (lin[at + 1] == ')') { at += 2; tok = T_RBRA; return; }
		tok = two('.', T_RANGE, T_DOT);
		return;
	case '"': err(205); break;
	default: tok = T_BAD; break;
	}
	at++;
}



void need_name(void) {                  /* a new name must come now */
	if (tok == T_ID || error) { return; }
	if (tok >= T_ABSOLUTE) {
		next();
		err(53);
	} else {
		err(58);
	}
}
void need(u8 t, u8 n) {                 /* this must come now, else it is mistake n */
	if (tok != t) { err(n); return; }
	next();
}

u8 deep;
void deeper(u8 n) {                     /* n: about the bytes of the 65C02's stack that it takes */
	deep += n;
	if (deep > 184) { err(99); }
}

void scan_begin(void) {
	deep = 0;
	mixed = 0;
	error = 0;
	error_line = 0;
	mistake_line = 0;
	mistake_col = 0;
	included = 0;
	mistake_in = 0;
	tok = T_SEMI;
	defines_begin();
	new_text();
}
