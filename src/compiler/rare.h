/* On the K2 these are in a part that takes turns with others (pas.h, "the parts").  Each has two names there: its own, with a _ at the end, and one that
 * is always there and leads to it.  Here both are the same. */
#ifndef RARE_H
#define RARE_H
struct scan_place;
struct wide_for;
struct opnd;
struct sym;
void unit_file(struct sym* s);
void number(void);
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
u8 same_heading(u8 t, u8 u);            /* two types of procedures */
u8 heading_spec(void);
void call_value(void);
void a_procedure(u8 t);
void typed(u8 t);
void property(struct sym* f);
struct heading;
u16 class_fields(u8 owner, u16 at);
void compare(u8 op, struct opnd* l);
void own_operator(u8 op, struct opnd* l);
u8 own_begins(void);
void own_named(void);
void given_back(u8 t);
extern struct sym* job_sym;             /* what does not fit into a u8 for those below */
extern u8 class_waits;
/* the part of classes, exceptions and the assembler has one door, which saves room where everything is always there */
u8 object_job(u8 job, u8 x, u8 y);
#define do_job(n) object_job(n, 0, 0)
#define JOB_ASSEMBLY 0
#define JOB_TAKEOVER 1
#define JOB_INTERRUPT_BEGINS 2
#define JOB_FREE_OBJECT 3
#define JOB_INHERITED 4
#define JOB_CLASS_BEGIN 5
#define JOB_TRY_BLOCK 6
#define JOB_RAISE 7
#define JOB_CLASS_TYPE 8
#define JOB_IS_FREE 9
#define JOB_OBJECT_FIRST 16
#define property_spec(x) object_job(10, x, 0)
#define construct(x) object_job(11, x, 0)
#define class_test(x) object_job(12, x, 0)
#define method_before(x) object_job(13, x, 0)
#define method_ends(x, y) object_job(14, x, y)
#define class_fits(x, y) object_job(15, x, y)
/* and so has that of texts of any length (large.c) */
extern struct opnd* job_l;
extern u8 large_used;                   /* not 0: the program has the word ansistring */
u8 large_job_at(u8 job, u8 x);
u8 large_words_at(u8 job, u8 x);   /* the first ones: these read what comes */
u8 table_job_at(u8 job, u8 x);     /* tables.c */
#define large_job(job, x, l)    (job_l = l, large_job_at(job, x))
#define large_words(job, x, l)  (job_l = l, large_words_at(job, x))
#define table_job(job, x, l)    (job_l = l, table_job_at(job, x))
void absolute(u8 t);
void text(u8 inside);
struct sym* from_beginning(void);
u8 pointers_fit(u8 t);
void names_again(struct sym* p, u8 n);
void check_range(u8 t);
u8 enumeration(void);
void big(u8 what);                      /* the large heap does that: heap.s */
u8 array_job_at(u8 job, u8 x);          /* arrays.c */
#define array_job(job, x, l)    (job_l = l, array_job_at(job, x))
extern u8 far_serial;
#define JOB_FAR_LOAD 0
#define JOB_FAR_NEAR 1
#define JOB_FAR_STORE 2
#define JOB_BORROW 3
#define JOB_GIVE_BACK 4
#define JOB_FAR_END 5
#define JOB_FAR_BEGIN 6
#define JOB_THING 7
#define JOB_STEP 8
#define JOB_FAR_KEEP 9
#define JOB_OPENED 10
void aside(struct opnd* l);            /* the left operand, E, waits */
extern u16 table_at;
#define JOB_NOTE 0
#define JOB_FIELD 1
#define JOB_HAS 2
#define JOB_TABLE 3
#define JOB_LEAVES 4
#define JOB_ENDED 5
#define JOB_PROGRAM_ENDS 6
#define JOB_GROWS 7
#define JOB_AT_ONCE 8
#define JOB_ENTERS 9
#define JOB_LEFT 10
#define JOB_LAST 11
#define JOB_INDEX 0
#define JOB_LETTER 1
#define JOB_FUNCTION 2
#define JOB_DELETE 3
#define JOB_INSERT 4
#define JOB_SETLENGTH 5
#define JOB_KEEP_IT 6
#define JOB_INSERT_THING 7
#define JOB_PUSH 8
#define JOB_POP 9
#define JOB_OPEN 10
#define JOB_WAITS 11
#define JOB_JOINED 12
#define JOB_BEHIND 13
#define JOB_SHORTER 14
#define JOB_STORE 15
#define JOB_GIVEN 16
#define JOB_TEXT_MADE 17
#define JOB_READ 18
#define JOB_READ_ON 19
#define JOB_WRITE 20
#define JOB_WRITE_ON 21
#define JOB_OWNED 22
#define JOB_BOTH 23
#define JOB_AVAIL 24
#define JOB_NEXT_ONE 25
#define JOB_WIDE 26
#define JOB_RECORD 27                   /* + 0: it begins, 1: it ends */
u8 alike(struct heading* a, struct heading* b);
void calls_begin(void);
void defines_begin(void);
void one_side(struct opnd* l, u8 or_);
void other_side(struct opnd* l, u8 or_);
#ifdef PARTS
u8 object_job_(u8 job, u8 x, u8 y);
u8 large_job_at_(u8 job, u8 x);
u8 table_job_at_(u8 job, u8 x);
u8 large_words_at_(u8 job, u8 x);
void absolute_(u8 t);
void text_(u8 inside);
struct sym* from_beginning_(void);
u8 pointers_fit_(u8 t);
void names_again_(struct sym* p, u8 n);
void one_more_or_less_(u16 v, u8 size, u8 down);
void check_range_(u8 t);
u8 enumeration_(void);
void heading_of_(struct heading* h, struct sym* s);
void heading_type_(struct heading* h, u8 t);
void param_(struct heading* h);
u8 array_job_at_(u8 job, u8 x);
void aside_(struct opnd* l);
void whole_op_(u8 op, struct opnd* l);
void compare_whole_(u8 op, struct opnd* l);
void one_bit_(u8 right);
void convert_(u8 t, u8 cast);
void constant_to_(u8 c, u8 t);
void wide_(u8 op, struct opnd* l);
void negative_(void);
u8 of_wide_(u8 which);
void inc_wide_(u8 down);
void for_wide_(struct wide_for* w);
void end_wide_(struct wide_for* w);
u8 write_wide_(void);
void read_wide_(struct opnd* v);
void val_wide_(u8 tmp);
void limit_(u8 t, u8 high);
void number_(void);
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
void property_(struct sym* f);
u8 alike_(struct heading* a, struct heading* b);
u16 class_fields_(u8 owner, u16 at);
void compare_(u8 op, struct opnd* l);
void own_operator_(u8 op, struct opnd* l);
u8 own_begins_(void);
void own_named_(void);
void given_back_(u8 t);
void typed_(u8 t);
u8 same_heading_(u8 t, u8 u);
u8 heading_spec_(void);
void call_value_(void);
void a_procedure_(u8 t);
void defines_begin_(void);
void one_side_(struct opnd* l, u8 or_);
void other_side_(struct opnd* l, u8 or_);
#else
#define whole_op_ whole_op
#define compare_whole_ compare_whole
#define one_bit_ one_bit
#define convert_ convert
#define constant_to_ constant_to
#define wide_ wide
#define negative_ negative
#define of_wide_ of_wide
#define inc_wide_ inc_wide
#define for_wide_ for_wide
#define end_wide_ end_wide
#define write_wide_ write_wide
#define read_wide_ read_wide
#define val_wide_ val_wide
#define limit_ limit
#define number_ number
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
#define class_fields_ class_fields
#define compare_ compare
#define own_operator_ own_operator
#define own_begins_ own_begins
#define own_named_ own_named
#define given_back_ given_back
#define object_job_ object_job
#define large_job_at_ large_job_at
#define table_job_at_ table_job_at
#define large_words_at_ large_words_at
#define absolute_ absolute
#define text_ text
#define from_beginning_ from_beginning
#define pointers_fit_ pointers_fit
#define names_again_ names_again
#define one_more_or_less_ one_more_or_less
#define check_range_ check_range
#define enumeration_ enumeration
#define heading_of_ heading_of
#define heading_type_ heading_type
#define param_ param
#define array_job_at_ array_job_at
#define aside_ aside
#define property_ property
#define alike_ alike
#define typed_ typed
#define same_heading_ same_heading
#define heading_spec_ heading_spec
#define call_value_ call_value
#define a_procedure_ a_procedure
#define defines_begin_ defines_begin
#define one_side_ one_side
#define other_side_ other_side
#endif
#endif
