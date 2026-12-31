unit Counter;
{ Belongs to use_units.pas: a unit that keeps something for itself. }
interface
uses Log;
type
  kind = (small, large);
  tally = record name: string[10]; count: integer end;
const
  most = 100;
  title: string[8] = 'Counter';
var
  used: integer;

procedure count(var t: tally; by: integer);
function kind_of(const t: tally): kind;
function secret_twice: integer;

implementation
uses Shapes.Square;

const step = 2;
var secret: integer = 20;

procedure hidden;               { nobody else can call it }
begin
  inc(secret)
end;

procedure count(var t: tally; by: integer);
begin
  t.count += by;
  if t.count > most then t.count := most;
  inc(used);
  hidden;
  note('counted ' + t.name)
end;

function kind_of;
begin
  if t.count > 9 then kind_of := large else kind_of := small
end;

function secret_twice: integer;
begin
  secret_twice := secret * step + area(1)
end;

begin
  used := 7;
  note('counter is ready')
end.
