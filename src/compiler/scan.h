/* What scan.c and rare.c share. */
#ifndef SCAN_H
#define SCAN_H
#include "names.h"
#include "rare.h"
extern char lin[];
extern u8 at, before_col, word_col, ended;
extern u16 before_line, word_line;
u8 letter(char c);
u8 next_line(void);
extern u8 in_star;                       /* the remark in hand begins with (* */
char upper(char c);
void name_more(u8 n);
u8 another(void);
extern u16 pool_n, pool_top, rows[];
extern u8 known_n;
#endif
