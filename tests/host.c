/* The compiler on this computer, and what it makes on a simulated 65C02.
 *     build/pascal PROGRAM.pas [KEYS]          runs it; the keys come from the second argument, or from what is typed
 *     build/pascal -s PROGRAM.pas              how large it is
 * tests/pas.py uses the same as a library. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/compiler/pas.h"
#include "sim65.h"
#include "run.h"

static const char* source;
static int more;
static sim65 cpu;
static int stray;                       /* code was put where none belongs */

u8 src_line(char* to) {
	int n = 0;
	if (!more) { return 0; }
	while (*source && *source != '\n' && *source != 26) {
		if (*source != '\r' && n < 255) { to[n++] = *source; }
		source++;
	}
	more = *source == '\n';                 /* behind the last one there is one more, empty */
	if (more) { source++; }
	to[n] = 0;
	return 1;
}
void code_put(u16 at, u8 b) {
	if (at < RT_CODE || at >= 0xc000) { stray++; }
	cpu.mem[at] = b;
}
u8 code_get(u16 at) { return cpu.mem[at]; }

/* ---- decimal to real, as Turbo Pascal does it: each step cut off after 40 bits ---- */
typedef struct { int e; uint64_t m; } real;     /* m has 40 bits, the first one set;  e = 0: zero */
static real norm(unsigned __int128 v, int e) {  /* v * 2 ^ (e - 168) */
	real r = { 0, 0 };
	if (!v) { return r; }
	while (v >> 40) { v >>= 1; e++; }
	while (!(v >> 39)) { v <<= 1; e--; }
	if (e < 1) { return r; }
	r.e = e;
	r.m = (uint64_t) v;
	return r;
}
static real mul(real a, real b) {
	if (!a.e || !b.e) { return norm(0, 0); }
	return norm((unsigned __int128) a.m * b.m, a.e + b.e - 168);
}
static real divide(real a, real b) { return a.e ? norm(((unsigned __int128) a.m << 60) / b.m, a.e - b.e + 108) : a; }
static real add(real a, real b) {
	real t;
	if (!a.e) { return b; }
	if (!b.e) { return a; }
	if (a.e < b.e) { t = a; a = b; b = t; }
	return a.e - b.e > 39 ? a : norm((unsigned __int128) a.m + (b.m >> (a.e - b.e)), a.e);
}
static u8 tens[39][6];
static real ten(int n) {
	real r;
	r.e = tens[n][0];
	r.m = tens[n][1] | (uint64_t) tens[n][2] << 8 | (uint64_t) tens[n][3] << 16 | (uint64_t) tens[n][4] << 24 | (uint64_t) (tens[n][5] | 128) << 32;
	return r;
}
static real scale(real v, int n) {
	while (n > 38) { v = mul(v, ten(38)); n -= 38; }
	while (n < -38) { v = divide(v, ten(38)); n += 38; }
	return n > 0 ? mul(v, ten(n)) : n < 0 ? divide(v, ten(-n)) : v;
}
u8 text_to_real(const u8* text, u8* to) {
	real v = { 0, 0 };
	int i, behind = -1, x = 0, minus = 0;
	for (i = 1; i <= text[0]; i++) {
		if (text[i] == '.') {
			behind = 0;
		} else if (text[i] >= '0' && text[i] <= '9') {
			v = add(mul(v, ten(1)), norm(text[i] - '0', 168));
			if (behind >= 0) { behind++; }
		} else { break; }
		if (v.e > 255) { return 0; }
	}
	if (behind > 0) { v = scale(v, -behind); }
	if (i <= text[0]) {
		i++;
		if (text[i] == '-') { minus = 1; }
		if (text[i] == '-' || text[i] == '+') { i++; }
		for (; i <= text[0]; i++) { if (x < 1000) { x = x * 10 + text[i] - '0'; } }
		if (x > (minus ? 38 : 37)) { return 0; }
		if (!minus && x && v.e && v.e + ten(x).e - 128 > 255) { return 0; }
		v = scale(v, minus ? -x : x);
	}
	if (v.e > 255) { return 0; }
	to[0] = (u8) v.e;
	for (i = 0; i < 5; i++) { to[i + 1] = (u8) (v.m >> (8 * i)); }
	to[5] &= 127;
	return 1;
}

/* ---- compile, load, run ---- */
struct result {
	int error, line, mistake_line, mistake_col;     /* of the compiler */
	int run_error, run_io, run_line;                /* 0: ended well; -1: it took too long; -2: it ran wild;  -3: no more keys */
	int size, out_n;
	uint64_t cycles;
	uint16_t main;
};
static u8 run_time[65536], code_made[65536];
static int run_time_n;

int pascal_load(const char* path) {
	FILE* f = fopen(path, "rb");
	if (!f) { return 0; }
	run_time_n = (int) fread(run_time, 1, sizeof(run_time), f);
	fclose(f);
	memcpy(tens, run_time + RT_TENS - RT_START, sizeof(tens));
	return 1;
}

int pascal(const char* text, const char* keys, char* out, int most, uint64_t cycles, struct result* r) {
	int n = 0, h;
	memset(r, 0, sizeof(*r));
	memset(&cpu, 0, sizeof(cpu));
	stray = 0;
	source = text;
	more = 1;
	r->error = compile(RT_CODE, 0xc000, 0);
	r->line = error_line;
	r->mistake_line = mistake_line;
	r->mistake_col = mistake_col;
	if (stray) { fprintf(stderr, "code was put where none belongs\n"); abort(); }
	if (r->error) { return 0; }
	r->size = here - RT_CODE;
	memcpy(code_made, cpu.mem + RT_CODE, (size_t) r->size);
	r->main = code_main;
	memcpy(cpu.mem + RT_START, run_time, (size_t) run_time_n);
#define PUT(a, v) (cpu.mem[a] = (u8) (v), cpu.mem[(a) + 1] = (u8) ((v) >> 8))
	PUT(RT_MAIN, code_main);
	PUT(RT_CODEEND, here);
	PUT(RT_DATA, data_top);
	PUT(RT_TOP, 0xc000);
	cpu.pc = RT_RUN;
	cpu.p = 0x30;
	cpu.s = 0xff;
	cpu.hook[RT_P_PUTC] = 1;
	cpu.hook[RT_P_GETKEY] = 2;
	cpu.hook[RT_P_KEYHIT] = 3;
	cpu.hook[RT_P_POLL] = 4;
	cpu.hook[RT_P_EXIT] = 5;
	cpu.hook[RT_P_TIME] = 4;
	cpu.hook[RT_P_DELAY] = 4;
	cpu.hook[RT_P_CLRSCR] = 4;
	cpu.hook[RT_P_GOTOXY] = 4;
	cpu.hook[RT_P_CLREOL] = 4;
	for (;;) {
		h = cpu.cycles < cycles ? sim_run(&cpu, cycles - cpu.cycles) : 0;
		if (h == 0) { r->run_error = -1; break; }
		if (h < 0) { r->run_error = -2; break; }
		if (h == 5) {
			r->run_error = cpu.mem[RT_ERROR_CODE];
			r->run_io = cpu.mem[RT_ERROR_IO];
			break;
		}
		if (h == 1) {
			if (n < most) { out[n] = (char) cpu.a; }
			n++;
			if (n >= most) { r->run_error = -1; break; }
		} else if (h == 2) {
			if (!*keys) { r->run_error = -3; break; }
			cpu.a = (u8) (*keys == '\n' ? 13 : *keys);
			keys++;
		} else if (h == 3) {
			cpu.a = *keys != 0;
			cpu.x = 0;
		}
		cpu.pc = (uint16_t) (cpu.mem[0x100 + (uint8_t) (cpu.s + 1)] + cpu.mem[0x100 + (uint8_t) (cpu.s + 2)] * 256 + 1);
		cpu.s = (uint8_t) (cpu.s + 2);
	}
	r->out_n = n;
	r->cycles = cpu.cycles;
	if (r->run_error > 0) {                 /* where? */
		h = cpu.mem[RT_ERROR_AT] + cpu.mem[RT_ERROR_AT + 1] * 256;
		source = text;
		more = 1;
		if (compile(RT_CODE, 0xc000, (u16) h) == 255) { r->run_line = error_line; }
	}
	return 1;
}
void pascal_code(u8* to, int n) { memcpy(to, code_made, (size_t) n); }   /* as it was compiled, before it ran */

#ifndef LIBRARY
extern const char words[];
extern const u16 words_size;
static char* whole(const char* name) {
	FILE* f = fopen(name, "rb");
	char* s = calloc(1, 200000);
	if (!f) { fprintf(stderr, "no %s\n", name); exit(2); }
	if (fread(s, 1, 199999, f) == 0) { s[0] = 0; }
	fclose(f);
	return s;
}
int main(int argc, char** argv) {
	static char out[2000000], path[1000], typed[100000];
	struct result r;
	int size = argc > 2 && !strcmp(argv[1], "-s"), i;
	const char* keys = "";
	if (argc == 3 && !strcmp(argv[1], "-w")) {      /* the words, for the K2 */
		FILE* f = fopen(argv[2], "wb");
		if (!f || fwrite(words, 1, words_size, f) != words_size) { return 1; }
		return fclose(f);
	}
	if (argc < 2) { fprintf(stderr, "pascal [-s] PROGRAM.pas [KEYS]\n"); return 2; }
	snprintf(path, sizeof(path), "%s", argv[0]);
	for (i = (int) strlen(path); i && path[i - 1] != '/'; i--) { }
	strcpy(path + i, "run.bin");
	if (!pascal_load(path)) { fprintf(stderr, "no %s\n", path); return 2; }
	if (argc > 2 + size) { keys = argv[2 + size]; }
	else if (!size) { typed[fread(typed, 1, sizeof(typed) - 1, stdin)] = 0; keys = typed; }
	pascal(whole(argv[1 + size]), keys, out, sizeof(out), 20000000000ull, &r);
	if (r.error) { printf("Error %d, line %d (look at line %d, letter %d)\n", r.error, r.line, r.mistake_line, r.mistake_col + 1); return 1; }
	if (size) { printf("%d bytes, main at $%04X, %llu cycles\n", r.size, r.main, (unsigned long long) r.cycles); return 0; }
	for (i = 0; i < r.out_n; i++) { if (out[i] != 13) { putchar(out[i]); } }
	if (r.run_error) { printf("\n%s %02X, line %d\n", r.run_io ? "I/O error" : "Run-time error", r.run_error & 255, r.run_line); }
	return r.run_error != 0;
}
#endif
