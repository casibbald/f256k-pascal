program Fibonacci;
{$A-}
var
  i, a, b, c: integer;
  x: real;

function Fib(n: integer): integer;
begin
  if n < 3 then Fib := 1 else Fib := Fib(n - 1) + Fib(n - 2)
end;

begin
  a := 0;
  b := 1;
  for i := 1 to 22 do
  begin
    write(b, ' ');
    c := a + b;
    a := b;
    b := c
  end;
  writeln;
  writeln(Fib(15));
  x := 1;
  for i := 1 to 20 do x := 1 + 1 / x;
  writeln('the golden number: ', x:12:9)
end.
