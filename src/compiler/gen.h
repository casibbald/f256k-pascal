#ifndef GEN_H
#define GEN_H
#include "names.h"
#include "run.h"                        /* where everything in the run-time is */
u8 counted(u8 t);
#if RT_LOW_END > 0x2000 || RT_FAR_END > 0x4000 || RT_GFX_END > 0x4000 || RT_LONG_END > 0x4000 || RT_HEAP_END > 0x4000
#error the run-time is too long
#endif

void b1(u8 a);
void b2(u8 a, u8 b);
void b3(u8 op, u16 w);
void w2(u16 w);
void jsr(u16 to);
void patch(u16 at, u16 to);             /* the address at at */
u16 label(void);                        /* here: and one may come here from elsewhere, or memory was changed; so nothing is known about what is where */
u16 jump(u8 when);                      /* a jump whose goal is not known yet; when: the branch on which it is made, 0: always.  For land() */
#ifdef PARTS
#define rt(to) (to)
#define rt_not(to)
#define lacks()
#define jump_long jump
#define land patch
#define ldy(n) b2(0xa0, n)
#define INY b1(0xc8)
#define DEY b1(0x88)
#define chained patch
#else
u16 jump_long(u8 always);                   /* the same, always; for patch(), as it is an address everywhere */
#define TIGHT_AGAIN 99
#define INY y_step(0xc8)
#define DEY y_step(0x88)
void y_step(u8 op);
void ldy(u8 n);
extern u8 tight_wanted, tight, tight_changed, tight_failed, tight_over, far_fresh, tp_away;
void far_sizes_begin(void);
u16 far_size(u16 n);
void far_was(u16 n, u16 size);
void tight_begins(void);
void tight_procedure(void);
u8 tp_new(void);
u16 tp_last(void);
void tp_here(void);
u8 tp_is_used(u16 n);
void tp_uses(u16 to);
void land(u16 at, u16 to);              /* the jump that jump() made goes to to */
void chained(u16 at, u16 to);           /* it belongs to a list, and to is the next one there */
#endif
u16 data_room(void);                    /* so much is left for global variables */
u16 next_in(u16 at);
void chain(u8 when, u16* list);         /* one more jump, of a list that all go to the same place */
void chain_here(u16 list);
extern u16 stop_at;

u8 cls(u8 t);                           /* K_... of a type */
u8 is_number(u8 t);
u8 plain(u8 t);                         /* does it fit into AX? */
u8 fp_of(u8 lev);
void set(u8 k, u8 t, u16 v);            /* E */
void copy_opnd(struct opnd* to, struct opnd* from);
void load(void);                        /* E into AX, or the real in hand, or a set onto the stack;  a string or anything else larger: its address */
void address(void);                     /* the address of the variable E into AX */
void string_address(void);              /* E, which is a string or a letter: where it is, in AX; E.tmp: it is on the stack */
void drop(u8 tmp);                      /* takes a string from the stack */
/* The high half in X is often not needed.  What was made last, and does nothing but that, can be taken back */
extern u16 x_at;                        /* it ends here, */
extern u16 z_at;
extern u8 x_n;                          /* and is so long */
void x_tail(u16 from);                  /* that is what stands from there on */
void x_zero(void);                      /* X is 0 */
u8 x_is_zero(void);                     /* that was made only just now */
u8 x_was_zero(void);                    /* it was only made 0 just now; that is gone then */
void low_only(void);                    /* only A is needed */
u8 still_had(void);                     /* AX is what a variable is, and will be after what comes now, */
void have_it(void);                     /* that is, until here */
void jump_back(u16 to);
extern u8 narrow;                       /* 1: the next pair() need not keep the high half */
void push_ax(struct opnd* l);           /* AX onto the 65C02's stack; l remembers where that was done */
void pair(struct opnd* l, u8 zp);       /* what was pushed goes to zp, and E into AX */
void ax_to(u8 zp);
void one_more_or_less(u16 v, u8 size, u8 down);     /* the global variable at v: one more, or less */
void ax_const(u16 v);
void add_ax(u16 v);
void pull_to(u8 zp);                    /* what was pushed goes to zp; AX stays */
void const_to(u8 zp, u16 v);
void variable_to(u8 zp, struct opnd* l);        /* the address of the variable l to zp; keeps AX.  One of a computed address must have been pushed */
void store(struct opnd* l);             /* E, already of the right kind, into the variable l */
u16 jump_false(void);                   /* jump if E is false: a list, for chain_to() */
void chain_to(u16 list, u16 to);
void truth(void);                       /* a comparison to 0 or 1 in AX */
u16 room_for(u16 size);                 /* a variable without a name, here; where it is */
void hidden(struct opnd* v, u8 t);
extern u16 local_n;
#endif
