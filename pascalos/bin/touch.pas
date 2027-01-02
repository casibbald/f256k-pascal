{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Touch;
{ touch file...: makes those that are not there }
uses Os, Tool;
var i: integer; f: word; e: entry;
begin
  for i := 1 to arg_count do if not stat(arg(i), e) then begin f := create(arg(i)); if f = $FFFF then fails(arg(i)) else close(lo(f)) end;
  finish(outcome)
end.
