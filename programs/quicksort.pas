program QuickSort;
{$A-}
const
  Max = 40;
type
  List = array[1..Max] of integer;
var
  a: List;
  i, seed: integer;
  fine: boolean;

function Next: integer;
begin
  seed := (seed * 25 + 13) mod 1009;
  Next := seed
end;

procedure Swap2(var x, y: integer);
var
  t: integer;
begin
  t := x;
  x := y;
  y := t
end;

procedure Sort(var a: List; low, high: integer);
var
  i, j, middle: integer;
begin
  i := low;
  j := high;
  middle := a[(low + high) div 2];
  repeat
    while a[i] < middle do i := i + 1;
    while a[j] > middle do j := j - 1;
    if i <= j then
    begin
      Swap2(a[i], a[j]);
      i := i + 1;
      j := j - 1
    end
  until i > j;
  if low < j then Sort(a, low, j);
  if i < high then Sort(a, i, high)
end;

procedure Show(a: List);
var
  i: integer;
begin
  for i := 1 to Max do
  begin
    write(a[i]:5);
    if i mod 10 = 0 then writeln
  end
end;

begin
  seed := 7;
  for i := 1 to Max do a[i] := Next;
  Show(a);
  Sort(a, 1, Max);
  writeln('sorted:');
  Show(a);
  fine := true;
  for i := 2 to Max do fine := fine and (a[i - 1] <= a[i]);
  writeln(fine)
end.
