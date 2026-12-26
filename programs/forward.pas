program OddAndEven;
{$A-}
var
  i: integer;

function IsOdd(n: integer): boolean; forward;

function IsEven(n: integer): boolean;
begin
  if n = 0 then IsEven := true else IsEven := IsOdd(n - 1)
end;

function IsOdd;
begin
  if n = 0 then IsOdd := false else IsOdd := IsEven(n - 1)
end;

function Gcd(a, b: integer): integer;
begin
  if b = 0 then Gcd := a else Gcd := Gcd(b, a mod b)
end;

begin
  for i := 0 to 5 do write(i, ' ', IsOdd(i), '  ');
  writeln;
  writeln(Gcd(1071, 462), ' ', Gcd(17, 5))
end.
