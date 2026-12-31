/* begin.c: what there is before the first word is read: the types, no names, an empty store. */
#include "expr.h"
#include "decl.h"
#include "rare.h"
#include "scan.h"

ENTRY void names_begin_(void) {
	u8 i, n;
	pool_n = 2;
	names_first = 2;
	own_heading = 0;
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
	new_type(K_INT, TY_INT, 1, -128, 127);
	new_type(K_LONG, TY_LONG, 4, 0, 0);
	new_type(K_LONG, TY_CARD, 4, 0, 0);
	new_type(K_Q8, TY_Q8, 2, 0, 0);
	new_type(K_Q12, TY_Q12, 4, 0, 0);
	new_type(K_ANSI, TY_ANSI, 2, 0, 0);
	new_type(K_INT, TY_INT, 2, -32767 - 1, 32767);  /* widechar */
	new_type(K_DYN, TY_WIDE, 2, 0, 0);              /* unicodestring */
	large_used = 0;
	far_serial = 1;
	variant = 0;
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
