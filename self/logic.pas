unit Logic;
{ logic.c: pieces of expressions for which there is no room in the part that is always there: whether something is of
  the kind that is wanted, which operation belongs to two operands, and "and" and "or" of what is true or false.  On
    the K2 they lie in what src/run/gfx.s leaves free behind it. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Names, Gen, Little, Large, Expr, Terms;

procedure conform(t: byte);
procedure binary(op: byte; l: popnd);
procedure one_side(l: popnd; or_: byte);
procedure other_side(l: popnd; or_: byte);

implementation

const
  JOB_OWNED = 22;
  JOB_WIDE = 26;
  K_INT = 1;
  K_CHAR = 2;
  K_BOOL = 3;
  K_ENUM = 4;
  K_REAL = 5;
  K_STRING = 6;
  K_ARRAY = 7;
  K_RECORD = 8;
  K_SET = 9;
  K_PTR = 10;
  K_ANSI = 12;
  K_DYN = 13;
  K_Q8 = 14;
  K_LONG = 15;
  K_Q12 = 16;
  O_CONST = 0;
  O_GLOB = 1;
  O_AX = 5;
  O_FAC = 6;
  O_STK = 7;
  O_COND = 8;
  O_LIST = 9;
  O_TEXT = 10;
  RT_R = $28;
  RT_DIV = $627;
  RT_SCHR1 = $1560;
  RT_SETUNI = $17cd;
  RT_SETINT = $17da;
  RT_SETDIF = $17e7;
  T_PLUS = 5;
  T_MINUS = 6;
  T_STAR = 7;
  T_SLASH = 8;
  T_AND = 33;
  T_OR = 57;
  T_XOR = 75;
  TY_INT = 1;
  TY_CHAR = 3;
  TY_BOOL = 4;
  TY_REAL = 5;
  TY_SET = 8;
  TY_WORD = 11;
  TY_ANSI = 17;
  TY_WIDE = 18;
  TY_UNI = 19;


procedure conform(t: byte);
var
  k, e, b: byte;
begin
  k := cls(t);
  e := cls(found.t);
  if error <> 0 then exit;
  if (k <> K_ARRAY) and (k <> K_RECORD) and ((e = K_RECORD) or (e = K_ARRAY) and (letters(found.t) = 0)) then begin
    err(62);
    exit;
  end;
  case k of
    K_REAL: begin
      if is_number(found.t) = 0 then begin
        err(44);
        exit;
      end;
      go_convert(TY_REAL, 0);
      exit;
    end;
    K_LONG, K_Q8, K_Q12: begin
      if is_number(found.t) = 0 then begin
        err(44);
        exit;
      end;
      go_convert(t, 0);
      exit;
    end;
    K_STRING, K_ANSI: begin
      if found.t = TY_WIDE then dropped := large_job_at(JOB_OWNED, TY_ANSI);
      if letters(found.t) = 0 then err(44);
      exit;
    end;
    K_DYN: begin
      if (t = TY_UNI) and ((letters(found.t) <> 0) or (found.t = TY_WIDE)) then exit;
      if found.t <> t then err(44);
      exit;
    end;
    K_CHAR: begin
      if found.t = TY_WIDE then dropped := large_job_at(JOB_OWNED, TY_ANSI);
      if (e = K_STRING) or (letters(found.t) <> 0) and (counted(found.t) <> 0) then begin
        string_address;
        drop(found.tmp);
        jsr(RT_SCHR1);
        set_(O_AX, TY_CHAR, 0);
      end;
      if (t = TY_WIDE) and (found.t = TY_CHAR) then begin
        dropped := large_job_at(JOB_WIDE, 0);
        exit;
      end;
      if (e = K_LONG) and (k = K_INT) then begin
        go_convert(TY_INT, 0);
        e := K_INT;
      end;
      if (host(found.t) <> host(t)) or (cls(found.t) <> k) then begin
        err(44);
        exit;
      end;
      check_range(t);
      exit;
    end;
    K_INT: begin
      if (t = TY_WIDE) and (found.t = TY_CHAR) then begin
        dropped := large_job_at(JOB_WIDE, 0);
        exit;
      end;
      if (e = K_LONG) and (k = K_INT) then begin
        go_convert(TY_INT, 0);
        e := K_INT;
      end;
      if (host(found.t) <> host(t)) or (cls(found.t) <> k) then begin
        err(44);
        exit;
      end;
      check_range(t);
      exit;
    end;
    K_BOOL, K_ENUM: begin
      if (host(found.t) <> host(t)) or (cls(found.t) <> k) then begin
        err(44);
        exit;
      end;
      check_range(t);
      exit;
    end;
    K_PTR: begin
      if pointers_fit(t) = 0 then err(44);
      exit;
    end;
    K_SET: begin
      if e <> K_SET then begin
        err(44);
        exit;
      end;
      b := set_base;
      if (b <> 0) and (b <> host(types[t].base)) then err(44);
      exit;
    end;
    K_ARRAY: begin
      if (found.k = O_TEXT) and (letters(t) <> 0) then begin
        if tstr[0] <> types[t].size then begin
          err(44);
          exit;
        end;
        string_address;
        found.v := 1;
        found.t := t;
        exit;
      end;
      if (found.k = O_CONST) or (found.k = O_TEXT) or (found.k = O_FAC) then begin
        err(60);
        exit;
      end;
      if found.t <> t then err(44);
    end;
    else
      if (found.k = O_CONST) or (found.k = O_TEXT) or (found.k = O_FAC) then begin
        err(60);
        exit;
      end;
      if found.t <> t then err(44);
  end;
end;

procedure binary(op: byte; l: popnd);
var
  a, b, numbers, base, v1_: byte;
begin
  a := cls(l^.t);
  b := cls(found.t);
  numbers := ord((is_number(l^.t) <> 0) and (is_number(found.t) <> 0));
  if error <> 0 then exit;
  one_unsigned(l);
  if (a = K_PTR) and (b = K_LONG) then begin
    go_convert(TY_INT, 0);
    b := K_INT;
  end;
  if (a = K_PTR) and (b = K_INT) and ((op = T_PLUS) or (op = T_MINUS)) then begin
    times(l^.t);
    go_whole_op(op, l);
    found.t := l^.t;
    exit;
  end;
  if (a = K_PTR) and (l^.t = found.t) and (op = T_MINUS) then begin  { how many lie between them }
    go_whole_op(op, l);
    found.t := TY_INT;
    base := types[l^.t].base;
    if types[base].size > 1 then begin
      load;
      const_to(RT_R, types[base].size);
      jsr(RT_DIV);
    end;
    exit;
  end;
  if numbers = 0 then begin
    if (a = K_SET) and (b = K_SET) then begin
      base := set_base;
      if (base <> 0) and (l^.lev <> 0) and (base <> l^.lev) then begin
        err(44);
        exit;
      end;
      if base = 0 then base := l^.lev;
      load;
      if op = T_PLUS then jsr(RT_SETUNI)
      else if op = T_MINUS then jsr(RT_SETDIF)
      else if op = T_STAR then jsr(RT_SETINT)
      else err(47);
      set_(O_STK, TY_SET, 0);
      found.lev := base;
      exit;
    end;
    if (host(l^.t) <> host(found.t)) and ((letters(l^.t) = 0) or (letters(found.t) = 0) or (b = K_CHAR) or (a
        = K_CHAR)) then begin
      err(44);
      exit;
    end;
    if (a <> K_BOOL) or (op <> T_AND) and (op <> T_OR) and (op <> T_XOR) then begin
      err(47);
      exit;
    end;
    go_whole_op(op, l);
    exit;
  end;
  if (op = T_SLASH) or (a <> K_INT) or (b <> K_INT) then begin
    go_wide(op, l);
    exit;
  end;
  go_whole_op(op, l);
  if unsigned_ <> 0 then v1_ := TY_WORD else v1_ := TY_INT;
  found.t := v1_;
end;

{ ---- "and" and "or" of what is true or false ---- }
procedure as_cond;
begin
  if found.k = O_COND then exit;
  load;
  low_only;
  b1($4a);
  is_true($b0);
end;

(* The left side of "and" (or_ 0) or "or" (1), of two that are true or false. With {$B-} the right one is jumped over
  if the left one is enough; otherwise the left one waits on the 65C02's stack, in one byte. *)
procedure one_side(l: popnd; or_: byte);
var
  list, others: word;
  when, v1_: byte;
begin
  list := 0;
  others := 0;
  if opt_short = 0 then begin
    load;
    low_only;
    b1($48);
    l^.v := here;
    exit;
  end;
  if found.k = O_LIST then begin
    if found.lev = or_ then list := found.v
    else others := found.v;
    when := found.tmp;
  end else begin
    as_cond;
    when := found.v;
  end;
  if or_ <> 0 then v1_ := when else v1_ := when xor $20;
  l^.v := jump(v1_);
  patch(l^.v, list);
  chain_here(others);
end;

procedure other_side(l: popnd; or_: byte);
var
  n, next_, v1_: word;
  when, v2_, v3_: byte;
begin
  if host(found.t) <> TY_BOOL then err(44);
  if error <> 0 then exit;
  if opt_short = 0 then begin
    if found.k = O_COND then begin
      if or_ <> 0 then v1_ := found.v xor $20 else v1_ := found.v;
      b2(v1_, 5);
      b1($68);
      b2($a9, or_);
      b2($80, 1);
      b1($68);
    end else if (found.k = O_GLOB) and (l^.v = here) then begin
      dec(here);
      if or_ <> 0 then v2_ := $d else v2_ := $2d;
      b3(v2_, found.v);
    end else begin
      load;
      low_only;
      b1($7a);
      b2($84, RT_R);
      if or_ <> 0 then v3_ := 5 else v3_ := $25;
      b2(v3_, RT_R);
    end;
    x_zero;
    set_(O_AX, TY_BOOL, 0);
    exit;
  end;
  n := l^.v;
  if (found.k = O_LIST) and (found.lev = or_) then begin  { two lists become one }
    when := found.tmp;
    n := found.v;
    while true do begin
      next_ := code_get(n) or word(code_get(n + 1)) shl 8;
      if next_ = 0 then break;
      n := next_;
    end;
    patch(n, l^.v);
    n := found.v;
  end else begin
    as_cond;
    when := found.v;
  end;
  set_(O_LIST, TY_BOOL, n);
  found.tmp := when;
  found.lev := or_;
end;

begin
  go_conform := conform;
  go_binary := binary;
  go_one_side := one_side;
  go_other_side := other_side;
end.
