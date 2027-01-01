/* defines.c: what stands in {$...}. */
#include "scan.h"
#include "gen.h"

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

/* What is defined: length and letters, one behind the other, and a 0. */
#define MOST_DEFINED    128
static char defined_[MOST_DEFINED];
static u8 inside;                       /* so many {$IFDEF} are open around this place */
static const char* const directives[] = { "IFDEF", "IFNDEF", "ELSE", "ENDIF", "DEFINE", "UNDEF", "INCLUDE", "IF", "BARE", "CODE", "DATA", "STACK" };
enum { G_IFDEF, G_IFNDEF, G_ELSE, G_ENDIF, G_DEFINE, G_UNDEF, G_INCLUDE, G_IF, G_BARE, G_CODE, G_DATA, G_STACK, G_OTHER };

static u8 begins(const char* w, u8 from) {      /* does this word stand in the line there? */
	u8 i = 0;
	while (w[i]) {
		if (upper(lin[(u8) (from + i)]) != w[i]) { return 0; }
		i++;
	}
	return !letter(lin[(u8) (from + i)]);
}
static u8 which_directive(void) {
	u8 i;
	for (i = 0; i != G_OTHER; i++) {
		if (begins(directives[i], at)) { break; }
	}
	while (letter(lin[at])) { at++; }
	while (lin[at] == ' ') { at++; }
	return i;
}
static u8 is_defined(u8 forget) {       /* the name in the line; at stays.  Where it is, and one more;  forget: it is not any longer */
	u8 i = 0, n, k;
	char c;
	for (;;) {
		n = (u8) defined_[i];
		if (!n) { return 0; }
		for (k = 0; k != n; k++) {
			c = defined_[(u8) (i + k + 1)];         /* (oscar64 loses its way when this is one expression) */
			if (upper(lin[(u8) (at + k)]) != c) { break; }
		}
		if (k == n && !letter(lin[(u8) (at + n)])) { break; }
		i = (u8) (i + n + 1);
	}
	if (forget) { defined_[(u8) (i + 1)] = '?'; }   /* (no name looks like that) */
	return 1;
}
static void define(void) {
	u8 i = 0, n = 0;
	if (letter(lin[at]) != 1) { err(2); return; }
	if (is_defined(0)) { return; }
	while (defined_[i]) { i = (u8) (i + defined_[i] + 1); }
	while (letter(lin[at])) {
		n++;
		if (i + n + 1 >= MOST_DEFINED) { err(99); return; }
		defined_[(u8) (i + n)] = upper(lin[at]);
		at++;
	}
	defined_[i] = (char) n;
	defined_[(u8) (i + n + 1)] = 0;
}
/* to the ELSE (if one may come) or ENDIF that belongs to it.  at is then still in that one */
static void skip(u8 may_else) {
	u8 deep_ = 0, w;
	for (;;) {
		if (!lin[at]) {
			if (!next_line()) { err(91); return; }
			continue;
		}
		w = 0;
		if (lin[at] == '{' && lin[at + 1] == '$') { w = 2; }
		if (lin[at] == '(' && lin[at + 1] == '*' && lin[at + 2] == '$') { w = 3; }
		if (!w) {
			at++;
			continue;
		}
		at += w;
		in_star = w == 3;
		w = which_directive();
		if (w == G_IFDEF || w == G_IFNDEF || w == G_IF) { deep_++; }
		if (w == G_ELSE && !deep_ && may_else) { return; }
		if (w == G_ENDIF) {
			if (!deep_) {
				inside--;
				return;
			}
			deep_--;
		}
	}
}
#ifndef PARTS
static u16 place(void) {                /* an address in the line: $E000 */
	u16 v = 0;
	char c;
	if (lin[at] != '$') { err(232); return 0; }
	at++;
	for (;;) {
		c = upper(lin[at]);
		if (c >= '0' && c <= '9') {
			v = (u16) (v << 4 | (u8) (c - '0'));
		} else if (c >= 'A' && c <= 'F') {
			v = (u16) (v << 4 | (u8) (c - 'A' + 10));
		} else { return v; }
		at++;
	}
}
#endif
static void by_word(void) {
	u8 w = which_directive();
#ifndef PARTS
	u16 first, last;
#endif
	switch (w) {
	case G_IFDEF:
	case G_IFNDEF:
		inside++;
		if ((is_defined(0) != 0) == (w == G_IFNDEF)) { skip(1); }
		break;
	case G_ELSE:
	case G_ENDIF:
		if (!inside) { err(212); return; }
		if (w == G_ELSE) { skip(0); } else { inside--; }
		break;
	case G_DEFINE: define(); break;
	case G_UNDEF: is_defined(1); break;
	case G_INCLUDE: include(); break;
	case G_IF: err(200); break;
	case G_BARE:
	case G_CODE:
	case G_DATA:
	case G_STACK:
#ifdef PARTS
		err(234);
#else
		first = 0;
		last = 0;
		if (w != G_BARE) {
			first = place();
			while (lin[at] == ' ' || lin[at] == ',') { at++; }
			last = place();
		}
		if (!error) { bare_word((u8) (w - G_BARE), first, last); }
#endif
		break;
	}
}
static const u8 always[] = { 4, 'F', '2', '5', '6', 6, 'F', '2', '5', '6', 'K', '2', 0 };
ENTRY void defines_begin_(void) {
	u8 i;
	for (i = 0; i != sizeof(always); i++) { defined_[i] = (char) always[i]; }
	inside = 0;
}

ENTRY void directive_(void) {           /* {$R+} and the like */
	char c;
	at++;
	if (letter(lin[at]) == 1 && letter(lin[at + 1]) == 1) {         /* a whole word */
		by_word();
		return;
	}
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
