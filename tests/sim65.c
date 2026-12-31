#include "sim65.h"
enum { C = 1, Z = 2, I = 4, D = 8, B = 16, V = 64, N = 128 };

static uint8_t* place(sim65* m, uint16_t a) {
	uint8_t b;
	if (!m->banks || a < 0x2000 || a >= 0xc000) { return &m->mem[a]; }
	b = m->mem[8 + (a >> 13)] & 63;
	return b ? &m->far[b << 13 | (a & 0x1fff)] : &m->mem[a & 0x1fff];     /* (block 0 is what lies at the beginning) */
}
static uint8_t rd(sim65* m, uint16_t a) { return *place(m, a); }
static uint32_t w(sim65* m, uint16_t a) { return *place(m, a) | (uint32_t) *place(m, (uint16_t) (a + 1)) << 8; }
static uint8_t* flat(sim65* m, uint32_t a) { return a < 0x2000 ? &m->mem[a] : &m->far[a & 0x1fffff]; }
static void dma(sim65* m) {             /* from $DF04 to $DF08, $DF0C bytes.  Without a Core2x, which $D6A7 tells, there are 512 KB */
	uint32_t s = w(m, 0xdf04) | (uint32_t) rd(m, 0xdf06) << 16, d = w(m, 0xdf08) | (uint32_t) rd(m, 0xdf0a) << 16, n = w(m, 0xdf0c) | (uint32_t) rd(m, 0xdf0e) << 16;
	if (((s + n) | (d + n)) > (rd(m, 0xd6a7) & 128 ? 0x200000u : 0x80000u) || !n) { m->bad = 3; return; }
	m->cycles += n;
	while (n--) { *flat(m, d++) = *flat(m, s++); }
}
static void wr(sim65* m, uint16_t a, uint8_t v) {
	*place(m, a) = v;
	if (a == 0xdf00 && v == 0x81 && !m->mem[1]) { dma(m); }
	if (a >= 0xde00 && a < 0xde08) {        /* the multiplier and the divider */
		uint32_t p = w(m, 0xde00) * w(m, 0xde02), d = w(m, 0xde04), n = w(m, 0xde06), q = d ? n / d : 0xffff, r = d ? n % d : n;
		int i;
		for (i = 0; i < 4; i++) { m->mem[0xde10 + i] = (uint8_t) (p >> (8 * i)); }
		m->mem[0xde14] = (uint8_t) q; m->mem[0xde15] = (uint8_t) (q >> 8);
		m->mem[0xde16] = (uint8_t) r; m->mem[0xde17] = (uint8_t) (r >> 8);
	}
}
static uint8_t nz(sim65* m, uint8_t v) { m->p = (uint8_t) ((m->p & ~(N | Z)) | (v & N) | (v ? 0 : Z)); return v; }
static void push(sim65* m, uint8_t v) { m->mem[0x100 + m->s--] = v; if (m->s < m->low) { m->low = m->s; } }
static uint8_t pull(sim65* m) { return m->mem[0x100 + ++m->s]; }
static void adc(sim65* m, uint8_t v) {
	unsigned t = m->a + v + (m->p & C);
	m->p = (uint8_t) ((m->p & ~(C | V)) | (t > 255) | ((~(m->a ^ v) & (m->a ^ t) & 0x80) >> 1));
	m->a = nz(m, (uint8_t) t);
}
static void cmp(sim65* m, uint8_t r, uint8_t v) { m->p = (uint8_t) ((m->p & ~C) | (r >= v)); nz(m, (uint8_t) (r - v)); }

void sim_step(sim65* m) {
	/* cycles without what is added for a page crossed or a branch taken */
	static const uint8_t cyc[256] = {
		7,6,2,1,5,3,5,5,3,2,2,1,6,4,6,5, 2,5,5,1,5,4,6,5,2,4,2,1,6,4,6,5, 6,6,2,1,3,3,5,5,4,2,2,1,4,4,6,5, 2,5,5,1,4,4,6,5,2,4,2,1,4,4,6,5,
		6,6,2,1,3,3,5,5,3,2,2,1,3,4,6,5, 2,5,5,1,4,4,6,5,2,4,3,1,8,4,6,5, 6,6,2,1,3,3,5,5,4,2,2,1,6,4,6,5, 2,5,5,1,4,4,6,5,2,4,4,1,6,4,6,5,
		3,6,2,1,3,3,3,5,2,2,2,1,4,4,4,5, 2,6,5,1,4,4,4,5,2,5,2,1,4,5,5,5, 2,6,2,1,3,3,3,5,2,2,2,1,4,4,4,5, 2,5,5,1,4,4,4,5,2,4,2,1,4,4,4,5,
		2,6,2,1,3,3,5,5,2,2,2,3,4,4,6,5, 2,5,5,1,4,4,6,5,2,4,3,3,4,4,7,5, 2,6,2,1,3,3,5,5,2,2,2,1,4,4,6,5, 2,5,5,1,4,4,6,5,2,4,4,1,4,4,7,5 };
	uint8_t op = rd(m, m->pc++), lo, v, t;
	uint16_t ea = 0, b = 0;
	int col = op & 0x1f, imm = 0;
	m->cycles += cyc[op];
#define NEXT rd(m, m->pc++)
#define ZW(a) ((uint16_t) (rd(m, (uint8_t) (a)) | rd(m, (uint8_t) ((a) + 1)) << 8))
#define CROSS(base, ix) (b = (base), ea = (uint16_t) (b + (ix)), m->cycles += ((b ^ ea) & 0xff00) && op != 0x91 && op != 0xde && op != 0xfe && op != 0x99 && op != 0x9d && op != 0x9e && op != 0x9c)
	/* (an index that goes beyond $FFFF comes out in the next 64 KB on the 65816 that some K2s have: never) */
#define BEYOND(base, ix) if ((uint32_t) (base) + (ix) > 0xffff) { m->bad = 2; }
	/* what is special */
	switch (op) {
	case 0x00:                              /* as an interrupt, if somebody has set the vector */
		ea = (uint16_t) (rd(m, 0xfffe) | rd(m, 0xffff) << 8);
		if (!ea) { m->bad = 1; return; }
		b = (uint16_t) (m->pc + 1);
		push(m, (uint8_t) (b >> 8));
		push(m, (uint8_t) b);
		push(m, (uint8_t) (m->p | B | 0x20));
		m->p = (uint8_t) ((m->p & ~D) | I);
		m->pc = ea;
		return;
	case 0x20: lo = NEXT; b = m->pc; push(m, (uint8_t) (b >> 8)); push(m, (uint8_t) b); m->pc = (uint16_t) (lo | rd(m, m->pc) << 8); return;
	case 0x40: m->p = pull(m); lo = pull(m); m->pc = (uint16_t) (lo | pull(m) << 8); return;
	case 0x60: lo = pull(m); m->pc = (uint16_t) ((lo | pull(m) << 8) + 1); return;
	case 0x4c: m->pc = (uint16_t) w(m, m->pc); return;
	case 0x6c: m->pc = (uint16_t) w(m, (uint16_t) w(m, m->pc)); return;
	case 0x7c: m->pc = (uint16_t) w(m, (uint16_t) (w(m, m->pc) + m->x)); return;
	case 0x08: push(m, m->p | B | 32); return;
	case 0x28: m->p = pull(m); return;
	case 0x48: push(m, m->a); return;
	case 0x68: m->a = nz(m, pull(m)); return;
	case 0xda: push(m, m->x); return;
	case 0xfa: m->x = nz(m, pull(m)); return;
	case 0x5a: push(m, m->y); return;
	case 0x7a: m->y = nz(m, pull(m)); return;
	case 0x18: m->p &= ~C; return;
	case 0x38: m->p |= C; return;
	case 0x58: m->p &= ~I; return;
	case 0x78: m->p |= I; return;
	case 0xb8: m->p &= ~V; return;
	case 0xd8: m->p &= ~D; return;
	case 0xf8: m->bad = 1; return;
	case 0x88: m->y = nz(m, m->y - 1); return;
	case 0xc8: m->y = nz(m, m->y + 1); return;
	case 0xca: m->x = nz(m, m->x - 1); return;
	case 0xe8: m->x = nz(m, m->x + 1); return;
	case 0x3a: m->a = nz(m, m->a - 1); return;
	case 0x1a: m->a = nz(m, m->a + 1); return;
	case 0x8a: m->a = nz(m, m->x); return;
	case 0x98: m->a = nz(m, m->y); return;
	case 0xaa: m->x = nz(m, m->a); return;
	case 0xa8: m->y = nz(m, m->a); return;
	case 0xba: m->x = nz(m, m->s); return;
	case 0x9a: m->s = m->x; return;
	case 0xea: return;
	}
	if (col == 0x10 || op == 0x80) {        /* branches */
		static const uint8_t flag[4] = { N, V, C, Z };
		int8_t d = (int8_t) NEXT;
		if (op == 0x80 || !!(m->p & flag[op >> 6]) == ((op >> 5) & 1)) {
			b = m->pc; m->pc = (uint16_t) (m->pc + d);
			m->cycles += (op != 0x80) + (((b ^ m->pc) & 0xff00) != 0);
		}
		return;
	}
	if ((op & 0x0f) == 0x0f) {              /* BBR, BBS */
		int8_t d;
		v = rd(m, NEXT); d = (int8_t) NEXT;
		if (((v >> ((op >> 4) & 7)) & 1) == (op >> 7)) { m->pc = (uint16_t) (m->pc + d); }
		return;
	}
	if (m->banks && (op == 0xb7 || op == 0x97) && m->mem[0xd6a7] & 128) {        /* the 65816 of a Core2x: lda [zp],y and sta [zp],y, with bit 3 of $0000 */
		uint32_t to = (uint32_t) ZW(m->pc < 0x2000 ? rd(m, m->pc) : 0) + m->y + ((uint32_t) rd(m, (uint8_t) (rd(m, m->pc) + 2)) << 16);
		if (!(m->mem[0] & 8) || m->pc >= 0x2000 || !(m->p & I) || to > 0x1fffff) { m->bad = 3; return; }
		m->pc++;
		m->cycles += 1;
		if (op == 0xb7) { m->a = nz(m, *flat(m, to)); } else { *flat(m, to) = m->a; }
		return;
	}
	if (m->banks && m->mem[0] & 8 && m->mem[0xd6a7] & 128 && m->pc >= 0x2000) { m->bad = 3; return; }
	if ((op & 0x0f) == 0x07) {              /* RMB, SMB */
		ea = NEXT; v = (uint8_t) (1 << ((op >> 4) & 7));
		wr(m, ea, op & 0x80 ? rd(m, ea) | v : rd(m, ea) & ~v);
		return;
	}
	/* where */
	switch (col) {
	case 0x00: case 0x02: case 0x09: imm = 1; ea = m->pc++; break;
	case 0x01: lo = (uint8_t) (NEXT + m->x); ea = ZW(lo); break;
	case 0x04: case 0x05: case 0x06: ea = NEXT; break;
	case 0x0a: imm = 2; break;
	case 0x0c: case 0x0d: case 0x0e: ea = (uint16_t) w(m, m->pc); m->pc += 2; break;
	case 0x11: lo = NEXT; CROSS(ZW(lo), m->y); BEYOND(ZW(lo), m->y) break;
	case 0x12: lo = NEXT; ea = ZW(lo); break;
	case 0x14: case 0x15: case 0x16: ea = (uint8_t) (NEXT + (op == 0x96 || op == 0xb6 ? m->y : m->x)); break;
	case 0x19: b = (uint16_t) w(m, m->pc); m->pc += 2; CROSS(b, m->y); BEYOND(b, m->y) break;
	case 0x1c: case 0x1d: case 0x1e: b = (uint16_t) w(m, m->pc); m->pc += 2; CROSS(b, op == 0xbe ? m->y : m->x); BEYOND(b, op == 0xbe ? m->y : m->x) break;
	default: m->bad = 1; return;
	}
	switch (op) {                           /* what does not fit the pattern */
	case 0x04: case 0x0c: v = rd(m, ea); m->p = (uint8_t) ((m->p & ~Z) | (v & m->a ? 0 : Z)); wr(m, ea, v | m->a); return;
	case 0x14: ea = rd(m, (uint16_t) (m->pc - 1)); v = rd(m, ea); m->p = (uint8_t) ((m->p & ~Z) | (v & m->a ? 0 : Z)); wr(m, ea, v & ~m->a); return;
	case 0x1c: ea = b; v = rd(m, ea); m->p = (uint8_t) ((m->p & ~Z) | (v & m->a ? 0 : Z)); wr(m, ea, v & ~m->a); return;
	case 0x24: case 0x2c: case 0x34: case 0x3c: v = rd(m, ea); m->p = (uint8_t) ((m->p & ~(N | V | Z)) | (v & (N | V)) | (v & m->a ? 0 : Z)); return;
	case 0x89: v = rd(m, ea); m->p = (uint8_t) ((m->p & ~Z) | (v & m->a ? 0 : Z)); return;
	case 0x9c: wr(m, b, 0); return;
	case 0x64: case 0x74: case 0x9e: wr(m, ea, 0); return;
	case 0x84: case 0x8c: case 0x94: wr(m, ea, m->y); return;
	case 0x86: case 0x8e: case 0x96: wr(m, ea, m->x); return;
	case 0xa0: case 0xa4: case 0xac: case 0xb4: case 0xbc: m->y = nz(m, rd(m, ea)); return;
	case 0xa2: case 0xa6: case 0xae: case 0xb6: case 0xbe: m->x = nz(m, rd(m, ea)); return;
	case 0xc0: case 0xc4: case 0xcc: cmp(m, m->y, rd(m, ea)); return;
	case 0xe0: case 0xe4: case 0xec: cmp(m, m->x, rd(m, ea)); return;
	}
	if ((op & 3) == 1 || col == 0x12) {
		switch (op >> 5) {
		case 0: m->a = nz(m, m->a | rd(m, ea)); break;
		case 1: m->a = nz(m, m->a & rd(m, ea)); break;
		case 2: m->a = nz(m, m->a ^ rd(m, ea)); break;
		case 3: adc(m, rd(m, ea)); break;
		case 4: wr(m, ea, m->a); break;
		case 5: m->a = nz(m, rd(m, ea)); break;
		case 6: cmp(m, m->a, rd(m, ea)); break;
		case 7: adc(m, (uint8_t) ~rd(m, ea)); break;
		}
		return;
	}
	if ((op & 3) == 2 && imm != 1) {
		v = imm == 2 ? m->a : rd(m, ea);
		t = m->p & C;
		switch (op >> 5) {
		case 0: m->p = (uint8_t) ((m->p & ~C) | (v >> 7)); v = (uint8_t) (v << 1); break;
		case 1: m->p = (uint8_t) ((m->p & ~C) | (v >> 7)); v = (uint8_t) (v << 1 | t); break;
		case 2: m->p = (uint8_t) ((m->p & ~C) | (v & 1)); v >>= 1; break;
		case 3: m->p = (uint8_t) ((m->p & ~C) | (v & 1)); v = (uint8_t) (v >> 1 | t << 7); break;
		case 6: v--; break;
		case 7: v++; break;
		default: m->bad = 1; return;
		}
		nz(m, v);
		if (imm == 2) { m->a = v; } else { wr(m, ea, v); }
		return;
	}
	m->bad = 1;
}

int sim_run(sim65* m, uint64_t most) {
	uint64_t end = m->cycles + most;
	while (m->cycles < end) {
		if (m->hook[m->pc]) { return m->hook[m->pc]; }
		sim_step(m);
		/* an interrupt may come at any time, and then what is below the stack's pointer is gone */
		m->mem[0x100 + m->s] = m->mem[0x100 + (uint8_t) (m->s - 1)] = m->mem[0x100 + (uint8_t) (m->s - 2)] = 0xa5;
		if (m->bad) { return -1; }
	}
	return 0;
}
