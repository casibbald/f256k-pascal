unit Whole;
{ whole.c: arithmetic and comparison of two operands of two bytes. }
{$B-,R-}
interface
uses Kinds, Gen, Expr;

procedure one_bit(right: byte);
procedure whole_op(op: byte; l: popnd);
procedure compare_whole(op: byte; l: popnd);

implementation

const
  K_PTR = 10;
  O_CONST = 0;
  O_GLOB = 1;
  O_LOC = 2;
  O_AX = 5;
  O_HW = 11;
  RT_ADDHW = $7ab;
  RT_DIV = $67a;
  RT_L = $2a;
  RT_MOD = $688;
  RT_MUL = $5e7;
  RT_QDIV = $88f;
  RT_QMUL = $894;
  RT_R = $28;
  RT_SHL = $6a4;
  RT_SHR = $6cf;
  RT_SWAPR = $8bc;
  RT_UDIV = $64c;
  RT_UMOD = $656;
  T_PLUS = 5;
  T_MINUS = 6;
  T_STAR = 7;
  T_EQ = 9;
  T_NE = 10;
  T_LT = 11;
  T_GE = 12;
  T_GT = 13;
  T_LE = 14;
  T_AND = 33;
  T_DIV = 38;
  T_MOD = 53;
  T_OR = 57;
  T_SHL = 65;
  T_SHR = 66;
  T_XOR = 75;
  TY_BOOL = 4;
  TY_Q8 = 15;
var
  m_k: byte;
  m_b: byte;
  m_v: word;


procedure m_set(k: byte; v: word; b: byte);
begin
  m_k := k;
  m_v := v;
  m_b := b;
end;

procedure with_low(op: byte);
begin
  if m_k = $11 then ldy(m_v shr 8);
  b1(op or m_k);
  b1(m_v);
  if m_k = $d then b1(m_v shr 8);
end;

procedure with_high(op: byte);
begin
  if m_b <> 0 then b2(op or 9, 0)
  else if m_k = 9 then b2(op or 9, m_v shr 8)
  else if m_k = $11 then begin
    y_step($c8);
    b2(op or $11, m_v);
  end else begin
    b1(op or m_k);
    b1(m_v + 1);
    if m_k = $d then b1((m_v + 1) shr 8);
  end;
end;

{ One operand into AX, the other as the instruction's.  1: they are the wrong way round, so AX is the right one. }
function both(l: popnd; local: byte): byte;
begin
  if l^.k = O_CONST then begin
    load;
    m_set(9, l^.v, 0);
    exit(1);
  end;
  if (l^.v = here) and (error = 0) then begin
    if found.k = O_CONST then begin
      dec(here, 2);
      m_set(9, found.v, 0);
      exit(0);
    end;
    if (types[found.t].size = 1) and (types[found.t].lo_ < 0) then begin
      local := 2;  { (its high half is not 0) }
    end;
    if (found.k = O_GLOB) and (local <> 2) then begin
      dec(here, 2);
      m_set($d, found.v, ord(types[found.t].size = 1));
      exit(0);
    end;
    if (found.k = O_LOC) and (local = 1) and (found.v < 255) then begin
      dec(here, 2);
      m_set($11, word(found.v shl 8) or fp_of(found.lev), ord(types[found.t].size = 1));
      exit(0);
    end;
  end;
  pair(l, RT_R);
  m_set(5, RT_R, 0);
  Result := 1;
end;

{ AX and the other change places }
procedure turn;
begin
  if narrow <> 0 then b2($85, RT_L)
  else ax_to(RT_L);
  if (m_k = $11) and (m_b = 0) and (narrow = 0) then begin
    ldy(m_v shr 8 + 1);
    b2($b1, m_v);
    b1($aa);
    y_step($88);
    b2($b1, m_v);
    m_set(5, RT_L, 0);
    exit;
  end;
  with_low($a0);
  if narrow <> 0 then m_b := 1;
  if m_b <> 0 then b2($a2, 0)
  else if m_k = 9 then b2($a2, m_v shr 8)
  else if m_k = 5 then b2($a6, m_v + 1)
  else b3($ae, m_v + 1);
  m_set(5, RT_L, 0);
end;

{ the high byte by the same operation }
procedure high_too(op: byte);
var
  from: word;
  y, v1_, v2_: byte;
begin
  from := here;
  y := ord(m_k = $11);
  if y <> 0 then v1_ := $48 else v1_ := $a8;
  b1(v1_);
  b1($8a);
  with_high(op);
  b1($aa);
  if y <> 0 then v2_ := $68 else v2_ := $98;
  b1(v2_);
  x_tail(from);
end;

{ the same if the other one has no high byte }
procedure byte_too(op: byte);
var
  zero: byte;
  from: word;
begin
  zero := x_was_zero;
  if op = $60 then b1($18)
  else if op = $e0 then b1($38);
  with_low(op);
  from := here;
  if zero <> 0 then b2($a2, 0);
  if op = $60 then begin
    b2($90, 1);
    b1($e8);
  end else if op = $e0 then begin
    b2($b0, 1);
    b1($ca);
  end else if zero = 0 then exit;
  x_tail(from);
end;

procedure other_to_r;
var
  v1_, v2_: byte;
begin
  if (m_k = 5) and (lo(m_v) = RT_R) then exit;
  if m_k = 9 then begin
    const_to(RT_R, m_v);
    exit;
  end;
  if m_k = 5 then v1_ := $a4 else v1_ := $ac;
  b1(v1_);
  b1(m_v);
  if m_k = $d then b1(m_v shr 8);
  b2($84, RT_R);
  if m_b <> 0 then begin
    b2($64, RT_R + 1);
    exit;
  end;
  if m_k = 5 then v2_ := $a4 else v2_ := $ac;
  b1(v2_);
  b1(m_v + 1);
  if m_k = $d then b1((m_v + 1) shr 8);
  b2($84, RT_R + 1);
end;

{ two constants; 0: leave it to the program }
function fold(op: byte; a: word; b: word): byte;
var
  v: word;
begin
  case op of
    T_PLUS: v := a + b;
    T_MINUS: v := a - b;
    T_STAR: v := a * b;
    T_AND: v := a and b;
    T_OR: v := a or b;
    T_XOR: v := a xor b;
    else
      exit(0);
  end;
  found.v := v;
  Result := 1;
end;

{ AX: twice, or half of it }
procedure one_bit(right: byte);
var
  v1_, v2_: byte;
begin
  if right <> 0 then v1_ := $a8 else v1_ := $a;
  b1(v1_);
  if right = 0 then b1($a8);
  b1($8a);
  if right <> 0 then v2_ := $4a else v2_ := $2a;
  b1(v2_);
  b1($aa);
  b1($98);
  if right <> 0 then b1($6a);
end;

procedure whole_op(op: byte; l: popnd);
label 901;
var
  turned, small_, fixed, v1_, v2_: byte;
  to_: word;
  v3_, v4_, v5_, v6_, v7_, v8_, v9_, v10_, v11_, v12_: integer;
begin
  fixed := ord(found.t = TY_Q8);
  if (l^.k = O_CONST) and (found.k = O_CONST) and (fixed = 0) then if fold(op, l^.v, found.v) <> 0 then exit;
  if (op = T_PLUS) and (l^.k = O_HW) and ((l^.v <> here) or (found.k <> O_CONST) and (found.k <> O_GLOB) and (found.k
      <> O_LOC)) then begin
    load;
    jsr(RT_ADDHW);
    found.k := O_AX;
    exit;
  end;
  turned := both(l, ord((op = T_PLUS) or (op = T_MINUS) or (op = T_AND) or (op = T_OR) or (op = T_XOR)));
  small_ := ord((m_b <> 0) or (m_k = 9) and (m_v < 256));
  case op of
    T_PLUS: begin
      if m_k = 9 then begin
        add_ax(m_v);
        goto 901;
      end;
      if m_b <> 0 then begin
        byte_too($60);
        goto 901;
      end;
      b1($18);
      with_low($60);
      high_too($60);
    end;
    T_MINUS: begin
      if turned <> 0 then turn;
      if m_k = 9 then begin
        add_ax(0 - m_v);
        goto 901;
      end;
      if m_b <> 0 then begin
        byte_too($e0);
        goto 901;
      end;
      b1($38);
      with_low($e0);
      high_too($e0);
    end;
    T_AND: begin
      if small_ <> 0 then low_only;
      with_low($20);
      if small_ <> 0 then x_zero
      else high_too($20);
    end;
    T_OR: begin
      if small_ <> 0 then begin
        byte_too(0);
        goto 901;
      end;
      with_low(0);
      high_too(0);
    end;
    T_XOR: begin
      if small_ <> 0 then begin
        byte_too($40);
        goto 901;
      end;
      with_low($40);
      high_too($40);
    end;
    T_STAR, T_SHL, T_SHR: begin
      v2_ := ord((fixed = 0) and (m_k = 9));
      if v2_ <> 0 then begin
        if op = T_STAR then v1_ := ord(m_v = 2) else v1_ := ord((m_v = 1) and (turned = 0));
        v2_ := ord((v1_ <> 0))
      end;
      if v2_ <> 0 then begin
        one_bit(ord(op = T_SHR));
        goto 901;
      end;
      if (m_k = 9) and (op = T_SHR) and (m_v = 8) and (turned = 0) then begin
        b1($8a);
        x_zero;
        goto 901;
      end;
      if op = T_STAR then begin
        v4_ := RT_MUL
      end else begin
        if op = T_SHL then v3_ := RT_SHL else v3_ := RT_SHR;
        v4_ := v3_
      end;
      to_ := v4_;
      if op = T_DIV then begin
        if unsigned_ <> 0 then v5_ := RT_UDIV else v5_ := RT_DIV;
        to_ := v5_;
      end;
      if op = T_MOD then begin
        if unsigned_ <> 0 then v6_ := RT_UMOD else v6_ := RT_MOD;
        to_ := v6_;
      end;
      if fixed <> 0 then begin
        if op = T_STAR then v7_ := RT_QMUL else v7_ := RT_QDIV;
        to_ := v7_;
      end;
      if (turned <> 0) and (op <> T_STAR) then begin
        if m_k = 9 then begin
          ax_to(RT_R);
          ax_const(m_v);
        end else jsr(RT_SWAPR);
      end else other_to_r;
      jsr(to_);
    end;
    else
      if op = T_STAR then begin
        v9_ := RT_MUL
      end else begin
        if op = T_SHL then v8_ := RT_SHL else v8_ := RT_SHR;
        v9_ := v8_
      end;
      to_ := v9_;
      if op = T_DIV then begin
        if unsigned_ <> 0 then v10_ := RT_UDIV else v10_ := RT_DIV;
        to_ := v10_;
      end;
      if op = T_MOD then begin
        if unsigned_ <> 0 then v11_ := RT_UMOD else v11_ := RT_MOD;
        to_ := v11_;
      end;
      if fixed <> 0 then begin
        if op = T_STAR then v12_ := RT_QMUL else v12_ := RT_QDIV;
        to_ := v12_;
      end;
      if (turned <> 0) and (op <> T_STAR) then begin
        if m_k = 9 then begin
          ax_to(RT_R);
          ax_const(m_v);
        end else jsr(RT_SWAPR);
      end else other_to_r;
      jsr(to_);
  end;
  901: ;
  found.k := O_AX;
end;

function mirror(op: byte): byte;
var
  v1_, v2_, v3_, v4_: byte;
begin
  if op = T_LT then begin
    v4_ := T_GT
  end else begin
    if op = T_GT then begin
      v3_ := T_LT
    end else begin
      if op = T_LE then begin
        v2_ := T_GE
      end else begin
        if op = T_GE then v1_ := T_LE else v1_ := op;
        v2_ := v1_
      end;
      v3_ := v2_
    end;
    v4_ := v3_
  end;
  Result := v4_;
end;

{ surely from 0 to 255 }
function small(o: popnd): byte;
begin
  if o^.k = O_CONST then exit(ord(o^.v < 256));
  Result := ord((types[o^.t].size = 1) and (types[o^.t].lo_ >= 0));
end;

procedure compare_whole(op: byte; l: popnd);
var
  one, yes, keep, v1_, v2_, v3_, v6_, v7_, v8_, v9_, v10_: byte;
  a, b, v4_, v5_: word;
begin
  one := ord((small(l) <> 0) and (small(@found) <> 0));
  one_unsigned(l);
  if cls(found.t) = K_PTR then unsigned_ := 1;
  if (l^.k = O_CONST) and (found.k = O_CONST) then begin
    a := l^.v xor 32768;  { (so that they can be compared without a sign: that is what oscar64 gets right) }
    b := found.v xor 32768;
    if unsigned_ <> 0 then begin
      a := l^.v;
      b := found.v;
    end;
    case op of
      T_EQ: yes := ord(a = b);
      T_NE: yes := ord(a <> b);
      T_LT: yes := ord(a < b);
      T_GE: yes := ord(a >= b);
      T_GT: yes := ord(a > b);
      else
        yes := ord(a <= b);
    end;
    set_(O_CONST, TY_BOOL, yes);
    exit;
  end;
  narrow := one;
  keep := ord(both(l, ord((one <> 0) or (op <> T_EQ) and (op <> T_NE))) = 0);
  if keep = 0 then op := mirror(op);
  if one <> 0 then low_only;
  keep := ord((keep <> 0) and (still_had <> 0));
  if (op = T_EQ) or (op = T_NE) then begin
    if (one = 0) or (m_k <> 9) or (m_v <> 0) or (here <> z_at) then with_low($c0);
    if one = 0 then begin
      if m_k = $d then begin
        if m_b <> 0 then v1_ := 2 else v1_ := 3;
        v2_ := v1_
      end else begin
        v2_ := 2
      end;
      b2($d0, v2_);
      if m_b <> 0 then b2($e0, 0)
      else if m_k = 9 then b2($e0, m_v shr 8)
      else if m_k = 5 then b2($e4, m_v + 1)
      else b3($ec, m_v + 1);
    end;
    narrow := 0;
    if keep <> 0 then have_it;
    if op = T_EQ then v3_ := $f0 else v3_ := $d0;
    is_true(v3_);
    exit;
  end;
  if (op = T_GT) or (op = T_LE) then begin  { only "less" and "not less" are easy }
    v6_ := ord((m_k = 9));
    if v6_ <> 0 then begin
      if one <> 0 then begin
        v5_ := 255
      end else begin
        if unsigned_ <> 0 then v4_ := 65535 else v4_ := 32767;
        v5_ := v4_
      end;
      v6_ := ord((m_v <> v5_))
    end;
    if v6_ <> 0 then begin
      inc(m_v);  { above 5: not less than 6 }
      if op = T_GT then v7_ := T_GE else v7_ := T_LT;
      op := v7_;
    end else begin
      turn;
      op := mirror(op);
      keep := 0;
    end;
  end;
  narrow := 0;
  if one <> 0 then begin
    with_low($c0);
    if keep <> 0 then have_it;
    if op = T_LT then v8_ := $90 else v8_ := $b0;
    is_true(v8_);
    exit;
  end;
  with_low($c0);
  b1($8a);
  with_high($e0);
  if unsigned_ <> 0 then begin
    if op = T_LT then v9_ := $90 else v9_ := $b0;
    is_true(v9_);
    exit;
  end;
  b2($50, 2);
  b2($49, $80);
  if op = T_LT then v10_ := $30 else v10_ := $10;
  is_true(v10_);
end;

begin
  go_whole_op := whole_op;
  go_compare_whole := compare_whole;
end.
