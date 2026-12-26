program Stars;
label 10;
var
  row, n: integer;

procedure Line(spaces, stars: integer);
begin
  write('':spaces);
  while stars > 0 do
  begin
    write('*');
    stars := stars - 1
  end;
  writeln
end;

begin
  for row := 1 to 5 do Line(10 - row, 2 * row - 1);
  for row := 4 downto 1 do Line(10 - row, 2 * row - 1);
  n := 0;
10:
  n := n + 1;
  write(n, '? ');
  if n < 5 then goto 10;
  writeln('done')
end.
