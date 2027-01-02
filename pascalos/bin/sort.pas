{$BARE}
{$CODE $2000,$4FFF} {$DATA $5000,$8FFF} {$STACK $9000,$9FFF}
{$B-,R-} {$DEFINE COMMAND}
program Sort;
{ sort [-r] [-n] [-u] [file...]: the lines in order.  -r: the other way round, -n: as numbers, -u: each only once }
uses Os, Tool;
const most = 1000; room = 12000;
var
  all: array[0..room] of char;   { each with its length in front }
  where: array[0..most] of word;
  n, i, k, low, high, mid: integer; at: word; s, t, a: string; back_, numbers, once: boolean;
function line_at(i: integer): string;
var k: integer; w: word;
begin w := where[i]; for k := 0 to ord(all[w]) do Result[k] := all[w + k] end;
function number_of(const s: string): integer;
var i, n: integer; no_: boolean;
begin
  i := 1; n := 0;
  while (i <= length(s)) and (s[i] = ' ') do inc(i);
  no_ := (i <= length(s)) and (s[i] = '-');
  if no_ then inc(i);
  while (i <= length(s)) and (s[i] >= '0') and (s[i] <= '9') do begin n := n * 10 + ord(s[i]) - 48; inc(i) end;
  if no_ then n := -n;
  number_of := n
end;
function behind(const a, b: string): boolean;
var x, y: integer;
begin
  if numbers then begin x := number_of(a); y := number_of(b); if x <> y then exit((x > y) <> back_) end;
  if back_ then behind := a < b else behind := a > b
end;
begin
  back_ := false; numbers := false; once := false; i := 1; a := arg(1);
  while (a[1] = '-') and (length(a) > 1) do begin back_ := back_ or (pos('r', a) > 0); numbers := numbers or (pos('n', a) > 0); once := once or (pos('u', a) > 0); inc(i); a := arg(i) end;
  lines_from(i);
  n := 0; at := 0;
  while next_line(s) do begin
    if (n > most) or (at + length(s) >= room) then begin complain('too many lines'); finish(1) end;
    low := 0; high := n;
    while low < high do begin mid := (low + high) div 2; if behind(line_at(mid), s) then high := mid else low := mid + 1 end;
    if once and (low > 0) then if line_at(low - 1) = s then continue;
    for i := 0 to length(s) do all[at + i] := s[i];
    for i := n downto low + 1 do where[i] := where[i - 1];
    where[low] := at;
    at := at + length(s) + 1;
    inc(n)
  end;
  for i := 0 to n - 1 do line(line_at(i));
  finish(outcome)
end.
