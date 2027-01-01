/* asm.c: assembly within a program, and what an operating system needs: procedures for interrupts, and a machine without the K2's kernel. */
#include "expr.h"
#include "scan.h"
#include "stmt.h"
#include "decl.h"
#include "rare.h"

/* ---- asm ... end ---- */
enum { IMP, ACC, IMM, ZP, ABS, ZPX, ABX, ABY, ZPY, IZX, IZY, IZP, REL, IND, IAX };
/* The instructions of the 65C02, and those of the 65816 that work the same way: the name in 15 bits, a number to which the way of addressing adds, and the ways
 * there are, as an index of masks[] */
static const u16 masks[] = { 0x0efc, 0x0ef8, 0x007a, 0x019c, 0x007c, 0x0118, 0x0038, 0x0078, 0x001c, 0x0018, 0x6010, 0x0010, 0x1000, 0x0001, 0x0005, 0x0004 };
#define OPS_N           83
/* adc and asl bcc bcs beq bit bmi bne bpl bra brk bvc bvs clc cld cli clv cmp cop cpx cpy dec dex dey eor inc inx
 * iny jmp jsr lda ldx ldy lsr nop ora pha phb phd phk php phx phy pla plb pld plp plx ply rep rol ror rti rtl rts
 * sbc sec sed sei sep sta stp stx sty stz tax tay tcd tcs tdc trb tsb tsc tsx txa txs txy tya tyx wai xba xce */
static const u8 op_high[] = {         /* the name: the upper bits, and the lower ones */
	0, 1, 2, 4, 4, 4, 5, 5, 5, 5, 6, 6, 6, 6, 9, 9, 9, 9, 9, 9, 9, 9, 12, 12, 12, 17, 33, 33,
	33, 37, 38, 44, 44, 44, 46, 53, 58, 60, 60, 60, 60, 60, 60, 60, 61, 61, 61, 61, 61, 61, 68, 69, 69, 70, 70, 70,
	72, 72, 72, 72, 72, 74, 74, 74, 74, 74, 76, 76, 76, 76, 76, 78, 78, 78, 78, 78, 78, 78, 79, 79, 88, 92, 92
};
static const u8 op_low[] = {
	98, 163, 75, 66, 82, 144, 19, 136, 164, 235, 32, 42, 162, 178, 98, 99, 104, 117, 143, 207, 247, 248, 130, 151, 152, 209, 162, 183,
	184, 143, 81, 96, 119, 120, 81, 207, 32, 224, 225, 227, 234, 239, 247, 248, 96, 97, 99, 111, 119, 120, 143, 203, 209, 104, 107, 114,
	34, 130, 131, 136, 143, 96, 111, 119, 120, 121, 23, 24, 67, 82, 98, 33, 65, 66, 87, 224, 242, 248, 0, 23, 8, 32, 68
};
static const u8 op_code[] = {         /* the number */
	97, 33, 2, 144, 176, 240, 32, 48, 208, 16, 128, 0, 80, 112, 24, 216, 88, 184, 193, 2, 224, 192, 194, 202, 136, 65, 226, 232,
	200, 64, 32, 161, 162, 160, 66, 234, 1, 72, 139, 11, 75, 8, 218, 90, 104, 171, 43, 40, 250, 122, 194, 34, 98, 64, 107, 96,
	225, 56, 248, 120, 226, 129, 219, 130, 128, 96, 170, 168, 91, 27, 123, 16, 0, 59, 186, 138, 154, 155, 152, 187, 203, 235, 251
};
static const u8 op_ways[] = {         /* an index of masks[] */
	0, 0, 2, 12, 12, 12, 4, 12, 12, 12, 12, 14, 12, 12, 13, 13, 13, 13, 0, 15, 8, 8, 2, 13, 13, 0, 2, 13,
	13, 10, 11, 0, 3, 4, 2, 13, 0, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 15, 2, 2, 13, 13, 13,
	0, 13, 13, 13, 15, 1, 13, 5, 6, 7, 13, 13, 13, 13, 13, 9, 9, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13
};
static const u8 adds[] = { 0, 8, 0, 4, 12, 20, 28, 24, 20, 0, 16, 17, 0, 44, 60 };
/* where that does not hold: number, way, what it is */
static const u8 other_code[] = { 0xc2, 0xe2, 0x20, 0x60, 0x60 };
static const u8 other_way[] = { ACC, ACC, IMM, ABS, ABX };
static const u8 other_is[] = { 0x3a, 0x1a, 0x89, 0x9c, 0x9e };

#define ASM_NAMES       253             /* the owner of its labels */
#define MOST_WAIT       30
static u16 wait_at[MOST_WAIT];          /* places that wait for a label, */
static u8 wait_how[MOST_WAIT];          /* 0: two bytes, 1: the low one, 2: the high one, 3: how far to jump */
static struct sym* wait_for[MOST_WAIT];
static u8 waits;

static u16 av;                          /* the operand, */
static u8 a_part;                       /* 1: only its low byte, 2: the high one */
static struct sym* a_sym;               /* a label that is still to come, or 0 */

static u8 is_name(char a, char b) {     /* the word in hand is this one */
	if (tok != T_ID || tname[0] != a) { return 0; }
	return b ? tname_len == 2 && tname[1] == b : tname_len == 1;
}
static struct sym* asm_label(void) {      /* @name, whose @ is in hand */
	struct sym* s;
	next();
	if (tname_len > 100 || (tok != T_ID && tok < T_ABSOLUTE)) { err(220); return 0; }
	s = find(ASM_NAMES);
	if (!s) { s = add(ASM_NAMES, S_LABEL, 0, 0); }
	return s;
}
static u16 one(void) {                  /* a number, a constant, where a variable or a procedure is;  the place of a local one in what its procedure has */
	struct sym* s;
	u16 v = 0;
	u8 t;
	if (tok == T_INT) {
		v = (u16) tval;
	} else if (tok == T_STR && tstr[0] == 1) {
		v = tstr[1];
	} else if (tok == T_AT) {
		s = asm_label();
		if (!s) { return 0; }
		if (s->flag & F_PLACED) { v = s->val; } else { a_sym = s; }
	} else if (is_name('B', 'P')) {         /* where that is that this procedure has */
		v = fp_of(level);
	} else if (tok == T_ID) {
		s = known();
		if (!s) { return 0; }
		v = s->val;
		t = s->type;
		if (s->kind == S_CONST) {
			if (t == TY_REAL || t == TY_STR) { err(220); }
		} else if (!IS_VARIABLE(s->kind) && s->kind != S_PROC) { err(220); }
#ifndef PARTS
		if (s->kind == S_PROC) { tp_uses(v); }
#endif
		next();
		while (tok == T_DOT && cls(t) == K_RECORD) {
			next();
			s = 0;
			if (tok == T_ID) { s = find(types[t].index); }
			if (!s) { err(41); return 0; }
			v += s->val;
			t = s->type;
			next();
		}
		return v;
	} else { err(220); }
	next();
	return v;
}
static void operand(void) {
	u8 op;
	u16 v;
	a_part = 0;
	a_sym = 0;
	av = 0;
	if (tok == T_LT) { a_part = 1; } else if (tok == T_GT) { a_part = 2; }
	if (a_part) { next(); }
	op = T_PLUS;
	if (tok == T_MINUS) {
		op = T_MINUS;
		next();
	}
	for (;;) {
		v = one();
		if (op == T_PLUS) { av += v; } else { av -= v; }
		op = tok;
		if ((op != T_PLUS && op != T_MINUS) || error) { break; }
		next();
	}
	if (a_sym && av) { err(220); }          /* (a label that is still to come has nothing added) */
}
static void waits_here(u8 how) {
	if (waits == MOST_WAIT) { err(99); return; }
	wait_at[waits] = here;
	wait_how[waits] = how;
	wait_for[waits] = a_sym;
	waits++;
}
static void put_part(void) {            /* one byte of it */
	if (a_sym) {
		if (!a_part) { err(220); }
		waits_here(a_part);
	}
	b1((u8) (a_part == 2 ? av >> 8 : av));
}
static void put_far_jump(u16 at_, u16 to) {     /* the branch whose second byte is at at_ goes to to */
	u16 d = (u16) (to - at_ - 1);
	if (d > 127 && d < 0xff80) { err(221); }
	if (!error) { code_put(at_, (u8) d); }
}
static u8 nothing_more(void) {          /* is there no operand on this line? */
	char c;
	while (lin[at] == ' ' || lin[at] == 9) { at++; }
	c = lin[at];
	if (!c || c == ';' || c == '{' || c == '/') { return 1; }
	return c == '(' && lin[at + 1] == '*';
}
static u8 way_of(u16 can) {             /* reads the operand: how it is addressed */
	u8 k, c, small;
	if (can == 1) {                         /* (others may stand behind it on the line) */
		next();
		return IMP;
	}
	if (nothing_more()) {
		next();
		return can & (1 << ACC) ? ACC : IMP;
	}
	c = (u8) lin[at];
	if (c == '#') {
		at++;
		next();
		operand();
		return IMM;
	}
	if (c == '(') {
		at++;
		next();
		operand();
		small = av < 256 || a_part;
		if (tok == T_COMMA) {
			next();
			if (!is_name('X', 0)) { err(220); }
			next();
			need(T_RPAR, 5);
			return can & (1 << IAX) ? IAX : small ? IZX : 255;
		}
		if (tok != T_RPAR) { err(5); }
		k = nothing_more();
		next();
		if (!k && tok == T_COMMA) {
			next();
			if (!is_name('Y', 0) || !small) { err(220); }
			next();
			return IZY;
		}
		return can & (1 << IND) ? IND : small ? IZP : 255;
	}
	next();
	if (is_name('A', 0) && (can & (1 << ACC))) {
		next();
		return ACC;
	}
	operand();
	if (can & (1 << REL)) { return REL; }
	small = (av < 256 && !a_sym) || a_part;
	k = small ? ZP : ABS;
	if (tok == T_COMMA) {
		next();
		k = is_name('X', 0) ? ZPX : is_name('Y', 0) ? ZPY : 255;
		if (k == 255) { err(220); return 255; }
		next();
		if (k == ZPX) { return small && (can & (1 << ZPX)) ? ZPX : ABX; }
		return small && (can & (1 << ZPY)) ? ZPY : ABY;
	}
	if (k == ZP && !(can & (1 << ZP))) { k = ABS; }
	return k;
}
static u8 look_up(u8 n, u8 b) {
	u8 i;
	for (i = 0; i != OPS_N; i++) {
		if (op_high[i] == n) {
			if (op_low[i] == b) { return i; }
		}
	}
	return 255;
}
static u8 is_allowed(u16 can, u8 how) {
	while (how) {
		can >>= 1;
		how--;
	}
	return (u8) can & 1;
}
static u8 instruction(void) {           /* the word in hand is one, with its operand;  0: it is none */
	u16 can;
	u8 i, n, b, g, how;
	if (tname_len != 3 || (tok != T_ID && tok < T_ABSOLUTE)) { return 0; }
	g = (u8) (tname[1] - 'A');
	n = (u8) (tname[0] - 'A');
	n = (u8) ((u8) (n << 2) | (u8) (g >> 3));
	b = (u8) (tname[2] - 'A');
	b |= (u8) (g << 5);
	i = look_up(n, b);
	if (i == 255) { return 0; }
	b = op_code[i];
	g = op_ways[i];
	can = masks[g];
	tok = T_ID;
	how = way_of(can);
	if (error) { return 1; }
	if (how == 255) { err(220); return 1; }
	if (!is_allowed(can, how)) { err(220); return 1; }
	n = (u8) (b + adds[how]);
	if (how == IMM && (b & 3) == 1) { n += 8; }
	if (how == ABY && b == 0xa2) { n = 0xbe; }
	for (i = 0; i != 5; i++) {
		if (other_code[i] == b && other_way[i] == how) { n = other_is[i]; }
	}
	if (b == 0x20 && can == (1 << ABS)) { n = 0x20; }
	b1(n);
	switch (how) {
	case IMP:
	case ACC: break;
	case REL:
		if (a_sym) {
			waits_here(3);
			b1(0);
		} else {
			b1(0);
			put_far_jump((u16) (here - 1), av);
		}
		break;
	case ABS:
	case ABX:
	case ABY:
	case IND:
	case IAX:
		if (a_part) { err(220); }
		if (a_sym) { waits_here(0); }
		w2(av);
		break;
	default: put_part();
	}
	return 1;
}
ENTRY void assembly(void) {
	struct sym* s;
	u16 mark = names_top(), v;
	u8 i, how;
	waits = 0;
	label();
	next();
	while (tok != T_END && !error) {
		if (tok == T_SEMI) {
			next();
		} else if (tok == T_AT) {
			s = asm_label();
			if (!s) { break; }
			if (s->flag & F_PLACED) { err(43); }
			s->flag |= F_PLACED;
			s->val = here;
			next();
			need(T_COLON, 2);
		} else if (is_name('D', 'B') || is_name('D', 'W')) {
			how = tname[1] == 'W';
			do {
				next();
				operand();
				if (how) {
					if (a_sym) { waits_here(0); }
					w2(av);
				} else { put_part(); }
			} while (tok == T_COMMA);
		} else if (!instruction()) { err(220); }
	}
	for (i = 0; i != waits && !error; i++) {
		s = wait_for[i];
		if (!(s->flag & F_PLACED)) { err(40); break; }
		v = s->val;
		how = wait_how[i];
		if (how == 3) {
			put_far_jump(wait_at[i], v);
		} else if (!how) {
			patch(wait_at[i], v);
		} else { code_put(wait_at[i], (u8) (how == 2 ? v >> 8 : v)); }
	}
	names_drop(mark, 0);
	label();
	need(T_END, 14);
}

/* ---- procedures for interrupts ----
 * What the program was doing must not notice, so all that the run-time has in the zero page is put aside, and there is a stack of its own. */
#define ZP_FIRST        0x10
#define ZP_N            88
#define ZP_ROOM         256             /* with that stack */
ENTRY void interrupt_begins_(void) {
	u16 room, inner, to;
	if (data_room() < ZP_ROOM + 256) { err(98); return; }
	data_top -= ZP_ROOM;                    /* (among the global variables) */
	room = data_top;
	b1(0x48);
	b2(0xda, 0x5a);
	b1(0xd8);
	b2(0xa2, ZP_N - 1);
	b2(0xb5, ZP_FIRST);
	b3(0x9d, room);
	b1(0xca);
	b2(0x10, 0xf8);
	to = (u16) (room + ZP_N);
	b2(0xa9, (u8) to);
	b2(0x85, RT_SP);
	b2(0xa9, (u8) (to >> 8));
	b2(0x85, RT_SP + 1);
	b2(0xa9, 0xff);
	b2(0x85, RT_HEAP + 1);
	b2(0x85, RT_TICK);
	b1(0x20);
	inner = here;
	w2(0);
	b2(0xa2, ZP_N - 1);
	b3(0xbd, room);
	b2(0x95, ZP_FIRST);
	b1(0xca);
	b2(0x10, 0xf8);
	b2(0x7a, 0xfa);
	b2(0x68, 0x40);
	patch(inner, here);
}

/* takeover(handler): from now on the machine is the program's.  No interrupts until it allows them; loops do not ask for RUN/STOP any more; and what would end the
 * program calls handler, which does not come back. */
ENTRY void takeover_(void) {
	struct sym* s;
	u16 v;
	lacks();
	if (tok != T_ID) { err(41); return; }
	s = known();
	if (!s) { return; }
	if (s->kind != S_PROC || s->n || s->type || s->lev != 1 || s->owner || from_store(s)) { err(216); return; }
	v = s->val;
#ifndef PARTS
	tp_uses(v);
#endif
	next();
	b1(0x78);
	b2(0xa9, 0x60);
	b3(0x8d, RT_P_POLL);
	b2(0xa9, 0x20);
	b3(0x8d, RT_P_EXIT);
	ax_const(v);
	b3(0x8d, RT_P_EXIT + 1);
	b3(0x8e, RT_P_EXIT + 2);
	ax_const(0xfe80);
	b3(0x8d, RT_P_EXIT + 3);
	b3(0x8e, RT_P_EXIT + 4);
}
ENTRY void assert_(void) {              /* assert(condition): if it does not hold, the program stops here */
	u16 no, yes;
	condition();
	if (error) { return; }
	no = jump_false();
	yes = jump(0);
	land(no, here);
	b2(0xa9, 227);
	jsr(RT_RTERROR);
	land(yes, here);
}
