unit Terms;
{ terms.c: pieces of expressions that are not needed often: constants, sets, and pointers that go a step on.  Others
  call them without the _: rare.h. }
{$B-,R-}
interface
uses Kinds, Scan, Names, Gen, Expr;

procedure times(t: byte);
procedure further;
procedure set_of;
function constant: byte;

implementation

const
  K_INT = 1;
  K_PTR = 10;
  O_CONST = 0;
  O_ADR = 3;
  O_STK = 7;
  P_PI = 96;
  RT_MUL = $5eb;
  RT_R = $28;
  RT_SETADD = $1793;
  RT_SETNEW = $1768;
  RT_SETRANGE = $17aa;
  S_CONST = 1;
  S_STD = 10;
  T_ID = 1;
  T_INT = 2;
  T_REAL = 3;
  T_STR = 4;
  T_PLUS = 5;
  T_MINUS = 6;
  T_RBRA = 18;
  T_COMMA = 19;
  T_RANGE = 24;
  T_CARET = 25;
  TY_INT = 1;
  TY_CHAR = 3;
  TY_REAL = 5;
  TY_STR = 6;
  TY_SET = 8;
  TY_WORD = 11;
  TY_LONG = 13;
  TY_CARD = 14;


{ E times the size of what a t points to }
procedure times(t: byte);
var
  size: word;
begin
  size := types[types[t].base].size;
  if (size > 1) and (found.k <> O_CONST) then load;
  if (size > 1) or (types[found.t].size <> 1) then begin
    found.t := TY_INT;  { (else a variable of one byte stays one) }
  end;
  if size < 2 then exit;
  if found.k = O_CONST then begin
    found.v := found.v * size;
    exit;
  end;
  const_to(RT_R, size);
  jsr(RT_MUL);
end;

procedure point_on(l: popnd);
begin
  if cls(found.t) <> K_INT then begin
    err(23);
    exit;
  end;
  times(l^.t);
  go_whole_op(T_PLUS, l);
end;

{ pointer [ expression ] }
procedure further;
var
  l: opnd;
begin
  if types[found.t].base = 0 then begin
    err(44);
    exit;
  end;
  load;
  copy_opnd(@l, @found);
  push_ax(@l);
  next;
  deeper(6);
  expr;
  dec(deep, 6);
  if error <> 0 then exit;
  point_on(@l);
  set_(O_ADR, types[l.t].base, 0);
  need(T_RBRA, 9);
end;

{ [a, b..c] }
procedure set_of;
var
  l: opnd;
  base: byte;
begin
  base := 0;
  next;
  jsr(RT_SETNEW);
  if tok <> T_RBRA then begin
    while true do begin
      expr;
      if (plain(found.t) = 0) or (cls(found.t) = K_PTR) then err(31);
      if (base <> 0) and (host(found.t) <> base) then err(44);
      base := host(found.t);
      load;
      if tok = T_RANGE then begin
        push_ax(@l);
        next;
        expr;
        if host(found.t) <> base then err(44);
        pair(@l, RT_R);
        jsr(RT_SETRANGE);
      end else jsr(RT_SETADD);
      if tok <> T_COMMA then break;
      next;
    end;
  end;
  need(T_RBRA, 9);
  set_(O_STK, TY_SET, 0);
  found.lev := base;
end;

function constant: byte;
var
  s: psym;
  minus, sign, i, k, t, v1_, v2_, v3_, v5_: byte;
  p: pbyte;
  v4_: word;
begin
  minus := 0;
  sign := 0;
  t := TY_INT;
  if (tok = T_MINUS) or (tok = T_PLUS) then begin
    minus := ord(tok = T_MINUS);
    sign := 1;
    next;
  end;
  if tok = T_CARET then control_text;
  if tok = T_INT then begin
    if twide <> 0 then begin
      v2_ := TY_WORD
    end else begin
      if tlong <> 0 then v1_ := tlong else v1_ := TY_INT;
      v2_ := v1_
    end;
    t := v2_;
  end else if tok = T_REAL then t := TY_REAL
  else if tok = T_STR then t := TY_STR
  else if tok = T_ID then begin
    s := find(0);
    if s = nil then begin
      err(41);
      exit(t);
    end;
    if (s^.kind = S_STD) and (s^.val_ = P_PI) then begin
      t := TY_REAL;
      i := 0;
      while i <> 6 do begin
        treal[i] := pi_bytes[i];
        inc(i);
      end;
    end else begin
      if s^.kind <> S_CONST then begin
        err(41);
        exit(t);
      end;
      t := s^.typ;
      tval := integer(s^.val_);
      thigh := s^.ext;
      p := behind(s);
      if t = TY_REAL then begin
        i := 0;
        while i <> 6 do begin
          treal[i] := p[i];
          inc(i);
        end;
      end else if t = TY_STR then begin
        k := p[0];
        i := 0;
        while i <> k do begin
          inc(i);
          tstr[i] := p[i];
        end;
        tstr[0] := k;
      end;
    end;
  end else begin
    err(41);
    exit(t);
  end;
  if (t = TY_STR) and (tstr[0] = 1) then begin
    t := TY_CHAR;
    tval := tstr[1];
  end;
  if (sign <> 0) and (is_number(t) = 0) then err(25);
  if minus <> 0 then begin
    if t = TY_REAL then begin
      if treal[0] <> 0 then treal[5] := treal[5] xor $80;
    end else begin
      c_lo := tval;
      c_hi := thigh;
      if t = TY_CARD then v3_ := TY_CARD else v3_ := TY_LONG;
      go_constant_to(t, v3_);
      if (c_hi > 32768) or (c_hi = 32768) and (c_lo <> 0) then err(56);
      c_lo := 0 - c_lo;
      c_hi := not c_hi;
      if c_lo = 0 then inc(c_hi);
      if c_lo and 32768 <> 0 then v4_ := 65535 else v4_ := 0;
      if c_hi = v4_ then v5_ := TY_INT else v5_ := TY_LONG;
      t := v5_;
      tval := integer(c_lo);
      thigh := c_hi;
    end;
  end;
  Result := t;  { (the word itself is still the one in hand: the value lies where the next would go) }
end;

begin
  go_further := further;
  go_set_of := set_of;
end.
