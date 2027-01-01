unit Stmt;
{ stmt.c: statements. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Names, Gen, Little, Tables, Arrays, Large, Words, Expr, Terms, Logic, Wide, Whole, Calls,
    Classes, Std;

procedure index_into(lo_: integer; hi_: integer; size: word; element: byte);
procedure statement;
procedure compound;
procedure statements_begin;

implementation

const
  F_PLACED = 2;
  F_OPEN = 4;
  JOB_ASSEMBLY = 0;
  JOB_FUNCTION = 2;
  JOB_INHERITED = 4;
  JOB_CLASS_BEGIN = 5;
  JOB_FAR_END = 5;
  JOB_TRY_BLOCK = 6;
  JOB_RAISE = 7;
  JOB_AT_ONCE = 8;
  JOB_STEP = 8;
  JOB_OBJECT_FIRST = 16;
  JOB_NEXT_ONE = 25;
  K_INT = 1;
  K_ENUM = 4;
  K_STRING = 6;
  K_ARRAY = 7;
  K_RECORD = 8;
  K_FILE = 11;
  K_LONG = 15;
  MOST_WITH = 9;
  O_CONST = 0;
  O_GLOB = 1;
  O_LOC = 2;
  O_ADR = 3;
  O_IDX = 4;
  O_AX = 5;
  O_COND = 8;
  O_HW = 11;
  O_FAR = 13;
  P_BREAK = 57;
  P_CONTINUE = 58;
  P_LENGTH = 78;
  RT_ADDHW = $7af;
  RT_COUNT = $95a;
  RT_DEC1 = $98e;
  RT_DEC2 = $978;
  RT_ERR90 = $2fb;
  RT_FORDOWN = $8f8;
  RT_FORUP = $8e7;
  RT_INC1 = $988;
  RT_INC2 = $968;
  RT_INDEX = $6f2;
  RT_INDEXB = $704;
  RT_L = $2a;
  RT_LOCADR = $939;
  RT_OPENIX = $76f;
  RT_P2 = $24;
  RT_POLL = $37d;
  RT_PUT1 = $94a;
  RT_PUT2 = $944;
  RT_PUTR = $94f;
  RT_R = $28;
  RT_TICK = $56;
  RT_UFORDOWN = $926;
  RT_UFORUP = $915;
  S_TYPE = 2;
  S_VAR = 3;
  S_REF = 4;
  S_CVAL = 5;
  S_CREF = 6;
  S_FIELD = 7;
  S_PROP = 8;
  S_PROC = 9;
  S_STD = 10;
  S_LABEL = 11;
  S_DEV = 12;
  S_WORD = 14;
  T_EOF = 0;
  T_ID = 1;
  T_INT = 2;
  T_PLUS = 5;
  T_LPAR = 15;
  T_LBRA = 17;
  T_COMMA = 19;
  T_SEMI = 20;
  T_COLON = 21;
  T_ASSIGN = 22;
  T_DOT = 23;
  T_RANGE = 24;
  T_CARET = 25;
  T_ADDTO = 26;
  T_DIVTO = 29;
  T_BEGIN = 35;
  T_CASE = 36;
  T_DO = 39;
  T_DOWNTO = 40;
  T_ELSE = 41;
  T_END = 42;
  T_FOR = 45;
  T_GOTO = 48;
  T_IF = 49;
  T_IN = 50;
  T_INLINE = 51;
  T_OF = 56;
  T_REPEAT = 63;
  T_THEN = 68;
  T_TO = 69;
  T_UNTIL = 71;
  T_VAR = 72;
  T_WHILE = 73;
  T_WITH = 74;
  TY_INT = 1;
  TY_BYTE = 2;
  TY_CHAR = 3;
  TY_NIL = 7;
  TY_WORD = 11;
  TY_ANSI = 17;
  W_ASM = 7;
  W_INHERITED = 20;
  W_TRY = 23;
  W_EXCEPT = 24;
  W_FINALLY = 25;
  W_RAISE = 26;
var
  never: byte;


{ each loop: now and then, was RUN/STOP pressed? }
procedure tick;
begin
  if bare <> 0 then exit;
  b2($c6, RT_TICK);
  b2($d0, 3);
  jsr(RT_POLL);
end;

{ ---- the left side ---- }
procedure assign_;
var
  l, v: opnd;
  op: byte;
begin
  op := tok;
  if cls(found.t) = K_FILE then err(63);
  if open_array(found.t) <> 0 then err(62);
  if read_only <> 0 then err(213);
  if (op >= T_ADDTO) and (op <= T_DIVTO) then begin  { the variable is asked for twice, but found only once }
    keep_address(@v);
    again(@v);
    target(@l);
    again(@v);
    next;
    apply(op - T_ADDTO + T_PLUS);
    conform(v.t);
    if error = 0 then store(@l);
    exit;
  end;
  target(@l);
  need(T_ASSIGN, 7);
  value_for(l.t);
  if error <> 0 then exit;
  store(@l);
end;

procedure loop_in(a: paround);
begin
  a^.breaks := breaks;
  a^.continues := continues;
  a^.tries := loop_tries;
  loop_tries := tries;
  breaks := 0;
  continues := 0;
  inc(loops);
end;

{ here is where break leads to }
procedure loop_out(a: paround);
begin
  chain_here(breaks);
  breaks := a^.breaks;
  continues := a^.continues;
  loop_tries := a^.tries;
  dec(loops);
end;

{ ---- the statements ---- }
procedure if_;
var
  no, end_: word;
begin
  next;
  condition;
  need(T_THEN, 17);
  if table_job_at(JOB_AT_ONCE, 0) <> 0 then begin
    if tok = T_ELSE then begin
      next;
      statement;
    end;
    exit;
  end;
  no := jump_false;
  if tok <> T_ELSE then statement;
  if tok = T_ELSE then begin
    next;
    end_ := jump(0);
    chain_here(no);
    statement;
    land(end_, here);
  end else chain_here(no);
end;

procedure while_;
var
  top, end_: word;
  a: around;
begin
  top := label_;
  next;
  condition;
  end_ := jump_false;
  need(T_DO, 13);
  loop_in(@a);
  statement;
  chain_here(continues);
  tick;
  jump_back(top);
  chain_here(end_);
  loop_out(@a);
end;

procedure repeat_;
var
  top, end_, names: word;
  a: around;
begin
  top := label_;
  names := names_top;
  next;
  loop_in(@a);
  while true do begin
    statement;
    if tok <> T_SEMI then break;
    next;
  end;
  need(T_UNTIL, 1);
  chain_here(continues);
  tick;
  condition;
  if (found.k = O_COND) and (here - top < 124) then b2(found.v xor $20, $fe - lo(here - top))
  else begin
    end_ := jump_false;
    chain_to(end_, top);
  end;
  loop_out(@a);
  names_drop(names, 0);
end;

{ P2: where the variable is; for a global one nothing is done, and 0 is the answer }
function to_p2(v: popnd): byte;
begin
  if v^.k = O_GLOB then exit(0);
  if v^.k = O_LOC then begin
    b2($a9, v^.v);
    b2($a0, v^.v shr 8);
    b2($a2, fp_of(v^.lev));
    jsr(RT_LOCADR);
  end else begin
    again(v);
    ax_to(RT_P2);
  end;
  Result := 1;
end;

{ for v in a: the things in an array, or the letters of a string.  s: v is new, and becomes what they are }
procedure for_in(v: popnd; s: psym; names: word);
var
  p, n, l, all: opnd;
  a: around;
  other: psym;
  t, k, off, large, v1_, v3_: byte;
  top, end_, size, v2_: word;
begin
  off := 0;
  next;
  if tok <> T_ID then begin
    err(206);
    exit;
  end;
  other := known;
  if other = nil then exit;
  if other^.kind = S_PROC then factor
  else dropped_psym := a_variable(206);
  if error <> 0 then exit;
  need(T_DO, 13);
  t := found.t;
  k := cls(t);
  large := counted(t);
  if large <> 0 then begin
    hidden(@all, t);
    store(@all);
    set_(O_CONST, TY_INT, 0);
  end else begin
    if k = K_STRING then off := 1;
    if (off = 0) and (k <> K_ARRAY) or (found.k > O_ADR) then begin
      err(206);
      exit;
    end;
    address;
    set_(O_AX, TY_NIL, 0);
  end;
  hidden(@p, TY_NIL);
  store(@p);
  if large <> 0 then begin
    copy_opnd(@found, @all);
    dropped := large_words_at(JOB_FUNCTION, P_LENGTH);
    found.t := TY_WORD;
  end else if off <> 0 then begin
    copy_opnd(@found, @p);
    load;
    set_(O_ADR, TY_BYTE, 0);
  end else if open_array(t) <> 0 then begin
    open_high;
    load;
    add_ax(1);
    found.t := TY_WORD;
  end else begin
    k := types[t].index;
    set_(O_CONST, TY_WORD, types[k].hi_ - types[k].lo_ + 1);
  end;
  hidden(@n, TY_WORD);
  store(@n);
  if t = TY_ANSI then v1_ := TY_CHAR else v1_ := types[t].base;
  t := v1_;
  if large <> 0 then v2_ := 1 else v2_ := types[t].size;
  size := v2_;
  if s <> nil then begin
    hidden(v, whole_type(t));
    s^.kind := S_VAR;
    s^.typ := v^.t;
    s^.val_ := v^.v;
  end;
  top := label_;
  copy_opnd(@found, @n);
  load;
  b2($86, RT_L);
  b2(5, RT_L);
  end_ := jump($f0);
  again(v);
  target(@l);
  if large <> 0 then begin
    copy_opnd(@found, @all);
    load;
    ax_to(RT_R);
    copy_opnd(@found, @p);
    load;
    if all.t = TY_ANSI then v3_ := 0 else v3_ := t;
    dropped := large_job_at(JOB_NEXT_ONE, v3_);
  end else begin
    copy_opnd(@found, @p);
    load;
    set_(O_ADR, t, off);
  end;
  conform(l.t);
  if error <> 0 then exit;
  store(@l);
  copy_opnd(@found, @p);
  load;
  add_ax(size);
  store(@p);
  copy_opnd(@found, @n);
  load;
  add_ax(65535);
  store(@n);
  loop_in(@a);
  statement;
  chain_here(continues);
  tick;
  jump_back(top);
  land(end_, here);
  loop_out(@a);
  names_drop(names, 0);
end;

{ two bytes in the zero page (or one) to the variable v; 0: that needs P2 }
function zp_to(v: popnd; zp: byte; one: byte): byte;
var
  f: byte;
begin
  f := fp_of(v^.lev);
  if v^.k = O_GLOB then begin
    b2($a4, zp);
    b3($8c, v^.v);
    b2($a4, zp + 1);
    b3($8c, v^.v + 1);
    exit(1);
  end;
  if (v^.k <> O_LOC) or (v^.v > 253) then exit(0);
  b2($a0, v^.v);
  b2($a5, zp);
  b2($91, f);
  if one = 0 then begin
    b1($c8);
    b2($a5, zp + 1);
    b2($91, f);
  end;
  Result := 1;
end;

{ from a to b, less one; never: b is below a }
function how_often(a: word; b: word; t: byte): word;
var
  n: word;
begin
  n := b - a;
  if t <> TY_WORD then begin  { (compared without a sign: that is what oscar64 gets right) }
    a := a xor 32768;
    b := b xor 32768;
  end;
  never := ord(b < a);
  Result := n;
end;

procedure for_;
label 1;
var
  v, l, h: opnd;
  w: wide_for;
  s: psym;
  a: around;
  down, one, v1_, v3_, v7_, v11_: byte;
  none, top, end_, n, names, v2_: word;
  v4_, v5_, v6_, v8_, v9_, v10_: integer;
begin
  names := names_top;
  next;
  if tok = T_VAR then begin  { one of its own, of the kind that the first value is }
    next;
    need_name;
    if error <> 0 then exit;
    s := add(0, S_DEV, 0, 0);
    next;
    if tok = T_IN then begin
      for_in(@v, s, names);
      exit;
    end;
    need(T_ASSIGN, 7);
    expr;
    if (cls(found.t) < K_INT) or (cls(found.t) > K_ENUM) then begin
      err(30);
      exit;
    end;
    hidden(@v, whole_type(found.t));
    s^.kind := S_VAR;
    s^.typ := v.t;
    s^.val_ := v.v;
    one := ord(types[v.t].size = 1);
    goto 1;
  end;
  if tok <> T_ID then begin
    err(41);
    exit;
  end;
  s := known;
  if s = nil then exit;
  if (s^.kind < S_VAR) or (s^.kind > S_PROP) or (s^.kind = S_FIELD) then begin
    if s^.kind = S_FIELD then v1_ := 30 else v1_ := 41;
    err(v1_);
    exit;
  end;
  next;
  if (tok = T_LBRA) or (tok = T_DOT) or (tok = T_CARET) then begin
    err(30);
    exit;
  end;
  variable(s);
  if read_only <> 0 then begin
    err(213);
    exit;
  end;
  if tok = T_IN then begin
    keep_address(@v);
    for_in(@v, nil, names);
    exit;
  end;
  if cls(found.t) = K_LONG then begin
    keep_address(@w.v);
    need(T_ASSIGN, 7);
    for_wide(@w);
    if error <> 0 then exit;
    need(T_DO, 13);
    loop_in(@a);
    statement;
    chain_here(continues);
    tick;
    end_wide(@w);
    loop_out(@a);
    names_drop(names, 0);
    exit;
  end;
  if (cls(found.t) < K_INT) or (cls(found.t) > K_ENUM) then begin
    err(30);
    exit;
  end;
  one := ord(types[found.t].size = 1);
  keep_address(@v);
  need(T_ASSIGN, 7);
  expr;
  1:
  conform(v.t);
  copy_opnd(@l, @found);
  if found.k <> O_CONST then begin
    load;
    push_ax(@l);
  end;
  down := ord(tok = T_DOWNTO);
  if (down = 0) and (tok <> T_TO) then begin
    err(18);
    exit;
  end;
  next;
  expr;
  conform(v.t);
  if error <> 0 then exit;
  if (l.k = O_CONST) and (found.k = O_CONST) and (v.k <> O_ADR) then begin  { it is known now how often }
    if down <> 0 then n := how_often(found.v, l.v, v.t)
    else n := how_often(l.v, found.v, v.t);
    if never <> 0 then v2_ := jump(0) else v2_ := 0;
    none := v2_;
    set_(O_CONST, v.t, l.v);
    store(@v);
    if (n < 256) and ((level = 1) or (local_n < 255)) then v3_ := TY_BYTE else v3_ := TY_INT;
    hidden(@h, v3_);
    set_(O_CONST, h.t, n);
    store(@h);
  end else begin
    if found.k = O_CONST then const_to(RT_R, found.v)
    else begin
      load;
      ax_to(RT_R);
    end;
    if l.k = O_CONST then ax_const(l.v)
    else begin
      b1($68);
      b1($fa);
    end;
    if v.t = TY_WORD then begin
      if down <> 0 then v4_ := RT_UFORDOWN else v4_ := RT_UFORUP;
      jsr(v4_);
    end else begin
      if down <> 0 then v5_ := RT_FORDOWN else v5_ := RT_FORUP;
      jsr(v5_);
    end;
    none := jump($90);
    if v.k = O_GLOB then begin
      b3($8d, v.v);
      if one = 0 then b3($8e, v.v + 1);
    end else if zp_to(@v, RT_L, one) = 0 then begin
      dropped := to_p2(@v);
      if one <> 0 then v6_ := RT_PUT1 else v6_ := RT_PUT2;
      jsr(v6_);
    end;
    hidden(@h, TY_INT);
    if zp_to(@h, RT_R, 0) = 0 then begin
      dropped := to_p2(@h);
      jsr(RT_PUTR);
    end;
  end;
  top := label_;
  need(T_DO, 13);
  loop_in(@a);
  statement;
  chain_here(continues);
  tick;
  n := types[h.t].size;
  if h.k = O_GLOB then begin
    b3($ad, h.v);
    if n = 2 then begin
      b2($d0, 8);
      b3($ad, h.v + 1);
      b2($f0, 0);
      end_ := here;
      b3($ce, h.v + 1);
    end else begin
      b2($f0, 0);
      end_ := here;
    end;
    b3($ce, h.v);
  end else if (n = 1) and (h.v < 255) then begin
    n := fp_of(h.lev);
    ldy(h.v);
    b2($b1, n);
    b2($f0, 0);
    end_ := here;
    b1($3a);
    b2($91, n);
  end else begin
    dropped := to_p2(@h);
    jsr(RT_COUNT);
    b2($f0, 0);
    end_ := here;
  end;
  if (v.k = O_LOC) and (v.v < 254) and ((one <> 0) or (down = 0)) then begin
    n := fp_of(v.lev);
    ldy(v.v);
    b2($b1, n);
    if down <> 0 then v7_ := $3a else v7_ := $1a;
    b1(v7_);
    b2($91, n);
    if one = 0 then begin
      b2($d0, 6);
      b1($c8);
      b2($b1, n);
      b1($1a);
      b2($91, n);
    end;
  end else if to_p2(@v) <> 0 then begin
    if down <> 0 then begin
      if one <> 0 then v8_ := RT_DEC1 else v8_ := RT_DEC2;
      v10_ := v8_
    end else begin
      if one <> 0 then v9_ := RT_INC1 else v9_ := RT_INC2;
      v10_ := v9_
    end;
    jsr(v10_);
  end else begin
    if one <> 0 then v11_ := 1 else v11_ := 2;
    one_more_or_less(v.v, v11_, down);
  end;
  jump_back(top);
  if error = 0 then code_put(end_ - 1, here - end_);
  dropped := label_;
  if none <> 0 then land(none, here);
  loop_out(@a);
  names_drop(names, 0);
end;

procedure case_value(t: byte);
var
  c: byte;
begin
  c := constant;
  if host(c) <> host(t) then err(46);
  if (c = TY_WORD) and (t <> TY_WORD) then err(56);
end;

procedure case_;
var
  t, one, k, when, v1_: byte;
  body, no, ends, lo_, n: word;
begin
  no := 0;
  ends := 0;
  next;
  expr;
  if error <> 0 then exit;
  t := found.t;
  if cls(t) = K_STRING then begin
    err(46);
    exit;
  end;
  if (cls(t) < K_INT) or (cls(t) > K_ENUM) then begin
    err(31);
    exit;
  end;
  one := ord((types[t].size = 1) and (types[t].lo_ >= 0));
  load;
  if one <> 0 then begin
    low_only;
    b2($85, RT_L);
  end else begin
    ax_to(RT_L);  { AX has it whenever a new label is tried; L too, but only until then }
  end;
  need(T_OF, 15);
  while true do begin
    body := 0;
    while true do begin
      case_value(t);
      if error <> 0 then exit;
      lo_ := tval;
      next;
      n := 1;
      if tok = T_RANGE then begin
        next;
        case_value(t);
        n := word(tval) - lo_ + 1;
        if t = TY_WORD then v1_ := ord(word(tval) < lo_) else v1_ := ord(tval < integer(lo_));
        if v1_ <> 0 then n := 0;
        next;
      end;
      if n = 1 then begin
        b2($c9, lo_);
        if one = 0 then begin
          b2($d0, 2);
          b2($e0, lo_ shr 8);
        end;
        when := $f0;
      end else if (one <> 0) and (lo_ < 256) and (n < 256) and (lo_ + n <= 256) then begin
        b1($38);
        b2($e9, lo_);
        b2($c9, n);
        b2($a5, RT_L);
        when := $90;
      end else begin
        if one <> 0 then b2($a2, 0);
        b1($38);
        b2($e9, lo_);
        b1($a8);
        b1($8a);
        b2($e9, lo_ shr 8);
        b2($c0, n);
        b2($e9, n shr 8);
        b2($a5, RT_L);
        when := $90;
      end;
      chain(when, @body);
      if tok <> T_COMMA then break;
      next;
    end;
    no := jump(0);
    need(T_COLON, 3);
    chain_here(body);
    if tok <> T_ELSE then statement;
    chain(0, @ends);
    land(no, here);
    if tok <> T_SEMI then break;
    next;
    if (tok = T_END) or (tok = T_ELSE) or (error <> 0) then break;
  end;
  k := 14;
  if tok = T_ELSE then begin
    k := 1;
    next;
    while true do begin
      statement;
      if tok <> T_SEMI then break;
      next;
    end;
  end;
  need(T_END, k);
  chain_here(ends);
end;

procedure with_;
var
  before, k: byte;
begin
  before := with_n;
  while true do begin
    next;
    dropped_psym := a_variable(29);
    if error <> 0 then exit;
    if is_class(found.t) <> 0 then begin
      load;
      k := types[found.t].base;
      set_(O_ADR, k, 0);
      read_only := 0;
    end;
    if cls(found.t) <> K_RECORD then begin
      err(29);
      exit;
    end;
    if with_n = MOST_WITH then begin
      err(97);
      exit;
    end;
    withs_fixed[with_n] := read_only;
    keep_address(@withs[with_n]);
    inc(with_n);
    if tok <> T_COMMA then break;
  end;
  need(T_DO, 13);
  statement;
  with_n := before;
end;

function a_label: psym;
var
  s: psym;
begin
  if tok = T_INT then number_name
  else if tok <> T_ID then begin
    err(40);
    exit(nil);
  end;
  s := find(0);
  if s = nil then begin
    err(40);
    exit(nil);
  end;
  if (s^.kind <> S_LABEL) or (s^.lev <> level) then begin
    err(40);
    exit(nil);
  end;
  next;
  Result := s;
end;

procedure goto_;
var
  s: psym;
begin
  next;
  s := a_label;
  if s = nil then exit;
  if tries <> 0 then err(219);
  if s^.flag and F_PLACED <> 0 then begin
    tick;
    b3($4c, s^.val_);
  end else begin
    if s^.ext = 0 then inc(open_labels);
    chain(0, @s^.ext);
  end;
end;

procedure put_label;
var
  s: psym;
begin
  s := a_label;
  if s = nil then exit;
  if s^.flag and F_PLACED <> 0 then begin
    err(43);
    exit;
  end;
  if s^.ext <> 0 then begin
    dec(open_labels);
    chain_here(s^.ext);
  end;
  s^.val_ := label_;
  s^.flag := s^.flag or F_PLACED;
  need(T_COLON, 2);
end;

{ ---- something out of an array: a piece of expressions, here because there is room ---- }
procedure index_into(lo_: integer; hi_: integer; size: word; element: byte);
var
  l: opnd;
  off, n, high_at, v4_, v7_: word;
  in_, v1_, checks, low_, open_, high_lev, v3_, v5_: byte;
  v2_, v6_: integer;
begin
  if cls(found.t) = K_STRING then v1_ := TY_INT else v1_ := types[found.t].index;
  in_ := v1_;
  open_ := open_array(found.t);
  high_lev := open_lev;
  high_at := open_at;
  if open_ <> 0 then lo_ := 0;
  if found.k = O_IDX then address;
  off := found.v;
  copy_opnd(@l, @found);
  if l.k = O_ADR then push_ax(@l);
  deeper(8);
  expr;
  dec(deep, 8);
  if (in_ = TY_INT) and (element = TY_CHAR) and (size = 1) and (lo_ = 0) and (cls(found.t) <> K_INT) and
      (cls(found.t) <> K_LONG) then err(23);
  checks := opt_range;  { (an index too large is a mistake of its own) }
  opt_range := 0;
  if (found.t = TY_WORD) and (lo_ = -32768) then begin
    found.t := TY_INT;  { mem[] }
  end;
  conform(in_);
  opt_range := checks;
  if (found.k = O_CONST) and (open_ = 0) then begin
    if (integer(found.v) >= lo_) and (integer(found.v) <= hi_) and ((l.k <> O_HW) or (l.v = here)) then begin
      inc(off, word(word(found.v - word(lo_)) * size));
      if l.k = O_HW then begin
        dec(here, 2);
        l.k := O_ADR;
      end;
      copy_opnd(@found, @l);
      found.t := element;
      found.v := off;
      exit;
    end;
  end;
  load;
  n := word(hi_) - word(lo_) + 1;
  low_ := 0;
  if n = 0 then begin  { mem[..] }
    set_(O_ADR, element, off - word(lo_));
    exit;
  end;
  low_ := ord((x_is_zero <> 0) and (word(lo_) < 256) and (hi_ < 256));  { the index is not above 255 }
  v3_ := ord((open_ = 0) and ((opt_index <> 0) or (low_ <> 0)) and ((size = 1) or (size = 2)) and
      (plain(element) <> 0) and (n <> 0));
  if v3_ <> 0 then begin
    if size = 1 then v2_ := 256 else v2_ := 128;
    v3_ := ord((n <= word(v2_)))
  end;
  if (v3_ <> 0) and ((l.k = O_GLOB) or (l.k = O_LOC) and (off + n * size <= 256)) then begin
    if low_ <> 0 then low_only;
    if lo_ <> 0 then begin  { few enough: the place fits into Y }
      b1($38);
      b2($e9, lo_);
    end;
    b1($a8);
    if low_ = 0 then begin
      b1($8a);
      if lo_ <> 0 then b2($e9, word(lo_) shr 8);
    end;
    if opt_index = 0 then begin
      low_ := 1;
      n := 256;
    end;
    if n = 256 then begin
      if low_ = 0 then b2($f0, 3);
    end else begin
      if low_ = 0 then b2($d0, 4);
      b2($c0, n);
      b2($90, 3);
    end;
    if (n <> 256) or (low_ = 0) then jsr(RT_ERR90);
    if (l.k = O_LOC) or (size = 2) then begin
      b1($98);
      if size = 2 then b1($a);
      if (l.k = O_LOC) and (off <> 0) then begin
        b1($18);
        b2($69, off);
      end;
      b1($a8);
    end;
    if l.k = O_LOC then v4_ := 0 else v4_ := off;
    set_(O_IDX, element, v4_);
    if l.k = O_LOC then v5_ := l.lev else v5_ := 0;
    found.lev := v5_;
    exit;
  end;
  if (open_ <> 0) and (opt_index <> 0) then begin  { how many there are is only known when it runs }
    jsr(RT_OPENIX);
    b1(fp_of(high_lev));
    w2(high_at);
  end;
  if ((open_ <> 0) or (opt_index = 0)) and ((size = 1) or (size = 2)) then begin  { nobody looks whether it is there:
      so it is only added }
    if size = 2 then begin
      one_bit(0);
      lo_ := lo_ * 2;
    end;
    dec(off, word(lo_));
  end else begin
    if l.k = O_GLOB then v6_ := RT_INDEXB else v6_ := RT_INDEX;
    jsr(v6_);
    w2(lo_);
    if (opt_index <> 0) and (open_ = 0) then v7_ := n else v7_ := 65535;
    w2(v7_);
    w2(size);
    if l.k = O_GLOB then begin
      w2(off);
      off := 0;
    end;
  end;
  if l.k = O_FAR then begin
    n := array_job_at(JOB_STEP, l.lev);
    set_(O_FAR, element, off);
    found.lev := n;
    exit;
  end;
  if l.k = O_HW then jsr(RT_ADDHW);
  if l.k = O_LOC then begin
    n := fp_of(l.lev);
    b1($18);
    b2($65, n);
    b1($a8);
    b1($8a);
    b2($65, n + 1);
    b1($aa);
    b1($98);
  end;
  set_(O_ADR, element, off);
end;

procedure statement;
label 1, 902, 901;
var
  s: psym;
  serial, v1_, v3_: byte;
  v2_: pword;
begin
  s := nil;
  serial := far_serial;
  fresh := 0;
  if error <> 0 then exit;
  deeper(4);
  if error <> 0 then exit;
  inc(far_serial);
  if tok = T_INT then begin
    number_name;
    if find(0) = nil then err(41);
    put_label;
  end;
  if tok = T_ID then begin
    s := known;
    if s <> nil then begin
      if s^.kind = S_LABEL then begin
        put_label;
        if tok = T_ID then s := known;
      end;
    end;
  end;
  case tok of
    T_ID: begin
      if error <> 0 then goto 901;
      case s^.kind of
        S_VAR, S_REF, S_CVAL, S_CREF, S_FIELD, S_PROP: begin
          next;
          variable(s);
          if called <> 0 then begin
            if found.t <> 0 then err(7);
            goto 902;
          end;
          if (a_heading(found.t) <> 0) and (tok <> T_ASSIGN) then begin
            if gives_back(found.t) <> 0 then begin
              err(7);
              goto 902;
            end;
            call_value;
            goto 902;
          end;
          assign_;
        end;
        S_PROC: begin
          if (is_class(s^.typ) <> 0) and (s^.flag and F_OPEN = 0) then begin
            goto 1;  { make(3).speak }
          end;
          next;
          if (s^.typ <> 0) and (tok = T_ASSIGN) then begin
            if (s^.lev >= level) or (s^.flag and F_OPEN = 0) then begin
              err(41);
              goto 902;
            end;
            read_only := 0;
            set_(O_LOC, s^.typ, s^.ext);
            found.lev := s^.lev + 1;
            assign_;
          end else begin
            if s^.typ <> 0 then begin
              if s^.flag and F_OPEN <> 0 then v1_ := 7 else v1_ := 41;
              err(v1_);
              goto 902;
            end;
            call_known(s);
          end;
        end;
        S_STD: begin
          if (s^.val_ = P_BREAK) or (s^.val_ = P_CONTINUE) then begin
            if loops = 0 then begin
              err(203);
              goto 902;
            end;
            leave_tries(tries - loop_tries);
            if s^.val_ = P_BREAK then v2_ := @breaks else v2_ := @continues;
            chain(0, v2_);
            next;
            goto 902;
          end;
          next;
          deeper(4);
          standard(s^.val_);
          dec(deep, 4);
        end;
        S_TYPE: begin
          1:
          if object_job(JOB_OBJECT_FIRST, 0, 0) <> 0 then assign_;
        end;
        S_WORD: begin
          if word_is = W_ASM then begin
            dropped := object_job(JOB_ASSEMBLY, 0, 0);
            goto 902;
          end;
          if (word_is = W_EXCEPT) or (word_is = W_FINALLY) then goto 902;
          if word_is = W_TRY then begin
            dropped := object_job(JOB_TRY_BLOCK, 0, 0);
            goto 902;
          end;
          if word_is = W_RAISE then begin
            dropped := object_job(JOB_RAISE, 0, 0);
            goto 902;
          end;
          if word_is = W_INHERITED then begin
            dropped := object_job(JOB_INHERITED, 0, 0);
            if found.t <> 0 then err(7);
            goto 902;
          end;
          { fall through }
          err(41);
        end;
        else
          { fall through }
          err(41);
      end;
      902: ;
    end;
    T_LPAR: goto 1;
    T_BEGIN: compound;
    T_IF: if_;
    T_WHILE: while_;
    T_REPEAT: repeat_;
    T_FOR: for_;
    T_CASE: case_;
    T_WITH: with_;
    T_GOTO: goto_;
    T_INLINE: err(200);
    T_VAR: go_declare_here();
    T_SEMI, T_END, T_UNTIL: ;
    else
      if tok = T_EOF then v3_ := 91 else v3_ := 41;
      err(v3_);
  end;
  901: ;
  dec(deep, 4);
  far_serial := serial;
  if (large_used <> 0) and (error = 0) then dropped := array_job_at(JOB_FAR_END, serial);
end;

{ begin ... end }
procedure compound;
var
  names: word;
begin
  names := names_top;
  next;
  while true do begin
    statement;
    if tok <> T_SEMI then break;
    next;
  end;
  need(T_END, 1);
  names_drop(names, 0);  { those of a var in it }
end;

procedure statements_begin;
begin
  with_n := 0;
  to_text := 0;
  exits := 0;
  open_labels := 0;
  loops := 0;
  in_function := nil;
  loop_tries := 0;
  dropped := object_job(JOB_CLASS_BEGIN, 0, 0);
end;

begin
  go_index_into := index_into;
  go_statement := statement;
end.
