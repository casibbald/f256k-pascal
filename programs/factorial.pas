program Factorials;
var
  i: integer;

function Factorial(n: integer): real;
begin
  if n < 2 then Factorial := 1
  else Factorial := n * Factorial(n - 1)
end;

begin
  for i := 1 to 12 do writeln(i:2, Factorial(i):14:0);
  writeln(sqrt(2):12:8, ' ', 1 / 3);
  writeln(maxint, ' ', maxint + 1, ' ', -7 div 2, ' ', -7 mod 2, ' ', round(2.5), ' ', trunc(-2.5))
end.
