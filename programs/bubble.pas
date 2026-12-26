program BubbleSort;
const
  n = 8;
var
  a: array[1..n] of integer;
  i, j, t: integer;
begin
  for i := 1 to n do a[i] := (i * 37) mod 23;
  for i := 1 to n - 1 do
    for j := 1 to n - i do
      if a[j] > a[j + 1] then
      begin
        t := a[j];
        a[j] := a[j + 1];
        a[j + 1] := t
      end;
  for i := 1 to n do write(a[i]:4);
  writeln
end.
