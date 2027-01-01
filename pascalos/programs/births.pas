{$BARE}
{$CODE $2000,$5FFF} {$DATA $6000,$6FFF} {$STACK $7000,$7FFF}
program Births;
{ Starts and ends programs, a thousand of them, and looks whether everything comes back and is as in BSD }
uses Os;
var
  row, i, n, line: integer;
  before, who, child, until_then: word;
  how: byte;
  own: word;
  list: array[1..3] of integer;

procedure result(const what: string; right: boolean);
begin
  say(line, 0, what);
  if right then say(line, 40, 'right') else say(line, 40, 'WRONG');
  inc(line)
end;
procedure let(pictures: word);          { so long }
begin until_then := ticks + pictures; repeat yield until integer(ticks - until_then) >= 0 end;

begin
  row := 4 + 2 * argument;
  line := row + 2;
  before := blocks;
  say(row, 0, 'births');
  say(row, 20, 'free:');
  show(row, 26, before);

  result('wait, with nobody there', wait(how) = $FFFF);

  n := 0;
  until_then := ticks;
  for i := 1 to 1000 do begin
    child := fork;
    if child = 0 then begin
      if i mod 4 = 0 then execute('brief', i and 63);
      quit(i and 63 + 1)
    end;
    who := wait(how);
    if (child = $FFFF) or (who <> child) or (how <> i and 63 + 1) then inc(n);
    if i mod 50 = 0 then show(row, 12, i)
  end;
  show(row, 54, ticks - until_then);
  say(row, 48, 'took:');
  say(row, 60, 'pictures');
  result('1000, one after the other', n = 0);
  result('every block came back', blocks = before);

  own := 1;
  child := fork;
  if child = 0 then begin own := 2; let(3); quit(own) end;
  own := own + 10;
  who := wait(how);
  result('each has its own memory', (own = 11) and (how = 2));

  n := 0;
  repeat
    child := fork;
    if child = 0 then begin let(30); quit(0) end;
    if child <> $FFFF then inc(n)
  until child = $FFFF;
  show(row, 40, n);
  i := 0;
  repeat who := wait(how); if who <> $FFFF then inc(i) until who = $FFFF;
  result('until there is no room', (n > 3) and (i = n) and (blocks = before));

  child := fork;
  if child = 0 then begin execute('nobody', 0); quit(77) end;
  who := wait(how);
  result('execute what is not there', how = 77);

  child := fork;
  if child = 0 then begin i := 9; list[i] := 1; quit(0) end;
  who := wait(how);
  result('a mistake ends it, with its number', how = 144);

  child := fork;
  if child = 0 then begin
    own := getpid;
    if fork = 0 then begin
      if getppid <> own then quit(0);
      let(10);
      if getppid = 1 then say(line, 0, 'whose parent ended, belongs to init    right');
      quit(0)
    end;
    let(3);
    quit(0)
  end;
  who := wait(how);
  let(20);
  inc(line);
  result('and nothing is left of all that', (wait(how) = $FFFF) and (blocks = before));
  say(line, 0, 'done');
  quit(0)
end.
