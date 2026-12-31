program OpenArrays;
{ One procedure for arrays of any length, and parameters that are not copied. }
type
  place = record x, y: integer; name: string[12] end;
  short = string[8];
  row = array[1..5] of integer;
var
  marks: row = (3, 1, 4, 1, 5);
  more: array[10..12] of integer = (20, 7, 30);
  shape: array[0..2] of place;
  words: array[1..3] of short = ('pear', 'fig', 'apple');
  cold: array['a'..'d'] of real = (0.5, 1.5, -2.0, 4.0);
  small: array[1..4] of byte = (250, 251, 252, 253);
  i: integer;

function sum(const a: array of integer): integer;
var i: integer;
begin
  Result := 0;
  for i := 0 to high(a) do Result := Result + a[i]
end;

function largest(a: array of integer): integer;
var x: integer;
begin
  Result := a[0];
  for x in a do if x > Result then Result := x
end;

procedure sort(var a: array of integer);
var i, j, t: integer;
begin
  for i := low(a) + 1 to high(a) do begin
    t := a[i];
    j := i;
    while (j > 0) and (a[(j + length(a) - 1) mod length(a)] > t) do begin
      a[j] := a[j - 1];
      dec(j)
    end;
    a[j] := t
  end
end;

procedure twice(var a: array of integer);
begin
  for var i := 0 to high(a) do begin a[i] := a[i] * 2; inc(a[i]) end;
  if length(a) > 3 then writeln('and now ', sum(a), ' ', largest(a))
end;

procedure move_all(var p: array of place; dx: integer);
begin
  for var i := 0 to high(p) do with p[i] do begin x := x + dx; y := i end
end;

function longest(const w: array of short): string;
var best: integer = 0;
begin
  for var i := 1 to high(w) do if length(w[i]) > length(w[best]) then best := i;
  Result := w[best]
end;

function mean(const r: array of real): real;
begin
  Result := 0;
  for var i := 0 to high(r) do Result := Result + r[i];
  Result := Result / length(r)
end;

function bytes(const b: array of byte): integer;
begin
  Result := b[0] + b[high(b)]
end;

function vowels(const s: string): integer;
begin
  Result := 0;
  for var i := 1 to length(s) do if upcase(s[i]) in ['A', 'E', 'I', 'O', 'U'] then inc(Result)
end;

function both(const a, b: string): string;
begin
  both := a + '&' + b
end;

procedure show(const p: place);
begin
  write(p.name, ' ', p.x, ' ', p.y, '; ');
  with p do if x > 5 then writeln(name)
end;

function deep(const s: string; n: integer): string;
begin
  if n = 0 then deep := s else deep := deep(s + chr(ord('0') + n), n - 1) + '.'
end;

begin
  writeln(sum(marks), ' ', sum(more), ' ', largest(marks), ' ', largest(more));
  sort(marks); sort(more);
  for i := 1 to 5 do write(marks[i], ' ');
  for i in more do write(i, ' ');
  writeln;
  twice(marks); twice(more);
  writeln(sum(marks), ' ', sum(more));
  for i := 0 to 2 do begin shape[i].x := i * i; shape[i].name := 'point ' + chr(ord('A') + i) end;
  move_all(shape, 3);
  for i := 0 to 2 do show(shape[i]);
  writeln(longest(words), ' ', mean(cold):0:3, ' ', bytes(small));
  writeln(vowels('Oh, a K2 is here'), vowels(words[1]), vowels(words[2] + 'eu'), vowels('a'), vowels(''));
  writeln(both('a', 'bc'), ' ', both(both('x', 'y'), both('z' + 'w', chr(65))), ' ', both(words[1], words[3]));
  writeln(deep('-', 4), ' ', deep('q' + 'r', 2))
end.
