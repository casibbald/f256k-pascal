unit Names;
{ names.c: what the names mean, and the types.  The names lie one behind the other in pool[], each linked to the one
  before it in the same of 32 rows.  At the end of a procedure its own names are the newest, so they can simply be
    cut off. }
{$B-,R-}
interface
uses Kinds, Outside, Scan;

function row: byte;
function even(n: word): word;
function another_known(unit_: byte): psym;
function find(owner: byte): psym;
function add(owner: byte; kind: byte; typ: byte; val_: word): psym;
procedure reserve(bytes: byte);
function behind(s: psym): pbyte;
function follow(s: psym): psym;
function names_top: word;
function names_at(mark_: word): psym;
procedure names_drop(mark_: word; keep: byte);
function new_type(kind: byte; base: byte; size: word; lo_: integer; hi_: integer): byte;
function host(t: byte): byte;
function whole_type(t: byte): byte;
procedure number_name;

implementation

const
  FIXED = 15;
  K_INT = 1;
  K_ENUM = 4;
  MOST_TYPES = 170;
  POOL_BYTES = 8192;
  S_CONST = 1;
  S_PROP = 8;
  S_PROC = 9;
  STORE_LETTERS = 11;
  TY_INT = 1;
  TY_REAL = 5;
  TY_STR = 6;
  TY_WORD = 11;
  TY_LONG = 13;
  TY_CARD = 14;
  UNITS = 254;
var
  pool_words: array[0..4095] of word;
  known_ones: array[0..3] of sym;


function row: byte;
begin
  Result := lo(tname[0] + tname[tname_len - 1] * 3 + tname_len) and 31;
end;

function even(n: word): word;
begin
  Result := (n + 1) and 65534;
end;

function same(s: psym): byte;
var
  i: byte;
  p: pbyte;
begin
  i := 0;
  p := @s^.name[0];
  while i <> tname_len do begin
    if p[i] <> tname[i] then exit(0);
    inc(i);
  end;
  Result := 1;
end;

function another_known(unit_: byte): psym;
var
  s: psym;
begin
  known_n := (known_n + 1) and 3;
  s := @known_ones[known_n];
  s^.link := 0;
  s^.val_ := 0;
  s^.ext := 0;
  s^.owner := 0;
  s^.typ := 0;
  s^.lev := 0;
  s^.n := 0;
  s^.flag := 0;
  s^.slot := 0;
  s^.unit_ := unit_;
  s^.len := tname_len;
  Result := s;
end;

{ One of a unit that is done.  A constant's letters or real go to tstr: a name is the word in hand, so no string is }
function store_find(owner: byte): psym;
var
  r, n, i, unit_, v1_, v2_: byte;
  w, p, a: word;
  s: psym;
begin
  r := row;
  w := store_in(r);
  p := w + lo(r and 15 shl 1);
  while true do begin
    a := far_get(p) or word(far_get(p + 1)) shl 8;
    if a = 0 then begin
      words_out;
      exit(nil);
    end;
    p := w + a;
    if (far_get(p + 10) <> tname_len) or (far_get(p + 2) <> owner) then continue;
    unit_ := far_get(p + 7);
    if owner = 0 then begin
      if only_unit <> 255 then v1_ := ord(unit_ <> only_unit) else v1_ := ord(sees[unit_] and unit_depth = 0);
      if v1_ <> 0 then continue;
    end;
    i := 0;
    while (i <> tname_len) and (far_get(p + (lo(i + STORE_LETTERS))) = tname[i]) do inc(i);
    if i = tname_len then break;
  end;
  s := another_known(unit_);
  s^.link := 65535;
  s^.owner := owner;
  s^.kind := far_get(p + 3);
  s^.typ := far_get(p + 4);
  s^.val_ := far_get(p + 5) or word(far_get(p + 6)) shl 8;
  s^.flag := far_get(p + 8);
  s^.slot := far_get(p + 9);
  s^.lev := 1;
  if s^.kind = S_PROP then begin
    inc(p, lo(STORE_LETTERS + tname_len));
    s^.ext := far_get(p) or word(far_get(p + 1)) shl 8;
    s^.n := far_get(p + 2);
    s^.lev := far_get(p + 3);
  end else if s^.kind = S_PROC then begin
    s^.n := r;
    s^.ext := a + STORE_LETTERS + tname_len;
  end else if (s^.kind = S_CONST) and ((s^.typ = TY_LONG) or (s^.typ = TY_CARD)) then begin
    inc(p, lo(STORE_LETTERS + tname_len));
    s^.ext := far_get(p) or word(far_get(p + 1)) shl 8;
  end else if (s^.kind = S_CONST) and ((s^.typ = TY_REAL) or (s^.typ = TY_STR)) then begin
    inc(p, lo(STORE_LETTERS + tname_len));
    if s^.typ = TY_REAL then v2_ := 6 else v2_ := far_get(p);
    n := v2_;
    i := 0;
    while true do begin
      tstr[i] := far_get(p + i);
      if i = n then break;
      inc(i);
    end;
  end;
  words_out;
  Result := s;
end;

function find(owner: byte): psym;
var
  a: word;
  s, other: psym;
begin
  other := nil;  { one from a unit that is seen here: only if we have none ourselves }
  if owner = UNITS then begin
    a := pool_top;
    while a <> POOL_BYTES do begin
      s := psym(pbyte(@pool_words[0]) + a);
      if s^.len = tname_len then if same(s) <> 0 then exit(s);
      a := a + even(FIXED + s^.len);
    end;
    exit(nil);
  end;
  if (only_unit <> 255) and (owner <> 0) then exit(nil);
  a := rows[row];
  while a <> 0 do begin
    s := psym(pbyte(@pool_words[0]) + a);
    if (s^.len = tname_len) and (s^.owner = owner) then begin
      if same(s) <> 0 then begin
        if owner <> 0 then exit(s);
        if only_unit <> 255 then begin
          if s^.unit_ = only_unit then exit(s);
        end else begin
          if s^.unit_ = unit_now then exit(s);
          if (other = nil) and (sees[s^.unit_] and unit_depth <> 0) then other := s;
        end;
      end;
    end;
    a := s^.link;
  end;
  if other <> nil then exit(other);
  if unit_n <> 0 then begin
    s := store_find(owner);
    if s <> nil then exit(s);
  end;
  if (owner <> 0) or (only_unit <> 255) then exit(nil);
  Result := go_from_beginning();
end;

function add(owner: byte; kind: byte; typ: byte; val_: word): psym;
var
  s: psym;
  r, i, v1_: byte;
begin
  s := find(owner);
  if s <> nil then if (s^.lev = level) and (s^.unit_ = unit_now) then err(43);
  if pool_n > word(pool_top - 300) then begin
    err(99);
    pool_n := 2;
  end;
  if owner = UNITS then begin
    dec(pool_top, even(FIXED + tname_len));
    s := psym(pbyte(@pool_words[0]) + pool_top);
  end else begin
    s := psym(pbyte(@pool_words[0]) + pool_n);
    r := row;
    s^.link := rows[r];
    rows[r] := pool_n;
  end;
  s^.owner := owner;
  s^.kind := kind;
  s^.typ := typ;
  s^.val_ := val_;
  s^.ext := 0;
  s^.lev := level;
  s^.n := 0;
  s^.flag := 0;
  s^.slot := 0;
  if owner = UNITS then v1_ := 255 else v1_ := unit_now;
  s^.unit_ := v1_;
  s^.len := tname_len;
  i := 0;
  while i <> tname_len do begin
    s^.name[i] := tname[i];
    inc(i);
  end;
  if owner <> UNITS then pool_n := even(pool_n + FIXED + tname_len);
  Result := s;
end;

procedure reserve(bytes: byte);
begin
  pool_n := even(pool_n + bytes);
end;

function behind(s: psym): pbyte;
begin
  if s^.link = 65535 then exit(@tstr[0]);
  Result := pbyte(s) + even(FIXED + s^.len);
end;

function follow(s: psym): psym;
begin
  Result := psym(behind(s));
end;

function names_top: word;
begin
  Result := pool_n;
end;

function names_at(mark_: word): psym;
begin
  Result := psym(pbyte(@pool_words[0]) + mark_);
end;

procedure names_drop(mark_: word; keep: byte);
var
  r: byte;
  a: word;
  s: psym;
begin
  r := 0;
  while r <> 32 do begin
    a := rows[r];
    while (a >= mark_) and (a <> 0) do a := psym(pbyte(@pool_words[0]) + a)^.link;
    rows[r] := a;
    inc(r);
  end;
  while keep <> 0 do begin
    s := psym(pbyte(@pool_words[0]) + mark_);
    mark_ := mark_ + even(FIXED + s^.len);
    dec(keep);
  end;
  pool_n := mark_;
end;

function new_type(kind: byte; base: byte; size: word; lo_: integer; hi_: integer): byte;
var
  t: ptyp;
  n: byte;
begin
  n := type_n;
  if n = MOST_TYPES then begin
    err(99);
    exit(TY_INT);
  end;
  inc(type_n);
  t := @types[n];
  t^.kind := kind;
  t^.base := base;
  t^.index := 0;
  t^.size := size;
  t^.lo_ := lo_;
  t^.hi_ := hi_;
  Result := n;
end;

function host(t: byte): byte;
var
  p: ptyp;
  v1_: byte;
begin
  p := @types[t];
  if (p^.kind >= K_INT) and (p^.kind <= K_ENUM) then v1_ := p^.base else v1_ := t;
  Result := v1_;
end;

function whole_type(t: byte): byte;
var
  v1_: byte;
begin
  if t = TY_WORD then v1_ := TY_WORD else v1_ := host(t);
  Result := v1_;
end;

{ the number in hand as a name, for labels }
procedure number_name;
var
  v: word;
  n, i: byte;
begin
  v := tval;
  n := 5;
  i := 5;
  while i <> 0 do begin
    dec(i);
    tname[i] := ord('0') + lo(v mod 10);
    v := v div 10;
  end;
  tname_len := n;
end;

begin
  go_find := find;
end.
