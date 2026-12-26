program Hangman;
const
  Word = 'computer';
var
  shown: string[20];
  c: char;
  i, wrong: integer;
  hit: boolean;
  tried: set of char;
begin
  shown := '';
  for i := 1 to length(Word) do shown := shown + '-';
  wrong := 0;
  tried := [];
  while (shown <> Word) and (wrong < 6) do
  begin
    write(shown, '  letter: ');
    readln(c);
    if c in tried then writeln('You had that one.')
    else
    begin
      tried := tried + [c];
      hit := false;
      for i := 1 to length(Word) do
        if copy(Word, i, 1) = c then
        begin
          shown[i] := c;
          hit := true
        end;
      if not hit then
      begin
        wrong := wrong + 1;
        writeln('No ', c, '. ', 6 - wrong, ' left.')
      end
    end
  end;
  if shown = Word then writeln('Well done: ', shown) else writeln('It was ', Word)
end.
