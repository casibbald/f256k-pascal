unit Own;
{ own.c: the parameters in headings;  operators for
  one's own types.   operator + (a, b: vector): vector;  Such a procedure's name is five signs that nobody can write:
    1, which operator, the types of both sides, 1.  Its parameters are like const ones. }
{$B-,R-}
interface
uses Kinds, Scan, Names, Gen, Tables, Expr, Logic, Headings, Calls;

procedure parameters(self_: psym);
function own_begins: byte;
procedure own_named;
procedure own_operator(op: byte; l: popnd);

implementation

const
  F_FORWARD = 1;
  JOB_LAST = 11;
  K_REAL = 5;
  K_STRING = 6;
  K_ARRAY = 7;
  K_RECORD = 8;
  K_FILE = 11;
  K_LONG = 15;
  O_LOC = 2;
  O_ADR = 3;
  O_IDX = 4;
  O_AX = 5;
  O_STK = 7;
  O_LIST = 9;
  O_HW = 11;
  RT_FPUSH = $1c0a;
  RT_LPUSH = $834;
  RT_PUSH1 = $8cb;
  RT_PUSH2 = $8d4;
  S_VAR = 3;
  S_REF = 4;
  S_CVAL = 5;
  S_CREF = 6;
  S_PROC = 9;
  T_PLUS = 5;
  T_MINUS = 6;
  T_EQ = 9;
  T_NE = 10;
  T_LE = 14;
  T_LPAR = 15;
  T_RPAR = 16;
  T_SEMI = 20;
  T_COLON = 21;
  T_AND = 33;
  T_ARRAY = 34;
  T_CONST = 37;
  T_DIV = 38;
  T_MOD = 53;
  T_OF = 56;
  T_OR = 57;
  T_SHL = 65;
  T_SHR = 66;
  T_VAR = 72;
  T_XOR = 75;
  TY_INT = 1;
  TY_BOOL = 4;
  TY_REAL = 5;
  TY_STR = 6;
  TY_LONG = 13;
  TY_Q8 = 15;
  TY_Q12 = 16;
  TY_FIRST = 20;
  instead: array[0..3] of byte = (TY_LONG, TY_REAL, TY_Q8, TY_Q12);
var
  right: opnd;


{ ---- headings ---- }
function open_type: byte;
var
  e, i: byte;
begin
  next;
  need(T_OF, 15);
  e := named_type;
  if error <> 0 then exit(0);
  if (types[e].size = 0) or (cls(e) = K_FILE) then begin
    err(36);
    exit(0);
  end;
  i := TY_FIRST;
  while i <> type_n do begin
    if (types[i].kind = K_ARRAY) and (types[i].size = 0) and (types[i].base = e) then exit(i);
    inc(i);
  end;
  i := new_type(K_ARRAY, e, 0, 0, 0);
  types[i].index := TY_INT;
  Result := i;
end;

procedure parameters(self_: psym);
var
  s: psym;
  n, k, t, c: byte;
  to_: word;
begin
  to_ := params_size;  { (a method has something before them) }
  if tok = T_LPAR then begin
    repeat
      next;
      k := S_VAR;
      if tok = T_VAR then begin
        k := S_REF;
        next;
      end else if tok = T_CONST then begin
        k := S_CVAL;
        next;
      end;
      n := name_list(0, k, @s);
      if error <> 0 then exit;
      inc(self_^.n, n);
      need(T_COLON, 2);
      if tok = T_ARRAY then begin
        t := open_type;
        if k = S_VAR then begin
          k := S_CVAL;  { (not copied, so not to be changed) }
        end;
      end else t := named_type;
      if error <> 0 then exit;
      c := cls(t);
      if (own_heading <> 0) and (k = S_VAR) then k := S_CVAL;
      if (k <> S_REF) and (c = K_FILE) then begin
        err(67);
        exit;
      end;
      if (k = S_CVAL) and ((c = K_STRING) or (c = K_ARRAY) or (c = K_RECORD)) then k := S_CREF;
      while n <> 0 do begin
        s^.typ := t;
        s^.kind := k;
        s^.val_ := to_;
        inc(to_, place_of(k, t));
        s := follow(s);
        dec(n);
      end;
      next;
    until tok <> T_SEMI;
    need(T_RPAR, 5);
  end;
  params_size := to_;
end;

{ ---- operators ---- }
function side(t: byte): byte;
var
  v1_: byte;
begin
  if cls(t) = K_STRING then v1_ := TY_STR else v1_ := host(t);
  Result := v1_;
end;

function named(op: byte; a: byte; b: byte): psym;
begin
  tname[0] := 1;
  tname[1] := op;
  tname[2] := a;
  tname[3] := b;
  tname[4] := 1;
  tname_len := 5;
  Result := find(0);
end;

{ After the word operator: tname, for now without the types;  the one that waits for its body, 0: this is a new one.
  When there are several, their bodies must come in the order of their headings: the types are not read yet }
function own_begins: byte;
var
  s, end_: psym;
  w: pbyte;
  i, op, v1_: byte;
begin
  s := names_at(names_first);  { (as a number in the program oscar64 makes 0 of its address) }
  end_ := names_at(names_top);
  op := tok;
  job_sym := nil;
  if ((op < T_PLUS) or (op > T_LE)) and (op <> T_DIV) and (op <> T_MOD) and (op <> T_AND) and (op <> T_OR) and (op
      <> T_XOR) and (op <> T_SHL) and (op <> T_SHR) then begin
    err(229);
    exit(0);
  end;
  if level <> 1 then err(229);
  dropped_psym := named(op, 0, 0);
  if in_interface <> 0 then exit(0);
  while s <> end_ do begin
    if (s^.kind = S_PROC) and (s^.unit_ = unit_now) and (s^.flag and F_FORWARD <> 0) then begin
      w := @s^.name[0];
      if (w[0] = 1) and (w[1] = op) then begin
        job_sym := s;
        exit(1);
      end;
    end;
    if s^.kind = S_PROC then v1_ := s^.n else v1_ := 0;
    i := v1_;
    s := follow(s);
    while i <> 0 do begin
      s := follow(s);
      dec(i);
    end;
  end;
  Result := 0;
end;

{ its heading was read: job_sym gets its whole name }
procedure own_named;
var
  s, p: psym;
  w: pbyte;
  a, b, op, n: byte;
begin
  s := job_sym;
  p := follow(s);
  b := 0;
  n := s^.n;
  if error <> 0 then exit;
  if (s^.typ = 0) or (n = 0) or (n > 2) then begin
    err(229);
    exit;
  end;
  w := @s^.name[0];
  op := w[1];
  if (n = 1) and (op <> T_MINUS) then begin
    err(229);
    exit;
  end;
  a := side(p^.typ);
  if n = 2 then begin
    p := follow(p);
    b := side(p^.typ);
  end;
  p := named(op, a, b);
  if p <> nil then if p^.unit_ = unit_now then err(43);
  w[2] := a;
  w[3] := b;
end;

{ E as the next parameter }
procedure give(kind: byte; t: byte);
var
  k: byte;
  v1_: integer;
begin
  if kind = S_CREF then begin
    address;
    jsr(RT_PUSH2);
    exit;
  end;
  conform(t);
  k := cls(t);
  if (k = K_STRING) or (error <> 0) then begin
    err(62);
    exit;
  end;
  load;
  if k = K_REAL then jsr(RT_FPUSH)
  else if k >= K_LONG then jsr(RT_LPUSH)
  else begin
    if types[t].size = 1 then v1_ := RT_PUSH1 else v1_ := RT_PUSH2;
    jsr(v1_);
  end;
end;

{ a whole number does where a real or the like is wanted, and a real for a fixed point }
function fitting(op: byte; a: byte; b: byte): psym;
var
  s: psym;
  i: byte;
begin
  s := named(op, a, b);
  i := ord((a = TY_REAL) or (b = TY_REAL));
  while (s = nil) and (i <> 4) do begin
    if (a = TY_INT) or (a = TY_REAL) then s := named(op, instead[i], b);
    if (b = TY_INT) or (b = TY_REAL) then s := named(op, a, instead[i]);
    inc(i);
  end;
  Result := s;
end;

{ l op E;  l->k O_LIST: only op E }
procedure own_operator(op: byte; l: popnd);
var
  s: psym;
  h: heading;
  a, b, one, turned, t, v1_: byte;
  to_: word;
begin
  one := ord(l^.k = O_LIST);
  turned := 0;
  if error <> 0 then exit;
  if (fresh <> 0) and (found.k = O_ADR) then given_back(found.t);
  b := side(found.t);
  a := side(l^.t);
  if one <> 0 then begin
    a := b;
    b := 0;
  end;
  s := fitting(op, a, b);
  if (s = nil) and (op = T_NE) then begin
    s := fitting(T_EQ, a, b);
    turned := 1;
  end;
  if s = nil then begin
    if one <> 0 then v1_ := 25 else v1_ := 62;
    err(v1_);
    exit;
  end;
  to_ := s^.val_;
  t := s^.typ;
  heading_of(@h, s);
  param(@h);
  if one = 0 then begin
    if found.k <= O_LOC then copy_opnd(@right, @found)
    else if (found.k = O_ADR) or (found.k = O_IDX) then keep_address(@right)
    else begin
      hidden(@right, found.t);
      store(@right);
    end;
    if l^.k = O_STK then begin  { it is where it must be }
      if l^.t <> p_type then begin
        err(62);
        exit;
      end;
    end else begin
      if l^.k = O_HW then begin
        t := l^.t;
        b1($68);
        b1($fa);
        set_(O_AX, t, 0);
        t := s^.typ;
      end else again(l);
      give(p_kind, p_type);
    end;
    param(@h);
    again(@right);
  end;
  give(p_kind, p_type);
  dropped := table_job_at(JOB_LAST, 0);
  if error <> 0 then exit;
  jsr(to_);
  given_back(t);
  if turned <> 0 then begin
    load;
    b2($49, 1);
    set_(O_AX, TY_BOOL, 0);
  end;
end;

begin
  go_parameters := parameters;
  go_own_operator := own_operator;
end.
