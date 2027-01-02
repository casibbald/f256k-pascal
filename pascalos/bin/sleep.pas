{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Sleep;
{ sleep seconds }
uses Os, Tool;
var n: integer;
begin
  if not value(arg(1), n) then complain('how long?') else while n > 0 do begin sleep(60); dec(n) end;
  finish(outcome)
end.
