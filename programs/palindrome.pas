program Palindromes;
type
  Line = string[80];
var
  s: Line;

function Clean(s: Line): Line;
var
  t: Line;
  i: integer;
begin
  t := '';
  for i := 1 to length(s) do
    if upcase(s[i]) in ['A'..'Z', '0'..'9'] then t := t + upcase(s[i]);
  Clean := t
end;

function Reverse(s: Line): Line;
var
  t: Line;
  i: integer;
begin
  t := '';
  for i := length(s) downto 1 do t := t + copy(s, i, 1);
  Reverse := t
end;

begin
  write('A sentence: ');
  readln(s);
  while s <> '' do
  begin
    write('"', s, '" is ');
    if Clean(s) <> Reverse(Clean(s)) then write('not ');
    writeln('a palindrome');
    write('Another one: ');
    readln(s)
  end;
  writeln('Bye!')
end.
