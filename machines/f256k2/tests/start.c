/* Starts Pascal with a program to run, as Forge starts programs: for machines/f256k2/tests/k2.sh ("/- /p/s.pgz"). */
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

#pragma region(main, 0x2000, 0x3000, , , {code, data, bss, heap, stack})
#pragma heapsize(0)
#pragma stacksize(100)
#define LIST            0x0102          /* what the next program is told: at the bottom of the stack's page, as Forge does */
static uint16_t at;
static uint16_t put(const char* s) {
	uint16_t from = at;
	do { POKE(at, *s); at++; } while (*s++);
	return from;
}
int main(int argc, char* argv[]) {
	at = 0x0100;
	POKEW(LIST, put("-"));
	at = 0x010a;
	POKEW(LIST + 2, put("Applications/Programming/Pascal/pascal.pgz"));
	POKEW(LIST + 4, put("/Applications/Programming/Pascal/Examples/bubble.pas"));
	POKEW(LIST + 6, 0);
	kernelArgs->u.common.ext = (const uint8_t*) LIST;
	kernelArgs->u.common.extlen = 6;
	kernelArgs->u.common.buf = (const uint8_t*) "-";
	kernelArgs->u.common.buflen = 1;
	kernelCall(RunNamed);
	return 0;
}
