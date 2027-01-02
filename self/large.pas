unit Large;
{ large.c: ansistring, a text of any length.  What does the work when the program runs is src/run/65c02/heap.s.  A
  variable has two bytes: the number of a piece of the large heap, 0 for an empty text.  Several may have the same
    piece; it is copied when one of them changes it.  E.tmp is 1 when E is a text in AX that no variable has: whoever
      uses it lets it go.  All this has one door, as class.c has, and tables.c another one.  large_used is 0 until
        the word ansistring is read, so other programs do not come here. }
{$B-,R-}
interface
uses Kinds, Scan, Gen, Tables, Arrays;

function large_job_at(job: byte; x: byte): byte;

implementation

const
  JOB_FAR_STORE = 2;
  JOB_HAS = 2;
  JOB_TABLE = 3;
  JOB_THING = 7;
  JOB_WAITS = 11;
  JOB_JOINED = 12;
  JOB_BEHIND = 13;
  JOB_SHORTER = 14;
  JOB_STORE = 15;
  JOB_GIVEN = 16;
  JOB_TEXT_MADE = 17;
  JOB_WRITE = 20;
  JOB_WRITE_ON = 21;
  JOB_OWNED = 22;
  JOB_BOTH = 23;
  JOB_AVAIL = 24;
  JOB_NEXT_ONE = 25;
  JOB_WIDE = 26;
  JOB_RECORD = 27;
  K_DYN = 13;
  O_CONST = 0;
  O_GLOB = 1;
  O_LOC = 2;
  O_ADR = 3;
  O_AX = 5;
  O_FAC = 6;
  O_TEXT = 10;
  O_FAR = 13;
  RT_H_A2U = $5c;
  RT_H_AVAIL = $32;
  RT_H_C2W = $62;
  RT_H_CAT = $c;
  RT_H_CHAR = $12;
  RT_H_CHR = 8;
  RT_H_CMP = $e;
  RT_H_DUP = 0;
  RT_H_JOIN = $50;
  RT_H_PUSH = $a;
  RT_H_RASG = $34;
  RT_H_REC = $28;
  RT_H_SET = 4;
  RT_H_STR = 6;
  RT_H_U2A = $5e;
  RT_H_UCMP = $64;
  RT_H_W2U = $60;
  RT_H_WFIRST = $2c;
  RT_H_WMORE = $30;
  RT_H_WNEXT = $2e;
  RT_L = $2a;
  RT_OUTSTR = $58;
  RT_PUSH2 = $8d4;
  RT_R = $28;
  RT_SP = $10;
  RT_STRBUF = $18d9;
  RT_T = $4a;
  T_PLUS = 5;
  T_EQ = 9;
  T_LE = 14;
  TY_CHAR = 3;
  TY_STR = 6;
  TY_LONG = 13;
  TY_ANSI = 17;
  TY_WIDE = 18;
  TY_UNI = 19;


procedure owns(which: byte);
begin
  if which <> 0 then begin
    b2($a0, which);
    b2($84, RT_L);
  end else b2($64, RT_L);
end;

procedure pull;
begin
  b2($68, $fa);
end;

{ table_at;  0: there are no such texts in it }
function its_table(t: byte): byte;
begin
  if table_job_at(JOB_HAS, t) = 0 then exit(0);
  dropped := table_job_at(JOB_TABLE, t);
  Result := 1;
end;

{ ---- values ---- }
function mine: byte;
begin
  Result := ord((found.k = O_AX) and (found.tmp <> 0));
end;

{ the text E to AX;  has nobody else got it? }
function in_hand: byte;
var
  m: byte;
begin
  m := mine;
  load;
  Result := m;
end;

procedure lg_result;
begin
  set_(O_AX, TY_ANSI, 0);
  found.tmp := 1;
end;

{ the letter E as a widechar }
procedure widened;
begin
  if found.k = O_CONST then begin
    if found.v >= 192 then inc(found.v, 848);
    found.t := TY_WIDE;
    exit;
  end;
  load;
  big(RT_H_C2W);
  set_(O_AX, TY_WIDE, 0);
end;

procedure uni_result;
begin
  set_(O_AX, TY_UNI, 0);
  found.tmp := 1;
end;

{ E, a text of any kind, as one in AX that is nobody's }
procedure owned;
begin
  if found.t = TY_WIDE then begin
    load;
    big(RT_H_W2U);
    uni_result;
  end;
  if found.t = TY_UNI then begin
    owns(in_hand);
    big(RT_H_U2A);
  end else if found.t = TY_ANSI then begin
    if in_hand = 0 then big(RT_H_DUP);
  end else if (found.k = O_TEXT) and (tstr[0] = 0) then ax_const(0)
  else if found.t = TY_CHAR then begin
    load;
    big(RT_H_CHR);
  end else begin
    if go_letters(found.t) = 0 then begin
      err(44);
      exit;
    end;
    string_address;
    drop(found.tmp);
    big(RT_H_STR);
  end;
  lg_result;
end;

{ the same as a unicodestring }
procedure own_uni;
begin
  if found.t = TY_WIDE then begin
    load;
    big(RT_H_W2U);
  end else if found.t = TY_UNI then begin
    if in_hand = 0 then big(RT_H_DUP);
  end else begin
    owned;
    owns(1);
    big(RT_H_A2U);
  end;
  uni_result;
end;

{ the text E lg_waits for the right side }
procedure lg_waits(l: popnd);
begin
  l^.t := found.t;
  l^.tmp := in_hand;
  if l^.tmp = 0 then begin
    big(RT_H_DUP);  { (or something there might change the variable) }
  end;
  push_ax(l);
end;

{ l and E, one of them such a text: AX, R, and L says who is nobody's }
procedure both_(l: popnd);
var
  second, first: byte;
begin
  second := 0;
  first := 1;
  if (l^.t = TY_UNI) or (found.t = TY_UNI) then begin  { then both are made one }
    own_uni;
    ax_to(RT_R);
    if l^.k = O_CONST then ax_const(l^.v)
    else pull;
    if l^.t = TY_WIDE then big(RT_H_W2U)
    else if l^.t <> TY_UNI then begin
      if l^.t = TY_CHAR then big(RT_H_CHR)
      else if l^.t <> TY_ANSI then begin
        big(RT_H_STR);
        drop(l^.tmp);
      end;
      owns(1);
      big(RT_H_A2U);
    end;
    owns(3);
    exit;
  end;
  if l^.t = TY_ANSI then begin
    if (l^.v = here) and (l^.tmp = 0) and (error = 0) and ((found.k = O_GLOB) or (found.k = O_LOC) or (found.k
        = O_TEXT) or (found.k = O_CONST)) then begin
      dec(here, 7);  { nothing happened meanwhile }
      push_ax(l);
      first := 0;
    end;
    if found.t = TY_ANSI then begin
      if in_hand <> 0 then second := 2;
    end else begin
      owned;
      second := 2;
    end;
    ax_to(RT_R);
    pull;
  end else begin
    if in_hand <> 0 then second := 2;
    ax_to(RT_R);
    if l^.k = O_CONST then ax_const(l^.v)
    else pull;
    if l^.t = TY_CHAR then big(RT_H_CHR)
    else begin
      big(RT_H_STR);
      drop(l^.tmp);
    end;
  end;
  owns(first or second);
end;

procedure joined_(op: byte; l: popnd);
var
  v1_: byte;
begin
  if error <> 0 then exit;
  if (l^.t = TY_UNI) or (found.t = TY_UNI) then begin
    if (go_letters(l^.t) = 0) and (l^.t <> TY_WIDE) or (go_letters(found.t) = 0) and (found.t <> TY_WIDE) then begin
      err(44);
      exit;
    end;
    both_(l);
    if op = T_PLUS then begin
      big(RT_H_JOIN);
      uni_result;
    end else if (op >= T_EQ) and (op <= T_LE) then begin
      big(RT_H_UCMP);
      go_by_order(op);
    end else err(47);
    exit;
  end;
  if (cls(l^.t) = K_DYN) or (cls(found.t) = K_DYN) then begin
    if l^.t <> found.t then begin
      err(44);
      exit;
    end;
    if op <> T_PLUS then begin
      err(47);
      exit;
    end;
    if in_hand <> 0 then v1_ := 3 else v1_ := 1;
    op := v1_;
    ax_to(RT_R);
    pull;
    owns(op);
    big(RT_H_JOIN);
    set_(O_AX, l^.t, 0);
    found.tmp := 1;
    exit;
  end;
  if (go_letters(l^.t) = 0) or (go_letters(found.t) = 0) then begin
    err(44);
    exit;
  end;
  both_(l);
  if op = T_PLUS then begin
    big(RT_H_CAT);
    lg_result;
  end else if (op >= T_EQ) and (op <= T_LE) then begin
    big(RT_H_CMP);
    go_by_order(op);
  end else err(47);
end;

{ the string on the stack, and E behind it }
procedure behind_;
var
  m, v1_: byte;
begin
  if (go_letters(found.t) = 0) and (found.t <> TY_WIDE) then begin
    err(44);
    exit;
  end;
  if (found.t = TY_UNI) or (found.t = TY_WIDE) then begin
    own_uni;
    m := 2;
  end else m := 0;
  m := m or in_hand;
  ax_to(RT_R);
  b2($a5, RT_SP);
  b2($a6, RT_SP + 1);
  b1($ca);
  big(RT_H_STR);
  drop(1);
  if m and 2 <> 0 then begin
    owns(1);
    big(RT_H_A2U);
    owns(3);
    big(RT_H_JOIN);
    uni_result;
    exit;
  end;
  if m <> 0 then v1_ := 3 else v1_ := 1;
  owns(v1_);
  big(RT_H_CAT);
  lg_result;
end;

{ as a string of up to 255 letters, on the stack }
procedure shorter;
begin
  if go_letters(found.t) = 0 then begin
    err(44);
    exit;
  end;
  if found.t = TY_UNI then owned;
  owns(in_hand);
  big(RT_H_PUSH);
  set_(O_ADR, TY_STR, 0);
  found.tmp := 1;
end;

{ the array E in AX, as one that is nobody's }
procedure owned_array;
var
  t: byte;
begin
  t := found.t;
  if in_hand = 0 then big(RT_H_DUP);
  set_(O_AX, t, 0);
  found.tmp := 1;
end;

procedure own_it(t: byte);
begin
  if t = TY_ANSI then owned
  else if t = TY_UNI then own_uni
  else owned_array;
end;

function store_large(l: popnd): byte;
var
  table: word;
begin
  if l^.k = O_FAR then begin
    if go_counted(l^.t) <> 0 then own_it(l^.t);
    if array_job_at(JOB_FAR_STORE, 0) <> 0 then exit(1);
  end;
  if go_counted(l^.t) <> 0 then begin
    if (found.k = O_CONST) and (found.t = TY_CHAR) then begin
      load;
      found.t := TY_CHAR;
    end;
    own_it(l^.t);
    variable_to(RT_R, l);
    big(RT_H_SET);
    exit(1);
  end;
  if its_table(l^.t) = 0 then exit(0);
  table := table_at;
  load;
  variable_to(RT_R, l);
  const_to(RT_L, types[l^.t].size);
  const_to(RT_T, table);
  big(RT_H_RASG);
  Result := 1;
end;

{ E as a value parameter.  1: nothing more is to be done }
function lg_given(t: byte): byte;
var
  table: word;
begin
  if go_counted(t) <> 0 then begin
    own_it(t);
    jsr(RT_PUSH2);
    exit(1);
  end;
  if its_table(t) = 0 then exit(0);
  table := table_at;
  load;
  const_to(RT_R, table);
  owns(2);
  big(RT_H_REC);
  set_(O_ADR, t, 0);
  Result := 0;
end;

{ AX, which stays, is where one begins or ends }
procedure record_at_ax(t: byte; job: byte);
begin
  if its_table(t) = 0 then exit;
  const_to(RT_R, table_at);
  owns(job);
  big(RT_H_REC);
end;

{ str: what is in STRBUF goes to the variable E }
procedure text_made;
var
  l: opnd;
begin
  go_target(@l);
  b2($64, RT_OUTSTR);
  ax_const(RT_STRBUF);
  big(RT_H_STR);
  if l.t = TY_UNI then begin
    owns(1);
    big(RT_H_A2U);
  end;
  variable_to(RT_R, @l);
  big(RT_H_SET);
end;

{ Two doors: those of the first read no words.  (If they did, everything that uses them would be called within
  itself, for all that oscar64 knows, and it makes much longer code of that.) }
function large_job_at(job: byte; x: byte): byte;
var
  l: popnd;
begin
  l := job_l;
  case job of
    JOB_OWNED: own_it(x);
    JOB_BOTH: both_(l);
    JOB_WAITS: lg_waits(l);
    JOB_JOINED: joined_(x, l);
    JOB_BEHIND: behind_;
    JOB_SHORTER: shorter;
    JOB_STORE: exit(store_large(l));
    JOB_GIVEN: exit(lg_given(x));
    JOB_TEXT_MADE: text_made;
    JOB_WRITE: begin
      owns(in_hand);
      big(RT_H_WFIRST);
      l^.v := label_;
      big(RT_H_WNEXT);
    end;
    JOB_WRITE_ON: begin
      big(RT_H_WMORE);
      l^.v := jump($f0);
    end;
    JOB_WIDE: widened;
    JOB_AVAIL: begin
      big(RT_H_AVAIL);
      set_(O_FAC, TY_LONG, 0);
    end;
    JOB_NEXT_ONE: begin
      if x <> 0 then dropped := array_job_at(JOB_THING, x)
      else begin
        add_ax(1);
        big(RT_H_CHAR);
        set_(O_AX, TY_CHAR, 0);
      end;
    end;
    else
      record_at_ax(x, job - JOB_RECORD);
  end;
  Result := 0;
end;

begin
  go_large_job_at := large_job_at;
end.
