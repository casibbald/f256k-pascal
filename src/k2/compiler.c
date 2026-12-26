/* The compiler as a part of its own on the K2: at $2000 to $9FFF, with the names at $A000.  The shell (or some other program) calls it by
 * k_compile in src/run/k2.s.  It reads the text from SOURCE_BLOCK on and writes the program to RUN_BLOCK on. */
#pragma section(startup, 0)
#pragma region(startup, 0x2000, 0x2080, , , {startup})
#pragma region(main, 0x2080, 0xa000, , , {code, data, bss, heap, stack})
#pragma heapsize(0)
#pragma stacksize(2500)

#define FAR_WORDS
#define POOL_AT         0xa000          /* 7 KB of names, 1 KB of types */
#define POOL_BYTES      7168
#define TYPES_AT        0xbc00
#define MOST_TYPES      110
#include "share.h"
#include "../compiler/scan.c"
#include "../compiler/names.c"
#include "../compiler/gen.c"
#include "../compiler/expr.c"
#include "../compiler/stmt.c"
#include "../compiler/decl.c"

#define HERE(at)        (*(volatile u8*) (at))
u8 word_byte(u16 at) {
	u8 b;
	HERE(SLOT_A000) = WORDS_BLOCK;
	b = HERE(0xa000 + at);
	HERE(SLOT_A000) = NAMES_BLOCK;
	return b;
}

static u8 text_block, text_more;
static u16 text_at;

u8 src_line(char* to) {
	u8 n = 0, c;
	u16 at = text_at;
	if (!text_more) { return 0; }
	HERE(SLOT_A000) = text_block;
	for (;;) {
		c = HERE(at);
		if (!c || c == 26) { text_more = 0; break; }
		at++;
		if (at == 0xc000) {
			at = 0xa000;
			text_block++;
			HERE(SLOT_A000) = text_block;
		}
		if (c == 10) { break; }
		if (c != 13 && n != 255) {
			to[n] = (char) c;
			n++;
		}
	}
	HERE(SLOT_A000) = NAMES_BLOCK;
	text_at = at;
	to[n] = 0;
	return 1;
}

void code_put(u16 at, u8 b) {
	HERE(SLOT_A000) = (u8) (RUN_BLOCK - 1 + (u8) (at >> 13));
	HERE(0xa000 | (at & 0x1fff)) = b;
	HERE(SLOT_A000) = NAMES_BLOCK;
}
u8 code_get(u16 at) {
	u8 b;
	HERE(SLOT_A000) = (u8) (RUN_BLOCK - 1 + (u8) (at >> 13));
	b = HERE(0xa000 | (at & 0x1fff));
	HERE(SLOT_A000) = NAMES_BLOCK;
	return b;
}

u8 text_to_real(const u8* text, u8* to) {
	u8 i = 0;
	do {
		HERE(RT_STRBUF + i) = text[i];
		i++;
	} while (i <= text[0]);
	__asm volatile { jsr RT_K_REAL }
	if (PAR8(P_REAL)) { return 0; }
	for (i = 0; i != 6; i++) { to[i] = PAR8(P_REAL + 1 + i); }
	return 1;
}

int main(void) {
	__asm volatile { cli }
	text_block = SOURCE_BLOCK;
	text_at = 0xa000;
	text_more = 1;
	PAR8(P_ERROR) = compile(RT_CODE, 0xc000, PAR16(P_STOP));
	PAR16(P_LINE) = mistake_line;
	PAR8(P_COLUMN) = mistake_col;
	PAR16(P_FOUND) = error_line;
	PAR16(P_MAIN) = code_main;
	PAR16(P_END) = here;
	PAR16(P_DATA) = data_top;
	__asm volatile { jmp RT_P_EXIT }
	return 0;
}
