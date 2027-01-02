{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Cat;
{ cat [file...]: what is in them, one behind the other }
uses Os, Tool;
var i: integer; f: word; c: char;
procedure all;
begin while next_byte(c) do say_char(c) end;
begin
  if arg_count = 0 then begin come_from(0); all end;
  for i := 1 to arg_count do begin
    line_file := arg(i);
    if line_file = '-' then f := 0 else f := open(line_file);
    if f = $FFFF then fails(line_file) else begin come_from(lo(f)); all; if f <> 0 then close(lo(f)) end
  end;
  finish(outcome)
end.
