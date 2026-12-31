program Vectors;
{ operators for one's own types, and functions that give back a record or an array }
type
  Vec = record
    x, y: Q8.8;
    function Shown: string;
  end;
  Path = array[1..8] of Vec;

function Vec.Shown: string;
begin
  Shown := '({x:0:2}, {y:0:2})'
end;

function V(x, y: Q8.8): Vec;
begin
  Result.x := x;
  Result.y := y
end;

operator + (a, b: Vec): Vec;
begin
  Result := V(a.x + b.x, a.y + b.y)
end;

operator * (a: Vec; k: Q8.8): Vec;
begin
  Result := V(a.x * k, a.y * k)
end;

operator - (a: Vec): Vec;
begin
  Result := V(-a.x, -a.y)
end;

operator = (a, b: Vec): boolean;
begin
  Result := (a.x = b.x) and (a.y = b.y)
end;

function Thrown(at, speed: Vec): Path;      { a ball in the air }
const
  down = 0.5;
var
  i: integer;
begin
  for i := low(Result) to high(Result) do
  begin
    Result[i] := at;
    at := at + speed;
    speed := speed + V(0, down)
  end
end;

var
  p: Vec;
  flight: Path;
  i: integer;
begin
  p := V(1, 2) + V(3, 4) * 0.5;
  writeln('Here: ', p.Shown, ', and there: ', (-p).Shown);
  p += V(0.5, 0);
  if p = V(3, 4) then writeln('Now it is at 3, 4.');
  if p <> V(0, 0) then writeln('And not at the beginning.');
  flight := Thrown(V(0, 0), V(2, -2));
  for i := 1 to 8 do write(flight[i].Shown, ' ');
  writeln;
  writeln('The third: ', Thrown(p, V(1, 0))[3].Shown)
end.
