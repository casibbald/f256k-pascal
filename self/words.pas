unit Words;
{ words.c: what belongs to large.c and arrays.c and reads on in the program: E [ expression ], and the built-in
  functions and procedures for texts of any length and for arrays that can grow. }
{$B-,R-}
interface
uses Kinds, Scan, Names, Gen, Tables, Arrays, Large;

function large_words_at(job: byte; x: byte): byte;

implementation

const
  JOB_INDEX = 0;
  JOB_LETTER = 1;
  JOB_FUNCTION = 2;
  JOB_HAS = 2;
  JOB_BORROW = 3;
  JOB_DELETE = 3;
  JOB_TABLE = 3;
  JOB_GIVE_BACK = 4;
  JOB_INSERT = 4;
  JOB_SETLENGTH = 5;
  JOB_KEEP_IT = 6;
  JOB_INSERT_THING = 7;
  JOB_THING = 7;
  JOB_PUSH = 8;
  JOB_POP = 9;
  JOB_OPEN = 10;
  JOB_OPENED = 10;
  JOB_WAITS = 11;
  JOB_READ = 18;
  JOB_READ_ON = 19;
  JOB_BOTH = 23;
  K_INT = 1;
  K_ENUM = 4;
  K_STRING = 6;
  K_FILE = 11;
  K_DYN = 13;
  O_CONST = 0;
  O_GLOB = 1;
  O_LOC = 2;
  O_ADR = 3;
  O_IDX = 4;
  O_AX = 5;
  O_HW = 11;
  O_FAR = 13;
  P_COPY = 68;
  P_LENGTH = 77;
  P_POS = 83;
  P_HIGH = 108;
  RT_H_ALEN = $38;
  RT_H_APP = $36;
  RT_H_ASET = $3a;
  RT_H_BYTES = $56;
  RT_H_CHAR = $12;
  RT_H_COPY = $16;
  RT_H_DEL = $1a;
  RT_H_DELA = $52;
  RT_H_DUP = 0;
  RT_H_INS = $1c;
  RT_H_INSA = $54;
  RT_H_LEN = $10;
  RT_H_OUT = $58;
  RT_H_OWN = $68;
  RT_H_POS = $18;
  RT_H_SET = 4;
  RT_H_SETC = $14;
  RT_H_SLEN = $1e;
  RT_H_SLICE = $4e;
  RT_H_STR = 6;
  RT_H_U2A = $5e;
  RT_H_UPOS = $66;
  RT_L = $2a;
  RT_NEW = $a73;
  RT_PUSH2 = $8d0;
  RT_R = $28;
  RT_RDSTR = $12a7;
  RT_ROOM = $40c;
  RT_SP = $10;
  RT_SPOS = $1722;
  RT_T = $4a;
  T_LPAR = 15;
  T_RPAR = 16;
  T_RBRA = 18;
  T_COMMA = 19;
  T_ASSIGN = 22;
  TY_NONE = 0;
  TY_INT = 1;
  TY_CHAR = 3;
  TY_STR = 6;
  TY_NIL = 7;
  TY_SET = 8;
  TY_WORD = 11;
  TY_ANSI = 17;
  TY_WIDE = 18;
  TY_UNI = 19;
var
  reading: opnd;


procedure w_owns(which: byte);
begin
  if which <> 0 then begin
    b2($a0, which);
    b2($84, RT_L);
  end else b2($64, RT_L);
end;

procedure w_pull;
begin
  b2($68, $fa);
end;

function w_in_hand: byte;
var
  m: byte;
begin
  m := ord((found.k = O_AX) and (found.tmp <> 0));
  load;
  Result := m;
end;

{ the text or array E, to be asked for again }
procedure at_hand(v: popnd);
begin
  if (found.k > O_IDX) and (found.k <> O_FAR) then begin
    hidden(v, found.t);
    store(v);
  end else go_keep_address(v);
end;

{ E [ expression, ... ], of an array that can grow }
procedure things;
var
  v, i: opnd;
begin
  repeat
    at_hand(@v);
    next;
    go_whole(23);
    if error <> 0 then exit;
    if v.t = TY_UNI then begin  { a letter, from 1 on; and what one changes is one's own }
      load;
      add_ax(65535);
      push_ax(@i);
      need(T_RBRA, 9);
      if tok = T_ASSIGN then begin
        go_again(@v);
        if found.k = O_FAR then begin
          dropped := array_job_at(JOB_BORROW, 1);
          copy_opnd(@v, @found);
        end;
        address;
        ax_to(RT_R);
        big(RT_H_OWN);
      end;
      go_again(@v);
      load;
      ax_to(RT_R);
      w_pull;
      dropped := array_job_at(JOB_THING, TY_WIDE);
      if tok <> T_ASSIGN then load;
      exit;
    end;
    if (found.k = O_CONST) or (found.k = O_GLOB) or (found.k = O_LOC) then begin
      copy_opnd(@i, @found);
      go_again(@v);
      load;
      ax_to(RT_R);
      copy_opnd(@found, @i);
      load;
    end else begin
      load;
      push_ax(@i);
      go_again(@v);
      load;
      ax_to(RT_R);
      w_pull;
    end;
    dropped := array_job_at(JOB_THING, types[v.t].base);
  until (tok <> T_COMMA) or (cls(found.t) <> K_DYN) or (error <> 0);
  need(T_RBRA, 9);
end;

procedure lg_letter(fixed: byte);
var
  v, i: opnd;
begin
  at_hand(@v);
  next;
  go_whole(23);
  load;
  push_ax(@i);
  need(T_RBRA, 9);
  if tok = T_ASSIGN then begin
    if fixed <> 0 then err(213);
    next;
    go_value_for(TY_CHAR);
    if error <> 0 then exit;
    load;
    low_only;
    b1($48);
    go_again(@v);
    if found.k = O_FAR then dropped := array_job_at(JOB_BORROW, 1);
    address;
    ax_to(RT_R);
    b1($68);
    b2($85, RT_L);
    w_pull;
    big(RT_H_SETC);
    set_(O_AX, TY_NONE, 0);
    exit;
  end;
  go_again(@v);
  load;
  ax_to(RT_R);
  w_pull;
  big(RT_H_CHAR);
  set_(O_AX, TY_CHAR, 0);
end;

{ ---- the built-in functions and procedures ---- }
procedure lg_comma;
begin
  need(T_COMMA, 3);
end;

procedure number_in_ax;
begin
  go_whole(23);
  load;
end;

{ the first one is E;  0: that is not for us }
function of_texts(which: byte): byte;
var
  l, i: opnd;
  t, v1_, v2_, v3_: byte;
begin
  if which = P_POS then begin
    if go_letters(found.t) = 0 then begin
      err(33);
      exit(1);
    end;
    if go_counted(found.t) <> 0 then begin
      job_l := @l;
      dropped := large_job_at(JOB_WAITS, 0);
    end else begin
      string_address;
      l.tmp := found.tmp;
      push_ax(@l);
      l.t := TY_STR;
    end;
    lg_comma;
    go_expr();
    if error <> 0 then exit(1);
    if go_letters(found.t) = 0 then begin
      err(33);
      exit(1);
    end;
    if (go_counted(l.t) <> 0) or (go_counted(found.t) <> 0) then begin
      t := ord((l.t = TY_UNI) or (found.t = TY_UNI));
      job_l := @l;
      dropped := large_job_at(JOB_BOTH, 0);
      if t <> 0 then v1_ := RT_H_UPOS else v1_ := RT_H_POS;
      big(v1_);
    end else begin
      string_address;
      pull_to(RT_R);
      drop(found.tmp);
      drop(l.tmp);
      jsr(RT_SPOS);
    end;
    set_(O_AX, TY_INT, 0);
    exit(1);
  end;
  if go_counted(found.t) = 0 then exit(0);
  t := found.t;
  if (which = P_LENGTH) or (which = P_HIGH) then begin
    w_owns(w_in_hand);
    if t = TY_ANSI then v2_ := RT_H_LEN else v2_ := RT_H_ALEN;
    big(v2_);
    if (which = P_HIGH) and (t <> TY_UNI) then add_ax(65535);
    set_(O_AX, TY_INT, 0);
    exit(1);
  end;
  if which = P_COPY then begin
    job_l := @l;
    dropped := large_job_at(JOB_WAITS, 0);
    if (t <> TY_ANSI) and (tok = T_RPAR) then begin  { all of it }
      const_to(RT_L, 0);
      ax_const(32767);
    end else begin
      lg_comma;
      number_in_ax;
      if t = TY_UNI then add_ax(65535);
      push_ax(@i);
      lg_comma;
      number_in_ax;
      pull_to(RT_L);
    end;
    pull_to(RT_R);
    if t = TY_ANSI then v3_ := RT_H_COPY else v3_ := RT_H_SLICE;
    big(v3_);
    set_(O_AX, t, 0);
    found.tmp := 1;
    exit(1);
  end;
  Result := 0;
end;

{ E: the variable }
procedure delete_;
var
  l, i: opnd;
  v1_: byte;
begin
  go_target(@l);
  lg_comma;
  number_in_ax;
  if l.t = TY_UNI then add_ax(65535);
  push_ax(@i);
  lg_comma;
  number_in_ax;
  pull_to(RT_L);
  variable_to(RT_R, @l);
  if l.t = TY_ANSI then v1_ := RT_H_DEL else v1_ := RT_H_DELA;
  big(v1_);
end;

{ l: what;  E: the variable it goes into }
procedure insert_(l: popnd);
var
  v: opnd;
begin
  go_target(@v);
  lg_comma;
  number_in_ax;
  ax_to(RT_T);
  variable_to(RT_R, @v);
  w_pull;
  if l^.t = TY_UNI then begin
    w_owns(1);
    big(RT_H_U2A);
  end else if l^.t <> TY_ANSI then begin
    big(RT_H_STR);
    drop(l^.tmp);
  end;
  ax_to(RT_L);
  b2($a5, RT_T);
  b2($a6, RT_T + 1);
  big(RT_H_INS);
end;

{ the array at R, a t, has AX things from now on }
procedure resize(t: byte);
var
  e: byte;
  size: word;
begin
  e := types[t].base;
  size := types[e].size;
  table_at := 0;
  if table_job_at(JOB_HAS, e) <> 0 then dropped := table_job_at(JOB_TABLE, e);
  const_to(RT_T, table_at);
  const_to(RT_L, size);
  big(RT_H_ASET);
end;

{ ---- push, pop and insert for arrays ----  d: the array's variable, as keep_address leaves it }
function an_array(d: popnd): byte;
begin
  dropped_psym := go_a_variable(41);
  if read_only <> 0 then err(213);
  if error <> 0 then exit(0);
  if cls(found.t) <> K_DYN then begin
    err(34);
    exit(0);
  end;
  if found.k = O_FAR then dropped := array_job_at(JOB_BORROW, 1);
  go_keep_address(d);
  Result := types[d^.t].base;
end;

procedure array_to_r(d: popnd);
begin
  go_again(d);
  load;
  ax_to(RT_R);
end;

procedure how_many(d: popnd; more: word);
begin
  go_again(d);
  load;
  w_owns(0);
  big(RT_H_ALEN);
  add_ax(more);
end;

{ AX things }
procedure has_now(d: popnd);
var
  i: opnd;
begin
  push_ax(@i);
  go_again(d);
  address;
  ax_to(RT_R);
  w_pull;
  resize(d^.t);
end;

procedure last_one(d: popnd; e: byte);
var
  i: opnd;
begin
  how_many(d, 65535);
  push_ax(@i);
  array_to_r(d);
  w_pull;
  dropped := array_job_at(JOB_THING, e);
end;

procedure nothing_in(h: popnd);
begin
  if go_counted(h^.t) = 0 then exit;
  ax_const(0);
  variable_to(RT_R, h);
  big(RT_H_SET);
end;

procedure push_;
var
  d, h, l: opnd;
  e: byte;
begin
  e := an_array(@d);
  if e = 0 then exit;
  lg_comma;
  hidden(@h, e);
  go_value_for(e);
  if error <> 0 then exit;
  store(@h);
  how_many(@d, 1);
  has_now(@d);
  last_one(@d, e);
  go_target(@l);
  copy_opnd(@found, @h);
  store(@l);
  nothing_in(@h);
  need(T_RPAR, 5);
end;

procedure pop_;
var
  d, h: opnd;
  e: byte;
begin
  need(T_LPAR, 4);
  e := an_array(@d);
  if e = 0 then exit;
  if go_counted(e) = 0 then hidden(@h, e);
  last_one(@d, e);
  if go_counted(e) <> 0 then begin  { it is nobody's then }
    load;
    big(RT_H_DUP);
    push_ax(@h);
  end else store(@h);
  how_many(@d, 65535);
  has_now(@d);
  need(T_RPAR, 5);
  if go_counted(e) <> 0 then begin
    w_pull;
    set_(O_AX, e, 0);
    found.tmp := 1;
  end else copy_opnd(@found, @h);
end;

{ E, whatever it is, in a variable l }
procedure keep_it(l: popnd);
var
  t, k: byte;
begin
  t := found.t;
  k := cls(t);
  if (t = TY_SET) or (k = K_FILE) or (t = 0) then begin
    err(44);
    exit;
  end;
  if (k >= K_INT) and (k <= K_ENUM) and (t <> TY_WIDE) then t := whole_type(t);
  hidden(l, t);
  store(l);
end;

{ the value l goes into the array E, or the things of the array l }
procedure insert_thing(l: popnd);
var
  d, h, one, i: opnd;
  t, e, lent: byte;
begin
  t := found.t;
  e := types[t].base;
  if found.k = O_FAR then dropped := array_job_at(JOB_BORROW, 1);
  go_keep_address(@d);
  if t = TY_UNI then begin
    if go_counted(l^.t) <> 0 then begin
      w_pull;
      set_(O_AX, l^.t, 0);
      found.tmp := 1;
    end else if l^.k = O_HW then begin
      w_pull;
      set_(O_ADR, TY_STR, 0);
      found.tmp := l^.tmp;
    end else copy_opnd(@found, l);
    go_conform(TY_UNI);
    if error <> 0 then exit;
    hidden(@one, TY_UNI);
    store(@one);
  end else if l^.t = t then copy_opnd(@one, l)
  else begin
    hidden(@h, e);
    if l^.t = TY_ANSI then begin
      w_pull;
      set_(O_AX, TY_ANSI, 0);
      found.tmp := 1;
    end else if l^.k = O_HW then begin
      w_pull;
      set_(O_ADR, TY_STR, 0);
      found.tmp := l^.tmp;
    end else copy_opnd(@found, l);
    go_conform(e);
    if error <> 0 then exit;
    store(@h);
    hidden(@one, t);
    ax_const(1);
    has_now(@one);
    last_one(@one, e);
    go_target(@i);
    copy_opnd(@found, @h);
    lent := array_job_at(JOB_GIVE_BACK, 255);
    store(@i);
    dropped := array_job_at(JOB_GIVE_BACK, lent);  { now, not at the end of the statement: the array moves on }
    nothing_in(@h);
  end;
  lg_comma;
  number_in_ax;
  if t = TY_UNI then add_ax(65535);
  push_ax(@i);
  copy_opnd(@found, @one);
  load;
  big(RT_H_DUP);
  push_ax(@h);
  go_again(@d);
  address;
  ax_to(RT_R);
  w_pull;
  ax_to(RT_T);
  w_pull;
  big(RT_H_INSA);
  nothing_in(@one);
end;

{ An array for a parameter "array of": it is copied into the
  program's own memory, and back when that is over (arrays.c) }
procedure opened(var_: byte);
var
  h: array[0..2] of opnd;
  t, e: byte;
begin
  t := found.t;
  e := types[t].base;
  if (var_ <> 0) and (table_job_at(JOB_HAS, e) <> 0) then begin
    err(230);
    exit;
  end;
  hidden(@h[0], t);
  hidden(@h[1], TY_NIL);
  hidden(@h[2], TY_WORD);
  store(@h[0]);
  copy_opnd(@found, @h[0]);
  load;
  big(RT_H_BYTES);
  set_(O_AX, TY_WORD, 0);
  store(@h[2]);
  copy_opnd(@found, @h[2]);
  load;
  jsr(RT_NEW);
  set_(O_AX, TY_NIL, 0);
  store(@h[1]);
  array_to_r(@h[0]);
  copy_opnd(@found, @h[1]);
  load;
  big(RT_H_OUT);
  copy_opnd(@found, @h[1]);
  load;
  jsr(RT_PUSH2);
  how_many(@h[0], 65535);
  jsr(RT_PUSH2);
  job_l := @h[0];
  dropped := array_job_at(JOB_OPENED, var_);
end;

procedure set_length;
var
  l: opnd;
begin
  dropped_psym := go_a_variable(41);
  if read_only <> 0 then err(213);
  if error <> 0 then exit;
  if (go_counted(found.t) = 0) and (cls(found.t) <> K_STRING) then begin
    err(34);
    exit;
  end;
  if found.k = O_FAR then dropped := array_job_at(JOB_BORROW, 1);
  go_target(@l);
  lg_comma;
  number_in_ax;
  variable_to(RT_R, @l);
  if cls(l.t) = K_DYN then resize(l.t)
  else begin
    if l.t = TY_ANSI then big(RT_H_SLEN)
    else b2($92, RT_R);
  end;
  need(T_RPAR, 5);
end;

procedure read_begins;
var
  l: opnd;
begin
  go_keep_address(@reading);
  go_again(@reading);
  go_target(@l);
  ax_const(0);
  variable_to(RT_R, @l);
  big(RT_H_SET);
end;

{ up to 255 letters, until there were less }
procedure read_goes_on(top: word);
begin
  jsr(RT_ROOM);
  b2($a5, RT_SP);
  b2($a6, RT_SP + 1);
  b2($a0, 255);
  b2($84, RT_L);
  jsr(RT_RDSTR);
  b2($a5, RT_SP);
  b2($a6, RT_SP + 1);
  big(RT_H_STR);
  b1($48);
  b1($da);
  go_again(@reading);
  address;
  ax_to(RT_R);
  b1($fa);
  b1($68);
  big(RT_H_APP);
  b1($4a);
  b2($90, 3);
  b3($4c, top);
  dropped := label_;
end;

function large_words_at(job: byte; x: byte): byte;
var
  l: popnd;
  r: byte;
begin
  l := job_l;
  r := 0;
  deeper(8);
  case job of
    JOB_INDEX: things;
    JOB_LETTER: lg_letter(x);
    JOB_FUNCTION: r := of_texts(x);
    JOB_DELETE: delete_;
    JOB_INSERT: insert_(l);
    JOB_READ: read_begins;
    JOB_READ_ON: read_goes_on(l^.v);
    JOB_SETLENGTH: set_length;
    JOB_KEEP_IT: keep_it(l);
    JOB_INSERT_THING: insert_thing(l);
    JOB_PUSH: push_;
    JOB_POP: pop_;
    JOB_OPEN: opened(x);
  end;
  dec(deep, 8);
  Result := r;
end;

end.
