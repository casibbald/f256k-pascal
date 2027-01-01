#ifndef STMT_H
#define STMT_H
extern u16 exits, breaks, continues;
extern u8 loops, loop_tries;
extern u8 open_labels, to_text;
extern u8 tries, left_try;              /* class.c */
void leave_tries(u8 n);                 /* that many are left now */
void declare_here(void);                /* var among the statements */
void statement(void);
void compound(void);
void standard(u8 which);                /* a built-in procedure */
void statements_begin(void);
void text_with_values(void);
void assembly(void);                    /* these three: asm.c */
void takeover_(void);
void assert_(void);
void interrupt_begins_(void);
#endif
