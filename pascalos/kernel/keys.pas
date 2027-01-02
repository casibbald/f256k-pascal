unit Keys;
{ The keyboard that is built in, and one at the PS/2 socket.  Both are asked once for each picture.

  A K2 has the optical one or the mechanical one, and bit 7 of $DDC1 says which.  The optical one is looked at by the K2 itself, which puts pairs of bytes into a
  queue, all eight lines each time that a key changes: the number of a line in the upper half of the first byte, and in the second one a 1 for each key that is pressed there.  Bit 0 of the first one is the key in
  the ninth column.

  The mechanical one is a grid: eight lines that the second VIA switches on one at a time, and nine at which one sees what is pressed there.  Which key lies where is
  the same as in k2lib and in MAME's F256K }
{$R-}
interface
uses Shared, Memory, Programs, Letters;
var keys_n: byte;                       { letters that wait }
procedure keys_begin;
procedure keys_picture;
function next_key: byte;

implementation
const
  columns = $DB00;  rows = $DB01;       { of the second VIA, and which way each of its lines goes }
  columns_way = $DB02;  rows_way = $DB03;
  ninth = $DC00;                        { bit 7, of the first VIA }
  machine = $D6A7;  optical_in = $DDC0;  optical_state = $DDC1;
  ps2_in = $D642;  ps2_state = $D644;
  most_keys = 32;
var
  queue: array[0..31] of byte;
  first: byte;
  before: array[0..8] of byte;          { what was pressed in each line, and in the ninth column }
  built_in, optical: boolean;
  shift, control_, caps, alt: boolean;
  held, since, stop_for: byte;          { the key that repeats, 255: none;  for so many pictures;  and RUN/STOP }
  letting_go: boolean;                  { PS/2: the next number is of a key that is let go }
  { variables of the procedures below.  Of their own they would cost much more code }
  c, i_, raw, flags, at, other, bit_, line, one, ninths, n, head, number_: byte;

procedure put(c: byte);
begin
  if keys_n = most_keys then exit;
  queue[(first + keys_n) and (most_keys - 1)] := c;
  inc(keys_n);
  wake(for_key)
end;
function next_key: byte;
begin
  next_key := queue[first];
  first := (first + 1) and (most_keys - 1);
  dec(keys_n)
end;
procedure letter(key: byte);
begin
  if shift then c := ord(shifted[key]) else c := ord(plain[key]);
  if caps and not shift and (c >= 97) and (c <= 122) then c := c - 32;
  if control_ and (c >= 64) and (c < 128) then c := c and 31;
  if alt then for i_ := 0 to 3 do if plain[key] = others[i_ * 2] then c := ord(others[i_ * 2 + 1]);
  if c <> 0 then put(c)
end;
{ For a program of the kernel before this one: every key, also when it is let go, with that kernel's numbers.  steps/asks.pas asked it for them }
procedure for_older(key: byte; down: boolean);
begin
  if keys_wait > 15 then exit;
  i_ := 0;
  while (which[i_] <> key) and (i_ < 16) do i_ := i_ + 1;
  flags := 0;
  if i_ < 16 then begin raw := raws[i_]; c := befores[i_]; if i_ > 9 then flags := 128 end
  else begin
    raw := ord(plain[key]);
    if shift then c := ord(shifted[key]) else c := raw;
    if raw = 0 then exit;
    if raw > 127 then begin flags := 128; raw := c end
    else begin
      if caps and not shift and (c >= 97) and (c <= 122) then c := c - 32;
      if control_ then c := c and 31;
      if alt then c := c or 128
    end
  end;
  if not down then flags := flags or 1;
  at := (keys_first + keys_wait) and 15;
  key_raw[at] := raw;
  key_letter[at] := c;
  key_flags[at] := flags;
  inc(keys_wait);
  older_look := 1;
  look_at(block_of(older_n, 0));        { how many events wait: where the program can see it without asking }
  dec(mem[window + $F2])
end;
procedure changed(key: byte; down: boolean);
begin
  if older_n <> 255 then if front = older_n then begin
    if (key = k_left_shift) or (key = k_right_shift) then shift := down
    else if key = k_control then control_ := down
    else if key = k_alt then alt := down
    else if (key = k_caps) and down then caps := not caps;
    for_older(key, down);
    exit
  end;
  if (key = k_left_shift) or (key = k_right_shift) then shift := down
  else if key = k_control then control_ := down
  else if (key = k_alt) or (key = k_foenix) then alt := down
  else if key = k_caps then begin if down then caps := not caps end
  else if (key = k_stop) and not (shift and down) then begin
    if down then begin post(front, s_int); stop_for := 1 end else stop_for := 0
  end else if down then begin
    letter(key);
    held := key;
    since := 0
  end else if key = held then held := 255
end;

procedure keys_begin;
var n: word;
begin
  held := 255;
  optical := (peek(machine) and 127 = $11) and (peek(optical_state) < 128);
  if optical then begin                 { what waits there is old.  On a real K2 that were 752 bytes }
    n := 0;
    while (peek(optical_state) and 1 = 0) and (n < 4096) do begin held := peek(optical_in); inc(n) end;
    held := 255;
    exit
  end;
  poke(rows_way, 255);
  poke(columns_way, 0);
  poke($DC02, peek($DC02) and $7F);
  poke(rows, 255);
  built_in := (peek(columns) = 255) and (peek(ninth) > 127)     { with no line on nothing can be pressed.  Else there is no such keyboard }
end;
procedure line_is(line, now: byte);     { a 1 for each key that is pressed }
begin
  other := now xor before[line];
  if other = 0 then exit;
  before[line] := now;
  for bit_ := 0 to 7 do begin
    if other and 1 <> 0 then changed(line * 8 + bit_, now and 1 <> 0);
    other := other shr 1;
    now := now shr 1
  end
end;
procedure ninths_are(now, mask: byte);  { bit 0: down, bit 6: right;  mask: those that are meant }
begin
  other := (now xor before[8]) and mask;
  before[8] := before[8] xor other;
  if other and 1 <> 0 then changed(k_down, now and 1 <> 0);
  if other and 64 <> 0 then changed(k_right, now and 64 <> 0)
end;
procedure grid;
begin
  ninths := 0;
  one := 1;
  for line := 0 to 7 do begin
    poke(rows, not one);
    if (line = 0) or (line = 6) then if peek(ninth) < 128 then ninths := ninths or one;
    line_is(line, not peek(columns));
    one := one shl 1
  end;
  poke(rows, 255);
  ninths_are(ninths, 65)
end;
procedure queue_;
begin
  n := 0;
  while (peek(optical_state) and 1 = 0) and (n < 16) do begin           { two rounds of eight lines are enough for one picture }
    inc(n);
    head := peek(optical_in);
    if head and $8E = 0 then begin      { (else it is not the first one of a pair: then the next one is looked at) }
      line := head shr 4;
      line_is(line, peek(optical_in));
      if line = 0 then ninths_are(head and 1, 1);
      if line = 6 then ninths_are(head and 1 shl 6, 64)
    end
  end
end;
procedure socket;
begin
  n := 0;
  while (peek(ps2_state) and 1 = 0) and (n < 16) do begin
    number_ := peek(ps2_in);
    inc(n);
    if number_ = $83 then number_ := 2;             { F7: its number is beyond the table, and 2 is nobody's }
    if number_ = $F0 then letting_go := true
    else if number_ < 128 then begin          { ($E0 stands before some: those have numbers of their own here as well) }
      if ps2[number_] <> 255 then if letting_go or (ps2[number_] <> held) then changed(ps2[number_], not letting_go);
      letting_go := false
    end
  end
end;
procedure keys_picture;
begin
  if optical then queue_ else if built_in then grid;
{$IFNDEF GRID_ONLY}                      { (for the tests: the emulator gives the same keys to both) }
  socket;
{$ENDIF}
  if held <> 255 then begin
    inc(since);
    if since = 34 then begin letter(held); since := 30 end      { after half a second, and then fifteen times a second }
  end;
  if stop_for <> 0 then begin
    if stop_for < 255 then inc(stop_for);
    if stop_for = 60 then post(front, s_kill)
  end
end;
end.
