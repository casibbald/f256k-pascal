{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Mkdir;
{ mkdir folder...;  -p: those above it too, and it may be there already }
uses Os, Tool;
var i, k, n: integer; a: string; e: entry; above: boolean;
begin
  above := arg(1) = '-p';
  if arg_count < 1 + ord(above) then complain('what?');
  for i := 1 + ord(above) to arg_count do begin
    a := arg(i);
    if above then for k := 2 to length(a) do if a[k] = '/' then if not stat(copy(a, 1, k - 1), e) then if mkdir(copy(a, 1, k - 1)) then;
    if not mkdir(a) then begin
      n := errno;
      if not (above and stat(a, e)) then complain(a + ': ' + why_is(n))
    end
  end;
  finish(outcome)
end.
