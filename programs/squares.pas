program Squares;
var
  i: integer;
begin
  for i := 1 to 10 do
    writeln(i:3, ' times ', i:3, ' is ', i * i:5);
  for i := 3 downto 1 do write(i, ' ');
  writeln('go!')
end.
