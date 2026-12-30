program Picture;
{ A picture of 320 by 240 dots: lines, circles, boxes. }
var
  i: integer;
begin
  graphmode;
  fillbox(0, 0, 319, 159, lightblue);           { the sky }
  fillbox(0, 160, 319, 239, green);             { the grass }
  fillbox(110, 100, 210, 180, brown);           { a house }
  for i := 0 to 50 do                           { its roof }
    draw(100 + i, 100 - i, 220 - i, 100 - i, red);
  fillbox(150, 140, 170, 180, darkgray);        { the door }
  fillbox(120, 115, 140, 130, yellow);
  fillbox(180, 115, 200, 130, yellow);
  for i := 1 to 20 do
    circle(270, 40, i, yellow);                 { the sun }
  for i := 0 to 11 do
    draw(270, 40, 270 + round(60 * cos(i * pi / 6)), 40 + round(60 * sin(i * pi / 6)), yellow);
  for i := 1 to 200 do
    plot(random(320), 165 + random(75), lightgreen);
  gotoxy(30, 26);
  textcolor(white);
  write('My house');
  writeln(getdotcolor(120, 115):4, getdotcolor(400, 10):4)
end.
