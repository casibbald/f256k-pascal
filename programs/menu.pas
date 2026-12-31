program Menu;
{ Three things of newer Pascals: values in a text, records that can do something, and a procedure in a variable. }
type
  player = record
    name: string[12];
    lives, points: integer;
    procedure start(const who: string);
    procedure hit(strength: integer);
    procedure win(much: integer);
    function alive: boolean;
    procedure show
  end;
  thing = procedure(var p: player);     { what can happen to one }
  rule = function(a, b: integer): boolean;

var
  p: array[1..3] of player;
  i: integer;

procedure player.start(const who: string);
begin
  name := who;
  lives := 3;
  points := 0
end;

procedure player.hit(strength: integer);
begin
  lives -= strength;
  if not alive then lives := 0          { its own function }
end;

procedure player.win(much: integer);
begin
  points += much
end;

function player.alive: boolean;
begin
  Result := lives > 0
end;

procedure player.show;
begin
  if alive then writeln('{name:6}: {lives} lives, {points:4} points') else writeln('{name}: gone, with {points} points')
end;

procedure coin(var p: player);
begin
  p.win(10)
end;

procedure treasure(var p: player);
begin
  p.win(100);
  writeln('{p.name} has found a treasure!')
end;

procedure monster(var p: player);
begin
  p.hit(2);
  writeln('A monster! {p.name} has {p.lives} left')
end;

function more(a, b: integer): boolean;
begin
  more := a > b
end;

function fewer(a, b: integer): boolean;
begin
  fewer := a < b
end;

function best(better: rule): integer;   { by which rule is told by who calls }
begin
  Result := 1;
  for var i := 2 to 3 do
    if better(p[i].points, p[Result].points) then Result := i
end;

const
  happens: array[0..3] of thing = (coin, treasure, monster, coin);

var
  extra: thing;
  who: string;

begin
  p[1].start('Ann');
  p[2].start('Boris');
  p[3].start('Mia');
  for i := 0 to 11 do happens[i * 3 mod 4](p[i mod 3 + 1]);
  extra := treasure;
  extra(p[3]);
  extra := nil;
  if extra = nil then writeln('Enough.');
  for i := 1 to 3 do p[i].show;
  who := '{p[best(more)].name} was the best, {p[best(fewer)].name} was not';
  writeln(who, ' ({length(who)} letters)');
  with p[2] do begin
    hit(5);
    show
  end;
  writeln('A brace is written twice: {{ and }}')
end.
