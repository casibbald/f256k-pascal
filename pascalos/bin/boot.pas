{$BARE}
{$CODE $2000,$5FFF} {$DATA $6000,$75FF} {$STACK $7600,$7FFF}
{$B-,R-} {$DEFINE COMMAND}
program Boot;
{ What is to run after the start.  It empties /tmp, lets the shell do /etc/rc, and then starts the units: one file each in /etc/units, with lines such as
    run ls -l            the command, as one would type it
    again always         when it has ended it is started once more;  failure: only when it did not end well;  never: that is so without this line
    after NAME           not before that one runs, or, if that one has an end, has ended
    keys                 it has the keyboard and the screen.  Without this line what it writes goes to /tmp/NAME.log
    alone                it needs nearly all memory, as Forge does: the others end before, and begin anew when it has ended
    off                  only when somebody asks for it: units start NAME
  The command units talks with it: it leaves a word in /tmp/units.do and sends a signal.  How things are stands in /tmp/units }
uses Os, Tool;
const most = 10;
type
  how_it_is = (no, waits, runs, done, failed_, stopped, aside);
var
  name, after: array[1..most] of string[20];
  what: array[1..most] of string[100];
  again: array[1..most] of byte;                { 0 never, 1 failure, 2 always }
  keys, off, alone: array[1..most] of boolean;
  is_: array[1..most] of how_it_is;
  pid, began, code: array[1..most] of word;
  quick: array[1..most] of byte;                { so many times it ended at once, one after the other }
  n, i, k: integer;
  e: entry;
  s, t: string;
  f, who: word;
  how: byte;
  asked: boolean;

procedure word_off(var w: string);              { the first word goes from s to w }
var k: integer;
begin
  while (s <> '') and (s[1] <= ' ') do delete(s, 1, 1);
  k := 1;
  while (k <= length(s)) and (s[k] > ' ') do inc(k);
  w := copy(s, 1, k - 1);
  delete(s, 1, k)
end;
function unit_of(const w: string): integer;
var i: integer;
begin unit_of := 0; for i := 1 to n do if name[i] = w then unit_of := i end;
procedure read_units;
var i, k: integer; list: word;
begin
  n := 0;
  list := open('/etc/units');
  if list = $FFFF then exit;
  while (n < most) and next_entry(lo(list), e) do begin
    t := name_of(e);
    if (e.attributes and 16 = 0) and (t[1] <> '.') and (length(t) <= 20) then begin
      i := n + 1;                               { in order of their names }
      while (i > 1) and (t < name[i - 1]) do begin name[i] := name[i - 1]; dec(i) end;
      name[i] := t;
      inc(n)
    end
  end;
  close(lo(list));
  for i := 1 to n do begin
    what[i] := ''; after[i] := ''; again[i] := 0; keys[i] := false; off[i] := false; alone[i] := false; is_[i] := waits; pid[i] := 0; quick[i] := 0;
    f := open('/etc/units/' + name[i]);
    if f = $FFFF then continue;
    lines_from(9999);
    come_from(lo(f));
    while next_line(s) do begin
      word_off(t);
      if t = 'run' then what[i] := s
      else if t = 'after' then begin word_off(t); after[i] := t end
      else if t = 'again' then begin word_off(t); again[i] := among(t, ' failure always ') end
      else if t = 'keys' then keys[i] := true
      else if t = 'alone' then alone[i] := true
      else if t = 'off' then off[i] := true
      else if (t <> '') and (t[1] <> '#') then complain('/etc/units/' + name[i] + ': what is ' + t)
    end;
    if what[i] = '' then is_[i] := no else if off[i] then is_[i] := stopped
  end
end;
procedure shell(const command: string);         { takes the place of this program }
begin
  args_begin;
  if add_arg('sh') then;
  if command[1] = '/' then begin if add_arg(command) then end else if add_arg('-c') and add_arg(command) then;
  go('/bin/sh');
  fails('/bin/sh');
  quit(1)
end;
procedure begin_(i: integer);
var who: word;
begin
  who := fork;
  if who = $FFFF then exit;                     { no room: it goes on waiting }
  if who = 0 then begin
    if signal(s_alarm, 0) = 0 then;
    if not keys[i] then begin
      f := open('/dev/null'); if dup2(lo(f), 0) = 0 then; close(lo(f));
      f := append('/tmp/' + name[i] + '.log');
      if f = $FFFF then f := create('/tmp/' + name[i] + '.log');
      if f <> $FFFF then begin if dup2(lo(f), 1) = 1 then; if dup2(lo(f), 2) = 2 then; close(lo(f)) end
    end;
    if (what[i][1] = '/') and (pos(' ', what[i]) = 0) then begin args_begin; if add_arg(what[i]) then go(what[i]) end;
    shell('exec ' + what[i])
  end;
  if keys[i] then to_front(who);
  pid[i] := who;
  began[i] := ticks;
  is_[i] := runs
end;
procedure told;                                 { to /tmp/units }
const words: array[0..6] of string[10] = ('has no run', 'waits', 'runs', 'is done', 'failed', 'is stopped', 'is aside');
var i: integer; f: word; t: string;
  procedure out(const s: string);
  begin if write(lo(f), pointer(word(@s) + 1), length(s)) = 0 then end;
begin
  f := create('/tmp/units');
  if f = $FFFF then exit;
  out(number(getpid) + #10);
  for i := 1 to n do begin
    t := name[i];
    while length(t) < 14 do t := t + ' ';
    t := t + words[ord(is_[i])];
    if is_[i] = runs then t := t + ', number ' + number(pid[i]);
    if is_[i] = failed_ then t := t + ', ended with ' + number(code[i]);
    out(t + #10)
  end;
  close(lo(f))
end;
procedure stop(i: integer; what_then: how_it_is);
begin
  is_[i] := what_then;
  if pid[i] = 0 then exit;
  if kill(pid[i], s_term) = 0 then;
  repeat who := wait(how) until (who = pid[i]) or (who = $FFFF);
  pid[i] := 0
end;
function someone_alone: boolean;                { if one of these wants to begin, it does.  True: there is one, and nobody else has his turn }
var i, k: integer;
begin
  someone_alone := false;
  for i := 1 to n do if alone[i] then begin
    if is_[i] = waits then begin
      for k := 1 to n do if (k <> i) and (is_[k] = runs) then stop(k, aside);
      sleep(30);                                { and for what these had started }
      begin_(i)
    end;
    if is_[i] = runs then exit(true)
  end
end;
procedure next_ones;                            { all that can begin }
var i, k: integer; can, more: boolean;
begin
  if not someone_alone then repeat
    more := false;
    for i := 1 to n do if (is_[i] = waits) and not alone[i] then begin
      can := true;
      if after[i] <> '' then begin k := unit_of(after[i]); if k > 0 then can := (is_[k] = done) or (is_[k] = runs) and (again[k] <> 0) end;
      if can then begin begin_(i); more := more or (is_[i] = runs) end
    end
  until not more;
  told
end;
procedure ended_(i: integer);
begin
  code[i] := how;
  pid[i] := 0;
  if alone[i] then for k := 1 to n do if is_[k] = aside then is_[k] := waits;
  if is_[i] = stopped then exit;
  if ticks - began[i] < 120 then inc(quick[i]) else quick[i] := 0;
  if how = 0 then is_[i] := done else is_[i] := failed_;
  if quick[i] > 4 then begin is_[i] := failed_; exit end;       { it ends again and again }
  if (again[i] = 2) or (again[i] = 1) and (how <> 0) then is_[i] := waits
end;
procedure wish;                                 { of the command units }
var i: integer;
begin
  asked := false;
  f := open('/tmp/units.do');
  if f = $FFFF then exit;
  lines_from(9999);
  come_from(lo(f));
  if not next_line(s) then s := '';
  while next_line(t) do begin end;
  word_off(t);
  i := unit_of(s);
  if i > 0 then begin
    if (t = 'stop') or (t = 'again') then stop(i, stopped);
    if (t = 'start') or (t = 'again') then if pid[i] = 0 then begin is_[i] := waits; quick[i] := 0 end
  end
end;
procedure called; interrupt; begin asked := true end;
begin
  my_name := 'boot';
  asked := false;
  f := open('/tmp');
  if f <> $FFFF then begin
    close(lo(f));
    repeat                                      { one after the other, for a folder that is being read must not change }
      f := open('/tmp');
      repeat k := ord(next_entry(lo(f), e)) until (k = 0) or (e.attributes and 16 = 0);
      close(lo(f));
      if k = 1 then if not unlink('/tmp/' + name_of(e)) then k := 0
    until k = 0
  end else if mkdir('/tmp') then;
  if stat('/etc/rc', e) then begin
    who := fork;
    if who = 0 then shell('/etc/rc');
    to_front(who);
    repeat f := wait(how) until (f = who) or (f = $FFFF)
  end;
  if signal(s_alarm, word(@called)) = 0 then;
  read_units;
  next_ones;
  repeat
    who := wait(how);
    for i := 1 to n do if (pid[i] = who) and (who <> $FFFF) then ended_(i);
    k := ord(asked);
    if asked then wish;
    if k = 1 then begin next_ones; if unlink('/tmp/units.do') then end;
    k := 0;
    for i := 1 to n do if keys[i] and (is_[i] <> no) then inc(k);
    if k = 0 then begin                         { nobody has the keyboard: then there is at least a shell }
      n := n + ord(n < most);
      name[n] := 'shell'; what[n] := '/bin/sh'; after[n] := ''; again[n] := 2; keys[n] := true; is_[n] := waits; pid[n] := 0; quick[n] := 0
    end;
    if (who = $FFFF) and not asked then sleep(5);
    next_ones
  until false
end.
