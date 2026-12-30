program Comforts;   // what SuperPascal adds to Turbo Pascal
type
  colour = (red, green, blue);
  small = 1..10;
  numbers = array [1..5] of integer;
var
  n: integer = 5;
  name: string = 'Anna';
  half: real = 0.5;
  total := 100;
  letter := 'x';
  list: numbers = (3, 1, 4, 1, 5);
  c: colour = green;
  twice: integer := n * 2;      // a value may use what stands before it
  i, sum: integer;
  s: string[20];
  b: byte;
  p: array [0..3] of string[8];

function Biggest(a: numbers): integer;
var k: integer;
begin
  Result := a[low(a)];
  for k := low(a) + 1 to high(a) do
    if a[k] > Result then Result := a[k];
end;

function Find(a: numbers; what: integer): integer;
var k: integer;
begin
  for k := 1 to 5 do
    if a[k] = what then exit(k);
  exit(0)
end;

function Stars(many: integer): string;
var line: string = '';
begin
  while length(line) < many do line += '*';
  Result := line
end;

procedure Greet(const who: string; times: integer);
var left: integer = times;
begin
  repeat
    write('Hello ', who, '! ');
    dec(left)
  until left = 0;
  writeln
end;

begin
  writeln(n, ' ', name, ' ', half:0:2, ' ', total, ' ', letter, ' ', ord(c), ' ', twice);
  n += 3;  writeln(n);
  n -= 10; writeln(n);
  n *= -4; writeln(n);
  half /= 4; half += 1; writeln(half:0:3);
  name += ' and '; name += 'B'; name += 'ob'; writeln(name);
  list[2] += 40; inc(list[3]); inc(list[4], 5); dec(list[5], list[1]);
  for i := 1 to length(list) do write(list[i], ' '); writeln;
  writeln(Biggest(list), ' ', Find(list, 6), ' ', Find(list, 77), ' ', Stars(7));
  Greet(name, 2);
  sum := 0;
  for i := 1 to 100 do begin
    if odd(i) then continue;
    if i > 10 then break;
    sum += i
  end;
  writeln(sum, ' ', i);
  i := 0;
  while true do begin
    inc(i);
    if i = 3 then continue;
    if i > 5 then break;
    write(i, ' ')
  end;
  writeln;
  i := 0;
  repeat
    i += 1;
    if i mod 2 = 0 then continue;
    write(i, ' ')
  until i >= 7;
  writeln;
  for var row := 1 to 3 do begin
    var line := '';
    for var column := 'a' to 'e' do begin
      if column = 'd' then break;
      line += column;
    end;
    var number: integer = row * row;
    writeln(line, number)
  end;
  inc(c); writeln(ord(c)); letter := 'a'; inc(letter, 2); writeln(letter);
  b := 255; inc(b); writeln(b); dec(b); writeln(b);
  writeln(low(colour) = red, ' ', ord(high(colour)), ' ', high(small), ' ', low(integer), ' ', high(byte), ' ', high(s));
  p[2] := 'hi'; p[2] += '!'; writeln(p[2], length(p));
  n := -32767 - 1; dec(n); writeln(n); inc(n); writeln(n)
end.
