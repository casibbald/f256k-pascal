program OwnNames;
{ An older program may use the newer words for things of its own. }
var
  result, low, high, continue: integer;
  break: boolean;

procedure inc(var x: integer);
begin
  x := x + 10
end;

function exit2(result: integer): integer;
begin
  exit2 := result * 2
end;

begin
  result := 1; low := 2; high := 3; continue := 4;
  break := false;
  inc(result);
  repeat
    inc(low);
    break := low > 30
  until break;
  writeln(result, ' ', low, ' ', high, ' ', continue, ' ', break, ' ', exit2(21))
end.
