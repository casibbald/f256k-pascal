program Unicode;
{ unicodestring: a letter has two bytes, so there is room for all alphabets }
uses Utf8;
var
  u, v: unicodestring;
  w: widechar;
  words: array of unicodestring;
  file_: ansistring;
  i: integer;

function mirror(const u: unicodestring): unicodestring;
var i: integer;
begin
  for i := length(u) downto 1 do Result := Result + u[i]
end;

begin
  u := 'Forge';
  v := u;                     { both are the same text, until one of them changes }
  v[1] := 'G';
  writeln(u, ' ', v, ' ', mirror(u), ' ', length(u), ' ', pos('rg', u));
  if u < v then writeln('F comes before G');

  u := 'price: 5 ' + widechar($20AC);
  w := u[length(u)];
  writeln('the last letter is number ', ord(w));
  file_ := utf8encode(u);     { as other computers have it: 3 bytes for that one }
  writeln(length(u), ' letters, ', length(file_), ' bytes');
  if utf8decode(file_) = u then writeln('and back again');

  push(words, 'one');
  push(words, u);
  insert('zero', words, 0);
  for v in words do write(copy(v, 1, 5), '|');
  writeln
end.
