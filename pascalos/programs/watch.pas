{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Watch;
{ Says how many pictures the clock has counted }
uses Os;
var row: integer;
begin
  row := 4 + 2 * argument;
  say(2, 0, 'PascalOS, step 1');
  say(row, 0, 'pictures');
  poke($DE00, $A5);                     { the kernel relies on this: what one multiplies and divides can be read again }
  poke($DE06, $5A);
  if (peek($DE00) = $A5) and (peek($DE06) = $5A) then say(row, 20, 'the multiplier can be kept: yes')
  else say(row, 20, 'the multiplier can be kept: NO. Sums will go wrong');
  repeat
    show(row, 12, ticks);
    yield
  until false
end.
