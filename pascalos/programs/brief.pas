{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Brief;
{ For births.pas: ends at once, and says with its end what it was given }
uses Os;
begin quit(lo(argument) + 1) end.
