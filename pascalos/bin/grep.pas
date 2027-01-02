{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Grep;
{ grep [-i] [-v] [-n] [-l] [-c] text [file...]: the lines in which it is.  ^ at its front and $ at its end: there only }
uses Os, Tool;
var s, t, p, a, last: string; i, k, n, hits: integer; small, other, numbers, names, only, found, front, back_, several: boolean;
procedure counted;
begin if only then begin if several then say(last + ':'); line(number(hits)) end end;
begin
  i := 1; small := false; other := false; numbers := false; names := false; only := false;
  a := arg(1);
  while (a[1] = '-') and (length(a) > 1) do begin
    small := small or (pos('i', a) > 0); other := other or (pos('v', a) > 0); numbers := numbers or (pos('n', a) > 0);
    names := names or (pos('l', a) > 0); only := only or (pos('c', a) > 0);
    inc(i); a := arg(i)
  end;
  if i > arg_count then begin complain('what shall I look for?'); finish(2) end;
  p := a;
  front := false; back_ := false;
  if p <> '' then if p[1] = '^' then begin front := true; delete(p, 1, 1) end;
  if p <> '' then if p[length(p)] = '$' then begin back_ := true; dec(p[0]) end;
  if small then for k := 1 to length(p) do p[k] := upcase(p[k]);
  several := arg_count > i + 1;
  lines_from(i + 1);
  n := 0; hits := 0; last := ''; found := false;
  while next_line(s) do begin
    if line_file <> last then begin if last <> '' then counted; last := line_file; n := 0; hits := 0 end;
    inc(n);
    if names and (hits > 0) then continue;
    t := s;
    if small then for k := 1 to length(t) do t[k] := upcase(t[k]);
    if front and back_ then k := ord(t = p)
    else if front then k := ord(copy(t, 1, length(p)) = p)
    else if back_ then k := ord((length(t) >= length(p)) and (copy(t, length(t) - length(p) + 1, 255) = p))
    else k := ord((p = '') or (pos(p, t) > 0));
    if (k > 0) = other then continue;
    found := true;
    inc(hits);
    if only then continue;
    if names then begin line(line_file); continue end;
    if several then say(line_file + ':');
    if numbers then say(number(n) + ':');
    line(s)
  end;
  if last = '' then last := '-';
  counted;
  if outcome <> 0 then finish(2);
  finish(ord(not found))
end.
