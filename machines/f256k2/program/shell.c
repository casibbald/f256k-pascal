/* Pascal for the Foenix F256K2: the part that one sees.  Shows the programs on the card, reads the chosen one, has it compiled and run, and
 * says what is wrong with it.  Started with the path of a program behind its own, it runs that one and leaves again. */
#define WITHOUT_GRAPHICS                /* the library would set these up as other programs like them */
#define WITHOUT_TEXT
#define WITHOUT_BITMAP
#define WITHOUT_TILE
#define WITHOUT_SPRITE
#define WITHOUT_FILE
#define WITHOUT_RANDOM
#define WITHOUT_MATH
#define WITHOUT_DMA
#define WITHOUT_PLATFORM
#define WITHOUT_GENERAL
#define WITHOUT_TIMER0
#define WITHOUT_RTC
#define WITHOUT_MIDIIN
#define WITHOUT_MIDI
#define WITHOUT_FILEPICKER
#define WITHOUT_DISPATCH
#define WITHOUT_UART
#define WITHOUT_LEDS
#define WITHOUT_LCD
#define WITHOUT_PADS
#define WITHOUT_MOUSE
#define WITHOUT_OPL3
#define WITHOUT_SID
#define WITHOUT_PSG
#define WITHOUT_MIDIPLAY
#define WITHOUT_VS1053B
#define WITHOUT_VGMPLAY
#include "f256lib.h"

#pragma region(main, 0x2000, 0xa000, , , {code, data, bss, heap, stack})
#pragma heapsize(0)
#pragma stacksize(400)

#include "share.h"
#include "messages.h"

typedef unsigned char u8;
typedef unsigned int u16;

/* ---- the screen: 80 x 30 letters; the outer ones stay empty, for televisions hide them ---- */
#define LEFT            2
#define TOP             1
#define WIDTH           76
#define BOTTOM          28
#define WHITE           0x10            /* on the ground */
#define YELLOW          0x20
#define GREY            0x30
#define RED             0x40
#define MARKED          0x05            /* dark on light */

static void put(u8 x, u8 y, char c, u8 colour) {
	u16 at = 0xc000u + (u16) y * 80 + x;
	POKE_MEMMAP(MMU_IO_CTRL, MMU_IO_TEXT);
	POKE(at, c);
	POKE_MEMMAP(MMU_IO_CTRL, MMU_IO_COLOR);
	POKE(at, colour);
	POKE_MEMMAP(MMU_IO_CTRL, MMU_IO_PAGE_0);
}
static u8 say(u8 x, u8 y, const char* s, u8 colour) {   /* the column behind it */
	while (*s && x < LEFT + WIDTH) {
		put(x, y, *s, colour);
		s++;
		x++;
	}
	return x;
}
static u8 say_number(u8 x, u8 y, u16 n, u8 colour) {
	char s[6];
	u8 i = 5;
	s[5] = 0;
	do {
		i--;
		s[i] = '0' + (u8) (n % 10);
		n /= 10;
	} while (n);
	return say(x, y, s + i, colour);
}
static void clear_line(u8 y, u8 colour) {
	u8 x;
	for (x = 0; x != 80; x++) { put(x, y, ' ', colour); }
}
static void clear(void) {
	u16 i;
	POKE_MEMMAP(MMU_IO_CTRL, MMU_IO_TEXT);
	for (i = 0xc000; i != 0xd2c0; i++) { POKE(i, ' '); }
	POKE_MEMMAP(MMU_IO_CTRL, MMU_IO_COLOR);
	for (i = 0xc000; i != 0xd2c0; i++) { POKE(i, WHITE); }
	POKE_MEMMAP(MMU_IO_CTRL, MMU_IO_PAGE_0);
}
static const u8 colours[6][3] = {       /* blue, green, red: ground, white, yellow, grey, red, light */
	{ 0x50, 0x20, 0x10 }, { 0xff, 0xff, 0xff }, { 0x40, 0xe0, 0xff }, { 0xd0, 0xb8, 0xa8 }, { 0x70, 0x90, 0xff }, { 0xe8, 0xe0, 0xd0 }
};
static void screen_start(void) {
	u8 i;
	u16 at;
	POKE_MEMMAP(MMU_IO_CTRL, MMU_IO_PAGE_0);
	for (at = 0xd900u; at != 0xdb00u; at += 8) { POKE(at, 0); }     /* no sprites, no picture */
	POKE(VKY_BM0_CTRL, 0);
	POKE(VKY_MSTR_CTRL_0, VKY_TEXT);
	POKE(VKY_MSTR_CTRL_1, VKY_DBL_Y);
	POKE(VKY_BRDR_CTRL, 0);
	POKE(VKY_CRSR_CTRL, 0);
	POKE(VKY_BKG_COL_B, colours[0][0]);
	POKE(VKY_BKG_COL_G, colours[0][1]);
	POKE(VKY_BKG_COL_R, colours[0][2]);
	for (i = 0; i != 6; i++) {
		for (at = VKY_TXT_FGLUT + i * 4; at < 0xd880u; at += 0x40) {
			POKE(at, colours[i][0]);
			POKE(at + 1, colours[i][1]);
			POKE(at + 2, colours[i][2]);
		}
	}
	clear();
}

/* ---- keys ---- */
#define K_UP            1
#define K_DOWN          2
#define K_ENTER         13
#define K_STOP          3
static u8 key_event(void) {             /* 0, or the key that went down */
	u8 ascii;
	if (kernelEventData.type != (u8) kernelEvent(key.PRESSED)) { return 0; }
	ascii = kernelEventData.u.key.ascii;
	switch (ascii) {
	case 0x10: return K_UP;
	case 0x0e: return K_DOWN;
	case 27: return K_STOP;
	}
	return ascii;
}
static u8 key(void) {
	u8 k;
	for (;;) {
		kernelNextEvent();
		if (kernelError) {
			kernelCall(Yield);
			continue;
		}
		k = key_event();
		if (k) { return k; }
	}
}
static void leave(void) {               /* to what the K2 starts with: Forge, or BASIC */
	u8 from = (u8) kernelGetTimerAbsolute(TIMER_FRAMES);
	do {                                    /* the key must be up, or what starts next gets it too */
		kernelNextEvent();
	} while (kernelEventData.type != (u8) kernelEvent(key.RELEASED) && (u8) ((u8) kernelGetTimerAbsolute(TIMER_FRAMES) - from) < 240);
	__asm volatile { sei }
	POKE_MEMMAP(MMU_IO_CTRL, MMU_IO_PAGE_0);
	POKE(VKY_MSTR_CTRL_1, 0);
	POKE_MEMMAP(MMU_MEM_CTRL, 0xb3);
	POKE_MEMMAP(MMU_MEM_BANK_7, 0x7f);
	__asm volatile { jmp ($fffc) }
}

/* ---- the card ---- */
#define PATH_MOST       100
static char path[PATH_MOST + 4];
static u8 stream;
static volatile u8 bytes[256];

static u8 length_of(const char* s) {
	u8 n = 0;
	while (s[n]) { n++; }
	return n;
}
static u8 card_event(u8 first, u8 last) {
	for (;;) {
		kernelNextEvent();
		if (kernelError) {
			kernelCall(Yield);
		} else if (kernelEventData.type >= first && kernelEventData.type <= last) {
			return kernelEventData.type;
		}
	}
}
#define FILE_EVENT      card_event((u8) kernelEvent(file.NOT_FOUND), (u8) kernelEvent(file.ERROR))
#define FOLDER_EVENT    card_event((u8) kernelEvent(directory.OPENED), (u8) kernelEvent(directory.DELETED))

static u8 open_file(void) {             /* path[] */
	u8 type;
	kernelArgs->u.common.buf = (const uint8_t*) path;
	kernelArgs->u.common.buflen = length_of(path);
	kernelArgs->u.file.open.drive = 0;
	kernelArgs->u.file.open.mode = 0;
	stream = kernelCall(File.Open);
	if (kernelError) { return 0; }
	do {                                    /* (the loader's own file may still be closing) */
		type = FILE_EVENT;
	} while (type != (u8) kernelEvent(file.OPENED) && type != (u8) kernelEvent(file.NOT_FOUND) && type != (u8) kernelEvent(file.ERROR));
	return type == (u8) kernelEvent(file.OPENED);
}
static u8 read_some(void) {             /* into bytes[]; 0: that was all */
	u8 n;
	kernelArgs->u.file.read.stream = stream;
	kernelArgs->u.file.read.buflen = 250;
	kernelCall(File.Read);
	if (kernelError) { return 0; }
	if (FILE_EVENT != (u8) kernelEvent(file.DATA)) { return 0; }
	n = kernelEventData.u.file.u.data.delivered;
	if (!n) { return 0; }
	kernelArgs->u.common.buf = (const uint8_t*) bytes;
	kernelArgs->u.common.buflen = n;
	kernelCall(ReadData);
	return n;
}
static void close_file(void) {
	u8 type;
	kernelArgs->u.file.close.stream = stream;
	kernelCall(File.Close);
	if (kernelError) { return; }
	do {
		type = FILE_EVENT;
	} while (type != (u8) kernelEvent(file.CLOSED) && type != (u8) kernelEvent(file.ERROR));
}
/* the program's text, to SOURCE_BLOCK and what follows.  0: it is there;  1: no such file;  2: it is too long */
static u8 load(void) {
	u8 n, i, block = SOURCE_BLOCK, full = 0;
	u16 to = 0xa000;
	if (!open_file()) { return 1; }
	POKE_MEMMAP(SLOT_A000, block);
	for (;;) {
		n = read_some();
		if (!n) { break; }
		for (i = 0; i != n; i++) {
			if (full) { break; }
			POKE(to, bytes[i]);
			to++;
			if (to == 0xc000u) {
				to = 0xa000;
				block++;
				if (block == SOURCE_BLOCK + 8) { full = 1; } else { POKE_MEMMAP(SLOT_A000, block); }
			}
		}
	}
	POKE(to, 0);
	POKE_MEMMAP(SLOT_A000, 5);
	close_file();
	return full ? 2 : 0;
}

/* ---- the programs that are there ---- */
#define MOST_NAMES      120
#define NAME_ROOM       34
static char names[MOST_NAMES][NAME_ROOM];
static u8 where[MOST_NAMES];            /* in which of the folders */
static u8 name_n;
#define FOLDERS         3
static const char* const folders[FOLDERS] = { "Projects/", "Applications/Programming/Pascal/Examples/", "Applications/Programming/Pascal/" };

static void copy_path(const char* a, const char* b) {
	u8 n = 0;
	while (*a && n < PATH_MOST) { path[n] = *a; n++; a++; }
	while (*b && n < PATH_MOST) { path[n] = *b; n++; b++; }
	path[n] = 0;
}
static u8 is_pascal(volatile u8* s, u8 n) {
	if (n < 5 || n >= NAME_ROOM) { return 0; }
	if (s[0] == '.') { return 0; }
	return s[n - 4] == '.' && (s[n - 3] | 32) == 'p' && (s[n - 2] | 32) == 'a' && (s[n - 1] | 32) == 's';
}
static void add_name(u8 folder, u8 n) {         /* in the order of the alphabet, within its folder */
	u8 i, at = name_n, k;
	char a, b;
	while (at) {
		if (where[at - 1] != folder) { break; }
		k = 0;
		for (;;) {
			a = names[at - 1][k];
			b = k < n ? (char) bytes[k] : 0;
			if (a >= 'A' && a <= 'Z') { a += 32; }
			if (b >= 'A' && b <= 'Z') { b += 32; }
			if (a != b || !a) { break; }
			k++;
		}
		if (a <= b) { break; }
		for (i = 0; i != NAME_ROOM; i++) { names[at][i] = names[at - 1][i]; }
		where[at] = where[at - 1];
		at--;
	}
	for (i = 0; i != n; i++) { names[at][i] = (char) bytes[i]; }
	names[at][n] = 0;
	where[at] = folder;
	name_n++;
}
static void look_in(u8 folder) {
	u8 type, n;
	copy_path(folders[folder], "");
	path[length_of(path) - 1] = 0;          /* (without the last stroke) */
	kernelArgs->u.directory.open.drive = 0;
	kernelArgs->u.common.buf = (const uint8_t*) path;
	kernelArgs->u.common.buflen = length_of(path);
	stream = kernelCall(Directory.Open);
	if (kernelError) { return; }
	if (FOLDER_EVENT != (u8) kernelEvent(directory.OPENED)) { return; }
	for (;;) {
		kernelArgs->u.directory.read.stream = stream;
		kernelCall(Directory.Read);
		if (kernelError) { break; }
		type = FOLDER_EVENT;
		if (type == (u8) kernelEvent(directory.FILE)) {
			n = kernelEventData.u.directory.u.file.len;
			kernelArgs->u.common.buf = (const uint8_t*) bytes;
			kernelArgs->u.common.buflen = n;
			kernelCall(ReadData);
			if (is_pascal(bytes, n) && name_n != MOST_NAMES) { add_name(folder, n); }
		} else if (type != (u8) kernelEvent(directory.VOLUME) && type != (u8) kernelEvent(directory.FREE)) { break; }
	}
	kernelArgs->u.directory.close.stream = stream;
	kernelCall(Directory.Close);
	if (!kernelError) {
		do {
			type = FOLDER_EVENT;
		} while (type != (u8) kernelEvent(directory.CLOSED) && type != (u8) kernelEvent(directory.ERROR));
	}
}

#define LIST_TOP        4
#define LIST_ROWS       22
static u8 chosen, first;
static void show_name(u8 i) {
	u8 y = LIST_TOP + i - first, x, colour = i == chosen ? MARKED : WHITE;
	if (i < first || i >= first + LIST_ROWS) { return; }
	for (x = LEFT; x != LEFT + 40; x++) { put(x, y, ' ', colour); }
	say(LEFT + 1, y, names[i], colour);
	if (!where[i]) { say(LEFT + 42, y, "yours", GREY); } else { say(LEFT + 42, y, "     ", GREY); }
}
static u8 choose(void) {                /* 0: leave */
	u8 i, k, old;
	clear();
	say(LEFT, TOP, "Pascal", YELLOW);
	say(LEFT + 9, TOP, "Which program shall run?", WHITE);
	if (!name_n) {
		say(LEFT, LIST_TOP, "There are no programs in Projects or in Applications/Programming/Pascal.", WHITE);
	}
	say(LEFT, BOTTOM - 1, "Up, down: choose     RETURN: run     RUN/STOP: leave, or stop a program", GREY);
	for (i = first; i != name_n && i < first + LIST_ROWS; i++) { show_name(i); }
	for (;;) {
		k = key();
		if (k == K_STOP) { return 0; }
		if (!name_n) { continue; }
		if (k == K_ENTER) { return 1; }
		old = chosen;
		if (k == K_UP && chosen) { chosen--; }
		if (k == K_DOWN && chosen + 1 < name_n) { chosen++; }
		if (chosen < first) {
			first = chosen;
			old = 255;
		} else if (chosen >= first + LIST_ROWS) {
			first = chosen - LIST_ROWS + 1;
			old = 255;
		}
		if (old == 255) {
			for (i = first; i != name_n && i < first + LIST_ROWS; i++) { show_name(i); }
		} else if (old != chosen) {
			show_name(old);
			show_name(chosen);
		}
	}
}

/* ---- compiling, running, and what goes wrong ---- */
static __noinline void go_compile(void) { __asm volatile { jsr RT_K_COMPILE } }
static __noinline void go_run(void) { __asm volatile { jsr RT_K_RUN } }
static void compile_it(u16 stop) {
	PAR16(P_STOP) = stop;
	go_compile();
}

/* line n of the text, at y; the letter number column gets a mark */
static void show_source(u16 n, u8 y, u8 column, u8 mark) {
	u16 at = 0xa000;
	u8 block = SOURCE_BLOCK, c, i = 0, x = LEFT, skip = 0;
	n--;
	if (mark && column > 60) { skip = column - 60; }
	for (;;) {
		POKE_MEMMAP(SLOT_A000, block);
		c = PEEK(at);
		POKE_MEMMAP(SLOT_A000, 5);
		if (!c) { break; }
		at++;
		if (at == 0xc000u) {
			at = 0xa000;
			block++;
		}
		if (c == 10) {
			if (!n) { break; }
			n--;
		} else if (!n && c >= ' ') {
			if (i >= skip && x < LEFT + WIDTH) {
				put(x, y, c, WHITE);
				x++;
			}
			i++;
		}
	}
	if (mark) { put(LEFT + column - skip, y + 1, '^', YELLOW); }
}

static const char* sentence(const u8* list, u8 n) {
	const char* p = (const char*) list;
	for (;;) {
		if (!*p) { return p + 1; }              /* the last one is for all others */
		if ((u8) *p == n) { return p + 1; }
		p++;
		while (*p) { p++; }
		p++;
	}
}

static u8 say_inside(u8 y, u8 colour) { /* which other file it is in, and its line there */
	u8 x = say(LEFT, y, "In ", colour), i;
	for (i = 0; i != PEEK(RT_STRBUF); i++) {
		put(x, y, PEEK(RT_STRBUF + 1 + i), colour);
		x++;
	}
	x = say(x, y, ", line ", colour);
	return say_number(x, y, PAR16(P_IN), colour);
}

static void show_mistake(void) {
	u16 line = PAR16(P_LINE);
	u8 x;
	clear();
	x = say(LEFT, TOP, "Something is wrong in line ", YELLOW);
	say_number(x, TOP, line, YELLOW);
	if (line > 1) { show_source(line - 1, TOP + 3, 0, 0); }
	show_source(line, TOP + 4, PAR8(P_COLUMN), 1);
	if (PAR16(P_IN)) { say_inside(TOP + 6, YELLOW); }        /* in a file that this line asks for */
	say(LEFT, TOP + 7, sentence(mistakes, PAR8(P_ERROR)), WHITE);
	x = say(LEFT, TOP + 9, "(Turbo Pascal's error ", GREY);
	x = say_number(x, TOP + 9, PAR8(P_ERROR), GREY);
	say(x, TOP + 9, ")", GREY);
	say(LEFT, BOTTOM - 1, "Any key: back", GREY);
}

static void set_folder(void) {          /* the program finds its files beside itself; RT_FOLDER lies in a block of its own */
	u8 n = length_of(path), i = 0;
	while (n && path[n - 1] != '/') { n--; }
	if (n > 65) { n = 0; }
	POKE_MEMMAP(SLOT_A000, RT_FARS);
	POKE(RT_FOLDER + 0x8000u, n);
	while (i != n) {
		POKE(RT_FOLDER + 0x8001u + i, path[i]);
		i++;
	}
	POKE_MEMMAP(SLOT_A000, 5);
}

static void run_it(void) {
	u8 e, x, i, mode;
	u16 line;

	clear();
	x = say(LEFT, TOP, "Reading ", GREY);
	say(x, TOP, path, GREY);
	e = load();
	if (e) {
		say(LEFT, TOP + 2, e == 1 ? "It is not on the card." : "It is too long: 64 KB at most.", RED);
		say(LEFT, BOTTOM - 1, "Any key: back", GREY);
		key();
		return;
	}
	set_folder();
	say(LEFT, TOP + 1, "Compiling", GREY);
	compile_it(0);
	if (PAR8(P_ERROR)) {
		show_mistake();
		key();
		return;
	}
	for (i = 0; i != 2; i++) {
		POKE(RT_MAIN + i, PAR8(P_MAIN + i));
		POKE(RT_CODEEND + i, PAR8(P_END + i));
		POKE(RT_DATA + i, PAR8(P_DATA + i));
	}
	mode = PAR8(P_MODE);
	POKEW(RT_TOP, mode ? 0xa000u : 0xc000u);
	POKE(RT_FAR_LOW, PAR8(P_FARLOW));
	POKE(RT_FAR_PIC, PAR8(P_FARPIC));
	POKE(RT_K_COLUMN, 0);
	POKE(RT_K_ROW, 0);
	clear();
	go_run();
	kernelReset();                          /* (the kernel's answers come here again) */
	POKE(VKY_CRSR_CTRL, 0);
	e = PEEK(RT_ERROR_CODE);               /* (the screen still has the program's 16 colours) */
	if (e == 0xc0) { x = say(LEFT, BOTTOM, "Stopped.  ", 0xe0); }
	else if (!e) { x = say(LEFT, BOTTOM, "The program has ended.  ", 0x70); }
	else {
		line = PEEKW(RT_ERROR_AT);
		PAR8(P_MODE) = mode;
		PAR8(P_STOPIN) = PEEK(RT_ERROR_BLOCK);
		compile_it(line);
		clear_line(BOTTOM, 0xf0);
		if (PAR16(P_IN)) {
			x = say_inside(BOTTOM, 0xc0);
		} else {
			x = say(LEFT, BOTTOM, "Line ", 0xc0);
			x = say_number(x, BOTTOM, PAR16(P_FOUND), 0xc0);
		}
		x = say(x, BOTTOM, ": ", 0xc0);
		x = say(x, BOTTOM, sentence(PEEK(RT_ERROR_IO) ? troubles : accidents, e), 0xc0);
		x += 2;
	}
	say(x, BOTTOM, "Any key: back", 0x70);
	key();
	screen_start();
}

static u8 told(int argc, char* argv[]) {        /* the program that this one is to run: behind its own name */
	u8 i = 0, c;
	const char* p;
	if (argc < 2 || argc > 15) { return 0; }
	p = argv[1];
	if (*p == '/') { p++; }
	for (;;) {
		c = (u8) p[i];
		if (!c) { break; }
		if (c < ' ' || c > '~' || i == PATH_MOST) { return 0; }
		path[i] = (char) c;
		i++;
	}
	path[i] = 0;
	return i > 4;
}

int main(int argc, char* argv[]) {
	u8 i, one;
	one = told(argc, argv);
	screen_start();
	if (one) {
		run_it();
		leave();
	}
	for (i = 0; i != FOLDERS; i++) { look_in(i); }
	while (choose()) {
		copy_path(folders[where[chosen]], names[chosen]);
		run_it();
	}
	leave();
	return 0;
}
