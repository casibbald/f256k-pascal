{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Tee;
{ tee [-a] file...: what comes in goes on, and into these files as well }
uses Os, Tool;
var b: array[0..511] of byte; n: word; i, k: integer; f: array[1..6] of word; more: boolean;
begin
  more := arg(1) = '-a';
  k := 0;
  for i := 1 + ord(more) to arg_count do if k < 6 then begin
    inc(k);
    if more then f[k] := append(arg(i)) else f[k] := create(arg(i));
    if more and (f[k] = $FFFF) then f[k] := create(arg(i));
    if f[k] = $FFFF then begin fails(arg(i)); dec(k) end
  end;
  repeat
    n := read(0, @b, 512);
    if n = $FFFF then n := 0;
    if n > 0 then begin
      if write(1, @b, n) <> n then out_lost := true;
      for i := 1 to k do if write(lo(f[i]), @b, n) <> n then fails('not all of it could be written')
    end
  until n = 0;
  finish(outcome)
end.
