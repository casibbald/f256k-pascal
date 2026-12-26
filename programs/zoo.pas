program Zoo;
{ records, arrays of records, with }
type
  Name = string[12];
  Kind = (Bird, Fish, Mammal);
  Animal = record
    name: Name;
    kind: Kind;
    legs: 0..8;
    weight: real
  end;
var
  zoo: array[1..5] of Animal;
  n: integer;
  k: Kind;

procedure Add(who: Name; what: Kind; legs: integer; weight: real);
begin
  n := n + 1;
  zoo[n].name := who;
  zoo[n].kind := what;
  zoo[n].legs := legs;
  zoo[n].weight := weight
end;

procedure Tell(a: Animal);
begin
  with a do
  begin
    write(name, '':14 - length(name), legs:2, ' legs', weight:9:2, ' kg  ');
    case kind of
      Bird: writeln('flies');
      Fish: writeln('swims');
      Mammal: if legs = 0 then writeln('swims too') else writeln('walks')
    end
  end
end;

function Heaviest: integer;
var
  i, best: integer;
begin
  best := 1;
  for i := 2 to n do
    if zoo[i].weight > zoo[best].weight then best := i;
  Heaviest := best
end;

begin
  n := 0;
  Add('Parrot', Bird, 2, 0.45);
  Add('Elephant', Mammal, 4, 5400);
  Add('Goldfish', Fish, 0, 0.1);
  Add('Dolphin', Mammal, 0, 200.5);
  zoo[5] := zoo[1];
  zoo[5].name := 'Owl';
  n := 5;
  for n := 1 to 5 do Tell(zoo[n]);
  n := 5;
  writeln('The heaviest: ', zoo[Heaviest].name);
  for k := Bird to Mammal do write(ord(k), ' ');
  writeln
end.
