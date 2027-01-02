{$BARE}
{$CODE $2000,$4FFF} {$DATA $5000,$8FFF} {$STACK $9000,$9FFF}
{$B-,R-} {$DEFINE COMMAND}
program Ls;
{ ls [-l] [-a] [folder or file...] }
uses Os, Tool;
const most = 400;
var
  e: entry;
  names: array[0..11999] of char;         { each with its length in front, and behind it what the entry says }
  where: array[0..most] of word;
  n, at: integer;
  long, all, several, seen: boolean;          { seen: somebody looks at it, and it does not go to another program }
  i, files: integer;
  a: string;
function name_at(i: integer): string;
var k: integer; w: word;
begin w := where[i]; for k := 0 to ord(names[w]) do Result[k] := names[w + k] end;
function before(const a, b: string): boolean;   { small and large letters count the same }
var i: integer; x, y: char;
begin
  i := 1;
  while (i <= length(a)) and (i <= length(b)) do begin
    x := upcase(a[i]); y := upcase(b[i]);
    if x <> y then exit(x < y);
    inc(i)
  end;
  before := length(a) < length(b)
end;
procedure add(const s: string);
var i, low, high, mid: integer;
begin
  if (n > most) or (at + length(s) + 20 > 12000) then begin complain('too many names, here are not all'); exit end;
  for i := 0 to length(s) do names[at + i] := s[i];
  move(e, names[at + length(s) + 1], 11);
  low := 0;
  high := n;
  where[n] := at;
  while low < high do begin mid := (low + high) div 2; if before(name_at(mid), s) then low := mid + 1 else high := mid end;
  for i := n downto low + 1 do where[i] := where[i - 1];
  where[low] := at;
  at := at + length(s) + 12;
  inc(n)
end;
function two(b: byte): string;
begin two := chr(48 + b div 10) + chr(48 + b mod 10) end;
function long_number(low, high: word): string;  { 32 bits: ten digits, one after the other }
var i: integer; rest_, d: word; s: string[12]; parts: array[0..3] of byte;
begin
  parts[0] := hi(high); parts[1] := lo(high); parts[2] := hi(low); parts[3] := lo(low);
  s := '';
  repeat
    rest_ := 0;
    d := 0;
    for i := 0 to 3 do begin rest_ := rest_ shl 8 + parts[i]; parts[i] := rest_ div 10; rest_ := rest_ mod 10; d := d or parts[i] end;
    s := chr(48 + rest_) + s
  until d = 0;
  long_number := s
end;
procedure write_all;
var i, k, wide, columns, rows, r: integer; s, t: string;
begin
  wide := 1;
  for i := 0 to n - 1 do begin s := name_at(i); if length(s) + 3 > wide then wide := length(s) + 3 end;
  seen := terminal(255, 0, 1) > 127;
  columns := 1;
  if seen and not long then columns := 72 div wide;
  if columns = 0 then columns := 1;
  rows := (n + columns - 1) div columns;
  for r := 0 to rows - 1 do
    for k := 0 to columns - 1 do begin
      i := r + k * rows;
      if i < n then begin
        s := name_at(i);
        move(names[where[i] + length(s) + 1], e, 11);
        if long then begin
          if e.attributes and 16 <> 0 then t := '-' else t := long_number(e.size, e.size2);
          while length(t) < 10 do t := ' ' + t;
          if e.when_[2] = 0 then say(t + '                    ')        { empty from the beginning: the library gives it no time }
          else say(t + '  ' + number(1980 + e.when_[0]) + '-' + two(e.when_[1]) + '-' + two(e.when_[2]) + ' ' + two(e.when_[3]) + ':' + two(e.when_[4]) + '  ')
        end;
        if (seen or long) and (e.attributes and 16 <> 0) then s := s + '/';
        say(s);
        if (k < columns - 1) and (i + rows < n) then for i := length(s) + 1 to wide do say_char(' ')
      end;
      if k = columns - 1 then say_char(#10)
    end
end;
procedure folder(const s: string);
var f: word; t: string;
begin
  f := open(s);
  if f = $FFFF then begin fails(s); exit end;
  n := 0; at := 0;
  while next_entry(lo(f), e) do begin t := name_of(e); if all or (t[1] <> '.') then add(t) end;
  close(lo(f));
  if several then line(s + ':');
  write_all
end;
begin
  long := false; all := false; files := 0; n := 0; at := 0;
  for i := 1 to arg_count do begin
    a := arg(i);
    if (a[1] = '-') and (length(a) > 1) then begin long := long or (pos('l', a) > 0); all := all or (pos('a', a) > 0) end
    else inc(files)
  end;
  several := files > 1;
  if files = 0 then folder('.');
  n := 0;
  for i := 1 to arg_count do begin              { first the files }
    a := arg(i);
    if a[1] <> '-' then if not stat(a, e) then fails(a) else if e.attributes and 16 = 0 then add(a)
  end;
  if n > 0 then write_all;
  for i := 1 to arg_count do begin
    a := arg(i);
    if a[1] <> '-' then if stat(a, e) then if e.attributes and 16 <> 0 then begin if (i > 1) and several then say_char(#10); folder(a) end
  end;
  finish(outcome)
end.
