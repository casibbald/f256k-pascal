{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Clear;
{ clear: an empty screen }
uses Os, Tool;
begin say_char(#12); finish(0) end.
