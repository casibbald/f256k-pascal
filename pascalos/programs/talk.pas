{$BARE}
{$CODE $2000,$5FFF} {$DATA $6000,$9FFF} {$STACK $A000,$AFFF}
program Talk;
{ Pipes, signals and select, each looked at whether it is as in BSD }
uses Os;
var
  line, i, wrong: integer;
  before, child, second, n, sum, want: word;
  how: byte;
  a, b, c, d: byte;
  big: array[0..9999] of byte;
  ball: word;
  times: integer;

procedure result(const what: string; right: boolean);
begin
  say(line, 0, what);
  if right then say(line, 44, 'right') else say(line, 44, 'WRONG');
  inc(line)
end;
procedure caught; interrupt;
begin times := times + 1 end;
procedure let_go(a, b: byte); begin close(a); close(b) end;

begin
  line := 4;
  before := blocks;

  { to and fro: R12 }
  if not pipe(a, b) or not pipe(c, d) then quit(1);
  child := fork;
  if child = 0 then begin
    let_go(b, c);
    while read(a, @ball, 2) = 2 do begin ball := ball + 1; n := write(d, @ball, 2) end;
    quit(5)
  end;
  let_go(a, d);
  ball := 0;
  i := ticks;
  for n := 1 to 500 do begin sum := write(b, @ball, 2); sum := read(c, @ball, 2) end;
  say(line, 52, 'pictures for 1000 changes:');
  show(line, 80 - 6, ticks - i);
  close(b);
  n := wait(how);
  result('ping-pong through two pipes, 500 times', (ball = 500) and (n = child) and (how = 5));
  close(c);

  { more than a pipe takes }
  if not pipe(a, b) then quit(1);
  want := 0;
  for i := 0 to 9999 do begin big[i] := lo(i * 7 + i div 256); want := want + big[i] end;
  child := fork;
  if child = 0 then begin
    close(a);
    for i := 1 to 3 do begin
      n := 0;
      while n <> 10000 do n := n + write(b, @big[n], 10000 - n)
    end;
    quit(0)
  end;
  close(b);
  fillchar(big, 10000, 0);
  sum := 0;
  ball := 0;
  repeat
    n := read(a, @big, 777);
    ball := ball + n;
    if n <> 0 then for i := 0 to n - 1 do sum := sum + big[i]
  until n = 0;
  n := wait(how);
  result('30000 bytes, and then the end', (ball = 30000) and (sum = word(want * 3)));

  close(a);

  { nobody reads }
  child := fork;
  if child = 0 then begin
    if not pipe(a, b) then quit(1);
    close(a);
    n := write(b, @big, 1);
    quit(0)
  end;
  n := wait(how);
  result('nobody reads: PIPE ends it', how = 128 + s_pipe);

  { a handler, and one that is ignored }
  times := 0;
  n := signal(s_term, word(@caught));   { before the other one is there: it may be its turn at once }
  child := getpid;
  if fork = 0 then begin
    n := kill(child, s_term);
    sleep(3);
    n := kill(child, s_term);
    quit(0)
  end;
  repeat n := wait(how) until n <> $FFFF;
  result('a procedure for TERM, twice', (times = 2) and (how = 0));
  n := signal(s_term, 0);

  times := 0;
  n := signal(s_alarm, word(@caught));
  n := alarm(5);
  sum := 0;
  i := ticks;
  repeat sum := sum * 3 + 1 until times <> 0;           { in the middle of work }
  result('ALRM comes while it works', (ticks - i >= 4) and (ticks - i < 12));
  n := signal(s_alarm, 0);

  child := fork;
  if child = 0 then begin n := signal(s_int, 1); sleep(5); quit(3) end;
  n := kill(child, s_int);
  sleep(1);
  n := kill(child, s_int);
  n := wait(how);
  second := fork;
  if second = 0 then repeat until false;
  sleep(2);
  n := how;
  sum := kill(second, s_int);
  sum := wait(how);
  result('INT: one ignores it, one in a loop ends', ((n = 3) or (n = 128 + s_int)) and (how = 128 + s_int) and (sum = second));
  result('nobody is there any more: kill', kill(second, 0) = $FFFF);

  { select }
  if not pipe(a, b) or not pipe(c, d) then quit(1);
  i := ticks;
  n := select(1 shl a or 1 shl c, 10);
  result('select: the time is over', (n = 0) and (ticks - i >= 9) and (ticks - i < 20));
  child := fork;
  if child = 0 then begin sleep(5); n := write(d, @big, 3); quit(0) end;
  n := select(1 shl a or 1 shl c, $FFFF);
  sum := select(1 shl a or 1 shl c, 0);
  result('select: the one that has something', (n = 1 shl c) and (sum = n) and (read(c, @big, 100) = 3));
  let_go(a, b);
  let_go(c, d);
  n := wait(how);

  { what the shell does for  a | b }
  if not pipe(a, b) then quit(1);
  child := fork;
  if child = 0 then begin n := dup2(b, 1); let_go(a, b); print('through 1'); quit(0) end;
  close(b);
  n := read(a, @big, 100);
  result('dup2: what it prints goes into the pipe', (n = 9) and (big[0] = ord('t')) and (big[8] = ord('1')));
  close(a);
  n := wait(how);

  result('everything came back', (wait(how) = $FFFF) and (blocks = before));
  say(line, 0, 'done');
  print('and this is written by the kernel itself');
  new_line;
  quit(0)
end.
