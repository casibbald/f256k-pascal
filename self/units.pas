unit Units;
{ unit.c: units, a file each.  Its text is read where a uses asks for it the first time, just as if it stood there;
  its names carry its number, and only who names it in a uses of his own sees them. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Names, Gen, Rare, Stmt, Begins;

procedure uses_;
procedure unit_alone;

implementation

const
  F_FORWARD = 1;
  FAR_TOP = 38;
  MOST_UNITS = 32;
  S_CONST = 1;
  S_PROP = 8;
  S_PROC = 9;
  S_UNIT = 13;
  STORE_LETTERS = 11;
  STORE_FREE = 32;
  T_COMMA = 19;
  T_SEMI = 20;
  T_DOT = 23;
  T_BEGIN = 35;
  T_END = 42;
  TY_REAL = 5;
  TY_STR = 6;
  TY_LONG = 13;
  TY_CARD = 14;
  UNITS = 254;
  W_UNIT = 1;
  W_USES = 2;
  W_INTERFACE = 3;
  W_IMPLEMENTATION = 4;
  W_INITIALIZATION = 5;
var
  given: sym;


{ Names that this unit gives to others go to the store: all from mark on }
procedure to_store(mark_: word);
var
  s, end_, p: psym;
  w, out, at, next_: word;
  from: pbyte;
  n, i, r, v1_, v2_: byte;
begin
  s := names_at(mark_);
  end_ := names_at(names_top);
  while (s <> end_) and (error = 0) do begin
    tname_len := s^.len;
    i := 0;
    while i <> tname_len do begin
      tname[i] := s^.name[i];
      inc(i);
    end;
    p := follow(s);
    n := 0;
    if s^.kind = S_PROC then begin
      tstr[0] := s^.n;
      i := s^.n;
      while i <> 0 do begin
        inc(n);
        tstr[n] := p^.kind;
        inc(n);
        tstr[n] := p^.typ;
        p := follow(p);
        dec(i);
      end;
      inc(n);
    end else if s^.kind = S_PROP then begin
      n := 4;
      tstr[0] := s^.ext;
      tstr[1] := s^.ext shr 8;
      tstr[2] := s^.n;
      tstr[3] := s^.lev;
    end else if (s^.kind = S_CONST) and ((s^.typ = TY_LONG) or (s^.typ = TY_CARD)) then begin
      n := 2;
      tstr[0] := s^.ext;
      tstr[1] := s^.ext shr 8;
    end else if (s^.kind = S_CONST) and ((s^.typ = TY_REAL) or (s^.typ = TY_STR)) then begin
      from := pbyte(p);
      if s^.typ = TY_REAL then v1_ := 6 else v1_ := lo(from[0] + 1);
      n := v1_;
      i := n;
      while i <> 0 do begin
        dec(i);
        tstr[i] := from[i];
      end;
      if s^.typ = TY_REAL then v2_ := 6 else v2_ := 0;
      p := psym(from + v2_);
      if s^.typ = TY_STR then p := psym(from + even(tstr[0]) + 2);
    end;
    given.owner := s^.owner;
    given.kind := s^.kind;
    given.typ := s^.typ;
    given.val_ := s^.val_;
    given.flag := s^.flag;
    given.slot := s^.slot;
    r := row;
    w := store_in(r);
    at := far_get(w + STORE_FREE) or word(far_get(w + (STORE_FREE + 1))) shl 8;
    if at > 7776 then err(99);
    next_ := at + STORE_LETTERS + tname_len + n;
    far_put(w + STORE_FREE, next_);  { (at the end of all this oscar64 forgets it) }
    far_put(w + STORE_FREE + 1, next_ shr 8);
    r := r and 15 shl 1;
    out := w + at;
    far_put(out + 0, far_get(w + r));
    far_put(out + 1, far_get(w + (lo(r + 1))));
    far_put(w + r, at);
    far_put(w + lo(r + 1), at shr 8);
    far_put(out + 2, given.owner);
    far_put(out + 3, given.kind);
    far_put(out + 4, given.typ);
    far_put(out + 5, given.val_);
    far_put(out + 6, given.val_ shr 8);
    far_put(out + 7, unit_now);
    far_put(out + 8, given.flag);
    far_put(out + 9, given.slot);
    far_put(out + 10, tname_len);
    inc(out, STORE_LETTERS);
    i := 0;
    while i <> tname_len do begin
      far_put(out + i, tname[i]);
      inc(i);
    end;
    inc(out, tname_len);
    i := 0;
    while i <> n do begin
      far_put(out + i, tstr[i]);
      inc(i);
    end;
    words_out;
    s := p;
  end;
end;

{ from the word unit to the end behind its last end }
procedure unit_text;
var
  self_: psym;
  mark_, first, list: word;
  types_before, units_before, labels: byte;
begin
  first := names_top;
  if word_is <> W_UNIT then begin
    err(209);
    exit;
  end;
  next;
  need_name;
  if error <> 0 then exit;
  dotted;
  if unit_sym = nil then begin  { it is compiled alone, to look whether it is right }
    unit_sym := add(UNITS, S_UNIT, 0, 0);
    unit_sym^.flag := F_FORWARD;
  end;
  self_ := unit_sym;
  if find(UNITS) <> self_ then begin
    err(209);
    exit;
  end;
  next;
  need(T_SEMI, 1);
  if word_is <> W_INTERFACE then begin
    err(211);
    exit;
  end;
  next;
  if word_is = W_USES then uses_;
  in_interface := 1;
  go_declarations(nil);
  in_interface := 0;
  if error <> 0 then exit;
  if word_is <> W_IMPLEMENTATION then begin
    err(211);
    exit;
  end;
  self_^.flag := 0;  { from now on others can use it }
  mark_ := names_top;
  types_before := type_n;
  units_before := unit_n;
  next;
  if word_is = W_USES then uses_;
  go_declarations(nil);
  if error <> 0 then exit;
  if open_forwards <> 0 then begin
    err(73);
    exit;
  end;
  if (tok = T_BEGIN) or (word_is = W_INITIALIZATION) then begin  { one more piece that runs before the program:
      decl.c, value() }
    if first_value <> 0 then patch(last_value, here)
    else first_value := here;
    list := exits;
    labels := open_labels;
    exits := 0;
    open_labels := 0;
    compound;
    if open_labels <> 0 then begin
      err(40);
      exit;
    end;
    chain_here(exits);
    exits := list;
    open_labels := labels;
    last_value := jump_long(0);
  end else need(T_END, 14);
  if error <> 0 then exit;
  if tok <> T_DOT then begin
    err(10);
    exit;
  end;
  names_drop(mark_, 0);
  if unit_n = units_before then begin
    type_n := types_before;  { (else those of other units lie among them) }
  end;
  if unit_now <> 0 then begin
    to_store(first);
    names_drop(first, 0);
  end;
end;

function read_unit: psym;
var
  place: scan_place;
  s, outer: psym;
  i, was, was_depth, was_in, was_forwards: byte;
begin
  outer := unit_sym;
  was := unit_now;
  was_depth := unit_depth;
  was_in := in_interface;
  was_forwards := open_forwards;
  if included <> 0 then begin
    err(201);
    exit(nil);
  end;
  inc(unit_n);
  if (unit_n = MOST_UNITS) or (unit_depth = $80) then begin
    err(99);
    exit(nil);
  end;
  s := add(UNITS, S_UNIT, 0, unit_n);
  if error <> 0 then exit(nil);
  s^.flag := F_FORWARD;
  if was = 0 then unit_line := line;
  if scan_away(@place, s) = 0 then begin
    err(210);
    exit(nil);
  end;
  if unit_n = 1 then begin
    if text_high >= FAR_TOP then begin
      err(98);
      exit(nil);
    end;
    store_begin;
  end;
  unit_now := unit_n;
  unit_sym := s;
  unit_depth := unit_depth shl 1;
  i := 0;
  while i <> MOST_UNITS do begin
    sees[i] := sees[i] and lo(not unit_depth);
    inc(i);
  end;
  open_forwards := 0;
  in_interface := 0;
  deeper(12);
  next;
  unit_text;
  if error <> 0 then exit(nil);
  dec(deep, 12);
  in_interface := was_in;
  open_forwards := was_forwards;
  unit_depth := was_depth;
  unit_sym := outer;
  unit_now := was;
  scan_back(@place);
  Result := s;
end;

procedure uses_;
var
  s: psym;
begin
  repeat
    next;
    need_name;
    if error <> 0 then exit;
    dotted;
    s := find(UNITS);
    if s = nil then begin
      s := read_unit;
      if s = nil then exit;
    end else if s^.flag and F_FORWARD <> 0 then begin
      err(208);
      exit;
    end;
    sees[lo(s^.val_)] := sees[lo(s^.val_)] or unit_depth;
    next;
  until tok <> T_COMMA;
  need(T_SEMI, 1);
end;

procedure unit_alone;
begin
  unit_text;
end;

end.
