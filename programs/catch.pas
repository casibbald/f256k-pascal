program Catch;
{ Stars fall from the sky.  Catch them with the basket: arrows, or a joystick. }
const
  stars = 5;
  up = 1;   down = 2;   left = 4;   right = 8;
var
  x, y, speed: array [1..stars] of integer;
  basket, i, caught, lost: integer;

procedure new_star(i: integer);
begin
  x[i] := 8 + random(288);
  y[i] := -16 - random(120);
  speed[i] := 1 + random(3)
end;

procedure show;
begin
  gotoxy(3, 1);
  write('Caught: ', caught, '   Lost: ', lost)
end;

begin
  graphmode;
  fillbox(0, 200, 319, 239, green);
  loadsprites('catch.bin');
  basket := 144;
  caught := 0;
  lost := 0;
  for i := 1 to stars do new_star(i);
  show;
  repeat
    waitframe;
    if keydown(#2) or (joystick(1) and left <> 0) then basket := basket - 4;
    if keydown(#6) or (joystick(1) and right <> 0) then basket := basket + 4;
    if basket < 0 then basket := 0;
    if basket > 288 then basket := 288;
    sprite(0, 1, basket, 190);
    for i := 1 to stars do begin
      y[i] := y[i] + speed[i];
      if (y[i] > 180) and (y[i] < 200) and (abs(x[i] - basket - 8) < 16) then begin
        caught := caught + 1;
        sound(400 + 20 * caught);
        new_star(i);
        show
      end else if y[i] > 224 then begin
        lost := lost + 1;
        sound(90);
        new_star(i);
        show
      end;
      sprite(i, 0, x[i], y[i])
    end;
    if random(8) = 0 then nosound
  until (lost = 10) or (caught = 30);
  nosound;
  textcolor(yellow);
  gotoxy(30, 12);
  if caught = 30 then writeln('Well done!') else writeln('You caught ', caught, ' stars.')
end.
