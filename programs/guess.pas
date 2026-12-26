program GuessTheNumber;
{ The machine thinks of a number, you guess. }
const
  Secret = 42;
  Most = 7;
var
  guess, tries: integer;
  found: boolean;
begin
  writeln('I am thinking of a number from 1 to 100.');
  tries := 0;
  found := false;
  repeat
    tries := tries + 1;
    write('Guess ', tries, ': ');
    readln(guess);
    if guess < Secret then writeln('Higher!')
    else if guess > Secret then writeln('Lower!')
    else found := true
  until found or (tries = Most);
  if found then writeln('Yes! You needed ', tries, ' guesses.')
  else writeln('It was ', Secret, '. Better luck next time.')
end.
