program Texts;
{ ansistring: a text of any length, in the large heap }
type
  book = record
    title: ansistring;
    pages: array[1..3] of ansistring
  end;
  trouble = class
    what: ansistring
  end;
var
  a, b: ansistring;
  short: string[10];
  shelf: array[1..2] of book;
  i: integer;
  before: longint;

function times(const s: ansistring; n: integer): ansistring;
var i: integer;
begin
  Result := '';
  for i := 1 to n do Result += s
end;

function reversed(s: ansistring): ansistring;
var i: integer;
begin
  Result := s;
  for i := 1 to length(s) do Result[i] := s[length(s) + 1 - i]
end;

procedure try_it(n: integer);
var here: ansistring;
begin
  here := times('*', n * 100);
  if n = 3 then raise trouble.create;
  try_it(n + 1)
end;

begin
  before := bigavail;
  a := times('Forge ', 100);
  writeln(length(a), ' letters: ', copy(a, 1, 12), '...');
  b := a;                       { both have the same piece }
  b[1] := 'f';                  { and now each its own }
  writeln(a = b, ' ', a < b, ' ', copy(b, 1, 5));
  short := a;                   { as much as fits }
  writeln('<', short, '>');
  writeln(reversed('stressed'));
  b := 'This is one sentence. This is another one.';
  i := pos('another', b);
  delete(b, i, 7);
  insert('the second', b, i);
  writeln(b);
  for i := 1 to 3 do shelf[1].pages[i] := times(chr(64 + i), i * 2);
  shelf[1].title := 'ABC';
  shelf[2] := shelf[1];
  shelf[2].pages[2] := shelf[2].pages[2] + '!';
  writeln(shelf[1].pages[2], ' ', shelf[2].pages[2], ' ', shelf[2].pages[3]);
  str(12345, a);
  a := '[' + a + ']';
  writeln(a, a:10);
  try
    try_it(1)
  except
    writeln('caught')
  end;
  a := ''; b := '';
  for i := 1 to 3 do begin
    shelf[1].pages[i] := ''; shelf[2].pages[i] := ''
  end;
  shelf[1].title := ''; shelf[2].title := '';
  writeln(bigavail = before)
end.
