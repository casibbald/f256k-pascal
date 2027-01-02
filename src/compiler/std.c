/* std.c: the built-in procedures. */
#include "expr.h"
#include "stmt.h"

static void changed(u8 n) {             /* a variable that gets another value */
	a_variable(n);
	if (read_only) { err(213); }
	if (E.k == O_FAR && !error) { array_job_at(JOB_BORROW, 1); }
}
static void a_string(void) {            /* a string variable */
	changed(41);
	if (error) { return; }
	if (cls(E.t) != K_STRING && E.t != TY_ANSI && E.t != TY_UNI) { err(34); }
}
static void one_here(void) {            /* a variable whose address is wanted, and what lies behind it */
	a_variable(41);
	if (E.k == O_FAR) { err(230); }
}
static void comma(void) { need(T_COMMA, 3); }
static void close(void) { need(T_RPAR, 5); }

/* ---- files ---- */
static struct opnd ff;                  /* the file variable that a statement began with */
static u8 ff_base;                      /* of what it is made: a type, 0 if it has none */
static u16 ff_record;                   /* bytes of one, 0: a text */

/* Does the statement begin with a file variable?  Then it is read over, and the comma behind it.  Any other variable is read too: 2 */
static u8 first_file(void) {
	struct sym* s;
	struct type* t;
	if (tok != T_ID) { return 0; }
	s = known();
	if (!s) { return 0; }
	if (!IS_VARIABLE(s->kind)) { return 0; }
	next();
	variable(s);
	if (error) { return 0; }
	t = &types[E.t];
	if (t->kind != K_FILE) { return 2; }
	ff_base = t->base;
	ff_record = (u16) t->lo;
	keep_address(&ff);
	return 1;
}
static void file_ax(void) {             /* its address to AX */
	again(&ff);
	address();
}
static void file_to(u8 zp) {            /* its address to zp; AX stays */
	if (ff.k == O_ADR) {
		if (ff.tmp == O_GLOB) {
			b3(0xac, ff.v);
			b2(0x84, zp);
			b3(0xac, ff.v + 1);
			b2(0x84, zp + 1);
		} else {
			b1(0x48);
			b1(0xda);
			file_ax();
			ax_to(zp);
			b1(0xfa);
			b1(0x68);
		}
	} else {
		variable_to(zp, &ff);
	}
}
static void io_check(void) {            /* did it go well?  {$I-}: the program asks itself */
	if (opt_io) { jsr(RT_IOCHECK); }
}
static u8 is_file(void) {               /* a file must come */
	if (first_file() == 1) { return 1; }
	err(202);
	return 0;
}
/* a variable to read from the file, or write to it, as it is */
static void whole_record(u8 write) {
	if (write) { a_variable(41); } else { changed(41); }
	if (error) { return; }
	if (E.t != ff_base && (!plain(E.t) || host(E.t) != host(ff_base) || types[E.t].size != types[ff_base].size)) { err(44); return; }
	address();
	ax_to(RT_L);
	file_to(RT_R);
	ax_const(ff_record);
	jsr(write ? RT_FWRITE : RT_FREAD);
}

/* ---- write and str ---- */
u8 to_text;                             /* 1: str;  2: a value in a text */
static u8 to_file;
static void out(u16 routine) {
	if (to_text || to_file) { jsr(RT_STRBEGIN); }
	jsr(routine);
}
static void letters_out(void);
static void file_end(void);
static void all_of_it(void) {           /* a text of any length, 255 letters at a time */
	struct opnd l;
	u16 top;
	large_job(JOB_WRITE, 0, &l);
	top = l.v;
	out(RT_WSTR);
	large_job(JOB_WRITE_ON, 0, &l);
	file_end();
	b3(0x4c, top);
	land(l.v, here);
}
static void item(void) {
	struct opnd l;
	u8 k, tmp, wide, word;
	if (tok == T_STR && !to_text && !ready && !mixed) {       /* the most common: its letters behind the call */
		next();
		if ((tok == T_COMMA || tok == T_RPAR) && tstr[0] != 1) {
			letters_out();
			return;
		}
		rest_of_text();
	} else {
		expr();
	}
	if (error) { return; }
	if (E.t == TY_UNI || E.t == TY_WIDE) { large_job_at(JOB_OWNED, TY_ANSI); }
	k = cls(E.t);
	if (k == K_RECORD || (k == K_ARRAY && cls(types[E.t].base) != K_CHAR)) { err(62); return; }
	if (to_text == 1 && !is_number(E.t)) { err(26); return; }
	if (k == K_ENUM || k == K_SET || k == K_PTR || k == K_DYN) { err(66); return; }
	wide = tok == T_COLON;
	if (k == K_ANSI) {
		if (!wide) {
			all_of_it();
			return;
		}
		k = K_STRING;
	}
	if (tok == T_ASSIGN) { err(41); return; }       /* (":=" is read as a width and "=") */
	if (k == K_STRING || k == K_ARRAY) {
		string_address();
		tmp = E.tmp;
		if (!wide) {
			drop(tmp);
			out(RT_WSTR);
			return;
		}
		push_ax(&l);
		next();
		whole(23);
		pair(&l, RT_R);
		drop(tmp);
		out(RT_WSTRW);
		return;
	}
	word = E.t == TY_WORD;
	load();
	if (k >= K_Q8) {
		k = write_wide();
		if (error) { return; }
		b2(0xa0, k);
		out(RT_LBIN);
		return;
	}
	if (k == K_REAL) {
		jsr(RT_FPUSH);
		if (!wide) {
			const_to(RT_L, 18);
			ax_const(0xffff);
			out(RT_WREAL);
			return;
		}
		next();
		whole(23);
		load();
		if (tok == T_COLON) {
			push_ax(&l);
			next();
			whole(23);
			pair(&l, RT_L);
		} else {
			ax_to(RT_L);
			ax_const(0xffff);
		}
		out(RT_WREAL);
		return;
	}
	if (!wide) {
		out(word ? RT_WUINT : k == K_INT ? RT_WINT : k == K_CHAR ? RT_WCHR : RT_WBOOL);
		return;
	}
	push_ax(&l);
	next();
	whole(23);
	pair(&l, RT_R);
	out(word ? RT_WUINTW : k == K_INT ? RT_WINTW : k == K_CHAR ? RT_WCHRW : RT_WBOOLW);
}

/* 'Hello {name}' as a string on the stack: one piece behind the other */
ENTRY void text_with_values(void) {
	u8 str_ = to_text, file_ = to_file;
	set(O_TEXT, TY_STR, 0);
	first_string();
	while (mixed && !error) {
		mixed = 0;
		next();
		expr();
		if (letters(E.t) && tok != T_COLON) {
			if (E.t == TY_ANSI) { string_address(); }
			one_more();
		} else if (!error) {
			ready = 1;
			to_text = 2;
			item();
			b2(0x64, RT_OUTSTR);
			ax_const(RT_STRBUF);
			jsr(RT_SCAT);
		}
		text_on();
		if (tstr[0] && !error) {
			set(O_TEXT, TY_STR, 0);
			one_more();
		}
	}
	to_text = str_;
	to_file = file_;
	set(O_STK, TY_STR, 0);
	next();
}

/* the word in hand is a device: read over it.  Its number + 1, or 0 */
static u8 device(void) {
	struct sym* s;
	u8 n;
	if (tok != T_ID) { return 0; }
	s = tsym;
	if (!s) { return 0; }
	if (s->kind != S_DEV) { return 0; }
	n = (u8) (s->val + 1);
	next();
	if (tok == T_COMMA) { next(); } else if (tok != T_RPAR) { err(3); }
	return n;
}

static void read_items(u8 end) {
	struct opnd l;
	u8 k, dev = D_CON + 1, d, got = 0;      /* 1: from a file;  2: the first variable is read already */
	u8 any = 0;
	if (tok == T_LPAR) {
		next();
		d = device();
		if (d) { dev = d; } else { got = first_file(); }
		if (got == 1) {
			any = tok == T_COMMA;
			if (any) { next(); }
			if (ff_record && (end || !ff_base)) { err(ff_base ? 64 : 65); return; }
			if (ff_record) {
				while (any) {
					whole_record(0);
					any = tok == T_COMMA;
					if (any) { next(); }
				}
				close();
				io_check();
				return;
			}
			if (!any) { close(); }
		} else {
			any = !d || tok != T_RPAR;
			if (!any) { next(); }
		}
	}
	if (dev == D_CON + 1 && got != 1) {
		k = got ? E.k : O_CONST;
		if (k == O_IDX) { b1(0x5a); }
		if (k == O_ADR) {
			b1(0xda);
			b1(0x48);
		}
		jsr(RT_RDLINE);
		if (end) { jsr(RT_NL); }
		if (k == O_IDX) { b1(0x7a); }
		if (k == O_ADR) {
			b1(0x68);
			b1(0xfa);
		}
	}
	while (any) {
		if (got != 2) {
			changed(41);
		} else {
			got = 0;
			if (read_only) { err(213); }
		}
		if (error) { return; }
		k = cls(E.t);
		if (dev == D_KBD + 1) {
			if (k != K_CHAR) { err(200); return; }
			target(&l);
			jsr(RT_RDKEY);
			set(O_AX, TY_CHAR, 0);
			store(&l);
		} else {
			if (k == K_ANSI) {
				large_words(JOB_READ, 0, &l);
				l.v = label();
				if (got) { file_to(RT_INF); }
				large_words(JOB_READ_ON, 0, &l);
			} else if (k == K_STRING) {
				address();
				b2(0xa0, (u8) (types[E.t].hi));
				b2(0x84, RT_L);
				if (got) { file_to(RT_INF); }
				jsr(RT_RDSTR);
			} else {
				if (k >= K_Q8 || E.t == TY_SHORT) {
					keep_address(&l);
					if (got) { file_to(RT_INF); }
					read_wide(&l);
					goto read_;
				}
				d = types[E.t].size == 1;
				if (k != K_INT && k != K_CHAR && k != K_REAL) { err(66); return; }
				if (E.t == TY_WORD) { d = 2; }
				address();
				if (got) { file_to(RT_INF); }
				jsr(d == 2 ? RT_RDWORD : k == K_REAL ? RT_RDREAL : k == K_CHAR ? RT_RDCHR : d ? RT_RDBYTE : RT_RDINT);
			}
		}
read_:
		if (tok != T_COMMA) {
			close();
			break;
		}
		next();
	}
	if (got && end) {
		file_to(RT_INF);
		jsr(RT_FRDLN);
	}
	if (dev == D_CON + 1) { io_check(); }
}

static void file_end(void) {
	if (to_file && !error) {
		file_ax();
		jsr(RT_FEND);
	}
}
static void letters_out(void) {             /* tstr's letters, behind the call */
	u8 i, n = tstr[0];
	out(RT_WLIT);
	b1(n);
	for (i = 0; i != n; ) {
		i++;
		b1(tstr[i]);
	}
}
static void pieces(void) {              /* a text with values: one after the other, so that no string is made of them */
	for (;;) {
		if (tstr[0]) {
			letters_out();
			file_end();
		}
		if (!mixed) { break; }
		mixed = 0;
		next();
		item();
		file_end();
		text_on();
		if (error) { return; }
	}
	next();
}
static void write_items(u8 end) {
	u8 k = device(), got = 0;
	if (!k) { got = first_file(); }
	to_file = got == 1;
	if (to_file) {
		if (ff_record && (end || !ff_base)) { err(ff_base ? 64 : 65); return; }
		if (tok == T_COMMA) { next(); } else { k = 1; }
	}
	ready = 0;
	if (got == 2) {
		call_or_not();
		ready = 1;
	}
	if (!(k && tok == T_RPAR)) {
		for (;;) {
			if (to_file && ff_record) {
				whole_record(1);
			} else if (mixed && !ready && text_alone()) {
				pieces();
			} else {
				item();
				file_end();
			}
			if (tok != T_COMMA || error) { break; }
			next();
		}
	}
	close();
	if (to_file) {
		if (end) {
			file_ax();
			jsr(RT_FNL);
		}
		io_check();
	} else if (end) { jsr(RT_NL); }
	to_file = 0;
}

/* ---- what one does with files ---- */
static void with_file(u8 which) {
	struct opnd l;
	u8 tmp = 0, k;
	if (!is_file()) { return; }
	switch (which) {
	case P_ASSIGN:
	case P_RENAME:
		comma();
		expr();
		if (error) { return; }
		if (!letters(E.t)) { err(33); return; }
		string_address();
		tmp = E.tmp;
		file_to(RT_R);
		jsr(which == P_ASSIGN ? RT_FASSIGN : RT_FRENAME);
		drop(tmp);
		break;
	case P_RESET:
	case P_REWRITE:
	case P_APPEND:
		if (which == P_APPEND && ff_record) { err(202); return; }
		file_ax();
		jsr(RT_FOPEN);
		b1((u8) (which - P_RESET));
		w2(ff_record);
		break;
	case P_SEEK:
		if (!ff_record) { err(64); return; }
		comma();
		whole(23);
		load();
		file_to(RT_R);
		jsr(RT_FSEEK);
		break;
	case P_BLOCKREAD:
	case P_BLOCKWRITE:
		if (!ff_record || ff_base) { err(37); return; }
		comma();
		one_here();
		if (error) { return; }
		address();
		push_ax(&l);
		comma();
		whole(23);
		load();
		pull_to(RT_L);
		file_to(RT_R);
		jsr(which == P_BLOCKREAD ? RT_FBLREAD : RT_FBLWRITE);
		if (tok == T_COMMA) {           /* how many there were */
			next();
			push_ax(&l);
			changed(24);
			if (error) { return; }
			if (cls(E.t) != K_INT || types[E.t].size != 2) { err(24); return; }
			address();
			ax_to(RT_P2);
			b1(0x68);
			b2(0x92, RT_P2);
			b1(0x68);
			b2(0xa0, 1);
			b2(0x91, RT_P2);
		}
		break;
	default:
		file_ax();
		k = which;
		jsr(k == P_CLOSE ? RT_FCLOSE : k == P_FLUSH ? RT_FFLUSH : RT_FERASE);
	}
	io_check();
}

/* ---- the K2's own: what each is in core.s (G_... and F_...), and how many numbers it wants.  From P_GRAPHMODE on ---- */
static const u8 own_what[] = { 0x80, 0x82, 0x84, 0x86, 0x88, 0x8a, 0x8c, 0x90, 0x94, 0x96, 0x98, 0x9a, 0xa0, 70, 72, 74 };
static const u8 own_n[] = { 0, 0, 0, 3, 5, 4, 5, 4, 4, 1, 1, 0, 0, 1, 1, 4 };

/* ---- the built-in procedures ---- */
ENTRY void standard(u8 which) {
	struct opnd l, l2;
	u8 k, tmp = 0;
	u16 size, step;

#ifdef M_PICTURES_SHARE
	if ((which >= P_GRAPHMODE && which <= P_HIDESPRITE) || which == P_LOADSPRITES) {
		pictures = 1;
		if (far_pic) { err(98); return; }       /* their blocks are full of code: compile_all() tries again */
	}
#endif
	switch (which) {
	case P_WRITE:
	case P_WRITELN:
		if (tok == T_LPAR) {
			next();
			write_items(which == P_WRITELN);
		} else if (which == P_WRITELN) { jsr(RT_NL); }
		return;
	case P_READ: read_items(0); return;
	case P_READLN: read_items(1); return;
	case P_HALT: b3(0x4c, rt(RT_HALT)); return;
	case P_EXIT:
		if (tok == T_LPAR) {            /* with what the function gives back */
			if (!in_function) { err(204); return; }
			if (in_function->lev + 1 != level) { err(204); return; }
			next();
			set(O_LOC, in_function->type, in_function->ext);
			E.lev = level;
			target(&l);
			value_for(l.t);
			if (error) { return; }
			store(&l);
			need(T_RPAR, 5);
		}
		leave_tries(tries);
		chain(0, &exits);
		return;
	case P_INC:
	case P_DEC:
		need(T_LPAR, 4);
		changed(41);
		if (error) { return; }
		k = E.t;
		step = 1;
		if (cls(k) >= K_Q8) {
			inc_wide(which == P_DEC);
			need(T_RPAR, 5);
			return;
		}
		if (cls(k) == K_PTR) {
			step = types[types[k].base].size;
		} else if (cls(k) < K_INT || cls(k) > K_ENUM) { err(30); return; }
		if (tok != T_COMMA && E.k == O_GLOB && !opt_range && step == 1) {
			size = types[k].size;
			one_more_or_less(E.v, (u8) size, which == P_DEC);
			need(T_RPAR, 5);
			return;
		}
		keep_address(&l2);
		again(&l2);
		target(&l);
		again(&l2);
		load();
		if (cls(k) != K_PTR && k != TY_WORD) { E.t = TY_INT; }
		if (tok == T_COMMA) {
			next();
			apply(which == P_INC ? T_PLUS : T_MINUS);
			if (cls(E.t) == K_LONG) { convert(TY_INT, 0); }
			if (cls(E.t) != K_INT && cls(E.t) != K_PTR) { err(23); return; }
		} else {
			add_ax((u16) (which == P_INC ? step : 0 - step));
		}
		if (cls(k) != K_INT) { E.t = k; }
		conform(k);
		if (error) { return; }
		store(&l);
		need(T_RPAR, 5);
		return;
	case P_RANDOMIZE: jsr(RT_RANDOMIZE); return;
	case P_CLRSCR: jsr(RT_P_CLRSCR); return;
	case P_CLREOL: jsr(RT_P_CLREOL); return;
	case P_INSLINE: jsr(RT_P_INSLINE); return;
	case P_DELLINE: jsr(RT_P_DELLINE); return;
	case P_LOWVIDEO:
	case P_NORMVIDEO:
		ax_const(which == P_LOWVIDEO ? 7 : 15);
		jsr(RT_PUSH2);
		jsr(RT_GCALL);
		b1(70);
		b1(1);
		return;
	case P_NOTYET: err(200); return;
	case P_SETLENGTH:
		need(T_LPAR, 4);
		large_words_at(JOB_SETLENGTH, 0);
		return;
	case P_PUSH:
		need(T_LPAR, 4);
		large_words_at(JOB_PUSH, 0);
		return;
	case P_ASSERT:
	case P_TAKEOVER:
		need(T_LPAR, 4);
		object_job(JOB_TAKEOVER, which, 0);
		close();
		return;
	}
	if (which >= P_FUNCTIONS) { err(41); return; }
	if (which >= P_GRAPHMODE && which <= P_WINDOW) {
		k = own_n[(u8) (which - P_GRAPHMODE)];
		if (k) { need(T_LPAR, 4); }
		numbers(own_what[(u8) (which - P_GRAPHMODE)], k);
		if (k) { close(); }
		return;
	}
	need(T_LPAR, 4);
	if (error) { return; }
	if (which >= P_ASSIGN && which <= P_BLOCKWRITE) {
		with_file(which);
		close();
		return;
	}
	switch (which) {
	case P_STR:
		to_text = 1;
		item();
		to_text = 0;
		comma();
		a_string();
		if (error) { return; }
		if (counted(E.t)) {
			large_job_at(JOB_TEXT_MADE, 0);
			break;
		}
		k = (u8) (types[E.t].hi);
		address();
		ax_to(RT_R);
		b2(0xa9, k);
		b2(0x85, RT_L);
		jsr(RT_STREND);
		break;
	case P_VAL:
		expr();
		if (error) { return; }
		if (!letters(E.t)) { err(33); return; }
		string_address();
		tmp = E.tmp;
		push_ax(&l);
		comma();
		changed(27);
		if (error) { return; }
		k = cls(E.t);
		if (k == K_LONG) {
			val_wide(tmp);
			comma();
			changed(24);
			if (error) { return; }
			if (cls(E.t) != K_INT || types[E.t].size != 2) { err(24); return; }
			target(&l);
			b3(0xad, RT_STRBUF);
			b2(0xa2, 0);
			set(O_AX, TY_INT, 0);
			store(&l);
			break;
		}
		if (k != K_INT && k != K_REAL) { err(27); return; }
		k = (u8) (types[E.t].size);
		if (k == 1) { err(27); return; }
		if (E.t == TY_WORD) { k = 3; }
		address();
		push_ax(&l);
		comma();
		changed(24);
		if (error) { return; }
		if (cls(E.t) != K_INT || types[E.t].size != 2) { err(24); return; }
		address();
		pull_to(RT_L);
		pull_to(RT_R);
		drop(tmp);
		jsr(k == 3 ? RT_VALWORD : k == 2 ? RT_VALINT : RT_VALREAL);
		break;
	case P_DELETE:
		changed(41);
		if (counted(E.t)) {
			large_words_at(JOB_DELETE, 0);
			break;
		}
		if (cls(E.t) != K_STRING) { err(34); }
		address();
		push_ax(&l);
		comma();
		whole(23);
		load();
		push_ax(&l2);
		comma();
		whole(23);
		pair(&l2, RT_R);
		pull_to(RT_L);
		jsr(RT_SDELETE);
		break;
	case P_INSERT:
		expr();
		if (error) { return; }
		if (E.t == TY_ANSI || E.t == TY_UNI) {
			large_job(JOB_WAITS, 0, &l);
		} else if (large_used && !letters(E.t)) {
			large_words(JOB_KEEP_IT, 0, &l);
		} else {
			if (cls(E.t) != K_STRING && cls(E.t) != K_CHAR) { err(33); return; }
			string_address();
			tmp = E.tmp;
			push_ax(&l);
			l.t = TY_STR;
			l.tmp = tmp;
		}
		comma();
		changed(41);
		if (error) { return; }
		if (cls(E.t) == K_DYN) {
			large_words(JOB_INSERT_THING, 0, &l);
			break;
		}
		if (!letters(l.t)) { err(33); return; }
		if (E.t != TY_ANSI && cls(E.t) != K_STRING) { err(34); return; }
		if (E.t == TY_ANSI) {
			large_words(JOB_INSERT, 0, &l);
			break;
		}
		if (counted(l.t)) { err(34); }
		k = (u8) (types[E.t].hi);
		address();
		push_ax(&l2);
		comma();
		whole(23);
		pair(&l2, RT_R);
		pull_to(RT_L);
		b2(0xa0, k);
		b2(0x84, RT_T);
		jsr(RT_SINSERT);
		drop(tmp);
		break;
	case P_POKE:
	case P_POKEW:
		whole(23);
		load();
		push_ax(&l);
		l.t = which == P_POKE ? TY_BYTE : TY_WORD;
		comma();
		if (which == P_POKE) { expr(); } else { whole(23); }
		if (cls(E.t) != K_INT && cls(E.t) != K_CHAR) { err(31); }
		if (error) { return; }
		store(&l);
		break;
	case P_NEW:
	case P_MARK:
		changed(28);
		if (error) { return; }
		if (cls(E.t) != K_PTR) { err(28); return; }
		target(&l);
		if (which == P_NEW) {
			ax_const(types[types[l.t].base].size);
			jsr(RT_NEW);
			if (large_used) { large_job_at(JOB_RECORD, types[l.t].base); }
		} else {
			jsr(RT_MARK);
		}
		set(O_AX, l.t, 0);
		store(&l);
		break;
	case P_GETMEM:
		changed(28);
		if (error) { return; }
		if (cls(E.t) != K_PTR) { err(28); return; }
		target(&l);
		comma();
		whole(23);
		load();
		jsr(RT_NEW);
		set(O_AX, l.t, 0);
		store(&l);
		break;
	case P_FREEMEM:
		expr();
		if (error) { return; }
		if (cls(E.t) != K_PTR) { err(28); return; }
		load();
		push_ax(&l);
		comma();
		whole(23);
		load();
		ax_to(RT_R);
		b1(0x68);
		b1(0xfa);
		jsr(RT_DISPOSE);
		break;
	case P_DISPOSE:
	case P_RELEASE:
		expr();
		if (error) { return; }
		if (cls(E.t) != K_PTR) { err(28); return; }
		size = types[types[E.t].base].size;
		load();
		if (which == P_DISPOSE) {
			if (large_used) { large_job_at(JOB_RECORD + 1, types[E.t].base); }
			const_to(RT_R, size);
			jsr(RT_DISPOSE);
		} else {
			jsr(RT_RELEASE);
		}
		break;
	case P_FILLCHAR:
	case P_MOVE:
		one_here();
		if (error) { return; }
		address();
		push_ax(&l);
		comma();
		if (which == P_MOVE) {
			one_here();
			if (error) { return; }
			address();
		} else {
			whole(23);
			load();
		}
		push_ax(&l2);
		comma();
		if (which == P_MOVE) {
			whole(23);
		} else {
			expr();
			if (cls(E.t) != K_INT && cls(E.t) != K_CHAR) { err(31); }
		}
		pair(&l2, RT_L);
		pull_to(RT_R);
		jsr(which == P_MOVE ? RT_MOVE : RT_FILLCHAR);
		break;
	case P_LOADSPRITES:
		expr();
		if (error) { return; }
		if (!letters(E.t)) { err(33); return; }
		string_address();
		drop(E.tmp);
		const_to(RT_R, RT_STRBUF);
		b2(0xa0, 64);
		b2(0x84, RT_L);
		jsr(RT_SASG);
		numbers(0x92, 0);
		io_check();
		break;
	case P_DELAY:
		whole(23);
		load();
		jsr(RT_P_DELAY);
		break;
	case P_GOTOXY:
		whole(23);
		load();
		push_ax(&l);
		comma();
		whole(23);
		pair(&l, RT_R);
		jsr(RT_P_GOTOXY);
		break;
	}
	close();
}
