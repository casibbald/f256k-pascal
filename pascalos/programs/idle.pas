{$BARE}
{$CODE $2000,$21FF} {$DATA $2200,$22FF} {$STACK $2300,$3FFF}
program Idle;
{ Runs when nobody else can }
begin
  repeat until false
end.
