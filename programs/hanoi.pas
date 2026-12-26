program Hanoi;
{$A-}
var
  moves: integer;

procedure Move(n: integer; from, over, onto: char);
begin
  if n > 0 then
  begin
    Move(n - 1, from, onto, over);
    writeln('disc ', n, ' from ', from, ' to ', onto);
    moves := moves + 1;
    Move(n - 1, over, from, onto)
  end
end;

begin
  moves := 0;
  Move(4, 'A', 'B', 'C');
  writeln(moves, ' moves')
end.
