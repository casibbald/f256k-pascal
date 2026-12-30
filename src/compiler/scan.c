/* scan.c: the source as words. */
#include "pas.h"
#include "names.h"

u8 tok, tstr[256], treal[6];
i16 tval;
u8 twide, error, mistake_col;
u16 error_line, mistake_line, line;
u8 opt_index, opt_range;                /* {$R-}, {$R+} */
u8 opt_io;                              /* {$I-}, {$I+} */
char tname[128];
u8 tname_len;
struct sym* tsym;                       /* what the name means, 0: nothing */

static char lin[256];
static u8 at;                           /* the next letter of it */
static u16 before_line;                 /* where the word before ended */
static u8 before_col, word_col, ended;
static u16 word_line;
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
	if (included == 1) {                    /* the line to show is the one that asked for the file */
		mistake_in = n == 255 ? error_line : mistake_line;
		mistake_line = main_line;
		error_line = main_line;
		mistake_col = 0;
	}
	tok = T_EOF;
}

static u8 letter(char c) {              /* what a name is made of: 1 letter, 2 digit */
	if (c >= 'a' && c <= 'z') { return 1; }
	if (c >= 'A' && c <= 'Z') { return 1; }
	if (c == '_') { return 1; }
	if (c >= '0' && c <= '9') { return 2; }
	return 0;
}
static char upper(char c) { return c >= 'a' && c <= 'z' ? (char) (c - 32) : c; }

static u8 next_line(void) {             /* 0: that was all */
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
static void directive(void) {           /* {$R+} and the like */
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

static void comment(u8 star) {          /* at is behind its beginning */
	if (lin[at] == '$') { directive(); }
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

static void number(void) {
	u16 v = 0;
	u8 d, from = at, n, c;
	if (lin[at] == '$') {
		at++;
		for (;;) {
			d = hex(lin[at]);
			if (d == 255) { break; }
			if (v > 0x0fff) { err(56); return; }
			v = (u16) (v << 4 | d);
			at++;
		}
		tval = (i16) v;
		twide = 0;
		tok = T_INT;
		return;
	}
	d = 0;                                  /* too large? */
	while (letter(lin[at]) == 2) {
		if (v > 6553) { d = 1; }
		n = (u8) (lin[at] - '0');
		v = (u16) (v * 10 + n);
		if (v < n) { d = 1; }
		at++;
	}
	if ((lin[at] != '.' || lin[at + 1] == '.' || lin[at + 1] == ')') && upper(lin[at]) != 'E') {
		if (d) { err(56); return; }
		tval = (i16) v;
		twide = v > 32767;
		tok = T_INT;
		return;
	}
	if (lin[at] == '.') {
		at++;
		while (letter(lin[at]) == 2) { at++; }
	}
	if ((u8) (at - from) > 39) { err(57); return; }
	if (upper(lin[at]) == 'E') {
		at++;
		if (lin[at] == '+' || lin[at] == '-') { at++; }
		if (letter(lin[at]) != 2) { err(57); return; }
		at++;
		if (letter(lin[at]) == 2) { at++; }     /* two digits, not more */
	}
	if (lin[at] == '.' && lin[at + 1] != '.') { err(57); return; }
	n = 0;
	do {                                    /* (not as a for: oscar64 then forgets to load its first index) */
		c = (u8) lin[from];
		from++;
		n++;
		tstr[n] = c;
	} while (from != at);
	tstr[0] = n;
	if (!text_to_real(tstr, treal)) { err(57); return; }
	tok = T_REAL;
}

static void text(void) {                /* 'letters', #65, ^A, one behind the other */
	u8 n = 0, v, c;
	for (;;) {
		c = (u8) lin[at];
		if (c == '\'') {
			at++;
			for (;;) {
				c = (u8) lin[at];
				if (!c) { err(55); return; }
				at++;
				if (c == '\'') {
					if (lin[at] != '\'') { break; }
					at++;
				}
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
	tstr[0] = n;
	tok = T_STR;
}
void control_text(void) {               /* the word was ^, and a string is wanted */
	at--;
	text();
}

static void name(void) {
	u8 n = 0, k;
	while (letter(lin[at])) {
		if (n < 127) {
			tname[n] = upper(lin[at]);
			n++;
		}
		at++;
	}
	tname_len = n;
	tok = T_ID;
	tsym = find(0);
	if (tsym) {
		k = tsym->kind;
		if (k == S_KEY) { tok = tsym->type; }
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
	if (error) { tok = T_EOF; return; }
	before_line = word_line;
	before_col = word_col;
	blanks();
	word_line = line;
	word_col = at;
	c = lin[at];
	if (!c) { tok = T_EOF; return; }
	if (letter(c) == 1) { name(); return; }
	if (letter(c) == 2 || c == '$') { number(); return; }
	switch (c) {
	case '\'':
	case '#': text(); return;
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
	error = 0;
	error_line = 0;
	mistake_line = 0;
	mistake_col = 0;
	line = 0;
	at = 0;
	lin[0] = 0;
	ended = 0;
	word_line = 1;
	word_col = 0;
	opt_index = 1;
	opt_range = 0;
	opt_io = 1;
	included = 0;
	mistake_in = 0;
}
