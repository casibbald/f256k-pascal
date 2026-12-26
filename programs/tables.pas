program TimesTables;
var
  a, b: 1..12;
begin
  write('    |');
  for b := 1 to 12 do write(b:4);
  writeln;
  write('----+');
  for b := 1 to 12 do write('----');
  writeln;
  for a := 1 to 12 do
  begin
    write(a:3, ' |');
    for b := 1 to 12 do write(a * b:4);
    writeln
  end
end.
