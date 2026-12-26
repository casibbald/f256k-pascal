program Triangle;
const
  Rows = 12;
var
  t: array[0..Rows, 0..Rows] of integer;
  r, c: integer;
begin
  for r := 0 to Rows do
  begin
    t[r, 0] := 1;
    t[r][r] := 1;
    for c := 1 to r - 1 do t[r, c] := t[r - 1, c - 1] + t[r - 1, c]
  end;
  for r := 0 to Rows do
  begin
    write('':(Rows - r) * 2);
    for c := 0 to r do write(t[r, c]:4);
    writeln
  end
end.
