program Notes;
{ Writes a text to the card, reads it again, and counts. }
var
  f: text;
  line: string[80];
  i, lines, letters: integer;
begin
  assign(f, 'notes.txt');
  rewrite(f);
  writeln(f, 'Things to do');
  for i := 1 to 5 do
    writeln(f, i:2, '. ', i * 10, ' minutes of piano');
  writeln(f);
  write(f, 'Pi is about ', pi:6:4);
  close(f);

  reset(f);
  lines := 0;
  letters := 0;
  while not eof(f) do begin
    readln(f, line);
    lines := lines + 1;
    letters := letters + length(line);
    writeln(lines:3, ': ', line)
  end;
  close(f);
  writeln(lines, ' lines, ', letters, ' letters');
  erase(f)
end.
