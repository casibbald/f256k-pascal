program NoFile;
var
  f: text;
  s: string[20];
begin
  assign(f, 'nowhere.txt');
  writeln('Now I read a file that is not there.');
  reset(f);
  readln(f, s)
end.
