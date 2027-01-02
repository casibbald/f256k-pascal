unit Card;
{ Files and folders on the card.  The work is done by the FAT32 library of Frank van den Hoef and Michael Steil: third_party/fat32, and how it gets here:
  tools/from_ca65.py.  It is seen from $8000 on while it works.  }
{$R-}
interface
uses Shared, Memory, Programs;
const
  { what went wrong, with BSD's numbers }
  e_nothing_there = 2; e_device = 5; e_number = 9; e_full = 23; e_not_folder = 20; e_is_folder = 21; e_wrong = 22; e_busy = 26; e_many = 24; e_read_only = 30;
type
  path_text = array[0..127] of char;    { letters and a 0 }
var
  errno: each;                          { of the last call that did not work }
  path: path_text;                      { the one that is being worked on, from / on }
  found: record                         { what the library said about the last one.  Os has the same }
    attributes: byte;                   { 16: a folder;  1: only to be read }
    size, size2: word;
    when_: array[0..5] of byte;         { year from 1980 on, month, day, hour, minute, second }
    name: array[0..127] of char
  end;
  buffer: array[0..511] of byte absolute $0200;
procedure cards_begin;
procedure wrong(what: byte);            { the call gives nothing, and this is why }
function path_from(at: word): boolean;  { path, from the letters at this place in the current program's memory }
function look: boolean;                 { what is at path? }
function opened(folder: boolean): byte; { path: a number for it, 255: no }
procedure shut(file_: byte);
function got(file_: byte; count: word): word;   { so many bytes, 512 at most, into buffer.  0: the end.  $FFFF: it went wrong }
function next_entry(file_: byte): boolean;      { of a folder, into found }
function where_(file_: byte; var low, high: word): boolean;
function go_to(file_: byte; low, high: word): boolean;
function free_kb(var low, high: word): boolean;
var card_name: array[0..11] of char;    { its own, and a 0 }
{ ---- writing ---- }
function made(more: boolean): byte;     { path: a new file, in place of what was there, or, with more, what is there, to be written on.  255: no }
function put_(file_: byte; count: word): boolean;       { so many bytes, 512 at most, from buffer }
function deleted: boolean;              { path, a file }
function renamed: boolean;              { path gets the name second }
function folder_made: boolean;
function folder_gone: boolean;          { an empty one }
var second: path_text;
procedure go_folder;                    { chdir: the current program is in found, which is path, from now on }
procedure folder_from(n, from: byte);
procedure text_folder(var t: path_text);

implementation
const
  none = 255;
  { the jumps in devices/fat32_ours.s }
  j_start = 0; j_take = 3; j_leave = 6; j_use = 9; j_open = 12; j_close = 15; j_read = 18; j_seek = 21; j_place = 24; j_folder = 27; j_next = 30; j_find = 33;
  j_space = 36;  j_create = 39;  j_write = 42;  j_delete = 45;  j_rename = 48;  j_make = 51;  j_remove = 54;  j_time = 57;  j_alive = 63;  j_label = 72;
  p_text = $88;                         { two bytes each: where the library looks for a path, or puts what it has read }
var
  there: boolean;                       { the card was started }
  in_use: array[0..7] of byte;          { 2: writing to it has failed.  The library does not know any more where it is then, and one more byte would go to a wrong place }
  names: array[0..7] of path_text absolute $B000;       { what is open, so that nobody else changes it meanwhile.  Behind the library, in its second block }
  with_carry: byte;                     { for ask }
  folders: array[0..15] of path_text absolute $B800;    { in which each program is.  Behind the library, so it is there only after seen }
  size_at, entry_at, error_at: word;
  lib_a, lib_c: byte;

procedure seen;                         { the library's blocks.  After every look_at and every copy it is the windows' place again }
begin
  control := $91;
  poke($000C, library_at);
  poke($000D, library_at + 1);
  control := 1
end;
function ask(what, a: byte): boolean;   { A goes there, and comes back in lib_a }
var at: word;
begin
  seen;
  at := $8000 + what;
  lib_a := a;
  asm
    bra @go
@jump:
    jmp $8000
@go:
    ldy #at
    lda (bp),y
    sta @jump + 1
    iny
    lda (bp),y
    sta @jump + 2
    lda lib_a
    lsr with_carry
    jsr @jump
    sta lib_a
    lda #0
    rol
    sta lib_c
  end;
  ask := lib_c <> 0
end;
procedure wrong(what: byte);
begin
  errno[current] := what;
  reply := nothing
end;
procedure why;                          { the library's number in BSD's words }
const numbers: array[0..12] of byte = (e_nothing_there, e_device, e_device, e_wrong, 17, e_nothing_there, e_read_only, 66, 19, 19, e_device, e_read_only, 28);
var n: byte;
begin
  seen;
  n := peek(error_at);
  if n > 12 then n := 1;
  wrong(numbers[n])
end;
procedure cards_begin;
var n: byte;
begin
  there := false;
  seen;
  for n := 0 to most - 1 do begin folders[n][0] := '/'; folders[n][1] := #0; errno[n] := 0 end
end;
var card_i: byte; card_busy: boolean;
function card_is_there: boolean;        { also when another one was put in: then nothing of the old one is open any more }
begin
  card_is_there := true;
  if there then if ask(j_alive, 0) then exit;
  there := ask(j_start, 0);
  card_name[0] := #0;
  if there then begin                   { its name.  The library loses its way in other folders after that, so it begins anew }
    entry_at := peekw($8044);
    if ask(j_take, 0) then if ask(j_label, 0) then for card_i := 0 to 10 do begin
      card_name[card_i] := chr(peek(entry_at + card_i));
      card_name[card_i + 1] := #0
    end;
    there := ask(j_start, 0)
  end;
  for card_i := 0 to 7 do in_use[card_i] := 0;
  size_at := peekw($8042);
  entry_at := peekw($8044);
  error_at := peekw($8046);
  if not there then wrong(19);
  card_is_there := there
end;

{ ---- names ---- }
var                                     { (variables of its own would cost much more code) }
  n, i, k: byte; c: char; given: path_text; ok: boolean;
function path_from(at: word): boolean;
begin
  path_from := false;

  from_program(current, at, word(@given), 127);
  given[127] := #0;
  seen;
  if given[0] = #0 then begin wrong(e_nothing_there); exit end;
  { step by step: what comes from the folder it is in, and then what was given }
  k := 0;
  if given[0] <> '/' then begin
    while folders[current][k] <> #0 do begin path[k] := folders[current][k]; k := k + 1 end;
    if k = 1 then k := 0
  end;
  i := 0;
  repeat
    while given[i] = '/' do i := i + 1;
    n := i;
    repeat
      c := given[i];
      if c in ['*', '?'] then begin wrong(e_nothing_there); exit end;           { (the library would take them for any letter) }
      i := i + 1
    until c in ['/', #0];
    i := i - 1;
    if given[n] = '.' then ok := (i - n = 1) or (i - n = 2) and (given[n + 1] = '.') else ok := i = n;
    if ok then begin                    { nothing, or . or ..  }
      if i - n = 2 then repeat if k <> 0 then k := k - 1 until (k = 0) or (path[k] = '/')
    end else begin
      if k + i - n > 124 then begin wrong(63); exit end;
      path[k] := '/';
      while n <> i do begin k := k + 1; path[k] := given[n]; n := n + 1 end;
      k := k + 1
    end
  until c = #0;
  if k = 0 then begin path[0] := '/'; k := 1 end;
  path[k] := #0;
  path_from := true
end;

{ ---- the library's contexts, one for each open file ---- }
procedure clock;                        { the library puts the time to what it writes }
  function plain(at: word): byte;
  var n: byte;
  begin n := peek(at); plain := n shr 4 * 10 + n and 15 end;
begin
  poke(2, plain($D69A) + 20); poke(3, plain($D699)); poke(4, plain($D696));
  poke(5, plain($D694)); poke(6, plain($D692)); poke(7, plain($D690));
  if ask(j_time, 0) then
end;
function one_more: byte;                { it is the one in use then }
var n: byte;
begin
  one_more := none;
  if not card_is_there then exit;
  if not ask(j_take, 0) then begin wrong(e_full); exit end;
  n := lib_a;
  if not ask(j_use, n) then begin why; if ask(j_leave, n) then; exit end;
  in_use[n] := 1;
  clock;
  names[n] := path;
  pokew(p_text, word(@path));
  one_more := n
end;
procedure leave(n: byte);
begin
  if ask(j_use, n) then;
  clock;
  if ask(j_close, 0) then;
  if ask(j_leave, n) then;
  in_use[n] := 0
end;
procedure take_entry;                   { out of the library's memory }
var i, c: byte;
begin
  seen;
  for i := 0 to 126 do found.name[i] := chr(peek(entry_at + i));
  found.name[127] := #0;
  found.attributes := peek(entry_at + 256);
  found.size := peekw(entry_at + 261);
  found.size2 := peekw(entry_at + 263);
  for i := 0 to 5 do found.when_[i] := peek(entry_at + 265 + i)
end;
function look: boolean;
var n: byte;
begin
  look := false;
  n := one_more;
  if n = none then exit;
  if ask(j_find, 0) then begin take_entry; look := true end
  else why;
  leave(n)
end;
var open_n: byte; open_ok: boolean;
function opened(folder: boolean): byte;
begin
  opened := none;
  open_n := one_more;
  if open_n = none then exit;
  if folder then open_ok := ask(j_folder, 0) else open_ok := ask(j_open, 0);
  if open_ok then opened := open_n else begin why; leave(open_n) end
end;
function usable(file_: byte): boolean;
begin
  usable := false;
  if in_use[file_] = 0 then begin wrong(e_device); exit end;    { the card it was on is gone }
  if not ask(j_use, file_) then begin why; exit end;
  usable := true
end;
procedure shut(file_: byte);
begin if in_use[file_] <> 0 then leave(file_) end;
var got_ok: boolean; got_n: word;
function got(file_: byte; count: word): word;
begin
  got := nothing;
  if not usable(file_) then exit;
  pokew(p_text, word(@buffer));
  if count > 512 then count := 512;
  pokew(size_at, count);
  got_ok := ask(j_read, 0);
  got_n := peekw(size_at);
  if not got_ok and (peek(error_at) <> 0) then begin why; exit end;
  got := got_n
end;
function next_entry(file_: byte): boolean;
begin
  next_entry := false;
  if not usable(file_) then exit;
  if ask(j_next, 0) then begin take_entry; next_entry := true end
  else if peek(error_at) <> 0 then why else reply := 0
end;
function where_(file_: byte; var low, high: word): boolean;
begin
  where_ := false;
  if not usable(file_) then exit;
  if ask(j_place, 0) then;
  low := peekw(size_at);
  high := peekw(size_at + 2);
  where_ := true
end;
function go_to(file_: byte; low, high: word): boolean;
begin
  go_to := false;
  if not usable(file_) then exit;
  pokew(size_at, low);
  pokew(size_at + 2, high);
  if ask(j_seek, 0) then go_to := true else why
end;
function free_kb(var low, high: word): boolean;
begin
  free_kb := false;
  if not card_is_there then exit;
  if ask(j_space, 0) then;
  low := peekw(size_at);
  high := peekw(size_at + 2);
  free_kb := true
end;
{ ---- writing ---- }
function small(c: char): char; begin if (c >= 'A') and (c <= 'Z') then small := chr(ord(c) + 32) else small := c end;
function nobody_has(var p: path_text): boolean;         { neither this nor anything in it is open }
begin
  nobody_has := false;
  seen;
  for i := 0 to 7 do if in_use[i] <> 0 then begin
    k := 0;
    while (p[k] <> #0) and (small(p[k]) = small(names[i][k])) do k := k + 1;
    if (p[k] = #0) and (names[i][k] in [#0, '/']) then begin wrong(e_busy); exit end
  end;
  nobody_has := true
end;
var chan_n: byte;
function change(how: byte): boolean;    { one of those that need no open file }
begin
  change := false;
  if path[1] = #0 then begin wrong(e_busy); exit end;
  if not nobody_has(path) then exit;
  chan_n := one_more;
  if chan_n = none then exit;
  if how = j_rename then pokew(p_text + 2, word(@second));
  if ask(how, 0) then change := true else why;
  leave(chan_n)
end;
function deleted: boolean; begin deleted := change(j_delete) end;
function folder_made: boolean; begin folder_made := change(j_make) end;
function folder_gone: boolean; begin folder_gone := change(j_remove) end;
var rena_a, rena_b: byte;
function renamed: boolean;
begin
  renamed := false;
  if not nobody_has(second) then exit;
  if not look then exit;
  if found.attributes and 16 <> 0 then begin            { rena_a folder knows where it lies, so it stays there }
    rena_a := 0; rena_b := 0;
    for i := 0 to 126 do begin if path[i] = '/' then rena_a := i; if path[i] = #0 then break end;
    for i := 0 to 126 do begin if second[i] = '/' then rena_b := i; if second[i] = #0 then break end;
    for i := 0 to rena_a do if small(path[i]) <> small(second[i]) then rena_a := 255;
    if rena_a <> rena_b then begin wrong(18); exit end
  end;
  renamed := change(j_rename)
end;
var made_n: byte; made_ok: boolean;
function made(more: boolean): byte;
begin
  made := none;
  if not nobody_has(path) then exit;
  made_n := one_more;
  if made_n = none then exit;
  if more then begin
    made_ok := ask(j_open, 0);
    if made_ok then begin
      pokew(size_at, peekw(entry_at + 261));
      pokew(size_at + 2, peekw(entry_at + 263));
      made_ok := ask(j_seek, 0)
    end
  end else begin
    with_carry := 1;
    made_ok := ask(j_create, 0)
  end;
  if made_ok then made := made_n else begin why; leave(made_n) end
end;
function put_(file_: byte; count: word): boolean;
begin
  put_ := false;
  if not usable(file_) then exit;
  if in_use[file_] = 2 then begin wrong(28); exit end;
  pokew(p_text, word(@buffer));
  pokew(size_at, count);
  if ask(j_write, 0) then put_ := true
  else begin why; in_use[file_] := 2 end
end;
procedure go_folder; begin seen; folders[current] := path end;
procedure folder_from(n, from: byte); begin seen; folders[n] := folders[from] end;
procedure text_folder(var t: path_text); begin seen; t := folders[current] end;
end.
