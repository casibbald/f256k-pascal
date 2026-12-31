program Numbers;
{ The kinds of numbers beside integer and real: larger ones, and quick ones with something behind the point. }
uses Math.Numbers;
const
  people = 8300000000.0;
  seconds = 31536000;                   { in a year }
  gravity: Q8.8 = 0.25;
var
  f, n: longint;
  stars: cardinal;
  cold: shortint;
  i: integer;
  y, speed: Q8.8;
  way: Q12.12;
begin
  f := 1;
  for i := 1 to 12 do f := f * i;
  writeln('12! is ', f);
  n := seconds;
  writeln('A child of ten has lived for ', n * 10, ' seconds,');
  writeln('and that is ', n * 10 div 60, ' minutes.');
  stars := 4000000000;
  writeln('Four thousand million: ', stars, ', half of them: ', stars div 2);
  writeln('People for each: ', people / stars:0:3);
  cold := -40;
  writeln('It is ', cold, ' degrees.');

  { a ball falls: Q8.8 is as quick as integer, and moves in 256ths of a dot }
  y := 0;
  speed := 0;
  i := 0;
  while y < 100 do begin
    speed := speed + gravity;
    y := y + speed;
    i := i + 1;
    if i mod 7 = 0 then write(y, ' ')
  end;
  writeln('and down after ', i, ' steps at ', speed);
  speed := speed * -0.5;
  writeln('It jumps up at ', speed, ', the nearest dot is ', round(y));

  { Q12.12 goes further, and is finer }
  way := 1;
  way := way / 3;
  writeln(way, ' ', way * 3000, ' ', way:0:2, ' ', floor(way * -10), ' ', ceil(way * 10));
  writeln(%1010, ' ', $FFFFF, ' ', high(longint), ' ', low(longint))
end.
