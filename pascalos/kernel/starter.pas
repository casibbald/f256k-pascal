{$BARE}
{$CODE $8000,$9FFF} {$DATA $FC00,$FDFF} {$STACK $0400,$0FFF}            { its own block, seen when it is called;  variables in block 7;  the kernel's stack }
{$R-}
program Starter;
{ Makes a program out of a file.  Two kinds:
    POS1    ours: how many blocks of 8 KB it wants, how many of them hold only code and can be shared, how long its code is, and the code, for $2000 on.  tools/make_program.py makes such files
    .pgz    for the kernel before this one: "Z" or "z", and then pieces: where to (3 bytes, or 4), how long, what.  A piece without length says where it begins
  This is a program of its own for the compiler, as older.pas is }
uses Shared;
const buffer = $0200;                   { kernel.pas: where got puts things }
var
  at, have: word;                       { where in buffer, and how much is there }
  file_, shares: byte;
  failed: boolean;
  out: array[0..15] of byte;
  name, extra: array[0..127] of byte;   { its own name, and what it is told, each with a 0 }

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
procedure to_program(at, from, n: word); begin asks[0] := at; asks[1] := from; asks[2] := n; serve(v_to) end;
procedure leave(how: byte); begin asks[0] := how; serve(v_end) end;
procedure shut; begin asks[0] := file_; serve(v_shut) end;
procedure more;
begin
  asks[0] := file_; asks[1] := 512;
  serve(v_got);
  have := asks[0];
  at := 0;
  if (have = 0) or (have = $FFFF) then begin have := 0; failed := true end
end;
function one: byte;
begin
  if at = have then begin more; if failed then exit(0) end;
  one := peek(buffer + at);
  inc(at)
end;

procedure ours;                         { into fresh }
var blocks, block: byte; n, left_, offset: word;
begin
  asks[0] := 0;
  if (one <> ord('O')) or (one <> ord('S')) or (one <> ord('1')) then exit;
  blocks := one;
  shares := one;
  left_ := one;
  left_ := left_ + one shl 8;
  asks[0] := 0;
  if failed or (blocks < 2) or (blocks > 7) or (left_ = 0) or (left_ shr 13 + 2 > blocks) then exit;
  asks[0] := blocks;
  serve(v_enough);
  if asks[0] = 0 then exit;
  block := 1;
  offset := 0;
  while left_ <> 0 do begin
    if at = have then begin
      more;
      if failed then begin asks[0] := 0; serve(v_enough); asks[0] := 0; exit end        { shorter than it says, or the card does not give it: the blocks go back }
    end;
    n := have - at;
    if left_ < n then n := left_;
    if n > $2000 - offset then n := $2000 - offset;
    asks[0] := buffer + at; asks[1] := block; asks[2] := offset; asks[3] := n;
    serve(v_fresh);
    at := at + n;
    offset := offset + n;
    if offset = $2000 then begin offset := 0; inc(block) end;
    left_ := left_ - n
  end;
  asks[0] := 2
end;

procedure three(var low: word; var high: byte; wide: boolean);
begin
  low := one;
  low := low + one shl 8;
  high := one;
  if wide then if one <> 0 then failed := true
end;
procedure older(wide: boolean);         { it takes the place of the current program, and from there on there is no way back }
var high, n_high, i, k: byte; low, n_low, piece, start: word; there: boolean;
begin
  serve(v_claim);
  start := 0;
  there := false;
  repeat
    three(low, high, wide);
    three(n_low, n_high, wide);
    if failed then there := true        { the end without a start }
    else if (n_low or n_high) = 0 then begin start := low; there := true end
    else while (n_low or n_high) <> 0 do begin
      if at = have then begin more; if failed then begin leave(8); exit end end;
      piece := have - at;
      if (n_high = 0) and (n_low < piece) then piece := n_low;
      if $2000 - low and $1FFF < piece then piece := $2000 - low and $1FFF;
      asks[0] := buffer + at;
      asks[1] := low shr 13 + high shl 3;
      asks[2] := low and $1FFF;
      asks[3] := piece;
      if high > 7 then asks[0] := 0 else serve(v_block);
      if asks[0] = 0 then begin leave(12); exit end;    { somebody else's memory }
      at := at + piece;
      if low + piece < low then inc(high);
      low := low + piece;
      if n_low < piece then dec(n_high);
      n_low := n_low - piece
    end
  until there;
  shut;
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
  while name[i] <> 0 do inc(i);
  inc(i);
  out[0] := $0A; out[1] := 1;
  k := 2;
  if extra[0] <> 0 then begin out[2] := $0A + i; out[3] := 1; k := 4 end;
  to_program($0102, word(@out), 8);
  to_program($010A, word(@name), i);
  if k = 4 then to_program($010A + i, word(@extra), 112);
  for i := 0 to 7 do out[i] := 0;
  out[0] := 2; out[1] := 1; out[2] := k;
  to_program($00F8, word(@out), 3);
  out[0] := 2; out[1] := $30; out[2] := lo(start - 1); out[3] := hi(start - 1);          { as if it had called, just before its first instruction }
  to_program($01FC, word(@out), 4);
  saved[current] := $FB;
  broken[current] := 0;
  again[current] := 0;
  state[current] := ready;
  older_new := 1;
  older_look := 0;
  keys_wait := 0
end;
procedure work;
var i, n: byte; p: word; first: byte;
begin
  p := asks[0];
  n := peek(p);
  if n > 110 then n := 110;
  for i := 1 to n do extra[i - 1] := peek(p + i);
  extra[n] := 0;
  for i := 0 to 110 do name[i] := peek(path_at + i);
  name[111] := 0;
  asks[0] := 0;
  serve(v_open);
  if asks[0] > 7 then begin asks[0] := 0; exit end;
  file_ := lo(asks[0]);
  at := 0; have := 0; failed := false;
  first := one;
  if (first = ord('Z')) or (first = ord('z')) then begin older(first = ord('z')); asks[0] := 1; exit end;
  asks[0] := 0;
  if first = ord('P') then ours;
  first := lo(asks[0]);
  shut;
  asks[0] := first;
  asks[1] := shares
end;
begin
  start_at := word(@work);
  asm jmp (next_at) end                 { and now older.pas begins }
end.
