{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Echo_;
{ echo words (the shell does it itself;  this one is for other programs) }
uses Os, Tool;
var i, k: integer;
begin
  k := 1 + ord(arg(1) = '-n');
  for i := k to arg_count do begin if i > k then say_char(' '); say(arg(i)) end;
  if k = 1 then say_char(#10);
  finish(0)
end.
