program Constants;
type
  Day = (Mon, Tue, Wed, Thu, Fri, Sat, Sun);
  Point = record x, y: integer end;
const
  DayName: array[Mon..Sun] of string[9] =
    ('Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday');
  Hours: array[Day] of integer = (6, 6, 5, 6, 4, 0, 0);
  Origin: Point = (x: 3; y: -4);
  Grid: array[1..2, 1..3] of byte = ((1, 2, 3), (4, 5, 6));
  Free: set of Day = [Sat, Sun];
  Half: real = 0.5;
  Greeting = 'Hello';
  Big = -1.5E3;
  Star = '*';
  Vowels: array[1..5] of char = 'aeiou';
  Count: integer = 0;
var
  d: Day;
  i, j: integer;
begin
  for d := Mon to Sun do
  begin
    write(DayName[d], ' ', Hours[d]);
    if d in Free then write(' free!');
    writeln;
    Count := Count + Hours[d]
  end;
  writeln(Count, ' hours; ', Origin.x, ' ', Origin.y, ' ', Half:4:2, ' ', Greeting, Star, Big);
  for i := 1 to 2 do for j := 1 to 3 do write(Grid[i, j], ' ');
  for i := 1 to 5 do write(Vowels[i]);
  writeln(' ', Vowels)
end.
