program RangeInc;
{$R+}
var days: 1..7;
begin
  days := 5;
  while true do begin
    inc(days);
    writeln(days);
  end
end.
