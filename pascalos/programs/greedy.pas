{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Greedy;
{ Counts, and never lets go: only the clock can end its turn }
uses Os;
var n: word; row: integer;
begin
  row := 4 + 2 * argument;
  say(row, 0, 'greedy');
  repeat
    inc(n);
    show(row, 12, n)
  until false
end.
