#ifndef STMT_H
#define STMT_H
extern u16 exits;
extern u8 open_labels, to_text;
void declare_here(void);                /* var among the statements */
void statement(void);
void compound(void);
void standard(u8 which);                /* a built-in procedure */
void statements_begin(void);
void text_with_values(void);
#endif
