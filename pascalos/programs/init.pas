{$BARE}
{$CODE $2000,$2FFF} {$DATA $3000,$37FF} {$STACK $3800,$3FFF}
program Init;
{ The first one.  It starts one of each of the others that lie in memory, and then only waits: programs whose parent has ended become its own }
uses Os;
var i: integer; code: byte; who: word;
begin
  for i := 2 to images - 1 do
    if fork = 0 then begin
      execute_number(i, i - 2);
      quit(1)
    end;
  repeat who := wait(code) until false
end.
