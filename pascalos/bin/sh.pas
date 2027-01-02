{$BARE}
{$CODE $2000,$B8FF} {$DATA $B900,$CFFF} {$STACK $D000,$DFFF}
{$B-,R-} {$DEFINE COMMAND} {$DEFINE SHELL}
program Sh;
{ The shell of PascalOS, in the manner of sh.  Every command is a program of its own, out of /bin or wherever PATH leads, but for the few that have to be done by the shell
  itself.  The text of scripts is carried out as it stands, without being translated first.  A piece that is not to be carried out (the other half of an if) is read in
  the same way, with live false.  ../SHELL.md says what it can do.

  What it needs beside its variables lies in its first block, which each program has:  words, from $1000 on }
uses Os, Tool, Language;

{ ---- a line that somebody types: another program, line, asks for it ---- }
var typed: string; halted: boolean;
  to_line, from_line: byte; line_pid: word;
procedure line_begins;
var a, b: byte;
begin
  line_pid := 0;
  if not pipe(a, to_line) or not pipe(from_line, b) then exit;
  line_pid := fork;
  if line_pid = 0 then begin
    if dup2(a, 3) = 3 then; if dup2(b, 4) = 4 then;
    for a := 5 to 15 do close(a);
    args_begin;
    if add_arg('line') then;
    go('/bin/line');
    fails('/bin/line');
    quit(1)
  end;
  close(a);
  close(b);
  if line_pid = $FFFF then line_pid := 0
end;
function typed_line(const ask: string): boolean;        { false: CONTROL D, and nothing before it }
var c: char; n: word; how: byte;
begin
  typed_line := false;
  halted := false;
  for how := 1 to 2 do begin
    if line_pid = 0 then line_begins;
    to_front(line_pid);
    n := write(to_line, pointer(word(@ask)), length(ask) + 1);
    if read(from_line, @c, 1) = 1 then begin
      n := read(from_line, @typed, 1);
      if length(typed) > 0 then n := read(from_line, @typed[1], length(typed));
      halted := c = 'h';
      typed_line := c <> 'e';
      exit
    end;
    close(to_line);                             { it was ended.  Then there is a new one }
    close(from_line);
    if after_(line_pid) = 0 then;
    line_pid := 0
  end
end;

{ ---- from outside ---- }
procedure begins;
begin
  at := kept;
  bad := false;
  ends_early := false;
  leaving := no;
  loops := 0;
  top_word := own_words;
  lost := false
end;
procedure more_text(const s: string; whole: boolean);
var i: integer;
begin
  for i := 0 to 31 do seen_from[i] := $FFFF;
  for i := 1 to length(s) do if stop < text_end - 2 then begin text[stop] := s[i]; inc(stop) end else begin complain('one command is too long'); finish(2) end;
  if whole then begin text[stop] := #10; inc(stop) end
end;
function enough: boolean;                       { false: an if without its fi, or a text that is not closed }
var s: byte;
begin
  begins;
  only_looking := true;
  s := run_list(false);
  only_looking := false;
  enough := not ends_early
end;
procedure carry_out;
var s: byte;
begin
  begins;
  s := run_list(true);
  if (s <> 0) and not bad then too_much(s)
  else if not bad and (at < stop) then what_is(here);
  ways_back(0)
end;
procedure caught; interrupt; begin end;
procedure someone;                              { types }
const lines = 1; cursor = 2;
var ask: string; i: integer;
begin
  by_hand := true;
  while not the_end do begin
    stop := kept;
    i := 0;
    repeat
      if i = 0 then ask := getcwd + ' $ ' else ask := '> ';
      inc(i);
      if signal(s_int, word(@caught)) = 0 then;
      if terminal(cursor, 0, 0) = 0 then;
      if not typed_line(ask) then begin the_end := true; exit end;
      if halted then break;
      more_text(typed, true)
    until enough;
    if halted then continue;
    if terminal(cursor + lines, 0, 0) = 0 then;
    carry_out
  end
end;
procedure lines_come(from: byte);               { a script: one command after the other, each as soon as it is complete }
var more: boolean;
begin
  lines_from(9999);
  come_from(from);
  repeat
    stop := kept;
    repeat more := next_line(typed); if more then more_text(typed, ended) until not more or ended and enough;
    carry_out
  until not more or the_end or bad or (leaving <> no);
  if bad then status := 2
end;
var i, k: integer; n: word;
begin
  my_name := 'sh';
  own_n := 0; kept := 0; stop := 0; ways_n := 0; status := 0; behind := 0;
  the_end := false; only_looking := false; for_itself := false; by_hand := false;
  if getenv('PATH') = '' then if setenv('PATH', '/bin', true) then;
  only_given_on;
  top_word := first_word;
  given := first_word;
  jobs := 0;
  k := 0;
  if arg(1) = '-c' then k := 2 else if arg_count > 0 then k := 1;
  given_n := arg_count - k;
  if given_n < 0 then given_n := 0;
  bad := false;
  if k = 2 then push('sh') else push(arg(k));
  for i := 1 to given_n do push(arg(k + i));
  own_words := top_word;
  for i := 0 to 31 do seen_from[i] := $FFFF;
  if k = 2 then begin more_text(arg(2), true); carry_out end
  else if k = 1 then begin
    n := open(arg(1));
    if n = $FFFF then begin fails(arg(1)); status := 127 end else lines_come(lo(n))
  end else if terminal(255, 0, 0) > 127 then begin
    if stat('/etc/profile', e) then if text_from('/etc/profile') then begin stop := read_to; carry_out; if own_n > 0 then kept := stop end;
    someone
  end else lines_come(0);
  finish(status)
end.
