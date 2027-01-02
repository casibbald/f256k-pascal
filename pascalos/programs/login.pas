{$BARE}
{$CODE $2000,$2FFF} {$DATA $3000,$3FFF} {$STACK $4000,$4FFF}
program Login;
{ Hands over to /bin/boot on the card, which starts all the rest;  or, when it is not there, to a shell }
uses Os;
var who, n: word; how: byte;
begin
  n := terminal(3, 1 + 58 shl 8, 0);
  print('PascalOS.  help says what there is'); new_line;
  args_begin;
  if add_arg('boot') then go('/bin/boot');
  repeat
    who := fork;
    if who = 0 then begin
      args_begin;
      if add_arg('sh') then go('/bin/sh');
      print('There is no /bin/boot and no /bin/sh on the card: error '); print_number(errno); new_line;
      sleep(600);
      quit(1)
    end;
    to_front(who);
    who := wait(how);
    new_line
  until false
end.
