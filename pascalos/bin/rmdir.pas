{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Rmdir;
{ rmdir folder...: empty ones }
uses Os, Tool;
var i: integer;
begin
  if arg_count = 0 then complain('what?');
  for i := 1 to arg_count do if not rmdir(arg(i)) then fails(arg(i));
  finish(outcome)
end.
