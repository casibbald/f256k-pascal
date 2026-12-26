program Hailstones;
{ halve it, or three times and one more: does it always come down to 1? }
var
  start, n, steps, best, long: integer;
begin
  best := 0;
  long := 1;
  for start := 1 to 60 do
    if start <> 27 then
    begin
      n := start;
      steps := 0;
      while n <> 1 do
      begin
        if odd(n) then n := 3 * n + 1 else n := n div 2;
        steps := steps + 1
      end;
      if steps > best then
      begin
        best := steps;
        long := start
      end
    end;
  writeln(long, ' takes ', best, ' steps')
end.
