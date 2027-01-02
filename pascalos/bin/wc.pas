{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Wc;
{ wc [-l] [-w] [-c] [file...]: how many lines, words and letters }
uses Os, Tool;
type digits = array[0..9] of byte;              { a number without an end }
var lines, words, letters: digits; i, k: integer; c: char; f: word; inside: boolean; a, which: string;
procedure more(var n: digits);
var i: integer;
begin i := 9; inc(n[9]); while n[i] = 10 do begin n[i] := 0; dec(i); inc(n[i]) end end;
procedure show(var n: digits; which_: char);
var i: integer;
begin
  if (which <> '') and (pos(which_, which) = 0) then exit;
  i := 0;
  while (i < 9) and (n[i] = 0) do begin if which = '' then if i > 2 then say_char(' '); inc(i) end;
  while i < 10 do begin say_char(chr(48 + n[i])); inc(i) end;
  if which = '' then say_char(' ')
end;
procedure count;
begin
  inside := false;
  while next_byte(c) do begin
    more(letters);
    if c = #10 then more(lines);
    if c <= ' ' then inside := false else if not inside then begin inside := true; more(words) end
  end
end;
begin
  for k := 0 to 9 do begin lines[k] := 0; words[k] := 0; letters[k] := 0 end;
  i := 1; which := ''; a := arg(1);
  while (a[1] = '-') and (length(a) > 1) do begin which := which + copy(a, 2, 9); inc(i); a := arg(i) end;
  if i > arg_count then begin come_from(0); count end;
  for i := i to arg_count do begin
    line_file := arg(i);
    f := open(line_file);
    if f = $FFFF then fails(line_file) else begin come_from(lo(f)); count; close(lo(f)) end
  end;
  show(lines, 'l'); show(words, 'w'); show(letters, 'c');
  say_char(#10);
  finish(outcome)
end.
