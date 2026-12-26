program TooOld;
{$R+}
var
  age: 0..120;
  n: integer;
begin
  n := 119;
  repeat
    age := n;
    writeln(age);
    n := n + 1
  until false
end.
