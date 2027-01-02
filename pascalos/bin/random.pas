{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Random;
{ random n: a number from 1 to n, made by the K2 itself }
uses Os, Tool;
const low = $D6A4; control = $D6A6;              { the number, and whether it is made }
var n: integer; r: word;
begin
  if not value(arg(1), n) or (n < 1) then begin complain('random n: a number from 1 to n'); finish(2) end;
  poke(control, 1);
  { the K2's own number, and, for one that has none, the timer that counts 25 million times a second }
  r := peekw(low) xor peekw($D651) xor (ticks shl 5) xor getpid;
  r := r * 25173 + 13849;
  r := r xor (r shr 7);
  line(number(r mod n + 1));
  finish(0)
end.
