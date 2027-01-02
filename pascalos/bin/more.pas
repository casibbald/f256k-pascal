{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program More;
{ more [file...]: a page at a time.  Space: the next page, RETURN: the next line, q: the end }
uses Os, Tool;
var s: string; c: char; row, i, was: integer; keys: byte; f: word;
begin
  lines_from(1);
  was := terminal(255, 0, 0);
  row := 0;
  if terminal(255, 0, 1) < 128 then begin while next_line(s) do line(s); finish(outcome) end;
  f := open('/dev/tty');                        { the keys, whatever comes in }
  keys := lo(f);
  f := terminal(2, 0, 1);
  while next_line(s) do begin
    row := row + 1 + (length(s) - 1) div 72;
    if row > 54 then begin
      say('--more--'); flush;
      repeat if read(keys, @c, 1) <> 1 then c := 'q' until c in [' ', #13, 'q', #3];
      for i := 1 to 8 do say_char(#8);
      say('        ');
      for i := 1 to 8 do say_char(#8);
      if c in ['q', #3] then begin flush; f := terminal(3, 0, 1); finish(0) end;
      if c = ' ' then row := 1 else row := 54
    end;
    line(s)
  end;
  flush;
  f := terminal(3, 0, 1);
  finish(outcome)
end.
