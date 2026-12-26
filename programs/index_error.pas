program TooFar;
{$R+}
var
  a: array[1..5] of integer;
  i: integer;
begin
  for i := 1 to 6 do
  begin
    a[i] := i * i;
    writeln(i, ' ', a[i])
  end
end.
