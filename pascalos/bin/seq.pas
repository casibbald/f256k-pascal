{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Seq;
{ seq last, seq first last, seq first step last: the numbers, one in each line }
uses Os, Tool;
var i, step, last: integer; ok: boolean;
begin
  i := 1; step := 1;
  ok := (arg_count > 0) and (arg_count < 4) and value(arg(arg_count), last);
  if arg_count > 1 then ok := ok and value(arg(1), i);
  if arg_count = 3 then ok := ok and value(arg(2), step);
  if not ok or (step = 0) then begin complain('seq last, seq first last, or seq first step last'); finish(2) end;
  while (step > 0) and (i <= last) or (step < 0) and (i >= last) do begin
    line(number(i));
    if (step > 0) and (i > last - step) or (step < 0) and (i < last - step) then break;
    i := i + step
  end;
  finish(0)
end.
