{$BARE}
{$CODE $2000,$3FFF} {$DATA $5000,$57FF} {$STACK $5800,$5FFF}
{$R-}
program Finder;
{ Which keyboard is there, and what comes from it?  Listens at the two VIAs, at the optical keyboard's place and at the PS/2 socket, and keeps each change from $4000
  on, four bytes each: who (1 grid, 2 grid the other way round, 3 optical, 4 and 5 PS/2), line, what, the ninth column.  machines/f256k2/tools/on_k2.py reads it.  No interrupts }
const most = 900;
var
  page: byte absolute $0001;
  list: array[0..3599] of byte absolute $4000;
  began: array[0..31] of byte absolute $4F00;
  count: word absolute $4F20;
  rounds: word absolute $4F22;
  now, was: array[0..63] of byte;       { the two grids: line, and line + 8 for the ninth;  32 on: the optical one }
  i, k, a, b: byte;
  at: word;
procedure put(at: word; c: byte); begin page := 2; poke(at, c); page := 0 end;
procedure say(row: byte; const s: string);
var i: byte;
begin for i := 1 to length(s) do put($C003 + row * 80 + i, ord(s[i])) end;
procedure hex(row, column, v: byte);
var n: byte;
begin
  n := v shr 4; if n > 9 then n := n + 7; put($C004 + row * 80 + column, n + 48);
  n := v and 15; if n > 9 then n := n + 7; put($C005 + row * 80 + column, n + 48)
end;
procedure keep(who, line, what, ninth: byte);
var at: word;
begin
  if count < most then begin
    at := count * 4;
    list[at] := who; list[at + 1] := line; list[at + 2] := what; list[at + 3] := ninth
  end;
  inc(count);
  i := 8 + lo(count) and 15;
  hex(i, 0, who); hex(i, 4, line); hex(i, 8, what); hex(i, 12, ninth);
  hex(6, 14, hi(count)); hex(6, 16, lo(count))
end;
procedure grid(who, first, out, in_: byte; out_at, in_at: word);
var line, one: byte;
begin
  poke($DB02 + out, 0); poke($DB02 + in_, 0);
  poke(out_at, 255);
  poke($DB00 + (out xor 1) + 2, 0);
  one := 1;
  poke($DB02 + out, 255);
  for line := 0 to 7 do begin
    poke(out_at, not one);
    for k := 0 to 20 do;
    a := peek(in_at); b := peek($DC00) and $80;
    if (a <> was[first + line]) or (b <> was[first + line + 8]) then begin
      was[first + line] := a; was[first + line + 8] := b;
      keep(who, line, a, b)
    end;
    one := one shl 1
  end;
  poke(out_at, 255);
  poke($DB02 + out, 0)
end;
begin
  asm sei end;
  page := 0;
  for i := 0 to 15 do began[i] := peek($DB00 + i);
  for i := 0 to 3 do began[16 + i] := peek($DC00 + i);
  began[20] := peek($D6A7); began[21] := peek($DDC1); began[22] := peek($DDC0);
  for i := 0 to 4 do began[24 + i] := peek($D640 + i);
  began[29] := peek($DC0B); began[30] := peek($DC0C);
  count := 0; rounds := 0;
  for i := 0 to 63 do was[i] := 255;
  page := 2;
  for at := $C000 to $D2BF do poke(at, 32);
  page := 0;
  say(2, 'KEY FINDER: press RUN/STOP, then A, then Enter, one by one');
  say(4, 'machine     keyboard    ');
  hex(4, 8, began[20]); hex(4, 21, began[21]);
  say(6, 'changes seen:');
  poke($DC02, peek($DC02) and $7F);
  repeat
    grid(1, 0, 1, 0, $DB01, $DB00);
    grid(2, 16, 0, 1, $DB00, $DB01);
    if peek($DDC1) and 1 = 0 then
      for i := 32 to 39 do begin
        a := peek($DDC0); b := peek($DDC0);
        if (b <> was[i]) or (a <> was[i + 8]) then begin
          was[i] := b; was[i + 8] := a; k := i; keep(3, k and 7, b, a); i := k
        end
      end;
    if peek($D644) and 1 = 0 then keep(4, 0, peek($D642), 0);
    if peek($D644) and 2 = 0 then keep(5, 0, peek($D643), 0);
    inc(rounds)
  until false
end.
