program Matrices;
type
  Matrix = array[1..3, 1..3] of real;
var
  a, b, c: Matrix;
  i, j: integer;

procedure Multiply(var a, b, c: Matrix);
var
  i, j, k: integer;
  s: real;
begin
  for i := 1 to 3 do
    for j := 1 to 3 do
    begin
      s := 0;
      for k := 1 to 3 do s := s + a[i, k] * b[k, j];
      c[i, j] := s
    end
end;

begin
  for i := 1 to 3 do
    for j := 1 to 3 do
    begin
      a[i, j] := i + j / 10;
      b[i, j] := i * j - 1.5
    end;
  Multiply(a, b, c);
  for i := 1 to 3 do
  begin
    for j := 1 to 3 do write(c[i, j]:9:3);
    writeln
  end
end.
