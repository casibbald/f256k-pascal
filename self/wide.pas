unit Wide;
{ wide.c: numbers that are not simply two bytes: longint and cardinal (four bytes), Q8.8 (two, in 256ths) and Q12.12
  (four, in 4096ths); how one kind becomes another; and how numbers are read from the source.  What they do while the
    program runs is in src/run/65c02/long.s. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Gen, Expr, Logic;

procedure number;
procedure constant_to(c: byte; t: byte);
procedure convert(t: byte; cast: byte);
procedure wide(op: byte; l: popnd);
procedure negative;
function of_wide(which: byte): byte;
procedure inc_wide(down: byte);
procedure for_wide(w: pwide_for);
procedure end_wide(w: pwide_for);
function write_wide: byte;
procedure read_wide(v: popnd);
procedure val_wide(tmp: byte);
procedure limit(t: byte; high_: byte);

implementation

const
  K_INT = 1;
  K_REAL = 5;
  K_Q8 = 14;
  K_LONG = 15;
  K_Q12 = 16;
  O_CONST = 0;
  O_AX = 5;
  O_FAC = 6;
  O_STK = 7;
  P_ABS = 65;
  P_ORD = 83;
  P_ROUND = 87;
  P_SQR = 90;
  P_TRUNC = 94;
  RT_APOP = $1c21;
  RT_FADD = $1cea;
  RT_FAR = $394;
  RT_FCMP = $1ee3;
  RT_FDIV = $1edb;
  RT_FMUL = $1dd5;
  RT_FNEG = $1cdd;
  RT_FSUB = $1ce7;
  RT_I2F = $1c76;
  RT_I2L = $866;
  RT_I2LPUSH = $84a;
  RT_I2PUSH = $1cb1;
  RT_L = $2a;
  RT_LBIN = $876;
  RT_LH = $30;
  RT_LPUSH = $834;
  RT_L_2F = $d4;
  RT_L_ABS = $c4;
  RT_L_ADD = $a6;
  RT_L_AND = $b4;
  RT_L_CMP = $be;
  RT_L_DEC = $c8;
  RT_L_DIV = $ac;
  RT_L_F2L = $dc;
  RT_L_F2LR = $de;
  RT_L_F2Q = $e0;
  RT_L_F2Q8 = $e2;
  RT_L_INC = $c6;
  RT_L_ITOQ = $e8;
  RT_L_MIX = $f8;
  RT_L_MOD = $ae;
  RT_L_MUL = $aa;
  RT_L_NEG = $c0;
  RT_L_OR = $b6;
  RT_L_PARSE = $f4;
  RT_L_Q2F = $d8;
  RT_L_Q82F = $da;
  RT_L_Q8TOQ = $e4;
  RT_L_QADD = $ca;
  RT_L_QCMP = $d2;
  RT_L_QDIV = $d0;
  RT_L_QMUL = $ce;
  RT_L_QROUND = $ec;
  RT_L_QSUB = $cc;
  RT_L_QTOQ8 = $e6;
  RT_L_QTRUNC = $ea;
  RT_L_SHL = $ba;
  RT_L_SHR = $bc;
  RT_L_SUB = $a8;
  RT_L_U2F = $d6;
  RT_L_UDIV = $b0;
  RT_L_UMOD = $b2;
  RT_L_WLONG = $ee;
  RT_L_WQ = $f2;
  RT_L_WULONG = $f0;
  RT_L_XOR = $b8;
  RT_NEGATE = $69a;
  RT_PUSH2 = $8d4;
  RT_QMUL = $898;
  RT_R = $28;
  RT_RDINT = $135a;
  RT_RDLONG = $1373;
  RT_RDREAL = $137e;
  RT_ROUND = $1f2c;
  RT_SASG = $15bc;
  RT_STRBUF = $18d9;
  RT_TRUNC = $1f45;
  RT_U2F = $1c72;
  RT_U2L = $869;
  RT_U2LPUSH = $84d;
  RT_U2PUSH = $1cad;
  T_INT = 2;
  T_REAL = 3;
  T_PLUS = 5;
  T_MINUS = 6;
  T_STAR = 7;
  T_SLASH = 8;
  T_EQ = 9;
  T_NE = 10;
  T_GE = 12;
  T_LE = 14;
  T_COMMA = 19;
  T_COLON = 21;
  T_AND = 33;
  T_DIV = 38;
  T_DOWNTO = 40;
  T_MOD = 53;
  T_OR = 57;
  T_SHL = 65;
  T_SHR = 66;
  T_TO = 69;
  T_XOR = 75;
  TY_INT = 1;
  TY_REAL = 5;
  TY_WORD = 11;
  TY_LONG = 13;
  TY_CARD = 14;
  TY_Q8 = 15;
  TY_Q12 = 16;
  real_ops: array[0..3] of word = (RT_FADD, RT_FSUB, RT_FMUL, RT_FDIV);
  long_ops: array[0..7] of byte = (RT_L_ADD, RT_L_SUB, RT_L_MUL, 0, RT_L_QADD, RT_L_QSUB, RT_L_QMUL, RT_L_QDIV);
var
  four: array[0..3] of byte;


{ the left one on the program's stack, the right one in hand }
procedure real_both(l: popnd);
var
  v1_: integer;
begin
  if cls(l^.t) <> K_REAL then begin
    if l^.k = O_CONST then ax_const(l^.v)
    else begin
      b1($68);
      b1($fa);
    end;
    if l^.t = TY_WORD then v1_ := RT_U2PUSH else v1_ := RT_I2PUSH;
    jsr(v1_);
  end;
end;

{ four := four * base + d;  1: that is too much }
function one_digit(base: byte; d: byte): byte;
var
  i: byte;
  x: word;
begin
  x := d;
  i := 0;
  while i <> 4 do begin
    inc(x, word(word(four[i]) * base));
    four[i] := x;
    x := x shr 8;
    inc(i);
  end;
  Result := ord(x <> 0);
end;

function digit(c: byte): byte;
begin
  c := upper(c);
  if (c >= ord('0')) and (c <= ord('9')) then exit(c - ord('0'));
  if (c >= ord('A')) and (c <= ord('F')) then exit(c - ord('A') + 10);
  Result := 255;
end;

{ it is in four }
procedure whole_one(base: byte);
var
  v1_: byte;
begin
  tval := integer(word(four[0] or word(four[1]) shl 8));
  thigh := four[2] or word(four[3]) shl 8;
  twide := 0;
  tlong := 0;
  if thigh <> 0 then begin
    if four[3] > 127 then v1_ := TY_CARD else v1_ := TY_LONG;
    tlong := v1_;
  end else if (base = 10) and (four[1] > 127) then begin
    twide := 1;  { ($FFFF is -1) }
  end;
  tok := T_INT;
end;

procedure number;
var
  from, n, c, d, base: byte;
begin
  from := at;
  d := 0;
  base := 10;
  n := 0;
  while n <> 4 do begin
    four[n] := 0;
    inc(n);
  end;
  if lin[at] = ord('$') then base := 16;
  if lin[at] = ord('%') then base := 2;
  if base <> 10 then inc(at);
  while true do begin
    c := digit(lin[at]);
    if c >= base then break;
    if one_digit(base, c) <> 0 then begin
      d := 1;  { too large }
    end;
    inc(at);
  end;
  if base <> 10 then begin
    if d <> 0 then begin
      err(56);
      exit;
    end;
    whole_one(base);
    exit;
  end;
  if ((lin[at] <> ord('.')) or (lin[at + 1] = ord('.')) or (lin[at + 1] = ord(')'))) and
      (upper(lin[at]) <> ord('E')) then begin
    if d <> 0 then begin
      err(56);
      exit;
    end;
    whole_one(10);
    exit;
  end;
  if lin[at] = ord('.') then begin
    inc(at);
    while letter(lin[at]) = 2 do inc(at);
  end;
  if lo(at - from) > 39 then begin
    err(57);
    exit;
  end;
  if upper(lin[at]) = ord('E') then begin
    inc(at);
    if (lin[at] = ord('+')) or (lin[at] = ord('-')) then inc(at);
    if letter(lin[at]) <> 2 then begin
      err(57);
      exit;
    end;
    inc(at);
    if letter(lin[at]) = 2 then begin
      inc(at);  { two digits, not more }
    end;
  end;
  if (lin[at] = ord('.')) and (lin[at + 1] <> ord('.')) then begin
    err(57);
    exit;
  end;
  n := 0;
  repeat  { (not as a for: oscar64 then forgets to load its first index) }
    c := lin[from];
    inc(from);
    inc(n);
    tstr[n] := c;
  until from = at;
  tstr[0] := n;
  if text_to_real(@tstr[0], @treal[0]) = 0 then begin
    err(57);
    exit;
  end;
  tok := T_REAL;
end;

procedure negate_c;
begin
  c_lo := 0 - c_lo;
  c_hi := not c_hi;
  if c_lo = 0 then inc(c_hi);
end;

procedure half_c;
begin
  c_lo := c_lo shr 1;
  if c_hi and 1 <> 0 then c_lo := c_lo or 32768;
  c_hi := c_hi shr 1;
end;

procedure twice_c;
begin
  c_hi := c_hi shl 1;
  if c_lo and 32768 <> 0 then inc(c_hi);
  c_lo := c_lo shl 1;
end;

{ does it fit into two bytes with a sign? }
function is_two: byte;
begin
  if c_lo and 32768 <> 0 then exit(ord(c_hi = 65535));
  Result := ord(c_hi = 0);
end;

{ it is a c, and shall be a t }
procedure constant_to(c: byte; t: byte);
var
  k, n, neg, v1_, v2_: byte;
begin
  k := cls(t);
  if cls(c) = K_INT then begin
    c_hi := 0;
    if (c <> TY_WORD) and (c_lo and 32768 <> 0) then c_hi := 65535;
  end;
  case k of
    K_INT: begin
      if cls(c) = K_REAL then err(44);
      if (c_hi <> 0) and (is_two = 0) then err(56);
      exit;
    end;
    K_LONG: begin
      if cls(c) = K_REAL then err(44);
      if (c_hi and 32768 <> 0) and (ord(c = TY_CARD) <> ord(t = TY_CARD)) then err(56);
      exit;
    end;
    K_REAL: begin
      if cls(c) = K_REAL then exit;
      n := 0;
      while n <> 6 do begin
        c_real[n] := 0;
        inc(n);
      end;
      neg := ord((c <> TY_CARD) and (c_hi and 32768 <> 0));
      if neg <> 0 then negate_c;
      if c_lo or c_hi = 0 then exit;
      n := $a0;
      while c_hi and 32768 = 0 do begin
        twice_c;
        dec(n);
      end;
      c_real[0] := n;
      c_real[2] := c_lo;
      c_real[3] := c_lo shr 8;
      c_real[4] := c_hi;
      c_real[5] := c_hi shr 8 and 127;
      if neg <> 0 then c_real[5] := c_real[5] or 128;
      exit;
    end;
  end;
  if k = K_Q8 then v1_ := 8 else v1_ := 12;
  n := v1_;
  if cls(c) = K_REAL then begin
    neg := c_real[5] and 128;
    c_lo := c_real[2] or word(c_real[3]) shl 8;
    c_hi := c_real[4] or word(c_real[5] or 128) shl 8;
    n := 160 - n;  { so many bits are too many, and the last of them is for the nearest }
    if (c_real[0] = 0) or (c_real[0] < lo(n - 33)) then begin
      c_lo := 0;
      c_hi := 0;
      exit;
    end;
    if c_real[0] >= n then begin
      err(56);
      exit;
    end;
    n := n - c_real[0] - 1;
    while n <> 0 do begin
      half_c;
      dec(n);
    end;
    inc(c_lo);
    if c_lo = 0 then inc(c_hi);
    half_c;
    if neg <> 0 then negate_c;
  end else begin
    if (c = TY_CARD) and (c_hi and 32768 <> 0) then begin
      err(56);
      exit;
    end;
    if k = K_Q8 then v2_ := ord((word(c_lo + 128) > 255) or (is_two = 0)) else v2_ := ord(word(c_hi + 8) > 15);
    if v2_ <> 0 then begin
      err(56);
      exit;
    end;
    while n <> 0 do begin
      twice_c;
      dec(n);
    end;
  end;
  if (k = K_Q8) and (is_two = 0) then err(56);
end;

procedure e_to_c;
begin
  c_lo := found.v;
  c_hi := found.lev or word(found.tmp) shl 8;
end;

procedure c_to_e(t: byte);
begin
  set_(O_CONST, t, c_lo);
  found.lev := c_hi;
  found.tmp := c_hi shr 8;
end;

procedure bytes_of_real(from: word);
var
  i: byte;
begin
  i := 0;
  while i <> 6 do begin
    c_real[i] := code_get(from + i);
    inc(i);
  end;
end;

function literal: byte;
begin
  Result := ord((found.k = O_FAC) and (found.t = TY_REAL) and (here = x_at) and (x_n = 9) and (error = 0));
end;

{ ---- one kind becomes another ---- }
procedure far_(what: byte);
begin
  b2($a0, what);
  jsr(RT_FAR);
end;

{ the left one is on the program's stack }
procedure with_left(what: byte);
begin
  b2($a0, what);
  jsr(RT_LBIN);
end;

{ E, a number, to the kind of t.  cast: it was asked for, so what is behind the point may go }
procedure convert(t: byte; cast: byte);
var
  k, e, was, v1_, v2_, v3_, v5_, v6_, v7_, v8_: byte;
  to_: word;
  v4_, v9_, v10_: integer;
begin
  k := cls(t);
  e := cls(found.t);
  was := found.t;
  if (error <> 0) or (was = t) then exit;
  if (k = e) and (k <> K_LONG) then exit;
  if (literal <> 0) and ((k = K_Q8) or (k = K_Q12)) then begin
    dec(here, 9);
    x_at := 0;
    bytes_of_real(here + 3);
    constant_to(TY_REAL, t);
    c_to_e(t);
    exit;
  end;
  if (cast = 0) and ((k = K_INT) or (k = K_LONG)) and ((e = K_REAL) or (e = K_Q8) or (e = K_Q12)) then begin
    err(44);
    exit;
  end;
  if (found.k = O_CONST) and (k <> K_REAL) and ((e = K_INT) or (e = K_LONG)) then begin
    e_to_c;
    if (k = K_INT) and (cast <> 0) then begin
      set_(O_CONST, TY_INT, c_lo);
      exit;
    end;
    if (cast = 0) or (k <> K_LONG) or (e = K_INT) then begin
      if (cast <> 0) and (k = K_LONG) then v1_ := TY_LONG else v1_ := t;
      constant_to(was, v1_);
    end;
    c_to_e(t);
    if k = K_INT then begin
      if (c_hi = 0) and (c_lo and 32768 <> 0) then v2_ := TY_WORD else v2_ := TY_INT;
      found.t := v2_;
    end;
    exit;
  end;
  if (k = K_LONG) and (e = K_INT) and (found.k = O_AX) and (found.tmp = 7) then begin  { trunc and round for the
      larger ones }
    to_ := code_get(here - 2) or word(code_get(here - 1)) shl 8;
    dec(here, 3);
    if to_ = RT_ROUND then v3_ := RT_L_F2LR else v3_ := RT_L_F2L;
    far_(v3_);
    set_(O_FAC, t, 0);
    exit;
  end;
  load;
  case k of
    K_REAL: begin
      if e = K_INT then begin
        if was = TY_WORD then v4_ := RT_U2F else v4_ := RT_I2F;
        jsr(v4_);
      end else begin
        if e = K_LONG then begin
          if was = TY_CARD then v5_ := RT_L_U2F else v5_ := RT_L_2F;
          v7_ := v5_
        end else begin
          if e = K_Q12 then v6_ := RT_L_Q2F else v6_ := RT_L_Q82F;
          v7_ := v6_
        end;
        far_(v7_);
      end;
    end;
    K_INT: begin
      if e = K_REAL then jsr(RT_TRUNC)
      else if e = K_LONG then begin
        b2($a5, RT_LH);
        b2($a6, RT_LH + 1);
      end else begin
        if e = K_Q8 then far_(RT_L_Q8TOQ);
        far_(RT_L_QTRUNC);
      end;
      if was = TY_CARD then v8_ := TY_WORD else v8_ := TY_INT;
      set_(O_AX, v8_, 0);
      exit;
    end;
    K_LONG: begin
      if e = K_INT then begin
        if was = TY_WORD then v9_ := RT_U2L else v9_ := RT_I2L;
        jsr(v9_);
      end else if e = K_REAL then far_(RT_L_F2L)
      else if e <> K_LONG then begin
        if e = K_Q8 then far_(RT_L_Q8TOQ);
        far_(RT_L_QTRUNC);
      end;
    end;
    K_Q8: begin
      if e = K_REAL then far_(RT_L_F2Q8)
      else if e = K_Q12 then far_(RT_L_QTOQ8)
      else begin
        if e = K_INT then b1($aa)
        else b2($a6, RT_LH);
        b2($a9, 0);
      end;
      set_(O_AX, t, 0);
      exit;
    end;
    else
      if e = K_REAL then far_(RT_L_F2Q)
      else if e = K_Q8 then far_(RT_L_Q8TOQ)
      else begin
        if e = K_INT then begin
          if was = TY_WORD then v10_ := RT_U2L else v10_ := RT_I2L;
          jsr(v10_);
        end;
        far_(RT_L_ITOQ);
      end;
  end;
  set_(O_FAC, t, 0);
end;

{ two bytes from the 65C02's stack, or a constant, become four on the program's }
procedure left_up(l: popnd);
var
  v1_: integer;
begin
  if l^.k = O_CONST then ax_const(l^.v)
  else begin
    b1($68);
    b1($fa);
  end;
  if l^.t = TY_WORD then v1_ := RT_U2LPUSH else v1_ := RT_I2LPUSH;
  jsr(v1_);
end;

{ four bytes of a constant go below what is in hand }
procedure constant_up(l: popnd);
begin
  ax_const(l^.v);
  jsr(RT_PUSH2);
  ax_const(l^.lev or word(l^.tmp) shl 8);
  jsr(RT_PUSH2);
  l^.k := O_STK;
end;

procedure wide(op: byte; l: popnd);
var
  a, b, r, x, n, compares, simple, v1_, v2_, v3_, v4_, v5_, v6_, v7_, v8_, v10_, v11_, v12_, v13_, v14_, v15_, v16_:
      byte;
  v9_: word;
begin
  a := cls(l^.t);
  b := cls(found.t);
  compares := ord((op >= T_EQ) and (op <= T_LE));
  simple := ord((op = T_PLUS) or (op = T_MINUS) or (op >= T_EQ));
  if error <> 0 then exit;
  if op > T_LE then simple := 0;
  if (a = K_REAL) and (l^.tmp = 9) and ((b = K_Q8) or (b = K_Q12)) then begin  { 2.5 * x: the 2.5 is meant in x's kind }
    bytes_of_real(l^.v - 9);
    if l^.v = here then dec(here, 12)
    else begin
      load;
      if found.k = O_AX then begin
        b1($da);
        b1($48);
      end;
      jsr(RT_APOP);
      if found.k = O_AX then begin
        b1($68);
        b1($fa);
      end;
    end;
    if (b = K_Q8) and (c_real[0] < $88) then v1_ := TY_Q8 else v1_ := TY_Q12;
    l^.t := v1_;
    constant_to(TY_REAL, l^.t);
    l^.k := O_CONST;
    l^.v := c_lo;
    l^.lev := c_hi;
    l^.tmp := c_hi shr 8;
    a := cls(l^.t);
  end;
  if (literal <> 0) and ((a = K_Q8) or (a = K_Q12)) then begin
    n := code_get(here - 6);
    if (a = K_Q8) and (n < $88) then v2_ := TY_Q8 else v2_ := TY_Q12;
    convert(v2_, 0);
  end else if (a = K_Q8) and (b = K_INT) and (found.k = O_CONST) and (simple <> 0) and (word(found.v +
      128) < 256) then convert(TY_Q8, 0)
  else if (b = K_Q8) and (a = K_INT) and (l^.k = O_CONST) and (simple <> 0) and (word(l^.v + 128) < 256) then begin
    l^.v := l^.v shl 8;
    l^.t := TY_Q8;
  end;
  a := cls(l^.t);
  b := cls(found.t);
  if (a = K_Q12) or (b = K_Q12) or (a = K_Q8) or (b = K_Q8) then begin
    if (a = K_Q8) and (b = K_Q8) then v3_ := TY_Q8 else v3_ := TY_Q12;
    r := v3_;
  end else begin
    if (l^.t = TY_CARD) or (found.t = TY_CARD) then v4_ := TY_CARD else v4_ := TY_LONG;
    r := v4_;
  end;
  if (a = K_REAL) or (b = K_REAL) or (op = T_SLASH) and (r <= TY_CARD) then r := TY_REAL;
  if op = T_PLUS then begin
    v8_ := 0
  end else begin
    if op = T_MINUS then begin
      v7_ := 1
    end else begin
      if op = T_STAR then begin
        v6_ := 2
      end else begin
        if op = T_SLASH then v5_ := 3 else v5_ := 4;
        v6_ := v5_
      end;
      v7_ := v6_
    end;
    v8_ := v7_
  end;
  n := v8_;
  if (r >= TY_Q8) or (r = TY_REAL) then begin
    if (n = 4) and (compares = 0) then begin
      err(47);
      exit;
    end;
  end;
  if r = TY_REAL then begin
    convert(TY_REAL, 0);
    load;
    if (a = K_REAL) or (a = K_INT) then begin
      real_both(l);
      if compares <> 0 then v9_ := RT_FCMP else v9_ := real_ops[n];
      jsr(v9_);
    end else begin
      if a = K_Q8 then left_up(l);
      if a = K_Q8 then begin
        v12_ := 3
      end else begin
        if a = K_Q12 then begin
          v11_ := 2
        end else begin
          if l^.t = TY_CARD then v10_ := 1 else v10_ := 0;
          v11_ := v10_
        end;
        v12_ := v11_
      end;
      x := v12_;
      b2($a2, n * 4 + x);
      with_left(RT_L_MIX);
    end;
  end else if r = TY_Q8 then begin
    if compares <> 0 then begin
      go_compare_whole(op, l);
      exit;
    end;
    go_whole_op(op, l);
    found.t := TY_Q8;
    exit;
  end else begin
    convert(r, 0);
    load;
    if (l^.k = O_CONST) and (a >= K_LONG) then constant_up(l);
    x := 0;
    if l^.k <> O_STK then begin
      left_up(l);
      if r = TY_Q12 then begin
        if a = K_Q8 then v13_ := 2 else v13_ := 1;
        x := v13_;
      end;
    end else if (r = TY_Q12) and (a = K_LONG) then x := 1;
    if r = TY_Q12 then begin
      b2($a2, x);
      if compares <> 0 then v14_ := RT_L_QCMP else v14_ := long_ops[lo(n + 4)];
      with_left(v14_);
    end else if compares <> 0 then begin
      b2($a2, ord(r = TY_CARD));
      with_left(RT_L_CMP);
    end else begin
      x := ord(r = TY_CARD);
      case op of
        T_DIV: begin
          if x <> 0 then v15_ := RT_L_UDIV else v15_ := RT_L_DIV;
          x := v15_;
        end;
        T_MOD: begin
          if x <> 0 then v16_ := RT_L_UMOD else v16_ := RT_L_MOD;
          x := v16_;
        end;
        T_AND: x := RT_L_AND;
        T_OR: x := RT_L_OR;
        T_XOR: x := RT_L_XOR;
        T_SHL: x := RT_L_SHL;
        T_SHR: x := RT_L_SHR;
        else
          x := long_ops[n];
      end;
      with_left(x);
    end;
  end;
  if compares <> 0 then by_order(op)
  else set_(O_FAC, r, 0);
end;

{ ---- one operand ---- }
procedure negative;
var
  k, t, v1_: byte;
begin
  k := cls(found.t);
  t := found.t;
  if literal <> 0 then begin
    if code_get(here - 6) <> 0 then code_put(here - 1, code_get(here - 1) xor $80);
    exit;
  end;
  if found.k = O_CONST then begin
    e_to_c;
    if k = K_INT then constant_to(t, TY_LONG);
    if (t = TY_CARD) and ((c_hi > 32768) or (c_lo <> 0)) then begin
      err(56);
      exit;
    end;
    negate_c;
    if t = TY_CARD then t := TY_LONG;
    if k = K_INT then begin
      if is_two <> 0 then v1_ := TY_INT else v1_ := TY_LONG;
      t := v1_;
    end;
    c_to_e(t);
    exit;
  end;
  load;
  if k = K_REAL then jsr(RT_FNEG)
  else if k >= K_LONG then far_(RT_L_NEG)
  else begin
    jsr(RT_NEGATE);
    if k = K_INT then found.t := TY_INT;
  end;
end;

{ the built-in functions of a number that is not two bytes and whole.  0: this is no such one, or the number was made
  one of two bytes }
function of_wide(which: byte): byte;
var
  k, t, v1_, v2_: byte;
begin
  k := cls(found.t);
  t := found.t;
  if k < K_Q8 then exit(0);
  if (which = P_ABS) or (which = P_SQR) then begin
    load;
    if k = K_Q8 then begin
      if which = P_ABS then begin
        b2($e0, $80);
        b2($90, 3);
        jsr(RT_NEGATE);
      end else begin
        ax_to(RT_R);
        jsr(RT_QMUL);
      end;
    end else if which = P_ABS then begin
      if t <> TY_CARD then far_(RT_L_ABS);
    end else begin
      jsr(RT_LPUSH);
      b2($a2, 0);
      if k = K_LONG then v1_ := RT_L_MUL else v1_ := RT_L_QMUL;
      with_left(v1_);
    end;
    exit(1);
  end;
  if k = K_LONG then begin
    if (which = P_ORD) or (which = P_ROUND) or (which = P_TRUNC) then begin
      load;
      exit(1);
    end;
    convert(TY_INT, 1);
    exit(0);
  end;
  if (which = P_ROUND) or (which = P_TRUNC) then begin
    load;
    if k = K_Q8 then far_(RT_L_Q8TOQ);
    if which = P_ROUND then v2_ := RT_L_QROUND else v2_ := RT_L_QTRUNC;
    far_(v2_);
    if k = K_Q8 then set_(O_AX, TY_INT, 0)
    else set_(O_FAC, TY_LONG, 0);
    exit(1);
  end;
  Result := 0;
end;

{ ---- longint in statements ---- }
procedure again_pushed(v: popnd);
begin
  again(v);
  load;
  jsr(RT_LPUSH);
end;

procedure step_long(v: popnd; down: byte);
var
  l: opnd;
  v1_: byte;
begin
  again(v);
  target(@l);
  again(v);
  load;
  if down <> 0 then v1_ := RT_L_DEC else v1_ := RT_L_INC;
  far_(v1_);
  store(@l);
end;

{ inc and dec; E is the variable, read already }
procedure inc_wide(down: byte);
var
  l, v: opnd;
  t, v1_: byte;
begin
  t := found.t;
  keep_address(@v);
  if tok <> T_COMMA then begin
    if cls(t) <> K_LONG then begin
      err(30);
      exit;
    end;
    step_long(@v, down);
    exit;
  end;
  again(@v);
  target(@l);
  again(@v);
  next;
  if down <> 0 then v1_ := T_MINUS else v1_ := T_PLUS;
  apply(v1_);
  conform(t);
  if error = 0 then store(@l);
end;

procedure two_bounds(op: byte; v: popnd; h: popnd);
var
  l: opnd;
begin
  again_pushed(v);
  l.k := O_STK;
  l.t := v^.t;
  l.v := 0;
  l.lev := 0;
  l.tmp := 0;
  copy_opnd(@found, h);
  wide(op, @l);
end;

{ for with a longint.  Behind :=;  v: the variable.  The first half: up to do;  the second: behind the statement }
procedure for_wide(w: pwide_for);
var
  l: opnd;
  t, v1_: byte;
begin
  t := w^.v.t;
  again(@w^.v);
  target(@l);
  expr;
  conform(t);
  if error <> 0 then exit;
  store(@l);
  w^.down := ord(tok = T_DOWNTO);
  if (w^.down = 0) and (tok <> T_TO) then begin
    err(18);
    exit;
  end;
  next;
  expr;
  conform(t);
  if error <> 0 then exit;
  hidden(@w^.h, t);
  store(@w^.h);
  if w^.down <> 0 then v1_ := T_GE else v1_ := T_LE;
  two_bounds(v1_, @w^.v, @w^.h);
  w^.none := jump_false;
  w^.top := label_;
end;

procedure end_wide(w: pwide_for);
var
  end_: word;
begin
  two_bounds(T_NE, @w^.v, @w^.h);
  end_ := jump_false;
  step_long(@w^.v, w^.down);
  jump_back(w^.top);
  chain_here(end_);
  chain_here(w^.none);
end;

{ write: E is loaded.  Its width comes behind a colon, and for a fixed point how many digits }
function write_wide: byte;
var
  l: opnd;
  k, t, v1_, v2_: byte;
begin
  k := cls(found.t);
  t := found.t;
  if k < K_Q8 then exit(0);
  if k = K_Q8 then far_(RT_L_Q8TOQ);
  jsr(RT_LPUSH);
  if tok <> T_COLON then const_to(RT_R, 0)
  else begin
    next;
    whole(23);
    load;
    if (k <> K_LONG) and (tok = T_COLON) then begin
      push_ax(@l);
      next;
      whole(23);
      pair(@l, RT_R);
      b2(9, $80);
      b1($aa);
      exit(RT_L_WQ);
    end;
    ax_to(RT_R);
  end;
  if k = K_LONG then begin
    if t = TY_CARD then v1_ := RT_L_WULONG else v1_ := RT_L_WLONG;
    exit(v1_);
  end;
  if k = K_Q8 then v2_ := 3 else v2_ := 4;
  b2($a2, v2_);
  Result := RT_L_WQ;
end;

{ read, into the variable v of such a kind (or shortint) }
procedure read_wide(v: popnd);
var
  t, h, v1_: byte;
  l: opnd;
  v2_: integer;
begin
  t := v^.t;
  if cls(t) = K_LONG then begin
    again(v);
    target(@l);
    again(v);
    load;
    jsr(RT_RDLONG);
    store(@l);
    exit;
  end;
  if cls(t) = K_INT then v1_ := TY_INT else v1_ := TY_REAL;
  h := v1_;
  hidden(@l, h);
  again(v);
  convert(h, 0);
  store(@l);
  copy_opnd(@found, @l);
  address;
  if h = TY_INT then v2_ := RT_RDINT else v2_ := RT_RDREAL;
  jsr(v2_);
  again(v);
  target(v);
  copy_opnd(@found, @l);
  conform(t);
  store(v);
end;

{ val: the string's address is on the 65C02's stack, E the variable (longint or cardinal) and tok behind the comma
  after it }
procedure val_wide(tmp: byte);
var
  l, v: opnd;
  wrong: word;
begin
  keep_address(@v);
  b1($68);
  b1($fa);
  drop(tmp);
  const_to(RT_R, RT_STRBUF);
  b2($a0, 255);
  b2($84, RT_L);
  jsr(RT_SASG);
  far_(RT_L_PARSE);
  b3($8d, RT_STRBUF);  { where it goes wrong: then the variable stays as it is }
  wrong := jump($d0);
  again(@v);
  target(@l);
  set_(O_FAC, v.t, 0);
  store(@l);
  land(wrong, here);
end;

{ low and high of longint and cardinal }
procedure limit(t: byte; high_: byte);
var
  v1_, v2_, v3_: word;
begin
  if high_ <> 0 then v1_ := 65535 else v1_ := 0;
  c_lo := v1_;
  if t = TY_CARD then begin
    v3_ := c_lo
  end else begin
    if high_ <> 0 then v2_ := $7fff else v2_ := 32768;
    v3_ := v2_
  end;
  c_hi := v3_;
  c_to_e(t);
end;

begin
  go_number := number;
  go_constant_to := constant_to;
  go_convert := convert;
  go_wide := wide;
  go_negative := negative;
end.
