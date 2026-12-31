program Growing;
{ arrays that can grow: "array of" without a size }
type
  star = record
    name: ansistring;
    x, y: integer
  end;
  numbers = array of integer;
var
  sky: array of star;
  a, b: numbers;
  triangle: array of numbers;
  i, j, n: integer;

function primes(most: integer): numbers;
var i, k: integer; none: boolean;
begin
  for i := 2 to most do begin
    none := true;
    for k in Result do if i mod k = 0 then none := false;
    if none then push(Result, i)
  end
end;

procedure sort(var a: numbers);
var i, j, t: integer;
begin
  for i := 1 to high(a) do begin
    t := a[i];
    j := i;
    while (j > 0) and (a[(j + length(a) - 1) mod length(a)] > t) do begin
      a[j] := a[j - 1];
      j := j - 1
    end;
    a[j] := t
  end
end;

procedure add(name: ansistring; x, y: integer);
var one: star;
begin
  one.name := name;
  one.x := x;
  one.y := y;
  push(sky, one)
end;

function sum(const a: array of integer): integer;
var n: integer;
begin
  sum := 0;
  for n in a do sum := Result + n
end;

begin
  for n in primes(50) do write(n, ' ');
  writeln;
  setlength(a, 8);
  for i := 0 to high(a) do a[i] := i * 37 mod 11;
  b := copy(a);
  sort(b);
  for n in a do write(n, ' ');
  write('- ');
  for n in b do write(n, ' ');
  writeln;
  insert(100, b, 0);
  delete(b, 1, 5);
  b := b + primes(10);
  while length(b) > 0 do write(pop(b), ' ');
  writeln('= ', sum(a), ' and ', sum(primes(100)));
  add('Vega', 12, 30);
  add('Deneb', 40, 8);
  add('Altair', 33, 51);
  inc(sky[1].x, 5);
  with sky[0] do name := name + '!';
  for i := 0 to high(sky) do writeln(sky[i].name, ' ', sky[i].x, ',', sky[i].y);
  setlength(triangle, 7);
  for i := 0 to 6 do begin
    setlength(triangle[i], i + 1);
    triangle[i][0] := 1;
    triangle[i][i] := 1;
    for j := 1 to i - 1 do
      triangle[i][j] := triangle[i - 1][j - 1] + triangle[i - 1][j]
  end;
  for n in triangle[6] do write(n, ' ');
  writeln
end.
