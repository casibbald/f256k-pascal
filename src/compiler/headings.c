/* headings.c: what parameters a procedure has, wherever that is written: names.h */
#include "expr.h"
#include "rare.h"

ENTRY void heading_of_(struct heading* h, struct sym* s) {
	u8* w;
	h->n = s->n;
	h->gives = s->type;
	h->t = 0;
	h->at = 0;
	if (from_store(s)) {
		h->row = s->n;
		h->at = s->ext;
		w = store_in(h->row);
		h->n = w[h->at];
		words_out();
		h->at++;
	} else { h->p = follow(s); }
}
ENTRY void heading_type_(struct heading* h, u8 t) {
	struct type* y = &types[t];
	h->n = y->index;
	h->gives = (u8) y->hi;
	h->t = (u8) ((u16) y->hi >> 8);
	h->at = 0;
	h->row = 0;
}
ENTRY void param_(struct heading* h) {  /* the next one: p_kind, p_type */
	u8* w;
	u8* f;                  /* (one in the store: tools/c2pas.py has to know them apart) */
	if (h->t) {
		w = listed(h->t, h->row);
		h->row++;
		p_kind = w[0];
		p_type = w[1];
	} else if (h->at) {
		f = store_in(h->row) + h->at;
		p_kind = f[0];
		p_type = f[1];
		words_out();
		h->at += 2;
	} else {
		p_kind = h->p->kind;
		p_type = h->p->type;
		h->p = follow(h->p);
	}
}
