unit Keys;
{ The keyboard that is built in, and one at the PS/2 socket.  Both are asked once for each picture.

  A K2 has the optical one or the mechanical one, and bit 7 of $DDC1 says which.  The optical one is looked at by the K2 itself, which puts pairs of bytes into a
  queue, all eight lines each time that a key changes: the number of a line in the upper half of the first byte, and in the second one a 1 for each key that is pressed there.  Bit 0 of the first one is the key in
  the ninth column.

  The mechanical one is a grid: eight lines that the second VIA switches on one at a time, and nine at which one sees what is pressed there.  Which key lies where is
  the same as in k2lib and in MAME's F256K }
{$R-}
interface
uses Shared, Memory, Programs;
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
  k_alt = 53;  k_foenix = 61;  k_left_shift = 15;  k_right_shift = 52;  k_caps = 43;  k_control = 58;  k_stop = 63;  k_down = 64;  k_right = 65;
  { line by line.  Arrows are 2, 6, 16 and 14, as with the kernel before;  F1 to F8 from 129 on }
  plain: array[0..65] of char = (
    #8, #13, #2, #135, #129, #131, #133, #16,
    '3', 'w', 'a', '4', 'z', 's', 'e', #0,
    '5', 'r', 'd', '6', 'c', 'f', 't', 'x',
    '7', 'y', 'g', '8', 'b', 'h', 'u', 'v',
    '9', 'i', 'j', '0', 'm', 'k', 'o', 'n',
    '-', 'p', 'l', #0, '.', ';', '[', ',',
    '=', ']', '''', #1, #0, #0, #9, '/',
    '1', #8, #0, '2', ' ', #0, 'q', #3,
    #14, #6);
  shifted: array[0..65] of char = (
    #127, #13, #2, #136, #130, #132, #134, #16,
    '#', 'W', 'A', '$', 'Z', 'S', 'E', #0,
    '%', 'R', 'D', '^', 'C', 'F', 'T', 'X',
    '&', 'Y', 'G', '*', 'B', 'H', 'U', 'V',
    '(', 'I', 'J', ')', 'M', 'K', 'O', 'N',
    '_', 'P', 'L', #0, '>', ':', '{', '<',
    '+', '}', '"', #5, #0, #0, #9, '?',
    '!', #8, #0, '@', ' ', #0, 'Q', #27,
    #14, #6);
  { the numbers of a PS/2 keyboard, and which key of ours that is.  255: none }
  ps2: array[0..127] of byte = (
    255, 255, 3, 6, 5, 4, 255, 255,
    255, 255, 255, 255, 255, 54, 255, 255,
    255, 53, 15, 255, 58, 62, 56, 255,
    255, 255, 12, 13, 10, 9, 59, 255,
    255, 20, 23, 18, 14, 11, 8, 255,
    255, 60, 31, 21, 22, 17, 16, 255,
    255, 39, 28, 29, 26, 25, 19, 255,
    255, 255, 36, 34, 30, 24, 27, 255,
    255, 47, 37, 33, 38, 35, 32, 255,
    255, 44, 55, 42, 45, 41, 40, 255,
    255, 255, 50, 255, 46, 48, 255, 255,
    43, 52, 1, 49, 255, 255, 255, 255,
    255, 255, 255, 255, 255, 255, 57, 255,
    255, 255, 255, 2, 51, 255, 255, 255,
    255, 0, 64, 255, 65, 7, 63, 255,
    255, 255, 255, 255, 255, 255, 255, 255);
var
  queue: array[0..31] of byte;
  first: byte;
  before: array[0..8] of byte;          { what was pressed in each line, and in the ninth column }
  built_in, optical: boolean;
  shift, control_, caps, alt: boolean;
  held, since, stop_for: byte;          { the key that repeats, 255: none;  for so many pictures;  and RUN/STOP }
  letting_go: boolean;                  { PS/2: the next number is of a key that is let go }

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
var c: byte;
begin
  if shift then c := ord(shifted[key]) else c := ord(plain[key]);
  if caps and not shift and (c >= 97) and (c <= 122) then c := c - 32;
  if control_ and (c >= 64) and (c < 128) then c := c and 31;
  if c <> 0 then put(c)
end;
{ For a program of the kernel before this one: every key, also when it is let go, with that kernel's numbers.  steps/asks.pas asked it for them }
procedure for_older(key: byte; down: boolean);
const
  which: array[0..16] of byte = (0, 57, 1, 2, 7, 51, 54, 63, k_down, k_right, k_left_shift, k_right_shift, k_control, k_alt, k_foenix, k_caps, 255);
  raws: array[0..15] of byte = ($92, $92, $94, $B8, $B6, $B3, $93, $95, $B7, $B9, 0, 1, 2, 4, 6, 8);
  letters: array[0..15] of byte = (8, 8, 13, 2, 16, 1, 9, 27, 14, 6, 0, 0, 0, 0, 0, 0);
var i, raw, c, flags, at: byte;
begin
  if keys_wait > 15 then exit;
  i := 0;
  while (which[i] <> key) and (i < 16) do i := i + 1;
  flags := 0;
  if i < 16 then begin raw := raws[i]; c := letters[i]; if i > 9 then flags := 128 end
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
var other, i: byte;
begin
  other := now xor before[line];
  if other = 0 then exit;
  before[line] := now;
  for i := 0 to 7 do begin
    if other and 1 <> 0 then changed(line * 8 + i, now and 1 <> 0);
    other := other shr 1;
    now := now shr 1
  end
end;
procedure ninths_are(now, mask: byte);  { bit 0: down, bit 6: right;  mask: those that are meant }
var other: byte;
begin
  other := (now xor before[8]) and mask;
  before[8] := before[8] xor other;
  if other and 1 <> 0 then changed(k_down, now and 1 <> 0);
  if other and 64 <> 0 then changed(k_right, now and 64 <> 0)
end;
procedure grid;
var line, one, ninths: byte;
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
var n, head, line: byte;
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
var n, c: byte;
begin
  n := 0;
  while (peek(ps2_state) and 1 = 0) and (n < 16) do begin
    c := peek(ps2_in);
    inc(n);
    if c = $83 then c := 2;             { F7: its number is beyond the table, and 2 is nobody's }
    if c = $F0 then letting_go := true
    else if c < 128 then begin          { ($E0 stands before some: those have numbers of their own here as well) }
      if ps2[c] <> 255 then if letting_go or (ps2[c] <> held) then changed(ps2[c], not letting_go);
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
