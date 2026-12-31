program Shortcut;
{ With $B- a condition is left as soon as its answer is known. }
{$B-}
const
  n = 5;
type
  link = ^item;
  item = record
    name: string[10];
    next: link
  end;
var
  a: array[1..n] of integer;
  i: integer;
  first, p: link;

function said(what: string; answer: boolean): boolean;
begin
  write(what, ' ');
  said := answer
end;

procedure look(x: integer);
begin
  i := 1;
  while (i <= n) and (a[i] <> x) do i := i + 1;    { a[6] is never asked for }
  if i > n then writeln(x, ' is not there') else writeln(x, ' is number ', i)
end;

procedure add(name: string);
begin
  new(p);
  p^.name := name;
  p^.next := first;
  first := p
end;

procedure find(name: string);
begin
  p := first;
  while (p <> nil) and (p^.name <> name) do p := p^.next;
  writeln(name, ': ', p <> nil)
end;

begin
  for i := 1 to n do a[i] := i * i;
  look(16);
  look(17);
  first := nil;
  add('Ann');
  add('Bob');
  find('Ann');
  find('Tom');
  if said('one', false) and said('two', true) then writeln('yes') else writeln('no');
  if said('one', true) or said('two', true) then writeln('yes') else writeln('no');
  if (said('one', true) and said('two', false)) or not said('three', false) and said('four', true)
    then writeln('yes') else writeln('no');
  if not (said('one', true) or said('two', true)) or (said('three', false) or said('four', false))
    then writeln('yes') else writeln('no');
  writeln((i > 0) and ((i < 3) or (i = 7)), ' ', not ((i > 0) and (i < 3)));
{$B+}
  if said('one', false) and said('two', true) then writeln('yes') else writeln('no')
end.
