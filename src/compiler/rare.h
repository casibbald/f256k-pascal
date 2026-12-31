/* On the K2 these are in a part that takes turns with others (pas.h, "the parts").  Each has two names there: its own, with a _ at the end, and one that
 * is always there and leads to it.  Here both are the same. */
#ifndef RARE_H
#define RARE_H
struct scan_place;
void unit_file(struct sym* s);
void directive(void);
void from_unit(void);
void new_text(void);
u8 scan_away(struct scan_place* p, struct sym* unit);
void scan_back(struct scan_place* p);
void names_begin(void);
void store_begin(void);
void times(u8 t);
void further(void);
void set_of(void);
u8 constant(void);
void index_into(i16 lo, i16 hi, u16 size, u8 element);  /* E [ expression ] */
void binary(u8 op, struct opnd* l);     /* l op E */
void conform(u8 t);
void call(struct sym* s);
void parameters(struct sym* self);
void calls_begin(void);
void defines_begin(void);
void one_side(struct opnd* l, u8 or_);
void other_side(struct opnd* l, u8 or_);
#ifdef PARTS
void unit_file_(struct sym* s);
void directive_(void);
void from_unit_(void);
void new_text_(void);
u8 scan_away_(struct scan_place* p, struct sym* unit);
void scan_back_(struct scan_place* p);
void names_begin_(void);
void store_begin_(void);
void times_(u8 t);
void further_(void);
void set_of_(void);
u8 constant_(void);
void index_into_(i16 lo, i16 hi, u16 size, u8 element);
void binary_(u8 op, struct opnd* l);
void conform_(u8 t);
void call_(struct sym* s);
void parameters_(struct sym* self);
void calls_begin_(void);
void defines_begin_(void);
void one_side_(struct opnd* l, u8 or_);
void other_side_(struct opnd* l, u8 or_);
#else
#define unit_file_ unit_file
#define directive_ directive
#define from_unit_ from_unit
#define new_text_ new_text
#define scan_away_ scan_away
#define scan_back_ scan_back
#define names_begin_ names_begin
#define store_begin_ store_begin
#define times_ times
#define further_ further
#define set_of_ set_of
#define constant_ constant
#define index_into_ index_into
#define binary_ binary
#define conform_ conform
#define call_ call
#define parameters_ parameters
#define calls_begin_ calls_begin
#define defines_begin_ defines_begin
#define one_side_ one_side
#define other_side_ other_side
#endif
#endif
