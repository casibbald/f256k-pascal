unit Crt;
{ Listings for later Turbo Pascals begin with uses Crt.  Most of what they want from it is always there: clrscr, gotoxy, textcolor, delay, keypressed. }
interface

function readkey: char;         { waits for a key, and does not show it }

implementation

function readkey: char;
var c: char;
begin
  read(kbd, c);
  Result := c
end;

end.
