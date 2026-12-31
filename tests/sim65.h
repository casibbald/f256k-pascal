/* A simulated 65C02 with the K2's multiplier, for the tests.  Counts the clock cycles as the real one does. */
#ifndef SIM65_H
#define SIM65_H
#include <stdint.h>
typedef struct {
	uint8_t mem[65536];
	uint16_t pc;
	uint8_t a, x, y, s, p;
	uint64_t cycles;
	uint8_t hook[65536];                    /* where to stop */
	int bad;                                /* it met something that is no instruction */
	int banks;                              /* 1: $2000 to $BFFF are blocks of far[], as $0009 to $000D say; else it is all in mem[] */
	uint8_t low;                            /* the deepest that the stack has been */
	uint8_t far[256 * 8192];                /* all 2 MB;  the program's blocks reach the first quarter, the DMA all of it */
} sim65;
void sim_step(sim65* m);
int sim_run(sim65* m, uint64_t most);           /* until a hook (its number), or 0 when it takes too long, or -1 */
#endif
