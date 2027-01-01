unit Screen;
{ Letters on the screen, for what programs write.  For now only in the lower third, and the same for all }
{$R-}
interface
uses Shared, Memory;
procedure clear;
procedure letters_again;                { after a program that had the screen for itself }
procedure put_letter(c: byte);          { 13 and 10: a new line;  8: one back }
implementation
const top = 18; bottom = 27; left = 4; right = 76;        { a television may cut off some at each side }
var row, column: byte;
{$IFDEF TOLD}
  told: word;
{$ENDIF}

procedure clear;
var i: word;
begin
  poke($0001, 2);
  for i := $C000 to $D2BF do poke(i, 32);
  poke($0001, 0);
  row := top;
  column := left
end;
procedure letters_again;
var i: word;
begin
  poke($D000, 1);
  poke($D001, 0);
  poke($D010, 0);
  poke($0001, 3);
  for i := $C000 to $D2BF do poke(i, $F0);
  poke($0001, 0);
  clear
end;
procedure put_letter(c: byte);
var at: word;
begin
{$IFDEF TOLD}
  if told < $FFF0 then begin look_at(56 + told shr 13); poke(window + told and $1FFF, c); inc(told) end;
{$ENDIF}
  at := $C000 + row * 80 + column;
  if c = 8 then begin if column > left then dec(column); exit end;
  if c = 13 then begin column := left; exit end;
  if c = 10 then begin column := left; inc(row) end
  else begin
    poke($0001, 2);
    poke(at, c);
    poke($0001, 0);
    inc(column);
    if column = right then begin column := left; inc(row) end
  end;
  if row > bottom then begin
    row := bottom;
    poke($0001, 2);
    for at := $C000 + top * 80 to $C000 + bottom * 80 - 1 do poke(at, peek(at + 80));
    for at := $C000 + bottom * 80 to $C000 + bottom * 80 + 79 do poke(at, 32);
    poke($0001, 0)
  end
end;
end.
