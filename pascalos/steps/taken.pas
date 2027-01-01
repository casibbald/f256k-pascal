{$R-}                           { screen[...] without asking: the run-time would multiply, and the K2 does that with registers that are not seen just then }
program Taken;
{ The other way to have the K2 for oneself: the run-time stays, and takeover puts the old kernel out of the way.  What would end the program calls the procedure. }
var page: byte absolute $0001; screen: array[0..2399] of char absolute $C000; a: array[1..5] of integer; i, n: integer;
procedure say(at: integer; const s: string);
var i: integer;
begin page := 2; for i := 1 to length(s) do screen[at + i] := s[i]; page := 0 end;
procedure over;
begin
  say(479, 'over: and here it ends');
  repeat until false
end;
begin
  writeln('with the kernel');
  takeover(over);
  say(399, 'taken');
  for n := 1 to 30000 do i := i + 1;
  i := 0; n := n div i;
  a[i] := 1;
  say(559, 'never')
end.
