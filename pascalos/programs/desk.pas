{$BARE}
{$CODE $2000,$2FFF} {$DATA $3000,$37FF} {$STACK $3800,$3FFF}
program Desk;
{ Keeps Forge running: when it has ended, it is started anew }
uses Os;
const path = '/System/Forge/forge.pgz';
var who: word; how: byte;
begin
  repeat
    who := fork;
    if who = 0 then begin execute_with(path, ''); quit(lo(errno)) end;
    who := wait(how);
    if how <> 0 then begin print(path); print(' ended with '); print_number(how); new_line; sleep(120) end
  until false
end.
