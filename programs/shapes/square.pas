unit Shapes.Square;
{ Belongs to use_units.pas: a unit in a folder. }
interface
uses Log;
const sides = 4;
function area(a: integer): integer;
implementation
function area(a: integer): integer;
begin
  area := a * a
end;
begin
  note('square is ready')
end.
