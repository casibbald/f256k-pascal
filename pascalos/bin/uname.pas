{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Uname;
{ uname: what this is }
uses Os, Tool;
begin
  say('PascalOS on a Foenix F256K2, ');
  if peek($D6A7) > 127 then line('Core2x') else line('the first core');
  finish(0)
end.
