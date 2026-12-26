#ifndef EXPR_H
#define EXPR_H
#include "gen.h"
void expr(void);
void variable(struct sym* s);           /* the variable that begins with s, whose name is read already: E */
struct sym* known(void);                /* the name in hand, also of a field of a record in a with; 0 and mistake 41: there is none */
void call(struct sym* s);               /* a procedure or function of the program; its name is read already */
void function(u8 which);                /* a built-in one */
void condition(void);
void whole(u8 n);                       /* an expression that must be a whole number, else mistake n */
void conform(u8 t);                     /* E is wanted as a t */
void structured(u8 t);                  /* a variable of just this type; its address */
u8 constant(void);                      /* its type; the value in tval, treal or tstr */
void whole_to_real(i16 v);              /* into treal */
void rest_of_text(void);                /* an expression that begins with the string in tstr, behind which the next word is read already */
void expr_begin(void);
#define MOST_WITH 9
extern struct opnd withs[];
extern u8 with_n;
#endif
