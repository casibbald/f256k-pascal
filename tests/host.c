/* The compiler on this computer, and what it makes on a simulated 65C02.
 *     build/pascal PROGRAM.pas [KEYS]          runs it; the keys come from the second argument, or from what is typed
 *     build/pascal -s PROGRAM.pas              how large it is
 * tests/pas.py uses the same as a library. */
#define _DEFAULT_SOURCE
#include <dirent.h>
#include <sys/stat.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "pas.h"
#include "sim65.h"
#include "run.h"
#ifndef MACHINE
#define MACHINE "f256k2"
#endif

static const char* source;
static const char* program_source;      /* while the lines come from an included file */
static char* include_text;
static char* unit_texts[400];             /* all that were read in this run */
static int unit_texts_n;
static const char* line_source;         /* where the last line began, */
static int line_more;                   /* and more then */
static int more, program_more;
static long text_end, program_end;      /* where the text in hand would end on the K2, which puts one behind the other: from there on are its blocks */
u8 text_high;
#define TEXT_MOST (((unit_n ? far_low : 40) - 32) * 8192L)
static int begin_mode = 255;            /* not 255: how the code of units is laid out, whether it is needed or not */
static sim65 cpu;
#define PROGRAM(a) (cpu.far[RT_RUNS_IN * 8192 + (a) - 0x2000])
static int large;                       /* 1: it is a K2 with the core Core2x, so with 2 MB */
void pascal_large(int yes) { large = yes; }
static int stray;                       /* code was put where none belongs */

u8 src_line(char* to) {
	int n = 0;
	line_source = source;
	line_more = more;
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
static const char* files = ".";          /* the folder for all files */
static void text_ends(long at) {
	text_end = at;
	if (32 + (at - 1) / 8192 > text_high) { text_high = (u8) (32 + (at - 1) / 8192); }
}
u8 src_include(const char* name) {
	char p[600];
	FILE* f;
	size_t n;
	snprintf(p, sizeof(p), "%s/%.*s", files, (unsigned char) name[0], name + 1);
	f = fopen(p, "rb");
	if (!f) { return 0; }
	free(include_text);
	include_text = calloc(1, 65537);
	n = fread(include_text, 1, 65536, f);
	fclose(f);
	if (text_end + (long) n + 1 > TEXT_MOST) { return 0; }
	program_end = text_end;
	text_ends(text_end + (long) n + 1);
	program_source = source;
	program_more = more;
	source = include_text;
	more = 1;
	return 1;
}
static const char* library = "units";    /* where units are that are not beside the program: folders, with : between them */
u8 src_unit(const char* name, struct src_place* p) {
	char path[600];
	FILE* f;
	char* s;
	size_t n;
	snprintf(path, sizeof(path), "%s/%.*s", files, (unsigned char) name[0], name + 1);
	f = fopen(path, "rb");
	for (s = (char*) library; !f && *s; ) {
		n = strcspn(s, ":");
		snprintf(path, sizeof(path), "%.*s/%.*s", (int) n, s, (unsigned char) name[0], name + 1);
		f = fopen(path, "rb");
		s += n + (s[n] == ':');
	}
	if (!f) { return 0; }
	s = calloc(1, 65537);
	n = fread(s, 1, 65536, f);
	fclose(f);
	if (text_end + (long) n + 1 > TEXT_MOST) { free(s); return 0; }
	p->end = text_end;
	text_ends(text_end + (long) n + 1);
	unit_texts[unit_texts_n++] = s;
	p->text = line_source;
	p->more = (u8) line_more;
	source = s;
	more = 1;
	return 1;
}
void src_return(struct src_place* p) {
	text_end = p->end;
	source = p->text;
	more = p->more;
}
static const char* main_text;
void src_begin(void) {
	memset(cpu.far, 0, 64 * 8192);          /* (nothing of an attempt before) */
	source = main_text;
	more = 1;
	text_high = 32;
	text_end = (long) strlen(main_text) + 1;
}
void pascal_layout(int mode) { begin_mode = mode; }
static u8 compiled(const char* text, u16 stop, u8 block, int mode) {
	u8 e;
	main_text = text;
	e = compile_all(RT_CODE, stop, block, (u8) mode);
	while (unit_texts_n) { free(unit_texts[--unit_texts_n]); }
	return e;
}
static const u8 bare_bin[] = {
#include "bare.h"
};
u8 piece_get(u16 at) { return at < sizeof(bare_bin) ? bare_bin[at] : 0; }
static u8 notes[16384];
u8 note_get(u16 at) { return notes[at]; }
void note_put(u16 at, u8 b) { notes[at] = b; }
void src_back(void) {
	text_end = program_end;
	source = program_source;
	more = program_more;
}
void code_put(u16 at, u8 b) {
	at = (u16) (at - code_shift);
	if (at < RT_CODE || at >= 0xc000) { stray++; }
	else if (far_now && at >= 0xa000) { cpu.far[far_now * 8192 + (at & 0x1fff)] = b; }
	else { PROGRAM(at) = b; }
}
u8 code_get(u16 at) {
	at = (u16) (at - code_shift);
	return far_now && at >= 0xa000 ? cpu.far[far_now * 8192 + (at & 0x1fff)] : PROGRAM(at);
}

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

/* ---- files: in the folder FILES, or in this one ---- */
static void path_of(char* to, const uint8_t* name) {    /* no way out of the folder */
	char s[340];
	memcpy(s, name + 1, name[0]);
	s[name[0]] = 0;
	if (s[0] != '/') {                      /* the folder that the run-time has, which a program may have changed */
		const uint8_t* f = &cpu.far[RT_FARS * 8192 + RT_FOLDER - 0x2000];
		memmove(s + f[0], s, strlen(s) + 1);
		memcpy(s, f + 1, f[0]);
	}
	snprintf(to, 600, "%s/%s", files, strstr(s, "..") ? "" : s);
}
static FILE* streams[4];                /* several may be open at a time; the run-time has the number of the one it means */
#define STREAM_ cpu.far[RT_FARS * 8192 + RT_STREAM - 0x2000]
/* What the units Folders and Streams ask of the kernel: folders, files and the clock.  One answer waits at a time */
static DIR* lists[4];                   /* and folders that are being read */
static FILE* opened[8];
static char folder_read[4][600];
static uint32_t pieces;
int spoilt;                             /* how often something was opened that is not there: that kernel does not take it well */
static uint8_t event[8], event_name[256], waits, gone;
static void answers(uint8_t type, int length) {
	memset(event, 0, sizeof(event));
	event[0] = type;
	event[5] = (uint8_t) length;
	waits = 1;
}
static int of_kernel(const struct dirent* e) { return e->d_type == DT_REG || e->d_type == DT_DIR; }
static uint8_t* seen(uint16_t at) { return at < 0x2000 ? &cpu.mem[at] : &cpu.far[cpu.mem[8 + (at >> 13)] * 8192 + (at & 0x1fff)]; }
static void kernel_hook(int call) {
	int i;
	uint16_t ptr = (uint16_t) (cpu.mem[0xfb] | cpu.mem[0xfc] << 8);
	char a[600], name[260];
	struct dirent* e;
	DIR* listed;
	int bad = 0;
	for (i = 0; i != cpu.mem[0xfd]; i++) { name[i] = (char) *seen((uint16_t) (ptr + i)); }
	name[i] = 0;
	snprintf(a, sizeof(a), "%s/%s", files, name);
	switch (call) {
	case 0x00:
		bad = !waits;
		if (waits) { memcpy(&cpu.mem[cpu.mem[0xf0] | cpu.mem[0xf1] << 8], event, sizeof(event)); }
		gone = !waits;                  /* asking again gives up what came with the last event */
		waits = 0;
		break;
	case 0x04: for (i = 0; i != cpu.mem[0xfd] && !gone; i++) { *seen((uint16_t) (ptr + i)) = event_name[i]; }
		break;
	case 0x08: for (i = 0; i != 3 && !gone; i++) { *seen((uint16_t) (ptr + i)) = (uint8_t) (pieces >> 8 * i); }
		break;
	case 0x0c: break;
	case 0x5c: {
		struct stat what;
		int there = stat(a, &what) == 0;
		for (i = 0; i != 8 && opened[i]; i++) { }
		if (i != 8 && cpu.mem[0xf5] < 2 && !(there && S_ISDIR(what.st_mode))) { opened[i] = fopen(a, &"rb\0wb"[cpu.mem[0xf5] * 3]); }
		answers(i != 8 && opened[i] ? 0x2a : 0x28, 0);
		spoilt += !(i != 8 && opened[i]);
		event[3] = (uint8_t) i;
		break;
	}
	case 0x60:
		i = (int) fread(event_name, 1, cpu.mem[0xf4], opened[cpu.mem[0xf3] & 7]);
		answers(i ? 0x2c : 0x30, cpu.mem[0xf4]);
		event[6] = (uint8_t) i;
		break;
	case 0x64:
		i = (int) fwrite(name, 1, cpu.mem[0xfd], opened[cpu.mem[0xf3] & 7]);
		answers(i ? 0x2e : 0x38, cpu.mem[0xfd]);
		event[6] = (uint8_t) i;
		break;
	case 0x68:
		i = cpu.mem[0xf3] & 7;
		if (opened[i]) { fclose(opened[i]); }
		opened[i] = 0;
		answers(0x32, 0);
		break;
	case 0x78:
		for (i = 0; i != 3 && lists[i]; i++) { }
		lists[i] = opendir(a);
		spoilt += !lists[i];
		snprintf(folder_read[i], sizeof(folder_read[i]), "%s", a);
		answers(lists[i] ? 0x3c : 0x48, 0);
		event[3] = (uint8_t) i;
		break;
	case 0x7c:
		listed = lists[cpu.mem[0xf3] & 3];
		do { e = listed ? readdir(listed) : 0; } while (e && !of_kernel(e));
		if (!e) { answers(0x44, 0); break; }
		strcpy((char*) event_name, e->d_name);
		answers(0x40, (int) strlen(e->d_name));
		{
			struct stat what;               /* like the kernel of November 2025: no word about folders, only how many pieces of 256 bytes, 0 for them and for empty files */
			char b[900];
			snprintf(b, sizeof(b), "%s/%s", folder_read[cpu.mem[0xf3] & 3], e->d_name);
			pieces = e->d_type == DT_DIR || stat(b, &what) ? 0 : (uint32_t) ((what.st_size + 255) / 256);
		}
		break;
	case 0x80:
		i = cpu.mem[0xf3] & 3;
		if (lists[i]) { closedir(lists[i]); }
		lists[i] = 0;
		answers(0x46, 0);
		break;
	case 0x84: answers(mkdir(a, 0777) ? 0x48 : 0x4a, 0); break;
	case 0x88: answers(rmdir(a) ? 0x48 : 0x4c, 0); break;
	case 0xdc:                              /* always the same moment: 1 January 2027, 12:34:56 */
		for (i = 0; i != 8; i++) { *seen((uint16_t) (ptr + i)) = (uint8_t) "\x20\x27\x01\x01\x12\x34\x56"[i]; }
		break;
	}
	cpu.p = (uint8_t) ((cpu.p & ~1) | bad);
}
static void file_hook(int h) {          /* as k_fopen and what follows in farfiles.s */
	char a[600], b[600];
	uint8_t* text = cpu.mem + RT_STRBUF;
	int bad = 0;
	size_t n;
	struct stat what;
	path_of(a, text);
	switch (h) {
	case 6:
		for (h = 0; h != 3 && streams[h]; h++) { }
		streams[h] = fopen(a, cpu.a ? "wb" : "rb");
		bad = !streams[h] || (stat(a, &what) == 0 && S_ISDIR(what.st_mode));         /* (Linux opens folders, too) */
		if (bad && streams[h]) { fclose(streams[h]); streams[h] = 0; }
		STREAM_ = (uint8_t) h;
		break;
	case 7: cpu.a = (uint8_t) fread(text + 1, 1, 240, streams[STREAM_]); break;
	case 8:
		n = cpu.a;
		bad = fwrite(text + 1, 1, n, streams[STREAM_]) != n;
		break;
	case 9:
		fclose(streams[STREAM_]);
		streams[STREAM_] = 0;
		break;
	case 10: bad = remove(a) != 0; break;
	case 11:
		path_of(b, &cpu.far[RT_FARS * 8192 + RT_OLDNAME - 0x2000]);
		bad = rename(b, a) != 0;
		break;
	}
	cpu.p = (uint8_t) ((cpu.p & ~1) | bad);
}
void pascal_files(const char* folder) { files = strdup(folder); }
void pascal_units(const char* folder) { library = strdup(folder); }

/* ---- compile, load, run ---- */
struct result {
	int error, line, mistake_line, mistake_col;     /* of the compiler */
	int run_error, run_io, run_line;                /* 0: ended well; -1: it took too long; -2: it ran wild;  -3: no more keys */
	int size, out_n;
	int mistake_in, far_low, far_pic;
	uint64_t cycles;
	uint16_t main;
};
static u8 run_time[65536], code_made[65536], far_made[64 * 8192];
static int run_time_n;

typedef uint64_t u64;
int pascal_load(const char* path) {
	FILE* f = fopen(path, "rb");
	if (!f) { return 0; }
	run_time_n = (int) fread(run_time, 1, sizeof(run_time), f);
	fclose(f);
	memcpy(tens, run_time + (RT_LOW_END - RT_START) + (RT_TENS - 0x2000), sizeof(tens));
	return 1;
}

int pascal(const char* text, const char* keys, char* out, int most, uint64_t cycles, struct result* r) {
	int n = 0, h, mode;
	memset(r, 0, sizeof(*r));
	memset(&cpu, 0, sizeof(cpu));
	stray = 0;
	r->error = compiled(text, 0, 0, begin_mode);
	mode = far_mode;
	r->line = error_line;
	r->mistake_line = mistake_line;
	r->mistake_col = mistake_col;
	r->mistake_in = mistake_in;
	if (stray) { fprintf(stderr, "code was put where none belongs\n"); abort(); }
	if (r->error) { return 0; }
	if (bare) {                             /* it does not run here: pascal_alone() */
		r->size = here - bare_base;
		memcpy(code_made, &PROGRAM(RT_CODE), (size_t) r->size);
		r->main = code_main;
		r->run_error = -4;
		r->far_low = FAR_TOP;
		memset(far_made, 0, sizeof(far_made));
		return 1;
	}
	r->size = here - RT_CODE;
	memcpy(code_made, &PROGRAM(RT_CODE), (size_t) r->size);
	r->main = code_main;
	h = RT_LOW_END - RT_START;
	memcpy(cpu.mem + RT_START, run_time, (size_t) h);
	memcpy(cpu.far + RT_FARS * 8192, run_time + h, RT_FAR_END - 0x2000);
	h += RT_FAR_END - 0x2000;
	memcpy(cpu.far + RT_G_BLOCK * 8192 + 0x1000, run_time + h, RT_GFX_END - 0x3000);
	h += RT_GFX_END - 0x3000;
	memcpy(cpu.far + RT_L_BLOCK * 8192 + 0x1700, run_time + h, RT_LONG_END - 0x3700);
	h += RT_LONG_END - 0x3700;
	memcpy(cpu.far + RT_H_BLOCK * 8192, run_time + h, (size_t) (run_time_n - h));
	cpu.mem[0xd6a7] = (u8) (large ? 0x91 : 0x11);
	cpu.banks = 1;
	for (h = 0; h < 5; h++) { cpu.mem[9 + h] = (uint8_t) (RT_RUNS_IN + h); }
#define PUT(a, v) (cpu.mem[a] = (u8) (v), cpu.mem[(a) + 1] = (u8) ((v) >> 8))
	PUT(RT_MAIN, code_main);
	PUT(RT_CODEEND, here);
	PUT(RT_DATA, data_top);
	PUT(RT_TOP, mode ? 0xa000 : 0xc000);
	cpu.mem[RT_FAR_LOW] = far_low;
	cpu.mem[RT_FAR_PIC] = far_pic;
	r->far_low = far_low;
	r->far_pic = far_pic;
	memcpy(far_made, cpu.far, sizeof(far_made));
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
	cpu.hook[RT_P_START] = 4;
	cpu.hook[RT_P_INSLINE] = 4;
	cpu.hook[RT_P_DELLINE] = 4;
	cpu.hook[RT_P_FOPEN] = 6;
	cpu.hook[RT_P_FREAD] = 7;
	cpu.hook[RT_P_FWRITE] = 8;
	cpu.hook[RT_P_FCLOSE] = 9;
	cpu.hook[RT_P_FDELETE] = 10;
	cpu.hook[RT_P_FRENAME] = 11;
	for (h = 0; h != 0x100; h += 4) { cpu.hook[0xff00 + h] = (uint8_t) (64 + h / 4); }
	cpu.mem[0xf0] = (uint8_t) RT_K_EVENT;
	cpu.mem[0xf1] = (uint8_t) (RT_K_EVENT >> 8);
	waits = 0;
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
		} else if (h >= 64) { kernel_hook((h - 64) * 4); } else if (h > 5) { file_hook(h); }
		cpu.pc = (uint16_t) (cpu.mem[0x100 + (uint8_t) (cpu.s + 1)] + cpu.mem[0x100 + (uint8_t) (cpu.s + 2)] * 256 + 1);
		cpu.s = (uint8_t) (cpu.s + 2);
	}
	r->out_n = n;
	r->cycles = cpu.cycles;
	if (r->run_error > 0) {                 /* where? */
		h = cpu.mem[RT_ERROR_AT] + cpu.mem[RT_ERROR_AT + 1] * 256;
		if (compiled(text, (u16) h, cpu.mem[RT_ERROR_BLOCK], mode) == 255) {
			r->run_line = error_line;
			r->mistake_in = mistake_in;
		}
	}
	return 1;
}
/* A program without the run-time, in a machine that has nothing else: until it stops (halt), for so many cycles.  0: it took too long;  1: it stopped;  -1: it ran wild */
int pascal_alone(u64 cycles, u8* memory) {
	int h;
	memset(&cpu, 0, sizeof(cpu));
	memset(cpu.mem, 0xaa, sizeof(cpu.mem));
	memcpy(cpu.mem + bare_base, code_made, (size_t) (here - bare_base));
	for (h = 0; h != 3; h++) {
		cpu.mem[0xfffa + 2 * h] = (u8) bare_vector[h];
		cpu.mem[0xfffb + 2 * h] = (u8) (bare_vector[h] >> 8);
	}
	cpu.pc = bare_vector[1];
	cpu.hook[bare_halt()] = 1;
	h = sim_run(&cpu, cycles);
	memcpy(memory, cpu.mem, sizeof(cpu.mem));
	return h;
}
int pascal_place(const char* text, int place) {       /* the line of the program that the place belongs to */
	return compiled(text, (u16) place, 0, 0) == 255 ? error_line : 0;
}
const uint8_t* pascal_memory(void) { return cpu.far; }
void pascal_far(u8* to, int block) { memcpy(to, far_made + block * 8192, 8192); }
void pascal_code(u8* to, int n) { memcpy(to, code_made, (size_t) n); }   /* as it was compiled, before it ran */

#ifndef LIBRARY
extern const u8 words[];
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
	{
		char* s = strrchr(argv[1 + size], '/');
		if (s) { files = strndup(argv[1 + size], (size_t) (s - argv[1 + size])); }
	}
	{
		size_t n = 2 * strlen(path) + 80;
		char* s = malloc(n);
		snprintf(s, n, "%.*s../machines/" MACHINE "/units:%.*s../units", i, path, i, path);
		library = s;
	}
	if (!pascal_load(path)) { fprintf(stderr, "no %s\n", path); return 2; }
	if (argc > 2 + size) { keys = argv[2 + size]; }
	else if (!size) { typed[fread(typed, 1, sizeof(typed) - 1, stdin)] = 0; keys = typed; }
	pascal(whole(argv[1 + size]), keys, out, sizeof(out), 20000000000ull, &r);
	if (r.error && r.mistake_in) { printf("In %.*s, line %d:\n", include_name[0], include_name + 1, r.mistake_in); }
	if (r.error) { printf("Error %d, line %d (look at line %d, letter %d)\n", r.error, r.line, r.mistake_line, r.mistake_col + 1); return 1; }
	if (size) {
		printf("%d bytes, main at $%04X, %llu cycles", r.size, r.main, (unsigned long long) r.cycles);
		if (far_mode) { printf("; and %d blocks of units", FAR_TOP - r.far_low + r.far_pic); }
		printf("\n");
		return 0;
	}
	for (i = 0; i < r.out_n; i++) { if (out[i] != 13) { putchar(out[i]); } }
	if (r.run_error) { printf("\n%s %02X, line %d\n", r.run_io ? "I/O error" : "Run-time error", r.run_error & 255, r.run_line); if (r.mistake_in) { printf("which is line %d of %.*s\n", r.mistake_in, include_name[0], include_name + 1); } }
	return r.run_error != 0;
}
#endif
