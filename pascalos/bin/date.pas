{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Date;
{ date: what the clock of the K2 says }
uses Os, Tool;
function two(at: word): string;
var b: byte;
begin b := peek(at); two := chr(48 + b shr 4) + chr(48 + b and 15) end;
begin
  line(two($D69F) + two($D69A) + '-' + two($D699) + '-' + two($D696) + ' ' + two($D694) + ':' + two($D692) + ':' + two($D690));
  finish(0)
end.
