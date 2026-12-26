program Bits;
type
  Bin = string[16];
var
  i: integer;

function Binary(n: integer): Bin;
var
  s: Bin;
  k: integer;
begin
  s := '';
  for k := 0 to 15 do
  begin
    if n and 1 = 1 then s := '1' + s else s := '0' + s;
    n := n shr 1
  end;
  Binary := s
end;

begin
  for i := -2 to 3 do writeln(i:3, ' ', Binary(i));
  writeln(Binary($5A5A), ' ', Binary($5A5A xor $00FF), ' ', Binary(not $5A5A));
  writeln(1 shl 10, ' ', $FF00 shr 8, ' ', hi(1000), ' ', lo(1000), ' ', swap(1000), ' ', 12 or 3)
end.
