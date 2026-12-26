program Chain;
{ pointers: names in the order of the alphabet }
type
  Name = string[10];
  Link = ^Node;
  Node = record
    name: Name;
    next: Link
  end;
var
  first, p: Link;
  s: Name;

procedure Insert2(s: Name);
var
  p, before, new1: Link;
begin
  new(new1);
  new1^.name := s;
  before := nil;
  p := first;
  while (p <> nil) and (s > first^.name) and (before <> p) do
  begin
    if p^.name < s then
    begin
      before := p;
      p := p^.next;
      if p = nil then p := before
    end
    else s := ''
  end;
  if before = nil then
  begin
    new1^.next := first;
    first := new1
  end
  else
  begin
    new1^.next := before^.next;
    before^.next := new1
  end
end;

begin
  first := nil;
  readln(s);
  while s <> '' do
  begin
    Insert2(s);
    readln(s)
  end;
  p := first;
  while p <> nil do
  begin
    write(p^.name, ' ');
    p := p^.next
  end;
  writeln
end.
