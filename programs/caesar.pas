program Caesar;
{ secret messages: every letter moves on in the alphabet }
type
  Message = string[40];
var
  m: Message;

procedure Turn(var m: Message; by: integer);
var
  i: integer;
begin
  for i := 1 to length(m) do
    case m[i] of
      'a'..'z': m[i] := chr((ord(m[i]) - ord('a') + by) mod 26 + ord('a'));
      'A'..'Z': m[i] := chr((ord(m[i]) - ord('A') + by) mod 26 + ord('A'))
    end
end;

begin
  m := 'Meet me at the old Mill, Zebra!';
  writeln(m);
  Turn(m, 3);
  writeln(m);
  Turn(m, 23);
  writeln(m)
end.
