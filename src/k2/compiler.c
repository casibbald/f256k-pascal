/* The compiler as a part of its own on the K2: at $2000 to $7FFF what is always there, at $8000 its parts that take turns, at $A000 the names.  The shell (or some other program) calls it by
 * k_compile in src/run/k2.s.  It reads the text from SOURCE_BLOCK on and writes the program to RUN_BLOCK on. */
#pragma section(startup, 0)
#pragma region(startup, 0x2000, 0x2080, , , {startup})
#pragma region(main, 0x2080, 0x8000, , , {code, data, bss, heap, stack})
#pragma heapsize(0)
#pragma stacksize(2500)

#define FAR_WORDS
#define POOL_AT         0xa000
#define POOL_BYTES      8192
#define MOST_TYPES      110
#include "share.h"
#define PARTS
#define HERE(at)        (*(volatile u8*) (at))
#pragma section(decl_code, 0)
#pragma section(decl_data, 0)
#pragma region(decl, 0x8000, 0xa000, , 1, {decl_code, decl_data})
#pragma section(stmt_code, 0)
#pragma section(stmt_data, 0)
#pragma region(stmt, 0x8000, 0xa000, , 2, {stmt_code, stmt_data})
#pragma section(std_code, 0)
#pragma section(std_data, 0)
#pragma region(std, 0x8000, 0xa000, , 3, {std_code, std_data})
#pragma section(func_code, 0)
#pragma section(func_data, 0)
#pragma region(func, 0x8000, 0x9000, , 4, {func_code, func_data})

#include "../compiler/scan.c"
#include "../compiler/names.c"
#include "../compiler/gen.c"
#include "../compiler/expr.c"
#pragma code(decl_code)
#pragma data(decl_data)
#include "../compiler/decl.c"
#pragma code(stmt_code)
#pragma data(stmt_data)
#include "../compiler/stmt.c"
#pragma code(std_code)
#pragma data(std_data)
#include "../compiler/std.c"
#pragma code(func_code)
#pragma data(func_data)
#include "../compiler/func.c"
#pragma code(code)
#pragma data(data)

/* from one part to another, and back to the one that asked.  tools/check_parts.py looks whether anybody goes another way */
#define VISIT(block, call) do { u8 was = HERE(SLOT_8000); HERE(SLOT_8000) = block; call; HERE(SLOT_8000) = was; } while (0)
__noinline void do_compound(void) { VISIT(STMT_BLOCK, compound()); }
__noinline void do_statements_begin(void) { VISIT(STMT_BLOCK, statements_begin()); }
__noinline void do_declare_here(void) { VISIT(DECL_BLOCK, declare_here()); }
__noinline void do_standard(u8 which) { VISIT(STD_BLOCK, standard(which)); }
__noinline void do_function(u8 which) { VISIT(FUNC_BLOCK, function(which)); }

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

static u8 main_block, main_more;
static u16 main_at;
void src_back(void) {
	text_block = main_block;
	text_at = main_at;
	text_more = main_more;
}
u8 src_include(const char* name) {      /* it is put behind the program's text: src/run/farfiles.s */
	u8 i = 0;
	do {
		HERE(RT_STRBUF + i) = (u8) name[i];
		i++;
	} while (i <= (u8) name[0]);
	main_block = text_block;
	main_at = text_at;
	main_more = text_more;
	PAR8(P_TEXT) = text_block;
	PAR16(P_TEXT + 1) = text_at;
	__asm volatile { jsr RT_K_INCLUDE }
	text_block = PAR8(P_TEXT);
	text_at = PAR16(P_TEXT + 1);
	text_more = 1;
	return text_block != 0;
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
	u8 i;
	__asm volatile { cli }
	text_block = SOURCE_BLOCK;
	text_at = 0xa000;
	text_more = 1;
	HERE(SLOT_8000) = DECL_BLOCK;
	PAR8(P_ERROR) = compile(RT_CODE, 0xc000, PAR16(P_STOP));
	PAR16(P_LINE) = mistake_line;
	PAR8(P_COLUMN) = mistake_col;
	PAR16(P_FOUND) = error_line;
	PAR16(P_IN) = mistake_in;
	for (i = 0; i <= (u8) include_name[0]; i++) { HERE(RT_STRBUF + i) = (u8) include_name[i]; }
	PAR16(P_MAIN) = code_main;
	PAR16(P_END) = here;
	PAR16(P_DATA) = data_top;
	__asm volatile { jmp RT_P_EXIT }
	return 0;
}
