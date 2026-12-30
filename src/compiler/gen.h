#ifndef GEN_H
#define GEN_H
#include "names.h"
#include "run.h"                        /* where everything in the run-time is */
#if RT_LOW_END > 0x2000 || RT_FAR_END > 0x4000 || RT_GFX_END > 0x4000
#error the run-time is too long
#endif

void b1(u8 a);
void b2(u8 a, u8 b);
void b3(u8 op, u16 w);
void w2(u16 w);
void jsr(u16 to);
void patch(u16 at, u16 to);             /* the address at at */
u16 jump(u8 when);                      /* a jump whose goal is not known yet; when: the branch on which it is made, 0: always.  For patch() */
void chain(u16* list);                  /* one more jump, of a list that all go to the same place */
void chain_here(u16 list);
extern u16 stop_at;

u8 cls(u8 t);                           /* K_... of a type */
u8 is_number(u8 t);
u8 fp_of(u8 lev);
void set(u8 k, u8 t, u16 v);            /* E */
void copy_opnd(struct opnd* to, struct opnd* from);
void load(void);                        /* E into AX, or the real in hand, or a set onto the stack;  a string or anything else larger: its address */
void address(void);                     /* the address of the variable E into AX */
void string_address(void);              /* E, which is a string or a letter: where it is, in AX; E.tmp: it is on the stack */
void drop(u8 tmp);                      /* takes a string from the stack */
void to_real(void);
void push_ax(struct opnd* l);           /* AX onto the 65C02's stack; l remembers where that was done */
void pair(struct opnd* l, u8 zp);       /* what was pushed goes to zp, and E into AX */
void ax_to(u8 zp);
void ax_const(u16 v);
void add_ax(u16 v);
void pull_to(u8 zp);                    /* what was pushed goes to zp; AX stays */
void const_to(u8 zp, u16 v);
void variable_to(u8 zp, struct opnd* l);        /* the address of the variable l to zp; keeps AX.  One of a computed address must have been pushed */
void store(struct opnd* l);             /* E, already of the right kind, into the variable l */
u16 jump_false(void);                   /* jump if E is false */
void truth(void);                       /* a comparison to 0 or 1 in AX */
u16 room_for(u16 size);                 /* a variable without a name, here; where it is */
void hidden(struct opnd* v, u8 t);
extern u16 local_n;
#endif
