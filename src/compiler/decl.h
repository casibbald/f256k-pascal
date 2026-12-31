#ifndef DECL_H
#define DECL_H
extern u8 open_forwards;                /* procedures whose bodies are still to come */
extern u16 first_value, last_value;     /* the pieces of code that run before the program: decl.c, value() */
extern u16 params_size;
extern u8 variant;                      /* so many variant parts of records are open */
extern u8 own_heading;                  /* calls.c */
u8 name_list(u8 owner, u8 kind, struct sym** first);
u8 named_type(void);                    /* only its name can stand here, or string;  its word stays in hand */
u16 place_of(u8 kind, u8 t);
#endif
