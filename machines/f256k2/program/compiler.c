/* The compiler as a part of its own on the K2: at $2000 to $7FFF what is always there, at $8000 its parts that take turns, at $A000 the names.  The shell (or some other program) calls it by
 * k_compile in machines/f256k2/run/k2.s.  It reads the text from SOURCE_BLOCK on and writes the program to RUN_BLOCK on. */
#pragma section(startup, 0)
#pragma region(startup, 0x2000, 0x2080, , , {startup})
#pragma region(main, 0x2080, 0x8000, , , {code, data, bss, heap, stack})
#pragma heapsize(0)
#pragma stacksize(1900)

#define FAR_WORDS
#define POOL_AT         0xa000
#define POOL_BYTES      6656
#define TYPES_AT        0xba00          /* behind the names: 170 of nine bytes */
#define MOST_TYPES      170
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
#pragma section(call_code, 0)
#pragma section(call_data, 0)
#pragma region(call, 0x8000, 0x9700, , 5, {call_code, call_data})       /* behind it is src/run/65c02/long.s */
#pragma section(wide_code, 0)
#pragma section(wide_data, 0)
#pragma region(wide, 0x8000, 0xa000, , 6, {wide_code, wide_data})
#pragma section(obj_code, 0)
#pragma section(obj_data, 0)
#pragma region(obj, 0x8000, 0xa000, , 7, {obj_code, obj_data})
#pragma section(last_code, 0)
#pragma section(last_data, 0)
#pragma region(last, 0x8900, 0xa000, , 8, {last_code, last_data})       /* before it are the words */
#pragma section(large_code, 0)
#pragma section(large_data, 0)
#pragma section(large_bss, 0, , , bss)
#pragma region(large, 0x8000, 0xa000, , 9, {large_code, large_data, large_bss})
#pragma section(grow_code, 0)
#pragma section(grow_data, 0)
#pragma section(grow_bss, 0, , , bss)
#pragma region(grow, 0x8000, 0xa000, , 11, {grow_code, grow_data, grow_bss})
#pragma section(little_code, 0)
#pragma section(little_data, 0)
#pragma section(little_bss, 0, , , bss)
#pragma region(little, 0x8000, 0xa000, , 10, {little_code, little_data, little_bss})
#if RT_GFX_END > 0x4000
#error gfx.s is too long
#endif

#include "../../../src/compiler/scan.c"
#include "../../../src/compiler/names.c"
#include "../../../src/compiler/gen.c"
#include "../../../src/compiler/expr.c"
#pragma code(decl_code)
#pragma data(decl_data)
#include "../../../src/compiler/decl.c"
#pragma code(stmt_code)
#pragma data(stmt_data)
#include "../../../src/compiler/stmt.c"
#include "../../../src/compiler/begin.c"
#pragma code(std_code)
#pragma data(std_data)
#include "../../../src/compiler/std.c"
#include "../../../src/compiler/terms.c"
#pragma code(func_code)
#pragma data(func_data)
#include "../../../src/compiler/func.c"
#include "../../../src/compiler/headings.c"
#pragma code(call_code)
#pragma data(call_data)
#include "../../../src/compiler/whole.c"
#pragma code(wide_code)
#pragma data(wide_data)
#include "../../../src/compiler/wide.c"
#include "../../../src/compiler/defines.c"
#include "../../../src/compiler/typed.c"
#pragma code(obj_code)
#pragma data(obj_data)
#include "../../../src/compiler/asm.c"
#include "../../../src/compiler/class.c"
#include "../../../src/compiler/value.c"
#pragma code(last_code)
#pragma data(last_data)
#include "../../../src/compiler/unit.c"
#include "../../../src/compiler/own.c"
#pragma code(little_code)
#pragma data(little_data)
#pragma bss(little_bss)
#include "../../../src/compiler/little.c"
#include "../../../src/compiler/rare.c"
#include "../../../src/compiler/tables.c"
#pragma code(large_code)
#pragma data(large_data)
#pragma bss(large_bss)
#include "../../../src/compiler/large.c"
#include "../../../src/compiler/arrays.c"
#pragma bss(bss)
#include "../../../src/compiler/logic.c"
#pragma code(grow_code)
#pragma data(grow_data)
#pragma bss(grow_bss)
#include "../../../src/compiler/words.c"
#pragma bss(bss)
#include "../../../src/compiler/calls.c"
#pragma code(code)
#pragma data(data)
#pragma bss(bss)

/* from one part to another, and back to the one that asked.  tools/check_parts.py looks whether anybody goes another way */
#define VISIT(block, call) do { u8 was = HERE(SLOT_8000); HERE(SLOT_8000) = block; call; HERE(SLOT_8000) = was; } while (0)
__noinline void unit_file(struct sym* s) { VISIT(LITTLE_BLOCK, unit_file_(s)); }
__noinline void directive(void) { VISIT(WIDE_BLOCK, directive_()); }
__noinline void from_unit(void) { VISIT(LITTLE_BLOCK, from_unit_()); }
__noinline void new_text(void) { VISIT(LITTLE_BLOCK, new_text_()); }
__noinline u8 scan_away(struct scan_place* p, struct sym* unit) { u8 r; VISIT(LITTLE_BLOCK, r = scan_away_(p, unit)); return r; }
__noinline void scan_back(struct scan_place* p) { VISIT(LITTLE_BLOCK, scan_back_(p)); }
__noinline void names_begin(void) { VISIT(STMT_BLOCK, names_begin_()); }
__noinline void store_begin(void) { VISIT(STMT_BLOCK, store_begin_()); }
__noinline void times(u8 t) { VISIT(STD_BLOCK, times_(t)); }
__noinline void further(void) { VISIT(STD_BLOCK, further_()); }
__noinline void set_of(void) { VISIT(STD_BLOCK, set_of_()); }
__noinline u8 constant(void) { u8 r; VISIT(STD_BLOCK, r = constant_()); return r; }
__noinline void index_into(i16 lo, i16 hi, u16 size, u8 element) { VISIT(STMT_BLOCK, index_into_(lo, hi, size, element)); }
__noinline void binary(u8 op, struct opnd* l) { VISIT(LARGE_BLOCK, binary_(op, l)); }
__noinline void conform(u8 t) { VISIT(LARGE_BLOCK, conform_(t)); }
__noinline void one_side(struct opnd* l, u8 or_) { VISIT(LARGE_BLOCK, one_side_(l, or_)); }
__noinline void other_side(struct opnd* l, u8 or_) { VISIT(LARGE_BLOCK, other_side_(l, or_)); }
__noinline void call(struct sym* s) { VISIT(GROW_BLOCK, call_(s)); }
__noinline void parameters(struct sym* self) { VISIT(LAST_BLOCK, parameters_(self)); }
__noinline u8 same_heading(u8 t, u8 u) { u8 r; VISIT(OBJ_BLOCK, r = same_heading_(t, u)); return r; }
__noinline u8 heading_spec(void) { u8 r; VISIT(OBJ_BLOCK, r = heading_spec_()); return r; }
__noinline void call_value(void) { VISIT(GROW_BLOCK, call_value_()); }
__noinline void a_procedure(u8 t) { VISIT(OBJ_BLOCK, a_procedure_(t)); }
__noinline void typed(u8 t) { VISIT(WIDE_BLOCK, typed_(t)); }
__noinline u8 object_job(u8 job, u8 x, u8 y) { u8 r; VISIT(OBJ_BLOCK, r = object_job_(job, x, y)); return r; }
__noinline u8 large_job_at(u8 job, u8 x) { u8 r; VISIT(LARGE_BLOCK, r = large_job_at_(job, x)); return r; }
__noinline u8 large_words_at(u8 job, u8 x) { u8 r; VISIT(GROW_BLOCK, r = large_words_at_(job, x)); return r; }
__noinline void absolute(u8 t) { VISIT(LITTLE_BLOCK, absolute_(t)); }
__noinline void text(u8 inside) { VISIT(LITTLE_BLOCK, text_(inside)); }
__noinline struct sym* from_beginning(void) { struct sym* r; VISIT(LITTLE_BLOCK, r = from_beginning_()); return r; }
__noinline u8 pointers_fit(u8 t) { u8 r; VISIT(LITTLE_BLOCK, r = pointers_fit_(t)); return r; }
__noinline void heading_of(struct heading* h, struct sym* s) { VISIT(FUNC_BLOCK, heading_of_(h, s)); }
__noinline void heading_type(struct heading* h, u8 t) { VISIT(FUNC_BLOCK, heading_type_(h, t)); }
__noinline void param(struct heading* h) { VISIT(FUNC_BLOCK, param_(h)); }
__noinline u8 enumeration(void) { u8 r; VISIT(LITTLE_BLOCK, r = enumeration_()); return r; }
__noinline u8 array_job_at(u8 job, u8 x) { u8 r; VISIT(LARGE_BLOCK, r = array_job_at_(job, x)); return r; }
__noinline void check_range(u8 t) { VISIT(LITTLE_BLOCK, check_range_(t)); }
__noinline void aside(struct opnd* l) { VISIT(LITTLE_BLOCK, aside_(l)); }
__noinline void one_more_or_less(u16 v, u8 size, u8 down) { VISIT(LITTLE_BLOCK, one_more_or_less_(v, size, down)); }
__noinline void names_again(struct sym* p, u8 n) { VISIT(LITTLE_BLOCK, names_again_(p, n)); }
__noinline u8 table_job_at(u8 job, u8 x) { u8 r; VISIT(LITTLE_BLOCK, r = table_job_at_(job, x)); return r; }
__noinline u16 class_fields(u8 owner, u16 at) { u16 r; VISIT(DECL_BLOCK, r = class_fields_(owner, at)); return r; }
__noinline void compare(u8 op, struct opnd* l) { VISIT(FUNC_BLOCK, compare_(op, l)); }
__noinline void own_operator(u8 op, struct opnd* l) { VISIT(LAST_BLOCK, own_operator_(op, l)); }
__noinline u8 own_begins(void) { u8 r; VISIT(LAST_BLOCK, r = own_begins_()); return r; }
__noinline void own_named(void) { VISIT(LAST_BLOCK, own_named_()); }
__noinline void given_back(u8 t) { VISIT(GROW_BLOCK, given_back_(t)); }
__noinline void property(struct sym* f) { VISIT(GROW_BLOCK, property_(f)); }
__noinline u8 alike(struct heading* a, struct heading* b) { u8 r; VISIT(OBJ_BLOCK, r = alike_(a, b)); return r; }
__noinline void do_statement(void) { VISIT(STMT_BLOCK, statement()); }
__noinline void calls_begin(void) { VISIT(GROW_BLOCK, calls_begin_()); }
__noinline void defines_begin(void) { VISIT(WIDE_BLOCK, defines_begin_()); }
__noinline void convert(u8 t, u8 cast) { VISIT(WIDE_BLOCK, convert_(t, cast)); }
__noinline void constant_to(u8 c, u8 t) { VISIT(WIDE_BLOCK, constant_to_(c, t)); }
__noinline void wide(u8 op, struct opnd* l) { VISIT(WIDE_BLOCK, wide_(op, l)); }
__noinline void negative(void) { VISIT(WIDE_BLOCK, negative_()); }
__noinline u8 of_wide(u8 which) { u8 r; VISIT(WIDE_BLOCK, r = of_wide_(which)); return r; }
__noinline void inc_wide(u8 down) { VISIT(WIDE_BLOCK, inc_wide_(down)); }
__noinline void for_wide(struct wide_for* w) { VISIT(WIDE_BLOCK, for_wide_(w)); }
__noinline void end_wide(struct wide_for* w) { VISIT(WIDE_BLOCK, end_wide_(w)); }
__noinline u8 write_wide(void) { u8 r; VISIT(WIDE_BLOCK, r = write_wide_()); return r; }
__noinline void read_wide(struct opnd* v) { VISIT(WIDE_BLOCK, read_wide_(v)); }
__noinline void val_wide(u8 tmp) { VISIT(WIDE_BLOCK, val_wide_(tmp)); }
__noinline void limit(u8 t, u8 high) { VISIT(WIDE_BLOCK, limit_(t, high)); }
__noinline void number(void) { VISIT(WIDE_BLOCK, number_()); }
__noinline void whole_op(u8 op, struct opnd* l) { VISIT(CALL_BLOCK, whole_op_(op, l)); }
__noinline void compare_whole(u8 op, struct opnd* l) { VISIT(CALL_BLOCK, compare_whole_(op, l)); }
__noinline void one_bit(u8 right) { VISIT(CALL_BLOCK, one_bit_(right)); }
__noinline void do_compound(void) { VISIT(STMT_BLOCK, compound()); }
__noinline void do_statements_begin(void) { VISIT(STMT_BLOCK, statements_begin()); }
__noinline void do_declare_here(void) { VISIT(DECL_BLOCK, declare_here()); }
__noinline void do_declarations(struct sym* self) { VISIT(DECL_BLOCK, declarations(self)); }
__noinline void do_uses(void) { VISIT(LAST_BLOCK, uses()); }
__noinline void do_unit_alone(void) { VISIT(LAST_BLOCK, unit_alone()); }
__noinline void do_standard(u8 which) { VISIT(STD_BLOCK, standard(which)); }
__noinline void do_text_with_values(void) { VISIT(STD_BLOCK, text_with_values()); }
__noinline void do_function(u8 which) { VISIT(FUNC_BLOCK, function(which)); }

const u8* words_in(void) {
	HERE(SLOT_A000) = WORDS_BLOCK;
	return (const u8*) 0xa000;
}
u8* store_in(u8 row) {
	HERE(SLOT_A000) = (u8) (FAR_TOP + (row >> 4));
	return (u8*) 0xa000;
}
void words_out(void) { HERE(SLOT_A000) = NAMES_BLOCK; }

static u8 text_block, text_more;
u8 text_high;
static u16 text_at;
static u8 line_block, line_more;        /* where the line in hand began */
static u16 line_at;

u8 src_line(char* to) {
	u8 n = 0, c;
	u16 at = text_at;
	line_block = text_block;
	line_at = at;
	line_more = text_more;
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
/* the file folder + name is put behind the text that is being read: machines/f256k2/run/farfiles.s;  0: it is not there */
static u8 read_behind(const char* folder, const char* name) {
	u8 i, n = 0;
	while (folder[n]) {
		HERE(RT_STRBUF + 1 + n) = (u8) folder[n];
		n++;
	}
	for (i = 1; i <= (u8) name[0]; i++) {
		n++;
		HERE(RT_STRBUF + n) = (u8) name[i];
	}
	HERE(RT_STRBUF) = n;
	PAR8(P_TEXT) = text_block;
	PAR16(P_TEXT + 1) = text_at;
	PAR8(P_TEXT + 3) = (u8) (unit_n ? far_low - 1 : 39);
	__asm volatile { jsr RT_K_INCLUDE }
	i = PAR8(P_TEXT);
	if (!i) { return 0; }
	n = PAR8(P_TEXT + 3);
	if (n > text_high) { text_high = n; }
	text_block = i;
	text_at = PAR16(P_TEXT + 1);
	text_more = 1;
	return 1;
}
u8 src_include(const char* name) {
	main_block = text_block;
	main_at = text_at;
	main_more = text_more;
	return read_behind("", name);
}
u8 src_unit(const char* name, struct src_place* p) {
	p->block = line_block;
	p->at = line_at;
	p->more = line_more;
	if (read_behind("", name)) { return 1; }
	return read_behind("/Applications/Programming/Pascal/Units/", name);
}
void src_return(struct src_place* p) {
	text_block = p->block;
	text_at = p->at;
	text_more = p->more;
}

static u8 code_block(u16 at) {
	if (far_now && at >= 0xa000) { return far_now; }
	return (u8) (RUN_BLOCK - 1 + (u8) (at >> 13));
}
void code_put(u16 at, u8 b) {
	HERE(SLOT_A000) = code_block(at);
	HERE(0xa000 | (at & 0x1fff)) = b;
	HERE(SLOT_A000) = NAMES_BLOCK;
}
u8 code_get(u16 at) {
	u8 b;
	HERE(SLOT_A000) = code_block(at);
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

void src_begin(void) {
	text_block = SOURCE_BLOCK;
	text_at = 0xa000;
	text_more = 1;
	text_high = SOURCE_BLOCK;
}

int main(void) {
	u8 i;
	__asm volatile { cli }
	HERE(SLOT_8000) = DECL_BLOCK;
	i = 255;
	if (PAR16(P_STOP)) { i = PAR8(P_MODE); }
	PAR8(P_ERROR) = compile_all(RT_CODE, PAR16(P_STOP), PAR8(P_STOPIN), i);
	PAR8(P_MODE) = far_mode;
	PAR8(P_FARLOW) = far_low;
	PAR8(P_FARPIC) = far_pic;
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
