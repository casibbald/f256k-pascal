program Scores;
{ A file of records: the best results of a game. }
type
  word12 = string[12];
  score = record
    name: word12;
    points: integer
  end;
var
  f: file of score;
  s, t: score;
  i: integer;

procedure add(n: word12; p: integer);
begin
  s.name := n;
  s.points := p;
  seek(f, filesize(f));
  write(f, s)
end;

begin
  assign(f, 'scores.dat');
  {$I-} reset(f); {$I+}
  if ioresult <> 0 then begin
    writeln('There are no scores yet.');
    rewrite(f)
  end;
  add('Anna', 1200);
  add('Boris', 800);
  add('Vera', 1550);
  close(f);

  reset(f);
  writeln(filesize(f), ' scores');
  for i := 0 to filesize(f) - 2 do begin   { the best one to the end }
    seek(f, i);
    read(f, s, t);
    if s.points > t.points then begin
      seek(f, i);
      write(f, t, s)
    end
  end;
  seek(f, 0);
  while not eof(f) do begin
    read(f, s);
    writeln(s.points:6, '  ', s.name)
  end;
  close(f);
  erase(f)
end.
