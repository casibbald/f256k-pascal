/* arrays.c: things in arrays that can grow.
 *
 * Such an array lies in the large heap, where no address of ours leads.  So a thing in it is an operand of its own, O_FAR: four bytes among the variables here,
 * which the run-time fills with the piece and how far in it the thing begins.  A number is asked for and stored at once.  Anything longer is copied to a place among
 * the variables here when it is needed; and where it is changed, by a procedure with a var parameter, inc, read and so on, it is lent: copied here, and back when
 * that is over.
 *
 * These places are used again after the statement: far_serial says how deep in statements we are, and serial for which of them a place was taken. */
#include "expr.h"
#include "decl.h"
#include "rare.h"

#define MOST_SPARE      24
#define MOST_LENT       6
static struct { u8 t, raw, serial; u16 at; } spare[MOST_SPARE];         /* t 0: the four bytes */
static struct { u8 which, to; u16 more; } lent[MOST_LENT];
static struct { u8 var; u16 at; } opens[MOST_LENT];      /* arrays for a parameter "array of": three variables from at on: the array, where it is now, how many bytes */
static u8 spare_n, lent_n, opens_n, fast_size;
static u16 fast_at, fast_from;          /* the last one was made from there to here */

static u8 has_texts(u8 t) { return t && table_job_at(JOB_HAS, t); }
static u8 a_place(u8 t, u8 raw) {
	struct opnd v;
	u8 i;
	for (i = 0; i != spare_n; i++) {
		if (!spare[i].serial && spare[i].t == t && spare[i].raw == raw) { break; }
	}
	if (i == MOST_SPARE) { err(97); return 0; }
	if (i == spare_n) {
		spare_n++;
		spare[i].t = t;
		spare[i].raw = raw;
		if (raw) {
			spare[i].at = room_for(t ? types[t].size : 4);
		} else {
			hidden(&v, t);
			spare[i].at = v.v;
		}
	}
	spare[i].serial = far_serial;
	return i;
}
static void place_i(struct opnd* v, u8 i) {
	v->k = level == 1 ? O_GLOB : O_LOC;
	v->t = spare[i].t;
	v->lev = level;
	v->tmp = 0;
	v->v = spare[i].at;
}
static void this_one(u8 i, u16 on, u16 size) {   /* the thing: R, T, L.  AX stays */
	struct opnd v;
	place_i(&v, i);
	variable_to(RT_R, &v);
	const_to(RT_T, on);
	const_to(RT_L, size);
}
static void copy_here(u8 i, u8 job, u8 from, u16 on) {        /* between the place i and the thing */
	struct opnd was;
	copy_opnd(&was, &E);
	place_i(&E, i);
	address();
	this_one(from, on, types[spare[i].t].size);
	big(job);
	copy_opnd(&E, &was);
}
static void near_(void) {               /* E, only to be read, here */
	u8 i = a_place(E.t, 1);
	copy_here(i, RT_H_GET, E.lev, E.v);
	place_i(&E, i);
}
static u8 short_(u8 t) { return counted(t) || plain(t); }
static void load_(void) {
	u8 t = E.t;
	u16 size = types[t].size;
	if (!short_(t)) { near_(); return; }
	if (here == fast_at && !E.v && size == fast_size && !error) {
		here = fast_from;
		big(RT_H_AT);
	} else {
		this_one(E.lev, E.v, size);
		big(RT_H_VAL);
	}
	if (types[t].lo < 0 && size == 1) {
		b2(0xc9, 0x80);
		b2(0x90, 1);
		b1(0xca);
	}
	set(O_AX, t, 0);
}
static void its_texts(u8 i, u8 job) {   /* of what is in the place i: 0 there are none, 1 they are let go, 2 one more has them */
	table_job_at(JOB_TABLE, spare[i].t);
	place_i(&E, i);
	address();
	const_to(RT_R, table_at);
	b2(0xa0, job);
	b2(0x84, RT_L);
	big(RT_H_REC);
}
static void lend(struct opnd* v, u8 only_new) { /* v becomes a variable here;  only_new: it gets a value first, so what it has now is not needed */
	u8 i, all = has_texts(v->t);
	if (lent_n == MOST_LENT) { err(97); return; }
	i = a_place(v->t, !all);
	lent[lent_n].which = v->lev;
	lent[lent_n].more = v->v;
	lent[lent_n].to = i;
	lent_n++;
	if (!only_new) {
		copy_here(i, RT_H_GET, v->lev, v->v);
		if (all) { its_texts(i, 2); }   /* (now they are in two places, and counted so.  If raise comes in between, that is still right) */
	}
	place_i(v, i);
}
static u8 store_far(struct opnd* l) {   /* 1: it is stored;  0: l is a variable here now */
	u8 wait;
	if (short_(l->t)) {
		if (counted(l->t)) {
			this_one(l->lev, l->v, 2);
			big(RT_H_XSET);
			return 1;
		}
		load();
		this_one(l->lev, l->v, types[l->t].size);
		big(RT_H_VPUT);
		return 1;
	}
	if (E.k == O_FAR) { near_(); }
	if (E.k == O_IDX) { address(); }
	wait = E.k == O_ADR || E.k == O_AX;
	if (wait) { b2(0x48, 0xda); }
	lend(l, 1);
	if (wait) { b2(0xfa, 0x68); }
	return 0;
}
static void one_of(u8 i, u8 n, u8 t) {  /* E: that variable */
	set(level == 1 ? O_GLOB : O_LOC, t, level == 1 ? opens[i].at - 2 * n : opens[i].at + 2 * n);    /* (room_for goes down there, and up here) */
	E.lev = level;
}
static void closed(void) {
	u8 i;
	opens_n--;
	i = opens_n;
	if (opens[i].var) {
		one_of(i, 0, TY_NIL);
		load();
		ax_to(RT_R);
		one_of(i, 1, TY_NIL);
		load();
		big(RT_H_BACK);
	}
	one_of(i, 2, TY_NIL);
	load();
	ax_to(RT_R);
	one_of(i, 1, TY_NIL);
	load();
	jsr(RT_DISPOSE);
	one_of(i, 0, TY_NIL);
	address();
	ax_to(RT_R);
	ax_const(0);
	big(RT_H_SET);
}
static void give_back(u8 from) {
	u8 i, old = 0, all;
	while (lent_n != from) {
		lent_n--;
		if (lent[lent_n].which == 255) {
			closed();
			continue;
		}
		i = lent[lent_n].to;
		all = has_texts(spare[i].t);
		if (all) {
			old = a_place(spare[i].t, 1);
			copy_here(old, RT_H_GET, lent[lent_n].which, lent[lent_n].more);
		}
		copy_here(i, RT_H_PUT, lent[lent_n].which, lent[lent_n].more);
		if (all) {
			its_texts(old, 1);
			its_texts(i, 0);
		}
	}
}
static void thing(u8 t) {               /* AX: the index, R: the array.  E is that thing */
	struct opnd v;
	u8 i = a_place(0, 1);
	u16 size = types[t].size;
	const_to(RT_L, size);
	fast_from = here;
	fast_size = (u8) size;
	place_i(&v, i);
	variable_to(RT_T, &v);
	big(RT_H_IDX);
	fast_at = here;
	set(O_FAR, t, 0);
	E.lev = i;
}
static u8 step(u8 from) {               /* the thing AX bytes behind that one */
	struct opnd v;
	u8 i = a_place(0, 1);
	place_i(&v, i);
	variable_to(RT_T, &v);
	place_i(&v, from);
	variable_to(RT_R, &v);
	big(RT_H_STEP);
	return i;
}
ENTRY u8 array_job_at_(u8 job, u8 x) {
	u8 i;
	switch (job) {
	case JOB_FAR_LOAD: load_(); break;
	case JOB_FAR_NEAR: near_(); break;
	case JOB_FAR_STORE: return store_far(job_l);
	case JOB_BORROW: lend(x ? &E : job_l, 0); break;
	case JOB_GIVE_BACK:                     /* 255: how many there are */
		if (x == 255) { return lent_n; }
		give_back(x);
		break;
	case JOB_FAR_END:
		give_back(0);
		for (i = 0; i != spare_n; i++) {
			if (spare[i].serial > x) { spare[i].serial = 0; }
		}
		break;
	case JOB_FAR_BEGIN:
		spare_n = 0;
		lent_n = 0;
		opens_n = 0;
		fast_at = 0;
		break;
	case JOB_FAR_KEEP: fast_at = 0; break;  /* it will be asked for more than once */
	case JOB_OPENED:
		if (lent_n == MOST_LENT) { err(97); break; }
		opens[opens_n].var = x;
		opens[opens_n].at = job_l->v;
		opens_n++;
		lent[lent_n].which = 255;
		lent_n++;
		break;
	case JOB_THING: thing(x); break;
	case JOB_STEP: return step(x);
	}
	return 0;
}
