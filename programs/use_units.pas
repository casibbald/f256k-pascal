program UseUnits;
uses Log, Counter, shapes.square, StrUtils, Math.Numbers;
var
  t: Counter.tally;
  secret: integer = 5;          { not the one in Counter }

function area(x, y: integer): integer;  { ours, before the one in Shapes.Square }
begin
  area := x * y
end;

begin
  note('the program begins');
  t.name := 'apples'; t.count := 0;
  writeln(ord(kind_of(t)) = ord(small), ' ', used);
  count(t, 12); count(t, 200);
  writeln(t.count, ' ', kind_of(t) = large, ' ', used, ' ', secret, ' ', secret_twice);
  writeln(area(3, 5), ' ', Shapes.Square.area(3), ' ', sides, ' ', title, ' ', Log.lines, ' ', Counter.most);
  writeln('[', trim('  a word  '), '] ', uppercase('Hello'), ' ', lowercase('Hello'), ' ', inttostr(-42) + '!', ' ', strtoint('77') + 1);
  writeln('[', padleft('7', 4), padright('x', 3), '] ', replaced('a cat, a dog', 'a ', 'the '), ' ', startswith('forge', 'for'), ' ', wordtostr(65535));
  writeln(min(3, -2), ' ', max(3, -2), ' ', clamp(50, 1, 10), ' ', gcd(84, 36), ' ', isprime(97), ' ', isprime(91), ' ', power(2, 10):0:0, ' ', degrees(pi):0:1)
end.
