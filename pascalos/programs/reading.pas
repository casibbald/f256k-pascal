{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$7FFF} {$STACK $8000,$9FFF}
program Reading;
{ How fast is the card?  Reads the first 128 KB of the file /big, in pieces of 8 KB }
uses Os;
var f, n, i, from: word; big: array[0..8191] of byte;
begin
  f := open('/big');
  if f = $FFFF then begin print('There is no file /big on the card, of 128 KB at least.'); new_line; quit(1) end;
  from := ticks;
  for i := 1 to 16 do n := read(f, @big, 8192);
  print('128 KB took ');
  print_number(ticks - from);
  print(' pictures');
  if n <> 8192 then print(', but it was too short');
  new_line;
  quit(0)
end.
