program CountLetters;
var
  count: array['a'..'z'] of integer;
  c: char;
  s: string[100];
  i: integer;
  used: set of char;
begin
  s := 'the quick brown fox jumps over the lazy dog and runs away';
  for c := 'a' to 'z' do count[c] := 0;
  used := [];
  for i := 1 to length(s) do
    if s[i] <> ' ' then
    begin
      count[s[i]] := count[s[i]] + 1;
      used := used + [s[i]]
    end;
  for c := 'a' to 'z' do
    if count[c] > 2 then writeln(c, count[c]:3);
  if used = ['a'..'z'] then writeln('all letters are there');
  used := used - ['a', 'e', 'i', 'o', 'u'];
  for c := 'a' to 'z' do if c in used then write(c);
  writeln
end.
