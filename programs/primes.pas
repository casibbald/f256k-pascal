program Primes;
{ The sieve of Eratosthenes }
const
  Top = 200;
type
  Numbers = array[2..Top] of boolean;
var
  prime: Numbers;
  i, j, count: integer;
begin
  for i := 2 to Top do prime[i] := true;
  i := 2;
  while i * i <= Top do
  begin
    if prime[i] then
    begin
      j := i * i;
      while j <= Top do
      begin
        prime[j] := false;
        j := j + i
      end
    end;
    i := i + 1
  end;
  count := 0;
  for i := 2 to Top do
    if prime[i] then
    begin
      write(i:5);
      count := count + 1;
      if count mod 10 = 0 then writeln
    end;
  writeln;
  writeln(count, ' primes up to ', Top)
end.
