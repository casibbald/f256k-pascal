unit Typed;
{ typed.c: constants with a type, such as (1, 2, 3): their bytes. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Names, Gen, Expr, Values, Terms;

procedure typed(t: byte);

implementation

const
  K_INT = 1;
  K_CHAR = 2;
  K_REAL = 5;
  K_STRING = 6;
  K_ARRAY = 7;
  K_RECORD = 8;
  K_SET = 9;
  K_PTR = 10;
  K_FILE = 11;
  K_Q8 = 14;
  K_LONG = 15;
  K_Q12 = 16;
  O_CONST = 0;
  S_FIELD = 7;
  T_ID = 1;
  T_LPAR = 15;
  T_RPAR = 16;
  T_LBRA = 17;
  T_RBRA = 18;
  T_COMMA = 19;
  T_SEMI = 20;
  T_COLON = 21;
  T_RANGE = 24;
  TY_CHAR = 3;
  TY_REAL = 5;
  TY_STR = 6;
  TY_WORD = 11;


{ the constant in hand, for constant_to() }
procedure word_to_c;
var
  i: byte;
begin
  c_lo := tval;
  c_hi := thigh;
  i := 0;
  while i <> 6 do begin
    c_real[i] := treal[i];
    inc(i);
  end;
end;

{ the value of a variable that has one from the beginning, as bytes at here }
procedure typed(t: byte);
var
  p: ptyp;
  s: psym;
  k, c, i, b, any, v1_: byte;
  at, n: word;
  v: integer;
begin
  p := @types[t];
  k := p^.kind;
  any := 0;
  at := here;
  if error <> 0 then exit;
  case k of
    K_ARRAY: begin
      c := p^.base;
      n := types[p^.index].hi_ - types[p^.index].lo_ + 1;
      if (cls(c) = K_CHAR) and (tok <> T_LPAR) then begin
        b := constant;
        if b = TY_CHAR then begin
          tstr[0] := 1;
          tstr[1] := tval;
          b := TY_STR;
        end;
        if b <> TY_STR then begin
          err(32);
          exit;
        end;
        if tstr[0] <> n then begin
          err(50);
          exit;
        end;
        i := 1;
        while (i <= tstr[0]) and (i <> 0) do begin
          b1(tstr[i]);
          inc(i);
        end;
        next;
        exit;
      end;
      need(T_LPAR, 4);
      while true do begin
        typed(c);
        dec(n);
        if (n = 0) or (error <> 0) then break;
        need(T_COMMA, 3);
      end;
      need(T_RPAR, 5);
      exit;
    end;
    K_RECORD: begin
      n := 0;
      while (n <> p^.size) and (error = 0) do begin
        b1(0);
        inc(n);
      end;
      n := here;
      need(T_LPAR, 4);
      while true do begin
        if tok <> T_ID then begin
          err(41);
          exit;
        end;
        s := find(p^.index);
        if s = nil then begin
          err(41);
          exit;
        end;
        if s^.kind <> S_FIELD then begin
          err(41);
          exit;
        end;
        next;
        need(T_COLON, 2);
        if error <> 0 then exit;
        here := at + s^.val_;
        typed(s^.typ);
        if tok <> T_SEMI then break;
        next;
      end;
      here := n;
      need(T_RPAR, 5);
      exit;
    end;
    K_SET: begin
      n := p^.size;
      i := 0;
      while i <> lo(n) do begin
        b1(0);
        inc(i);
      end;
      need(T_LBRA, 8);
      while error = 0 do begin
        if (tok = T_RBRA) and (any = 0) then break;
        any := 1;
        c := constant;
        v := tval;
        if host(c) <> host(p^.base) then begin
          err(44);
          exit;
        end;
        next;
        if tok = T_RANGE then begin
          next;
          dropped := constant;
          next;
        end;
        while (v <= tval) and (error = 0) do begin
          n := at + lo(lo(lo(v) shr 3) - lo(lo(p^.lo_) shr 3));
          code_put(n, code_get(n) or lo(1 shl (v and 7)));
          inc(v);
        end;
        if tok <> T_COMMA then break;
        next;
      end;
      need(T_RBRA, 9);
      exit;
    end;
    K_STRING: begin
      c := constant;
      if error <> 0 then exit;
      if c = TY_CHAR then begin
        tstr[0] := 1;
        tstr[1] := tval;
        c := TY_STR;
      end;
      if c <> TY_STR then begin
        err(32);
        exit;
      end;
      b := tstr[0];
      if b > lo(p^.hi_) then b := p^.hi_;
      b1(b);
      i := 1;
      while (i <= lo(p^.hi_)) and (i <> 0) do begin
        if i <= b then v1_ := tstr[i] else v1_ := 0;
        b1(v1_);
        inc(i);
      end;
      next;
      exit;
    end;
    K_REAL: begin
      c := constant;
      if error <> 0 then exit;
      if is_number(c) = 0 then begin
        err(25);
        exit;
      end;
      word_to_c;
      go_constant_to(c, TY_REAL);
      i := 0;
      while i <> 6 do begin
        b1(c_real[i]);
        inc(i);
      end;
      next;
      exit;
    end;
    K_LONG, K_Q8, K_Q12: begin
      c := constant;
      if error <> 0 then exit;
      if is_number(c) = 0 then begin
        err(25);
        exit;
      end;
      word_to_c;
      go_constant_to(c, t);
      if error <> 0 then exit;
      w2(c_lo);
      if p^.size = 4 then w2(c_hi);
      next;
      exit;
    end;
    K_PTR: begin
      if a_heading(t) <> 0 then begin
        a_procedure(t);
        if found.k <> O_CONST then begin
          err(61);
          exit;
        end;
        w2(found.v);
        exit;
      end;
      err(61);
      exit;
    end;
    K_FILE: begin
      err(61);
      exit;
    end;
  end;
  c := constant;
  if error <> 0 then exit;
  if (cls(c) = K_LONG) and (k = K_INT) then begin
    err(56);
    exit;
  end;
  if host(c) <> host(t) then begin
    err(44);
    exit;
  end;
  if (c = TY_WORD) and (t <> TY_WORD) then begin
    err(56);
    exit;
  end;
  b1(tval);
  if p^.size = 2 then b1(word(tval) shr 8);
  next;
end;

end.
