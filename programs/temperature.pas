program Temperatures;
var
  c: integer;
  f: real;
begin
  writeln('Celsius Fahrenheit   Kelvin');
  c := -20;
  while c <= 40 do
  begin
    f := c * 9 / 5 + 32;
    writeln(c:7, f:11:1, c + 273.15:9:2);
    c := c + 10
  end;
  for c := 0 to 6 do write(sqr(c / 2):8:3);
  writeln;
  writeln(sqrt(2), sqrt(3):10:5, ' ', 22 / 7:0:3, ' ', trunc(22 / 7), ' ', round(9.5), ' ', 100 / 8)
end.
