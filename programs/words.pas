program Words;
type
  Name = string[20];
var
  s, t: Name;
  i, wrong: integer;
begin
  s := 'Pascal';
  t := '';
  for i := length(s) downto 1 do t := t + s[i];
  writeln(s, ' backwards is ', t);
  writeln(copy(s, 2, 3), ' ', pos('c', s), ' ', upcase('q'), ' ', concat(s, '!', t));
  delete(s, 1, 3);
  insert('Ras', s, 1);
  writeln(s, ' ', length(s), ' ', s < t);
  val('123', i, wrong);
  write(i + 1, ' ', wrong, ' ');
  val('12x', i, wrong);
  writeln(wrong);
  str(4711:6, t);
  writeln('[', t, ']')
end.
