{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Head;
{ head [-n 5] [file...]: the first lines }
uses Os, Tool;
function wanted(var i: integer): integer;       { -5 or -n 5 as argument i }
var n: integer; a: string;
begin
  n := 10;
  a := arg(i);
  if a = '-n' then begin if not value(arg(i + 1), n) then complain('how many?'); i := i + 2 end
  else if (length(a) > 1) and (a[1] = '-') then begin if not value(copy(a, 2, 9), n) then complain('how many?'); inc(i) end;
  wanted := n
end;
var i, n: integer; s: string;
begin
  i := 1;
  n := wanted(i);
  lines_from(i);
  while n > 0 do begin
    if not next_line(s) then break;
    say(s);
    if ended then begin say_char(#10); dec(n) end
  end;
  finish(outcome)
end.
