#ifndef EXPR_H
#define EXPR_H
#include "gen.h"
void expr(void);
void variable(struct sym* s);           /* the variable that begins with s, whose name is read already: E */
struct sym* known(void);                /* the name in hand, also of a field of a record in a with; 0 and mistake 41: there is none */
extern u8 read_only, open_lev, withs_fixed[];
extern u16 open_at;
u8 open_array(u8 t);
void open_high(void);                   /* the highest index of the open array read last: E */
void call(struct sym* s);               /* a procedure or function of the program; its name is read already */
void function(u8 which);                /* a built-in one */
void condition(void);
void whole(u8 n);                       /* an expression that must be a whole number, else mistake n */
void conform(u8 t);                     /* E is wanted as a t */
void structured(u8 t);                  /* a variable of just this type; its address */
u8 constant(void);                      /* its type; the value in tval, treal or tstr */
void whole_to_real(i16 v, u8 wide);     /* into treal;  wide: v is without a sign */
void rest_of_text(void);                /* an expression that begins with the string in tstr, behind which the next word is read already */
void expr_begin(void);
/* pieces that the built-in ones use too */
u8 plain(u8 t);                         /* does it fit into AX? */
u8 letters(u8 t);                       /* a string, or what can pass for one */
void real_constant(u8* v);
extern const u8 pi_bytes[];
void first_string(void);                /* E, a string for what comes behind it: onto the stack */
void one_more(void);                    /* E behind that */
void target(struct opnd* l);            /* E is a variable: remember where; a computed address waits on the stack */
struct sym* a_variable(u8 n);           /* reads one: E;  mistake n if it is something else */
void again(struct opnd* v);             /* a variable once more, whose address was put into a hidden one if it had to be computed */
void keep_address(struct opnd* v);
extern u8 ready;                        /* the first piece of the next expression is read already, it is E */
void numbers(u8 what, u8 n);            /* n whole numbers with commas between, for something in far.s or gfx.s */
#define MOST_WITH 9
extern struct opnd withs[];
extern u8 with_n;
void apply(u8 op);                      /* E op the expression that comes now; op: T_PLUS to T_SLASH */
extern struct sym* in_function;         /* whose body is being read, 0: none.  Its result is what Result means */
void whole_op(u8 op, struct opnd* l);
void real_both(struct opnd* l);         /* the left one on the program's stack, the right one in hand */
void one_bit(u8 right);
void is_true(u8 branch);
u8 set_base(void);
extern u8 unsigned_;
void one_unsigned(struct opnd* l);
#endif
