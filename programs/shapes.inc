{ Procedures that more than one program can use: they read this file in with $I. }
procedure line(n: integer; c: char);
var
  i: integer;
begin
  for i := 1 to n do write(c);
  writeln
end;

procedure box(wide, high: integer);
var
  i: integer;
begin
  line(wide, '#');
  for i := 1 to high - 2 do
    writeln('#', ' ':wide - 2, '#');
  line(wide, '#')
end;
