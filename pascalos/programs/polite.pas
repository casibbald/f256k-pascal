{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Polite;
{ Counts, and lets the next one have its turn each time }
uses Os;
var n: word; row: integer;
begin
  row := 4 + 2 * argument;
  say(row, 0, 'polite');
  repeat
    inc(n);
    show(row, 12, n);
    yield
  until false
end.
