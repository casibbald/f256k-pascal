unit Defines;
(* defines.c: what stands in {$...}. *)
{$B-,R-}
interface
uses Kinds, Outside, Scan, Alone;

procedure defines_begin;
procedure directive;

implementation

const
  G_IFDEF = 0;
  G_IFNDEF = 1;
  G_ELSE = 2;
  G_ENDIF = 3;
  G_DEFINE = 4;
  G_UNDEF = 5;
  G_INCLUDE = 6;
  G_IF = 7;
  G_BARE = 8;
  G_CODE = 9;
  G_DATA = 10;
  G_STACK = 11;
  G_OTHER = 12;
  MOST_DEFINED = 128;
  t_ifdef: array[0..5] of byte = (73, 70, 68, 69, 70, 0);
  t_ifndef: array[0..6] of byte = (73, 70, 78, 68, 69, 70, 0);
  t_else: array[0..4] of byte = (69, 76, 83, 69, 0);
  t_endif: array[0..5] of byte = (69, 78, 68, 73, 70, 0);
  t_define: array[0..6] of byte = (68, 69, 70, 73, 78, 69, 0);
  t_undef: array[0..5] of byte = (85, 78, 68, 69, 70, 0);
  t_include: array[0..7] of byte = (73, 78, 67, 76, 85, 68, 69, 0);
  t_if: array[0..2] of byte = (73, 70, 0);
  t_bare: array[0..4] of byte = (66, 65, 82, 69, 0);
  t_code: array[0..4] of byte = (67, 79, 68, 69, 0);
  t_data: array[0..4] of byte = (68, 65, 84, 65, 0);
  t_stack: array[0..5] of byte = (83, 84, 65, 67, 75, 0);
  always: array[0..12] of byte = (4, 70 { F }, 50 { 2 }, 53 { 5 }, 54 { 6 }, 6, 70 { F }, 50 { 2 }, 53 { 5 }, 54 { 6
      }, 75 { K }, 50 { 2 }, 0);
var
  defined_: array[0..127] of byte;
  inside: byte;
  directives: array[0..11] of pbyte;


(* {$I name}: its lines come behind this one *)
procedure include;
var
  n, c: byte;
begin
  n := 0;
  while lin[at] = 32 do inc(at);
  while true do begin
    c := lin[at];
    if (c = 0) or (c = 125) or (c = ord('*')) or (c = 32) then break;
    if n <> 64 then begin
      inc(n);
      include_name[n] := c;
    end;
    inc(at);
  end;
  include_name[0] := n;
  if included <> 0 then begin
    err(201);
    exit;
  end;
  word_line := line;  { (if it is not there, this is the line) }
  word_col := 0;
  if src_include(@include_name[0]) = 0 then begin
    err(90);
    exit;
  end;
  included := 2;
end;

{ does this word stand in the line there? }
function begins(w: pbyte; from: byte): byte;
var
  i: byte;
begin
  i := 0;
  while w[i] <> 0 do begin
    if upper(lin[lo(from + i)]) <> w[i] then exit(0);
    inc(i);
  end;
  Result := ord(letter(lin[lo(from + i)]) = 0);
end;

function which_directive: byte;
var
  i: byte;
begin
  i := 0;
  while i <> G_OTHER do begin
    if begins(directives[i], at) <> 0 then break;
    inc(i);
  end;
  while letter(lin[at]) <> 0 do inc(at);
  while lin[at] = 32 do inc(at);
  Result := i;
end;

{ the name in the line; at stays.  Where it is, and one more;  forget: it is not any longer }
function is_defined(forget: byte): byte;
var
  i, n, k, c: byte;
begin
  i := 0;
  while true do begin
    n := defined_[i];
    if n = 0 then exit(0);
    k := 0;
    while k <> n do begin
      c := defined_[lo(i + k + 1)];  { (oscar64 loses its way when this is one expression) }
      if upper(lin[lo(at + k)]) <> c then break;
      inc(k);
    end;
    if (k = n) and (letter(lin[lo(at + n)]) = 0) then break;
    i := i + n + 1;
  end;
  if forget <> 0 then begin
    defined_[lo(i + 1)] := ord('?');  { (no name looks like that) }
  end;
  Result := 1;
end;

procedure define;
var
  i, n: byte;
begin
  i := 0;
  n := 0;
  if letter(lin[at]) <> 1 then begin
    err(2);
    exit;
  end;
  if is_defined(0) <> 0 then exit;
  while defined_[i] <> 0 do i := i + defined_[i] + 1;
  while letter(lin[at]) <> 0 do begin
    inc(n);
    if i + n + 1 >= MOST_DEFINED then begin
      err(99);
      exit;
    end;
    defined_[lo(i + n)] := upper(lin[at]);
    inc(at);
  end;
  defined_[i] := n;
  defined_[lo(i + n + 1)] := 0;
end;

{ to the ELSE (if one may come) or ENDIF that belongs to it.  at is then still in that one }
procedure skip(may_else: byte);
var
  deep_, w: byte;
begin
  deep_ := 0;
  while true do begin
    if lin[at] = 0 then begin
      if next_line = 0 then begin
        err(91);
        exit;
      end;
      continue;
    end;
    w := 0;
    if (lin[at] = 123) and (lin[at + 1] = ord('$')) then w := 2;
    if (lin[at] = ord('(')) and (lin[at + 1] = ord('*')) and (lin[at + 2] = ord('$')) then w := 3;
    if w = 0 then begin
      inc(at);
      continue;
    end;
    inc(at, w);
    in_star := ord(w = 3);
    w := which_directive;
    if (w = G_IFDEF) or (w = G_IFNDEF) or (w = G_IF) then inc(deep_);
    if (w = G_ELSE) and (deep_ = 0) and (may_else <> 0) then exit;
    if w = G_ENDIF then begin
      if deep_ = 0 then begin
        dec(inside);
        exit;
      end;
      dec(deep_);
    end;
  end;
end;

{ an address in the line: $E000 }
function place: word;
var
  v: word;
  c: byte;
begin
  v := 0;
  if lin[at] <> ord('$') then begin
    err(232);
    exit(0);
  end;
  inc(at);
  while true do begin
    c := upper(lin[at]);
    if (c >= ord('0')) and (c <= ord('9')) then v := v shl 4 or lo(c - ord('0'))
    else if (c >= ord('A')) and (c <= ord('F')) then v := v shl 4 or lo(c - ord('A') + 10)
    else exit(v);
    inc(at);
  end;
end;

procedure by_word;
var
  w: byte;
  first, last: word;
begin
  w := which_directive;
  case w of
    G_IFDEF, G_IFNDEF: begin
      inc(inside);
      if ord(is_defined(0) <> 0) = ord(w = G_IFNDEF) then skip(1);
    end;
    G_ELSE, G_ENDIF: begin
      if inside = 0 then begin
        err(212);
        exit;
      end;
      if w = G_ELSE then skip(0)
      else dec(inside);
    end;
    G_DEFINE: define;
    G_UNDEF: dropped := is_defined(1);
    G_INCLUDE: include;
    G_IF: err(200);
    G_BARE, G_CODE, G_DATA, G_STACK: begin
      first := 0;
      last := 0;
      if w <> G_BARE then begin
        first := place;
        while (lin[at] = 32) or (lin[at] = ord(',')) do inc(at);
        last := place;
      end;
      if error = 0 then bare_word(w - G_BARE, first, last);
    end;
  end;
end;

procedure defines_begin;
var
  i: byte;
begin
  i := 0;
  while i <> sizeof(always) do begin
    defined_[i] := always[i];
    inc(i);
  end;
  inside := 0;
end;

(* {$R+} and the like *)
procedure directive;
var
  c: byte;
begin
  inc(at);
  if (letter(lin[at]) = 1) and (letter(lin[at + 1]) = 1) then begin  { a whole word }
    by_word;
    exit;
  end;
  while true do begin
    c := upper(lin[at]);
    if (c = ord('I')) and (lin[at + 1] <> ord('+')) and (lin[at + 1] <> ord('-')) then begin
      inc(at);
      include;
      exit;
    end;
    if c = ord('I') then opt_io := ord(lin[at + 1] = ord('+'));
    if c = ord('B') then opt_short := ord(lin[at + 1] = ord('-'));
    if c = ord('R') then begin
      if lin[at + 1] = ord('+') then begin
        opt_index := 1;
        opt_range := 1;
      end;
      if lin[at + 1] = ord('-') then begin
        opt_index := 0;
        opt_range := 0;
      end;
    end;
    if letter(c) = 0 then exit;
    inc(at);
    if lin[at] <> 0 then inc(at);
    if lin[at] <> ord(',') then exit;
    inc(at);
  end;
end;

begin
  go_defines_begin := defines_begin;
  go_directive := directive;
  directives[0] := @t_ifdef[0];
  directives[1] := @t_ifndef[0];
  directives[2] := @t_else[0];
  directives[3] := @t_endif[0];
  directives[4] := @t_define[0];
  directives[5] := @t_undef[0];
  directives[6] := @t_include[0];
  directives[7] := @t_if[0];
  directives[8] := @t_bare[0];
  directives[9] := @t_code[0];
  directives[10] := @t_data[0];
  directives[11] := @t_stack[0];
end.
