{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Idle;
{ Runs when nobody else can }
begin
  repeat until false
end.
