program Find;
// Newer Pascal: values from the beginning, Result, break, continue and exit.
var
  names: array [1..5] of string = ('Anna', 'Boris', 'Clara', 'Dimitar', 'Eva');
  tries: integer = 0;

function place(const who: string): integer;
begin
  for var i := low(names) to high(names) do begin
    inc(tries);
    if names[i] = who then exit(i);
  end;
  Result := 0;
end;

function longest: string;
begin
  Result := '';
  for var i := 1 to 5 do
    if length(names[i]) > length(Result) then Result := names[i];
end;

begin
  writeln('Clara is number ', place('Clara'));
  writeln('Zoe is number ', place('Zoe'));
  writeln('Looked ', tries, ' times');
  writeln('The longest name is ', longest);

  var line := '';
  for var i := 1 to 100 do begin
    if odd(i) then continue;
    if i > 10 then break;
    line += names[1][i div 2 mod 4 + 1];
  end;
  writeln(line);
end.
