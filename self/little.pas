unit Little;
{ little.c: pieces of scan.c, names.c, expr.c and decl.c for which the part that is always there, or their own, has
  no room. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Names, Gen;

procedure text_word(inside: byte);
function from_beginning: psym;
function pointers_fit(t: byte): byte;
procedure names_again(p: psym; n: byte);
procedure check_range(t: byte);
procedure aside(l: popnd);
function enumeration: byte;
procedure one_more_or_less(v: word; size: byte; down: byte);

implementation

const
  F_STATIC = 16;
  JOB_WAITS = 11;
  K_CHAR = 2;
  K_ENUM = 4;
  K_REAL = 5;
  K_SET = 9;
  K_LONG = 15;
  O_CONST = 0;
  O_FAC = 6;
  O_STK = 7;
  RT_FPUSH = $1c0a;
  RT_LPUSH = $834;
  RT_RANGE = $7cf;
  S_KEY = 0;
  S_CONST = 1;
  S_TYPE = 2;
  S_VAR = 3;
  S_STD = 10;
  S_DEV = 12;
  S_WORD = 14;
  T_STR = 4;
  T_RPAR = 16;
  T_COMMA = 19;
  TY_INT = 1;
  TY_BOOL = 4;
  TY_STR = 6;
  TY_NIL = 7;
  TY_SET = 8;
  TY_MEM = 10;
  TY_WORD = 11;
  TY_ANSI = 17;
var
  braces: byte;


function hex(c: byte): byte;
begin
  c := upper(c);
  if (c >= ord('0')) and (c <= ord('9')) then exit(c - ord('0'));
  if (c >= ord('A')) and (c <= ord('F')) then exit(c - ord('A') + 10);
  Result := 255;
end;

function value_comes: byte;
var
  i: byte;
begin
  i := at;
  if lin[i] = 125 then exit(0);
  while (lin[i] <> 0) and (lin[i] <> 39) do begin
    if lin[i] = 125 then exit(1);
    inc(i);
  end;
  Result := 0;
end;

{ 'letters', #65, ^A, one behind the other;  inside: it goes on within the letters }
procedure text_word(inside: byte);
label 1, 2;
var
  n, v, c: byte;
begin
  n := 0;
  if inside <> 0 then goto 1;
  braces := 0;
  while true do begin
    c := lin[at];
    if c = 39 then begin
      inc(at);
      1:
      while true do begin
        c := lin[at];
        if c = 0 then begin
          err(55);
          exit;
        end;
        inc(at);
        if c = 39 then begin
          if lin[at] <> 39 then break;
          inc(at);
        end else if c = 123 then begin
          if lin[at] = 123 then begin
            inc(at);
            braces := 1;
          end else if value_comes <> 0 then begin
            mixed := 1;
            goto 2;
          end;
        end else if (c = 125) and (braces <> 0) and (lin[at] = 125) then inc(at);
        inc(n);
        tstr[n] := c;
      end;
    end else if c = ord('#') then begin
      inc(at);
      v := 0;
      if (letter(lin[at]) <> 2) and (lin[at] <> ord('$')) then begin
        err(41);
        exit;
      end;
      if lin[at] = ord('$') then begin
        inc(at);
        while hex(lin[at]) <> 255 do begin
          v := v shl 4 or hex(lin[at]);
          inc(at);
        end;
      end else begin
        while letter(lin[at]) = 2 do begin
          v := v * 10 + lo(lin[at] - ord('0'));
          inc(at);
        end;
      end;
      inc(n);
      tstr[n] := v;
    end else if c = ord('^') then begin
      inc(at);
      c := upper(lin[at]);
      if c <> 0 then inc(at);
      inc(n);
      tstr[n] := c xor 64;
    end else break;
  end;
  2:
  tstr[0] := n;
  tok := T_STR;
end;

{ names.c: one of the words that are there from the beginning }
function from_beginning: psym;
var
  w, p, end_: word;
  r, c, v, n, i: byte;
  s: psym;
begin
  w := words_in;
  r := row;
  r := r shl 1;
  p := w + word(far_get(w + r) or word(far_get(w + (lo(r + 1)))) shl 8);
  end_ := w + word(far_get(w + (lo(r + 2))) or word(far_get(w + (lo(r + 3)))) shl 8);
  while true do begin
    if p = end_ then begin
      words_out;
      exit(nil);
    end;
    c := far_get(p);
    n := c and 15;
    if n = tname_len then begin
      i := 0;
      while (i <> n) and (far_get(p + (lo(i + 2))) = tname[i]) do inc(i);
      if i = n then break;
    end;
    inc(p, lo(n + 2));
  end;
  v := far_get(p + 1);
  words_out;
  s := another_known(255);
  i := S_CONST;
  case c shr 4 of
    0: begin
      i := S_KEY;
      s^.typ := v;
    end;
    1: begin
      i := S_TYPE;
      s^.typ := v;
      if (v >= TY_ANSI) and (large_used = 0) then large_used := 1;
    end;
    2: begin
      i := S_STD;
      s^.val_ := v;
    end;
    3: begin
      i := S_DEV;
      s^.val_ := v;
    end;
    4: begin
      s^.typ := TY_BOOL;
      s^.val_ := v;
    end;
    5: begin
      s^.typ := TY_INT;
      s^.val_ := 32767;
    end;
    6: begin
      s^.typ := TY_INT;
      s^.val_ := v;
    end;
    7: begin
      i := S_WORD;
      s^.val_ := v;
    end;
    else
      i := S_VAR;
      s^.typ := TY_MEM;
      s^.val_ := 32768;
      s^.flag := F_STATIC;
  end;
  s^.kind := i;
  Result := s;
end;

function pointers_fit(t: byte): byte;
begin
  if (found.t = t) or (found.t = TY_NIL) or (t = TY_NIL) then exit(1);
  if (go_is_class(t) <> 0) and (go_is_class(found.t) <> 0) then begin
    exit(go_object_job(15, t, found.t));  { what descends from it will do }
  end;
  if (go_a_heading(t) = 0) or (go_a_heading(found.t) = 0) then exit(0);
  Result := go_same_heading(t, found.t);
end;

{ the n parameters that begin with p once more, for a body whose heading does not name them }
procedure names_again(p: psym; n: byte);
var
  i: byte;
begin
  while n <> 0 do begin
    i := 0;
    while i <> p^.len do begin
      tname[i] := p^.name[i];
      inc(i);
    end;
    tname_len := p^.len;
    params_size := p^.val_ + go_place_of(p^.kind, p^.typ);
    dropped_psym := add(0, p^.kind, p^.typ, p^.val_);
    p := follow(p);
    dec(n);
  end;
end;

(* logic.c: E is wanted as a t, and {$R+} asks whether it is one *)
procedure check_range(t: byte);
var
  p: ptyp;
  lo_, hi_: integer;
begin
  p := @types[t];
  lo_ := p^.lo_;
  hi_ := p^.hi_;
  if (found.k = O_CONST) and (found.t = TY_WORD) and (t <> TY_WORD) and (found.v > 32767) then begin
    err(56);
    exit;
  end;
  if opt_range = 0 then exit;
  if t = TY_WORD then begin  { (the check is one with signs) }
    if (types[found.t].lo_ >= 0) or (found.k = O_CONST) then exit;
    hi_ := 32767;
  end else begin
    if (found.t = TY_WORD) and (lo_ < 0) then lo_ := 0;
    if (lo_ = -32768) and (hi_ = 32767) then exit;
  end;
  load;
  jsr(RT_RANGE);
  w2(lo_);
  w2(hi_);
end;

{ expr.c: }
procedure aside(l: popnd);
var
  k: byte;
  v1_: integer;
begin
  k := cls(found.t);
  copy_opnd(l, @found);
  if go_counted(found.t) <> 0 then begin
    job_l := l;
    dropped := go_large_job_at(JOB_WAITS, 0);
    exit;
  end;
  if (go_letters(found.t) <> 0) and (k <> K_CHAR) then begin
    string_address;
    l^.tmp := found.tmp;
    push_ax(l);
    l^.t := TY_STR;
    exit;
  end;
  if go_whole_thing(found.t) <> 0 then begin  { (an operator of one's own: own.c) }
    go_keep_address(l);
    exit;
  end;
  if (found.k = O_CONST) and (k < K_LONG) then exit;
  if (found.k = O_FAC) and (here = x_at) and (x_n = 9) then begin
    l^.tmp := 9;  { a real just as it stands in the program: wide.c }
  end;
  load;
  if (k = K_REAL) or (k >= K_LONG) then begin
    if k = K_REAL then v1_ := RT_FPUSH else v1_ := RT_LPUSH;
    jsr(v1_);
    l^.k := O_STK;
    l^.v := here;
  end else if k = K_SET then begin
    l^.k := O_STK;
    if found.t <> TY_SET then l^.lev := host(types[found.t].base);
  end else push_ax(l);
end;

{ decl.c: (red, green, blue) }
function enumeration: byte;
var
  t: byte;
  n: integer;
begin
  t := new_type(K_ENUM, type_n, 1, 0, 0);
  n := 0;
  repeat
    next;
    need_name;
    if error <> 0 then exit(t);
    dropped_psym := add(0, S_CONST, t, n);
    inc(n);
    next;
  until tok <> T_COMMA;
  types[t].hi_ := integer(n - 1);
  need(T_RPAR, 5);
  Result := t;
end;

procedure one_more_or_less(v: word; size: byte; down: byte);
var
  v1_: byte;
begin
  dropped := label_;
  if size = 1 then begin
    if down <> 0 then v1_ := $ce else v1_ := $ee;
    b3(v1_, v);
  end else if down <> 0 then begin
    b3($ad, v);
    b2($d0, 3);
    b3($ce, v + 1);
    b3($ce, v);
  end else begin
    b3($ee, v);
    b2($d0, 3);
    b3($ee, v + 1);
  end;
end;

begin
  go_text := text_word;
  go_from_beginning := from_beginning;
  go_one_more_or_less := one_more_or_less;
end.
