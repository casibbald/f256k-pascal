#ifndef EXPR_H
#define EXPR_H
#include "gen.h"
void expr(void);
void variable(struct sym* s);           /* the variable that starts_here with s, whose name is read already: E */
struct sym* known(void);                /* the name in hand, also of a field of a record in a with; 0 and mistake 41: there is none */
extern u8 read_only, open_lev, withs_fixed[];
extern u16 open_at;
u8 open_array(u8 t);
void open_high(void);                   /* the highest index of the open array read last: E */
extern u8 called, self_t, self_lev;
extern struct sym* self_method;
extern u8 fresh;                        /* calls.c, given_back */
extern u8 starts_here;                       /* a statement begins with this factor, so it may be a method that gives nothing back */
void factor(void);
extern u8 direct;                       /* the next call is not to look which method the object has: class.c */
u8 is_class(u8 t);
u8 hi_of(u8 t);                         /* the lower half of a type's hi, and so on */
u8 lo_of(u8 t);
u16 table_of(u8 t);                     /* of a class: where its table is */
struct sym* find_member(u8 owner);      /* also of those from which it descends */
void no_arguments(void);                /* perhaps empty brackets */
void call_known(struct sym* s);         /* the same, or a method whose record is not named */
void call(struct sym* s);               /* a procedure or function of the program; its name is read already */
void function(u8 which);                /* a built-in one */
void condition(void);
void whole(u8 n);                       /* an expression that must be a whole number, else mistake n */
void conform(u8 t);                     /* E is wanted as a t */
void value_for(u8 t);                   /* an expression that is wanted as a t */
u8 a_heading(u8 t);                     /* a type such as procedure(x: integer): a pointer whose lo is 1 (calls.c) */
u8 gives_back(u8 t);                    /* and what a function of that type gives back, 0: it is a procedure */
void call_or_not(void);
u8 pointers_fit(u8 t);                  /* E, a pointer, as a t */
void structured(u8 t);                  /* a variable of just this type; its address */
u8 constant(void);                      /* its type; the value in tval, treal or tstr */
void rest_of_text(void);                /* an expression that starts_here with the string in tstr, behind which the next word is read already */
void expr_begin(void);
/* pieces that the built-in ones use too */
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
void convert(u8 t, u8 cast);            /* E, a number, to the kind of t.  cast: it was asked for, so what is behind the point may go */
void constant_to(u8 c, u8 t);           /* the constant in c_lo, c_hi or c_real, which is a c, becomes a t */
extern u16 c_lo, c_hi;
extern u8 c_real[];
void wide(u8 op, struct opnd* l);       /* l op E, or a comparison, if both are numbers and not both of two bytes and whole */
void negative(void);
u8 of_wide(u8 which);
void inc_wide(u8 down);
struct wide_for { struct opnd v, h; u16 none, top; u8 down; };
void for_wide(struct wide_for* w);
void end_wide(struct wide_for* w);
u8 write_wide(void);
void read_wide(struct opnd* v);
void val_wide(u8 tmp);
void limit(u8 t, u8 high);
void compare_whole(u8 op, struct opnd* l);
void by_order(u8 op);
u8 counted(u8 t);                       /* an ansistring, or an array that can grow: the number of a piece of the large heap */
u8 whole_thing(u8 t);                   /* an array or a record */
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
