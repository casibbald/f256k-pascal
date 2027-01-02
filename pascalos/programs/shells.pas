{$BARE}
{$CODE $2000,$2FFF} {$DATA $3000,$37FF} {$STACK $3800,$3FFF}
program Shells;
{ For tests/test_shell_os.py: does what /go on the card says }
uses Os;
var who: word; how: byte;
begin
  if fork = 0 then begin
    args_begin;
    if add_arg('sh') and add_arg('/go') then go('/bin/sh');
    print('no /bin/sh: '); print_number(errno); new_line;
    quit(1)
  end;
  who := wait(how);
  print('sh ended with '); print_number(how); new_line;
  repeat yield until false
end.
