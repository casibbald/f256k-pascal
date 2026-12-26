program Birthday;
var
  name: string[20];
  age, i: integer;
  height: real;
begin
  write('What is your name? ');
  readln(name);
  write('How old are you, ', name, '? ');
  readln(age);
  write('And how tall? ');
  read(height);
  writeln;
  writeln('Hello ', name, '! In ten years you will be ', age + 10, '.');
  writeln(height:0:2, ' m are ', height * 100:0:0, ' cm.');
  for i := 1 to age do write('i');
  writeln
end.
