{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Sums;
{ Works out the same again and again, and counts how often it comes out otherwise.  It never lets go.  When the clock breaks in, is everything put back: the
  multiplication and the division that were on their way, the stacks, the zero page, the memory? }
uses Os;
var
  rounds, wrong, seed, want, got, k: word;
  row, i: integer;
  first: boolean;
  s: string;
  list: array[0..255] of word;

function depth(n: integer): word;
var here: array[0..15] of word; i: integer;
begin
  for i := 0 to 15 do here[i] := n * i;
  if n = 0 then depth := 1 else depth := depth(n - 1) * 3 + here[n and 15] mod 7
end;
function all: word;
var a, b: word; i: integer;
begin
  a := seed;
  for i := 1 to 100 do begin
    a := a * 25173 + 13849;
    b := a div (i + 3);
    if b * (i + 3) + a mod (i + 3) <> a then wrong := wrong + 1;
    list[i] := b
  end;
  s := '';
  for i := 1 to 40 do s := s + chr(65 + list[i] mod 26);
  for i := 1 to length(s) do a := a * 7 + ord(s[i]) + list[i] div 3;
  all := a + depth(12)
end;

begin
  row := 4 + 2 * argument;
  seed := 4711 * (argument + 1);
  say(row, 0, 'sums');
  say(row, 20, 'wrong:');
  want := all;
  repeat
    got := all;
    if got <> want then inc(wrong);
    inc(rounds);
    show(row, 12, rounds);
    show(row, 27, wrong)
  until false
end.
