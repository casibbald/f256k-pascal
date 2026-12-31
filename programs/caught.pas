program Caught;
{ try, except, finally and raise: what goes wrong can be put right }
type
  TooMuch = class
    price: integer;
  end;
var
  money: integer = 20;

procedure Buy(const what: string; price: integer);
var
  e: TooMuch;
begin
  write(what, ': ');
  try
    if price > money then
    begin
      e := TooMuch.Create;
      e.price := price;
      raise e
    end;
    money := money - price;
    write('yours. ')
  finally
    writeln('Thank you for coming.')
  end
end;

procedure Shop;
begin
  Buy('A ball', 5);
  Buy('A bicycle', 300);
  Buy('An apple', 1)          { never reached }
end;

var
  a: array[1..3] of integer;
  i, n: integer;
begin
  try
    Shop
  except
    on e: TooMuch do writeln('That takes ', e.price - money, ' more.')
  end;
  { what stops a program otherwise can be caught, too }
  n := 0;
  for i := 1 to 5 do
    try
      a[i] := 100 div (i - 2);
      n := n + 1
    except
      writeln('Number ', i, ': error ', ExitCode)
    end;
  writeln(n, ' went well.')
end.
