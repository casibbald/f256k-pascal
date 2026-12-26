program Kinds;
type
  Colour = (Red, Green, Blue);
  Pet = record
    age: integer;
    likes: set of Colour
  end;
var
  c: Colour;
  p: Pet;
  k: integer;
begin
  p.age := 3;
  p.likes := [Red, Blue];
  for c := Red to Blue do
    case c of
      Red: writeln('red ', c in p.likes);
      Green: writeln('green ', c in p.likes);
    else writeln('other ', ord(c))
    end;
  k := 0;
  with p do
    repeat
      k := k + age
    until k > 10;
  while k > 5 do k := k - 1;
  writeln(k, ' ', odd(k), ' ', succ('a'), ' ', chr(66))
end.
