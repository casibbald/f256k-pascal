/* gen.c: machine code. */
#include "gen.h"

u16 here, data_top, stop_at, local_n, near_here;
u8 far_mode, far_now, far_low, far_pic, far_over, pictures, stop_block;
struct opnd E;

void b1(u8 a) {
	if (!error) { code_put(here, a); }
	here++;
	if (far_now) {
		if (here < 0xc000) { return; }
		far_over = 1;
	} else if (here < data_top) { return; }
	err(98);
}
void b2(u8 a, u8 b) { b1(a); b1(b); }
void w2(u16 w) { b1((u8) w); b1((u8) (w >> 8)); }
void b3(u8 op, u16 w) { b1(op); w2(w); }
void jsr(u16 to) {                      /* (a run-time error is always in a call) */
	if (here == stop_at && far_now == stop_block) { err(255); }
	b3(0x20, to);
}
void patch(u16 at, u16 to) {
	if (error) { return; }
	code_put(at, (u8) to);
	code_put((u16) (at + 1), (u8) (to >> 8));
}
u16 jump(u8 when) {
	if (when) { b2(when ^ 0x20, 3); }
	b3(0x4c, 0);
	return (u16) (here - 2);
}
void chain(u16* list) {
	b3(0x4c, *list);
	*list = (u16) (here - 2);
}
void chain_here(u16 list) {
	u16 n;
	while (list && !error) {
		n = (u16) (code_get(list) | (u16) code_get((u16) (list + 1)) << 8);
		patch(list, here);
		list = n;
	}
}

u8 cls(u8 t) { return types[t].kind; }
u8 is_number(u8 t) {
	u8 k = types[t].kind;
	return k == K_INT || k == K_REAL;
}
u8 fp_of(u8 lev) { return (u8) (RT_DISP + 2 * (lev - 1)); }

void set(u8 k, u8 t, u16 v) {
	E.k = k;
	E.t = t;
	E.v = v;
	E.tmp = 0;
}
void copy_opnd(struct opnd* to, struct opnd* from) {
	to->k = from->k;
	to->t = from->t;
	to->lev = from->lev;
	to->tmp = from->tmp;
	to->v = from->v;
}

void add_ax(u16 v) {
	if (!v) { return; }
	if (v > 0xff00) {
		b1(0x38);
		b2(0xe9, (u8) -v);
		b2(0xb0, 1);
		b1(0xca);
		return;
	}
	b1(0x18);
	b2(0x69, (u8) v);
	if (v < 256) {
		b2(0x90, 1);
		b1(0xe8);
	} else {
		b1(0xa8);
		b1(0x8a);
		b2(0x69, (u8) (v >> 8));
		b1(0xaa);
		b1(0x98);
	}
}
void ax_const(u16 v) {
	b2(0xa9, (u8) v);
	b2(0xa2, (u8) (v >> 8));
}
void ax_to(u8 zp) {
	b2(0x85, zp);
	b2(0x86, zp + 1);
}
void const_to(u8 zp, u16 v) {
	b2(0xa0, (u8) v);
	b2(0x84, zp);
	if ((u8) (v >> 8) != (u8) v) { b2(0xa0, (u8) (v >> 8)); }
	b2(0x84, zp + 1);
}

void address(void) {
	u8 f;
	switch (E.k) {
	case O_GLOB: ax_const(E.v); break;
	case O_LOC:
		f = fp_of(E.lev);
		b2(0xa5, f);
		b2(0xa6, f + 1);
		add_ax(E.v);
		break;
	case O_ADR: add_ax(E.v); break;
	case O_IDX:
		b1(0x98);
		b1(0x18);
		if (E.lev) {
			f = fp_of(E.lev);
			b2(0x65, f);
			b2(0xa6, f + 1);
		} else {
			b2(0x69, (u8) E.v);
			b2(0xa2, (u8) (E.v >> 8));
		}
		b2(0x90, 1);
		b1(0xe8);
		break;
	}
	E.k = O_ADR;
	E.v = 0;
}

/* lda, or sta: through the pointer zp */
static void indirect(u8 op, u8 zp, u16 v) {
	if (!v) {
		b2(op | 0x12, zp);
	} else {
		b2(0xa0, (u8) v);
		b2(op | 0x11, zp);
	}
}

void truth(void) {
	if (E.k != O_COND) { return; }
	b2((u8) E.v, 4);
	b2(0xa9, 0);
	b2(0x80, 2);
	b2(0xa9, 1);
	b2(0xa2, 0);
	E.k = O_AX;
}

void load(void) {
	u8 k = cls(E.t), zp;
	u16 size = types[E.t].size, v;

	if (E.k == O_TEXT || k == K_STRING) { string_address(); return; }
	if (E.k == O_COND) { truth(); return; }
	if (E.k >= O_AX) { return; }
	if (k == K_REAL) {
		address();
		jsr(RT_FLD);
		E.k = O_FAC;
		return;
	}
	if (k == K_SET) {
		address();
		b2(0xa0, (u8) size);
		b2(0x84, RT_L);
		b2(0xa0, (u8) ((u16) (types[E.t].lo) >> 3));
		b2(0x84, RT_L + 1);
		jsr(RT_SETLOAD);
		E.k = O_STK;
		return;
	}
	if (k == K_ARRAY || k == K_RECORD) { address(); return; }
	v = E.v;
	if (E.k == O_IDX) {
		if (E.lev) {
			zp = fp_of(E.lev);
			if (size == 2) {
				b1(0xc8);
				b2(0xb1, zp);
				b1(0xaa);
				b1(0x88);
			}
			b2(0xb1, zp);
		} else {
			if (size == 2) { b3(0xbe, v + 1); }
			b3(0xb9, v);
		}
		if (size == 1) { b2(0xa2, 0); }
	} else if (E.k == O_CONST) {
		ax_const(v);
	} else if (E.k == O_GLOB) {
		b3(0xad, v);
		if (size == 2) { b3(0xae, v + 1); } else { b2(0xa2, 0); }
	} else {
		if (v > 254) {
			address();
			v = 0;
		}
		if (E.k == O_LOC) {
			zp = fp_of(E.lev);
		} else {
			zp = RT_P1;
			ax_to(zp);
		}
		if (size == 2) {
			b2(0xa0, (u8) (v + 1));
			b2(0xb1, zp);
			b1(0xaa);
			if (v) {
				b1(0x88);
				b2(0xb1, zp);
			} else {
				b2(0xb2, zp);
			}
		} else {
			indirect(0xa0, zp, v);
			b2(0xa2, 0);
		}
	}
	E.k = O_AX;
}

static void stack_top(void) {           /* AX: the string on top */
	b2(0xa5, RT_SP);
	b2(0xa6, RT_SP + 1);
	b1(0xca);
}
void string_address(void) {
	u8 k = cls(E.t), i, n;
	if (E.k == O_TEXT) {
		jsr(RT_LITERAL);
		n = tstr[0];
		b1(n);
		for (i = 0; i != n; ) {
			i++;
			b1(tstr[i]);
		}
		set(O_ADR, TY_STR, 0);
	} else if (k == K_CHAR) {
		load();
		jsr(RT_SCHR);
		stack_top();
		set(O_ADR, TY_STR, 0);
		E.tmp = 1;
	} else if (k == K_ARRAY) {      /* of letters */
		address();
		b2(0xa0, (u8) (types[E.t].size));
		jsr(RT_SARR);
		stack_top();
		set(O_ADR, TY_STR, 0);
		E.tmp = 1;
	} else if (E.k == O_STK) {
		stack_top();
		E.k = O_ADR;
		E.v = 0;
		E.tmp = 1;
	} else {
		address();
	}
}
void drop(u8 tmp) {
	if (tmp) { b2(0xc6, RT_SP + 1); }
}

void to_real(void) {
	if (cls(E.t) == K_INT) {
		load();
		jsr(E.t == TY_WORD ? RT_U2F : RT_I2F);
		set(O_FAC, TY_REAL, 0);
	} else {
		load();
	}
}

void push_ax(struct opnd* l) {
	b1(0xda);
	b1(0x48);
	l->k = O_HW;
	l->v = here;
}
void pull_to(u8 zp) {
	b1(0x7a);
	b2(0x84, zp);
	b1(0x7a);
	b2(0x84, zp + 1);
}
void pair(struct opnd* l, u8 zp) {
	if (l->v == here && !error && (E.k == O_CONST || E.k == O_GLOB || E.k == O_LOC) && cls(E.t) != K_REAL && cls(E.t) != K_SET) {
		here -= 2;                      /* nothing happened meanwhile: it need not go over the stack */
		ax_to(zp);
		load();
		return;
	}
	load();
	pull_to(zp);
}

void variable_to(u8 zp, struct opnd* l) {
	u8 f;
	if (l->k == O_GLOB) {
		const_to(zp, l->v);
	} else if (l->k == O_LOC) {
		f = fp_of(l->lev);
		b1(0xa8);
		b1(0x18);
		b2(0xa5, f);
		b2(0x69, (u8) l->v);
		b2(0x85, zp);
		b2(0xa5, f + 1);
		b2(0x69, (u8) (l->v >> 8));
		b2(0x85, zp + 1);
		b1(0x98);
	} else {
		pull_to(zp);
	}
}

void store(struct opnd* l) {
	struct type* t = &types[l->t];
	u8 k = t->kind, zp;
	u16 v = l->v;

	if (k == K_STRING) {
		string_address();
		drop(E.tmp);
		variable_to(RT_R, l);
		b2(0xa0, (u8) t->hi);
		b2(0x84, RT_L);
		jsr(RT_SASG);
		return;
	}
	if (k == K_SET) {
		load();
		variable_to(RT_R, l);
		b2(0xa0, (u8) t->size);
		b2(0x84, RT_L);
		b2(0xa0, (u8) ((u16) t->lo >> 3));
		b2(0x84, RT_L + 1);
		jsr(RT_SETSTORE);
		return;
	}
	if (k == K_ARRAY || k == K_RECORD) {
		load();
		variable_to(RT_R, l);
		const_to(RT_L, t->size);
		jsr(RT_COPY);
		return;
	}
	if (k == K_REAL) {
		load();
		if (l->k == O_HW) {
			b1(0x68);
			b1(0xfa);
		} else {
			copy_opnd(&E, l);
			address();
		}
		jsr(RT_FST);
		return;
	}
	if (l->k == O_HWY) {
		load();
		b1(0x7a);
		if (l->lev) {
			zp = fp_of(l->lev);
			b2(0x91, zp);
			if (t->size == 2) {
				b1(0xc8);
				b1(0x8a);
				b2(0x91, zp);
			}
		} else {
			b3(0x99, v);
			if (t->size == 2) {
				b1(0x8a);
				b3(0x99, v + 1);
			}
		}
		return;
	}
	if (l->k == O_HW) {
		pair(l, RT_P2);
		zp = RT_P2;
		v = 0;
	} else {
		load();
		if (l->k == O_GLOB) {
			b3(0x8d, v);
			if (t->size == 2) { b3(0x8e, v + 1); }
			return;
		}
		zp = fp_of(l->lev);
		if (v > 254) {
			variable_to(RT_P2, l);
			zp = RT_P2;
			v = 0;
		}
	}
	indirect(0x80, zp, v);
	if (t->size == 2) {
		if (v) { b1(0xc8); } else { b2(0xa0, 1); }
		b1(0x8a);
		b2(0x91, zp);
	}
}

u16 jump_false(void) {
	if (E.k == O_COND) { return jump((u8) E.v ^ 0x20); }
	load();
	b1(0x4a);
	return jump(0x90);
}

u16 room_for(u16 size) {
	u16 at;
	if (level == 1) {
		if (data_top - here < size) { err(98); return data_top; }
		data_top -= size;
		return data_top;
	}
	at = local_n;
	local_n += size;
	if (local_n > 30000 || size > 30000) { err(98); }
	return at;
}
void hidden(struct opnd* v, u8 t) {
	v->k = level == 1 ? O_GLOB : O_LOC;
	v->t = t;
	v->lev = level;
	v->tmp = 0;
	v->v = room_for(types[t].size);
}
