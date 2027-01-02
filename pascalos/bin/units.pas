{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Units;
{ units: what runs since the start, and what not.  units start NAME, units stop NAME, units again NAME }
uses Os, Tool;
var f, n: word; s, pid: string; who: integer; i: integer; e: entry;
begin
  i := among(arg(1), ' start stop again ');
  line_file := '/tmp/units';
  f := open(line_file);
  if f = $FFFF then begin complain('/bin/boot does not run here'); finish(1) end;
  lines_from(9999);
  come_from(lo(f));
  if not next_line(pid) then pid := '0';
  if (arg_count = 2) and (i > 0) then begin
    while next_line(s) do if copy(s, 1, length(arg(2)) + 1) = arg(2) + ' ' then i := -1;
    if i > 0 then begin complain('there is no unit ' + arg(2)); finish(1) end;
    f := create('/tmp/units.do');
    s := arg(1) + ' ' + arg(2) + #10;
    n := write(lo(f), pointer(word(@s) + 1), length(s));
    close(lo(f));
    if value(pid, who) then if kill(who, s_alarm) <> 0 then complain('/bin/boot does not run any more');
    i := 0;
    while stat('/tmp/units.do', e) and (i < 100) do begin sleep(5); inc(i) end;
    finish(outcome)
  end;
  if arg_count > 0 then begin complain('units, units start NAME, units stop NAME, units again NAME'); finish(2) end;
  while next_line(s) do line(s);
  finish(0)
end.
