program Classes;
{ classes: what descends from what, and does the same thing in its own way }
type
  Animal = class
    name: string[12];
    legs: integer;
    constructor Create(const n: string; l: integer);
    destructor Destroy; override;
    function Noise: string; virtual; abstract;
    procedure Speak; virtual;
  end;
  Dog = class(Animal)
    function Noise: string; override;
  end;
  Robot = class(Dog)
  private
    power: integer;
    procedure SetPower(n: integer);
  public
    property Battery: integer read power write SetPower;
    procedure Speak; override;
  end;

constructor Animal.Create(const n: string; l: integer);
begin
  inherited Create;
  name := n;
  legs := l
end;

destructor Animal.Destroy;
begin
  writeln(name, ' goes home.');
  inherited Destroy
end;

procedure Animal.Speak;
begin
  writeln(name, ' says ', Noise)
end;

function Dog.Noise: string;
begin
  Noise := 'woof'
end;

procedure Robot.SetPower(n: integer);
begin
  if n > 100 then power := 100 else power := n
end;

procedure Robot.Speak;
begin
  if Battery > 0 then inherited Speak
  else writeln(name, ' is silent.');
  Battery := Battery - 60
end;

var
  zoo: array[1..3] of Animal;
  a: Animal;
  i: integer;
begin
  zoo[1] := Dog.Create('Rex', 4);
  zoo[2] := Robot.Create('K9', 0);
  zoo[3] := Dog.Create('Bello', 3);
  (zoo[2] as Robot).Battery := 500;
  for i := 1 to 3 do
    for a in zoo do a.Speak;
  for a in zoo do
    if a is Robot then writeln(a.name, ' has ', Robot(a).Battery, ' left.')
    else writeln(a.name, ' has ', a.legs, ' legs.');
  for a in zoo do a.Free
end.
