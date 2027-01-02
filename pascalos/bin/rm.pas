{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4BFF} {$STACK $4C00,$7FFF}
{$B-,R-} {$DEFINE COMMAND}
program Rm;
{ rm file...;  -r: folders with all that is in them;  -f: say nothing about what is not there }
uses Os, Tool;
var deep, quiet: boolean; i: integer; a: string;
procedure away(const s: string);
var e: entry; f: word; t: string; more: boolean;
begin
  if not stat(s, e) then begin if not quiet then fails(s); exit end;
  if e.attributes and 16 = 0 then begin if not unlink(s) then fails(s); exit end;
  if not deep then begin complain(s + ' is a folder: rm -r takes it away with everything in it'); exit end;
  repeat
    f := open(s);
    if f = $FFFF then begin fails(s); exit end;
    repeat more := next_entry(lo(f), e); t := name_of(e) until not more or (t <> '.') and (t <> '..');
    close(lo(f));
    if more then away(s + '/' + t)
  until not more or (outcome <> 0);
  if outcome = 0 then if not rmdir(s) then fails(s)
end;
begin
  deep := false; quiet := false; i := 1;
  a := arg(1);
  while (a[1] = '-') and (length(a) > 1) do begin deep := deep or (pos('r', a) > 0); quiet := quiet or (pos('f', a) > 0); inc(i); a := arg(i) end;
  if (i > arg_count) and not quiet then complain('what?');
  for i := i to arg_count do begin
    a := arg(i);
    while (length(a) > 1) and (a[length(a)] = '/') do dec(a[0]);
    if (a = '/') or (a = '.') or (a = '..') then complain('not ' + a) else away(a)
  end;
  finish(outcome)
end.
