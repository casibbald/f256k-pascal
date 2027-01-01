{$BARE}
{$CODE $8000,$9FFF} {$DATA $EC00,$F7FF} {$STACK $0400,$0FFF}            { its own block, seen when it is called;  variables in block 7;  the kernel's stack }
{$R-}
program Older;
{ The calls of the kernel before this one, so that programs written for it run.  They are at the same addresses, with the same numbers, and answer in the same way.
  Nothing here is from that kernel: its documentation says what each call does, and steps/asks.pas asked it what it really answers.  tests/test_older.py compares.

  Nearly every call there answers with an event, which the program then fetches.  Here the work is done at once, and the event waits in a queue.
  This is a program of its own for the compiler.  kernel.pas calls it, and it asks kernel.pas for what it needs (serve) }
uses Shared;
const
  { the calls: the address is $FF00 + 4 * number }
  c_next = 0; c_data = 1; c_ext = 2; c_older_yield = 3; c_named = 6; c_leave = 7;       { the last one is ours: that place was free }
  c_f_open = 23; c_f_read = 24; c_f_write = 25; c_f_close = 26; c_f_rename = 27; c_f_delete = 28; c_f_seek = 29;
  c_d_open = 30; c_d_read = 31; c_d_close = 32; c_d_make = 33; c_d_remove = 34;
  c_time = 55; c_timer = 60;
  { the events }
  e_pressed = $08; e_released = $0A;
  e_opened = $2A; e_data = $2C; e_end = $30; e_closed = $32; e_error = $38; e_seek = $3A;
  e_d_opened = $3C; e_d_volume = $3E; e_d_file = $40; e_d_free = $42; e_d_end = $44; e_d_closed = $46; e_d_error = $48; e_expired = $52;
  nobody = 255;
  buffer = $0200;                       { kernel.pas: where got puts things }
  first_stream = 16;
type
  name_text = array[0..127] of char;
var
  kind, sa, sb, sc, sd, piece: array[0..31] of byte;    { the queue: the event, four bytes, and which of the pieces below belongs to it }
  first, count: byte;
  pieces: array[0..3] of array[0..255] of byte;
  ext: array[0..3] of array[0..3] of byte;
  long_, used: array[0..3] of byte;
  mine: byte;                           { the piece of the event that the program got last }
  what, cookie, step: array[0..7] of byte;              { of each open file.  what: 0 no, 1 a file, 2 a folder;  step: how far the folder is }
  due, units, sign: array[0..7] of byte;                { timers.  units: 255 none }
  timers: byte;
  arg: array[0..15] of byte;            { $F0 to $FF of the program }
  failed: boolean;
  a: byte;
  extra: name_text;                     { what comes behind the program's name }
  at, have: word;                       { the loader: where in buffer, and how much is there }
  from_file: byte;
  out: array[0..15] of byte;

procedure serve(n: byte);
begin
  service := n;
  asm
    jsr @there
    bra @back
@there:
    jmp (service_at)
@back:
  end
end;
procedure from_program(at, into, n: word); begin asks[0] := at; asks[1] := into; asks[2] := n; serve(v_from) end;
procedure to_program(at, from, n: word); begin asks[0] := at; asks[1] := from; asks[2] := n; serve(v_to) end;
function word_at(i: byte): word; begin word_at := arg[i] + arg[i + 1] shl 8 end;

{ ---- the queue ---- }
procedure event(k, a_, b, c, d, p: byte);
var i: byte;
begin
  if count = 32 then exit;
  i := (first + count) and 31;
  kind[i] := k; sa[i] := a_; sb[i] := b; sc[i] := c; sd[i] := d; piece[i] := p;
  inc(count)
end;
function free_piece: byte;
var i: byte;
begin
  for i := 0 to 3 do if used[i] = 0 then begin
    used[i] := 1;
    long_[i] := 0;
    for a := 0 to 3 do ext[i][a] := 0;
    exit(i)
  end;
  free_piece := nobody
end;
function now(unit_: byte): byte;
var n: byte;
begin
  if unit_ and 1 = 0 then now := lo(ticks)
  else begin n := peek($D690); now := n shr 4 * 10 + n and 15 end
end;
procedure gather;                       { keys and timers into the queue }
var i: byte;
begin
  while (keys_wait <> 0) and (count < 32) do begin
    i := keys_first;
    if key_flags[i] and 1 <> 0 then event(e_released, 0, key_raw[i], key_letter[i], key_flags[i] and 128, nobody)
    else event(e_pressed, 0, key_raw[i], key_letter[i], key_flags[i] and 128, nobody);
    asm sei end;
    keys_first := (i + 1) and 15;
    dec(keys_wait);
    asm cli end
  end;
  if timers <> 0 then for i := 0 to 7 do if units[i] <> nobody then
    if byte(now(units[i]) - due[i]) < 128 then begin
      event(e_expired, due[i], sign[i], 0, 0, nobody);
      units[i] := nobody;
      dec(timers)
    end
end;
procedure tell;                         { how many events wait, where the program sees it, and whether anybody must look }
var n: byte;
begin
  n := count + keys_wait;
  older_look := n or timers;
  out[0] := 0 - n;
  to_program($F2, word(@out), 1)
end;
procedure next_event;
var i: byte;
begin
  if mine <> nobody then begin used[mine] := 0; mine := nobody end;
  if count = 0 then begin failed := true; exit end;
  out[1] := kind[first];
  mine := piece[first];
  out[2] := ord(mine <> nobody);
  out[3] := out[2];
  out[4] := sa[first]; out[5] := sb[first]; out[6] := sc[first]; out[7] := sd[first];
  first := (first + 1) and 31;
  dec(count);
  to_program(word_at(0), word(@out[1]), 7)
end;
procedure fetch(of_ext: boolean);       { what belongs to that event.  Where there is nothing: zeros }
var i, n, limit: byte;
begin
  n := arg[13];
  if mine = nobody then limit := 0 else if of_ext then limit := 4 else limit := long_[mine];
  i := 0;
  if (n = 0) or (n > limit) then begin                  { more than there is }
    for i := 0 to 15 do out[i] := 0;
    i := limit;
    repeat
      to_program(word_at(11) + i, word(@out), 1);
      i := i + 1
    until i = n
  end else limit := n;
  if limit <> 0 then
    if of_ext then to_program(word_at(11), word(@ext[mine]), limit)
    else to_program(word_at(11), word(@pieces[mine]), limit)
end;

{ ---- files and folders ---- }
function name_from(from: word; n: byte): boolean;       { to kernel.pas's path, with / in front and none at the end }
var i, k: byte; given: name_text; c: char; p: word;
begin
  name_from := false;
  if n > 120 then exit;
  if n <> 0 then from_program(from, word(@given), n);
  given[n] := #0;
  p := path_at;
  poke(p, ord('/'));
  k := 1;
  i := 0;
  while given[i] <> #0 do begin
    c := given[i];
    if (c <> '/') or (peek(p + k - 1) <> ord('/')) then begin poke(p + k, ord(c)); k := k + 1 end;
    i := i + 1
  end;
  if (k > 1) and (peek(p + k - 1) = ord('/')) then k := k - 1;
  poke(p + k, 0);
  name_from := true
end;
function stream(i: byte; kind_: byte): byte;            { the library's number for it }
begin
  stream := nobody;
  i := i - first_stream;
  if i < 8 then if what[i] = kind_ then exit(i);
  failed := true
end;
procedure open(folder: byte; good, bad: byte);
var ok: boolean; n: byte;
begin
  if (arg[3] <> 0) or (count > 28) then begin failed := true; exit end;
  ok := name_from(word_at(11), arg[13]);
  if (folder = 0) and (arg[5] <> 0) then ok := false;   { to write: not yet }
  if ok then begin asks[0] := folder; serve(v_open); ok := asks[0] < 8 end;
  if not ok then begin a := first_stream + 8; event(bad, a, arg[4], arg[13], 0, nobody); exit end;
  n := lo(asks[0]);
  what[n] := folder + 1;
  cookie[n] := arg[4];
  step[n] := 0;
  a := n + first_stream;
  event(good, a, arg[4], arg[13], 0, nobody)
end;
procedure close(kind_, done: byte);
var n: byte;
begin
  n := stream(arg[3], kind_);
  if n = nobody then exit;
  asks[0] := n;
  serve(v_shut);
  what[n] := 0;
  event(done, arg[3], cookie[n], 0, 0, nobody)
end;
procedure read;
var n, p: byte; i, k: word;
begin
  n := stream(arg[3], 1);
  if n = nobody then exit;
  p := free_piece;
  if p = nobody then begin failed := true; exit end;
  if arg[4] = 0 then arg[4] := 255;
  asks[0] := n;
  asks[1] := arg[4];
  serve(v_got);
  k := asks[0];
  if (k = 0) or (k = $FFFF) then begin
    used[p] := 0;
    if k = 0 then event(e_end, arg[3], cookie[n], arg[4], 0, nobody) else event(e_error, arg[3], cookie[n], 0, 0, nobody);
    exit
  end;
  for i := 0 to k - 1 do pieces[p][i] := peek(buffer + i);
  long_[p] := lo(k);
  event(e_data, arg[3], cookie[n], arg[4], lo(k), p)
end;
procedure seek;
var n: byte;
begin
  n := stream(arg[3], 1);
  if n = nobody then exit;
  asks[0] := n; asks[1] := word_at(4); asks[2] := word_at(6);
  serve(v_go_to);
  if asks[0] <> 0 then event(e_seek, arg[3], cookie[n], 0, 0, nobody) else event(e_error, arg[3], cookie[n], 0, 0, nobody)
end;
function take_name(p: byte; from: word): byte;          { to the piece }
var i: byte; c: byte;
begin
  i := 0;
  repeat c := peek(from + i); pieces[p][i] := c; i := i + 1 until (c = 0) or (i = 128);
  long_[p] := i - 1;
  take_name := i - 1
end;
procedure read_folder;
var n, p, k: byte;
begin
  n := stream(arg[3], 2);
  if n = nobody then exit;
  p := free_piece;
  if p = nobody then begin failed := true; exit end;
  if step[n] = 0 then begin             { first comes the name of the card }
    step[n] := 1;
    serve(v_label);
    event(e_d_volume, arg[3], cookie[n], take_name(p, asks[0]), 0, p);
    exit
  end;
  if step[n] = 1 then begin
    repeat
      asks[0] := n;
      serve(v_next);
      k := peek(found_at)
    until (asks[0] = 0) or (k and 8 = 0);
    if asks[0] <> 0 then begin          { the size in pieces of 256 bytes;  a folder has none }
      at := peekw(found_at + 1);
      have := peekw(found_at + 3);
      ext[p][0] := hi(at); ext[p][1] := lo(have); ext[p][2] := hi(have);
      if lo(at) <> 0 then begin
        inc(ext[p][0]);
        if ext[p][0] = 0 then begin inc(ext[p][1]); if ext[p][1] = 0 then inc(ext[p][2]) end
      end;
      event(e_d_file, arg[3], cookie[n], take_name(p, found_at + 11), 0, p);
      exit
    end;
    step[n] := 2;
    serve(v_free);
    if asks[2] <> 0 then begin
      ext[p][0] := lo(asks[0]); ext[p][1] := hi(asks[0]); ext[p][2] := lo(asks[1]); ext[p][3] := hi(asks[1]);
      event(e_d_free, arg[3], cookie[n], 0, 0, p);
      exit
    end
  end;
  used[p] := 0;
  event(e_d_end, arg[3], cookie[n], 0, 0, nobody)
end;

{ ---- .pgz: "Z" or "z", and then pieces: where to (3 bytes, or 4), how long, what.  A piece without length says where it begins ---- }
function one: byte;
begin
  if at = have then begin
    asks[0] := from_file; asks[1] := 512;
    serve(v_got);
    have := asks[0];
    at := 0;
    if (have = 0) or (have = $FFFF) then begin have := 0; failed := true; exit(0) end
  end;
  one := peek(buffer + at);
  inc(at)
end;
procedure three(var low: word; var high: byte; wide: boolean);
begin
  low := one;
  low := low + one shl 8;
  high := one;
  if wide then if one <> 0 then failed := true
end;
procedure leave(how: byte); begin asks[0] := how; serve(v_end) end;
function begun: boolean;                { the file at path takes the place of the current program.  false: it is none of these }
var kind_, high, n_high, i, k: byte; low, n_low, piece_, start: word; wide, there: boolean;
begin
  begun := false;
  asks[0] := 0;
  serve(v_open);
  if asks[0] > 7 then exit;
  from_file := lo(asks[0]);
  at := 0; have := 0; failed := false;
  kind_ := one;
  if failed or (kind_ <> ord('Z')) and (kind_ <> ord('z')) then begin failed := false; asks[0] := from_file; serve(v_shut); exit end;
  wide := kind_ = ord('z');
  begun := true;
  i := 0;
  repeat                                { its own name stays: the program is told }
    k := peek(path_at + i);
    poke($0100 + i, k);                 { (the lower end of the kernel's 6502 stack, which it never reaches) }
    i := i + 1
  until (k = 0) or (i = 110);
  poke($0100 + i - 1, 0);
  serve(v_claim);                       { from here on there is no way back }
  start := 0;
  there := false;
  repeat
    three(low, high, wide);
    three(n_low, n_high, wide);
    if failed then there := true        { the end without a start }
    else if (n_low or n_high) = 0 then begin start := low; there := true end
    else while (n_low or n_high) <> 0 do begin
      if at = have then begin i := one; if failed then begin leave(8); exit end; dec(at) end;
      piece_ := have - at;
      if (n_high = 0) and (n_low < piece_) then piece_ := n_low;
      if $2000 - low and $1FFF < piece_ then piece_ := $2000 - low and $1FFF;
      asks[0] := buffer + at;
      asks[1] := low shr 13 + high shl 3;
      asks[2] := low and $1FFF;
      asks[3] := piece_;
      if high > 7 then asks[0] := 0 else serve(v_block);
      if asks[0] = 0 then begin leave(12); exit end;    { somebody else's memory }
      at := at + piece_;
      if low + piece_ < low then inc(high);
      low := low + piece_;
      if n_low < piece_ then dec(n_high);
      n_low := n_low - piece_
    end
  until there;
  asks[0] := from_file;
  serve(v_shut);
  if start = 0 then begin leave(8); exit end;
  { table 3: the first 64 KB as they are }
  control := $B1;
  for i := 0 to 7 do poke(8 + i, i);
  control := 1;
  his[current] := $B3;
  { at $0102 a list of what it is told, which lies from $010A on }
  for i := 0 to 15 do out[i] := 0;
  to_program($00F0, word(@out), 16);
  i := 0;
  while peek($0100 + i) <> 0 do i := i + 1;
  i := i + 1;
  out[0] := $0A; out[1] := 1;
  k := 2;
  if extra[0] <> #0 then begin out[2] := $0A + i; out[3] := 1; k := 4 end;
  to_program($0102, word(@out), 8);
  to_program($010A, $0100, i);
  if k = 4 then to_program($010A + i, word(@extra), 110 - i);
  for i := 0 to 7 do out[i] := 0;
  out[0] := 2; out[1] := 1; out[2] := k;
  to_program($00F8, word(@out), 3);
  out[0] := 2; out[1] := $30; out[2] := lo(start - 1); out[3] := hi(start - 1);          { as if it had called, just before its first instruction }
  to_program($01FC, word(@out), 4);
  saved[current] := $FB;
  broken[current] := 0;
  again[current] := 0;
  state[current] := ready;
  first := 0; count := 0; mine := nobody; timers := 0;
  keys_wait := 0; older_look := 0;
  for i := 0 to 3 do used[i] := 0;
  for i := 0 to 7 do begin what[i] := 0; units[i] := nobody end;
  failed := false
end;
procedure run_named;                    { "-" and a list: itself, the program, and what the program is told.  Others were in the K2's flash }
var i, n: byte; words: array[0..3] of word;
begin
  failed := true;
  from_program(word_at(11), word(@out), 1);
  n := arg[10];
  if (arg[13] <> 1) or (out[0] <> ord('-')) or (n < 4) then exit;
  for i := 0 to 3 do words[i] := 0;
  if n > 8 then n := 8;
  from_program(word_at(8), word(@words), n);
  extra[0] := #0;
  if n > 4 then if words[2] <> 0 then from_program(words[2], word(@extra), 100);
  from_program(words[1], word(@pieces[0]), 112);        { (the program has ended: nobody wants them any more) }
  i := 0;
  while (pieces[0][i] <> 0) and (i < 112) do i := i + 1;
  if not name_from(words[1], i) then exit;
  failed := not begun
end;

{ ---- a call ---- }
procedure timer;
var i: byte;
begin
  a := now(arg[3]);
  if arg[3] > 127 then exit;
  for i := 0 to 7 do if units[i] = nobody then begin
    units[i] := arg[3] and 1; due[i] := arg[4]; sign[i] := arg[5];
    inc(timers);
    exit
  end;
  failed := true
end;
procedure time;
begin
  out[0] := peek($D69F); out[1] := peek($D69A); out[2] := peek($D699); out[3] := peek($D696); out[4] := peek($D694); out[5] := peek($D692); out[6] := peek($D690);
  out[7] := 0;
  to_program(word_at(11), word(@out), 8)
end;
procedure work;
begin
  failed := false;
  a := 0;
  from_program($00F0, word(@arg), 16);
  gather;
  case call_a of
    c_next: next_event;
    c_data: fetch(false);
    c_ext: fetch(true);
    c_older_yield: begin if count = 0 then serve(v_wait); failed := true end;  { (the carry was set there as well) }
    c_named: begin run_named; if not failed then exit end;
    c_leave: begin leave(0); exit end;
    c_f_open: open(0, e_opened, e_error);
    c_f_read: read;
    c_f_close: close(1, e_closed);
    c_f_seek: seek;
    c_f_write, c_f_rename, c_f_delete: event(e_error, arg[3], arg[4], 0, 0, nobody);    { that is step 5 }
    c_d_open: open(1, e_d_opened, e_d_error);
    c_d_read: read_folder;
    c_d_close: close(2, e_d_closed);
    c_d_make, c_d_remove: event(e_d_error, arg[3], arg[4], 0, 0, nobody);
    c_time: time;
    c_timer: timer
    else failed := true
  end;
  tell;
  result_a[current] := a;
  result_x[current] := ord(failed)
end;
procedure start;                        { kernel.pas: path is set, and asks[0] is where the texts for it stand }
var i, n: byte; p: word;
begin
  p := asks[0];
  n := peek(p);
  if n > 100 then n := 100;
  i := 0;
  while i < n do begin i := i + 1; extra[i - 1] := chr(peek(p + i)) end;
  extra[n] := #0;
  asks[0] := ord(begun)
end;
begin
  older_work_at := word(@work);
  older_start_at := word(@start);
  asm jmp $2000 end                     { and now the kernel itself begins }
end.
