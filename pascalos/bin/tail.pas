{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$6FFF} {$STACK $7000,$7FFF}
{$B-,R-} {$DEFINE COMMAND}
program Tail;
{ tail [-n 5] [file...]: the last lines }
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
const most = 8000;
var all: array[0..most] of char; at, from, left: word; c: char; f: word;
begin                                           { the last 8000 letters go round in there }
  i := 1;
  n := wanted(i);
  at := 0; left := 0;
  if i > arg_count then come_from(0);
  repeat
    if i <= arg_count then begin
      line_file := arg(i);
      f := open(line_file);
      if f = $FFFF then begin fails(line_file); f := open('/dev/null') end;
      come_from(lo(f))
    end;
    while next_byte(c) do begin all[at] := c; inc(at); if at > most then at := 0; if left <= most then inc(left) end;
    if i <= arg_count then close(lo(f));
    inc(i)
  until i > arg_count;
  from := at; f := 0;
  if (left > 0) and (n > 0) then begin          { back from the end.  The last one may have no end }
    repeat
      if from = 0 then from := most else dec(from);
      if (all[from] = #10) and (f > 0) then begin dec(n); if n = 0 then begin inc(from); if from > most then from := 0; break end end;
      inc(f)
    until f = left;
    while f > 0 do begin say_char(all[from]); inc(from); if from > most then from := 0; dec(f) end
  end;
  finish(outcome)
end.
