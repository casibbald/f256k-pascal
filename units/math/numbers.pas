unit Math.Numbers;
// Small things with whole numbers and reals.
interface

function min(a, b: integer): integer;
function max(a, b: integer): integer;
function sign(n: integer): integer;                     // -1, 0 or 1
function clamp(n, low_, high_: integer): integer;       // n, but not below low_ and not above high_
function gcd(a, b: integer): integer;                   // the largest number that divides both
function isprime(n: integer): boolean;
function power(x: real; n: integer): real;
function floor(x: Q12.12): longint;                      // the whole number below, and above
function ceil(x: Q12.12): longint;
function lerp(a, b, t: Q8.8): Q8.8;                     // from a (t is 0) to b (t is 1)
function degrees(radians: real): real;
function radians(degrees_: real): real;

implementation

function min(a, b: integer): integer;
begin
  if a < b then Result := a else Result := b
end;

function max(a, b: integer): integer;
begin
  if a > b then Result := a else Result := b
end;

function sign(n: integer): integer;
begin
  if n < 0 then Result := -1 else if n > 0 then Result := 1 else Result := 0
end;

function clamp(n, low_, high_: integer): integer;
begin
  Result := min(max(n, low_), high_)
end;

function gcd(a, b: integer): integer;
begin
  a := abs(a); b := abs(b);
  while b <> 0 do begin
    var rest := a mod b;
    a := b;
    b := rest
  end;
  Result := a
end;

function isprime(n: integer): boolean;
var d: integer = 3;
begin
  if n < 4 then exit(n > 1);
  if not odd(n) then exit(false);
  while d <= n div d do begin
    if n mod d = 0 then exit(false);
    inc(d, 2)
  end;
  Result := true
end;

function power(x: real; n: integer): real;
begin
  Result := 1;
  if n < 0 then begin x := 1 / x; n := -n end;
  while n > 0 do begin
    if odd(n) then Result *= x;
    x *= x;
    n := n div 2
  end
end;

function floor(x: Q12.12): longint;
begin
  Result := trunc(x);
  if Result > x then dec(Result)
end;

function ceil(x: Q12.12): longint;
begin
  Result := trunc(x);
  if Result < x then inc(Result)
end;

function lerp(a, b, t: Q8.8): Q8.8;
begin
  Result := a + (b - a) * t
end;

function degrees(radians: real): real;
begin
  Result := radians * 180 / pi
end;

function radians(degrees_: real): real;
begin
  Result := degrees_ * pi / 180
end;

end.
