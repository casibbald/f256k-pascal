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

ENTRY void from_unit_(void) {           /* a name that is not known, but may be that of a unit, with one of its names behind it;  or Q8.8 */
	struct sym* s;
	u8 from = word_col, first = at, end;
	if (tname[0] == 'Q' && (tname_len == 2 || tname_len == 3)) {
		s = 0;
		if (letter(lin[at + 1]) == 2) {
			at++;
			tname[tname_len] = '.';
			name_more((u8) (tname_len + 1));
			s = find(0);
		}
		if (s) {
			tsym = s;
			return;
		}
		at = from;
		name_more(0);
	}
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
