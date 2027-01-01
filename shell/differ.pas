unit Differ;
{ What is different between two texts, as Git shows it.  The old one is in the room a, the new one in a file, and goes to the room b from Index.half on.  Of each line there
  is a number made of its letters, so most are compared at once.  Where they part, the nearest place is looked for where both go on alike. }
{$B-,R-}
interface
procedure differences(old_size: word; const new_name: string);

implementation
uses Folders, Streams, Rooms, Objects, Index, Output;
const
  most_lines = 1200; around = 3;
  t_at1 = 49152; t_at2 = 52000; t_sum1 = 55000; t_sum2 = 58000;         { tables behind them in the room b: where the lines begin, and their numbers }
var n1, n2: integer;

function at1(i: integer): word;
begin at1 := getword(b, t_at1 + 2 * i) end;
function at2(i: integer): word;
begin at2 := getword(b, t_at2 + 2 * i) end;

procedure lines_of(room: byte; from, size, at, sum: word; var n: integer);
var i, s: word; c: byte;
begin
  n := 0;
  i := 0;
  s := 0;
  putword(b, at, from);
  while i <> size do begin
    c := get(room, from + i);
    inc(i);
    s := (s xor c) * 251 + 7;
    if (c = 10) or (i = size) then begin
      if n = most_lines then begin fail('more lines than can be compared here'); exit end;
      if c <> 10 then s := s + 1;
      putword(b, sum + 2 * n, s);
      inc(n);
      putword(b, at + 2 * n, from + i);
      s := 0
    end
  end
end;
function max_(x, y: integer): integer;
begin if x > y then max_ := x else max_ := y end;
function same(i, k: integer): boolean;
var p, q, e: word;
begin
  same := false;
  if getword(b, t_sum1 + 2 * i) <> getword(b, t_sum2 + 2 * k) then exit;
  p := at1(i);
  q := at2(k);
  e := at1(i + 1);
  if e - p <> at2(k + 1) - q then exit;
  while p <> e do begin if get(a, p) <> get(b, q) then exit; inc(p); inc(q) end;
  same := true
end;
procedure one(sign: char; room: byte; from, to_: word);
var s: string; c: byte;
begin
  s := sign;
  c := 0;
  while from <> to_ do begin
    c := get(room, from);
    inc(from);
    if (c <> 10) and (length(s) < 250) then s := s + chr(c)
  end;
  line(s);
  if c <> 10 then line('\ No newline at end of file')
end;
{ from i and k on they are not alike: how many lines are gone, and how many new?  With as few as possible in all.  A single empty line proves nothing }
procedure next_alike(i, k: integer; var gone, new_: integer);
var sum, g: integer;
begin
  sum := 1;
  while sum <= (n1 - i) + (n2 - k) do begin
    for g := 0 to sum do
      if (i + g < n1) and (k + sum - g < n2) then
        if same(i + g, k + sum - g) then begin
          if at1(i + g + 1) - at1(i + g) > 2 then begin gone := g; new_ := sum - g; exit end;
          if (i + g + 1 < n1) and (k + sum - g + 1 < n2) then
            if same(i + g + 1, k + sum - g + 1) then begin gone := g; new_ := sum - g; exit end
        end;
    inc(sum)
  end;
  gone := n1 - i;
  new_ := n2 - k
end;
procedure differences(old_size: word; const new_name: string);
const most_parts = 60;
var
  f: stream; size: word;
  from1, long1, from2, long2: array[0..most_parts] of integer;
  parts, i, k, p, q, g, h, top1, top2, end1, end2, j: integer;
  procedure heading(top, long: integer);
  begin
    if long = 0 then say(number(top)) else say(number(top + 1));
    if long <> 1 then say(',' + number(long))
  end;
begin
  size := 0;
  if exists(new_name) then begin
    if not openread(f, new_name) then begin fail(new_name + ' cannot be read'); exit end;
    while not ended(f) and (size < list - half) do begin put(b, half + size, nextbyte(f)); inc(size) end;
    if not ended(f) then fail('this file is longer than 16 KB, which cannot be compared here');
    if shut(f) then
  end;
  if trouble <> '' then exit;
  lines_of(a, 0, old_size, t_at1, t_sum1, n1);
  lines_of(b, half, size, t_at2, t_sum2, n2);
  if trouble <> '' then exit;
  parts := 0;
  i := 0;
  k := 0;
  while (i < n1) or (k < n2) do begin
    if (i < n1) and (k < n2) then if same(i, k) then begin inc(i); inc(k); continue end;
    next_alike(i, k, g, h);
    if parts = most_parts then begin g := n1 - i; h := n2 - k end;
    from1[parts] := i; long1[parts] := g;
    from2[parts] := k; long2[parts] := h;
    inc(parts);
    i := i + g;
    k := k + h
  end;
  p := 0;
  while p < parts do begin                      { parts that lie near each other are shown together }
    q := p;
    while (q + 1 < parts) and (from1[q + 1] - from1[q] - long1[q] <= 2 * around) do inc(q);
    top1 := max_(from1[p] - around, 0);
    top2 := from2[p] - (from1[p] - top1);
    end1 := from1[q] + long1[q] + around;
    if end1 > n1 then end1 := n1;
    end2 := from2[q] + long2[q] + (end1 - from1[q] - long1[q]);
    say('@@ -'); heading(top1, end1 - top1);
    say(' +'); heading(top2, end2 - top2);
    line(' @@');
    i := top1;
    for j := p to q do begin
      while i < from1[j] do begin one(' ', a, at1(i), at1(i + 1)); inc(i) end;
      for k := 0 to long1[j] - 1 do one('-', a, at1(i + k), at1(i + k + 1));
      for k := from2[j] to from2[j] + long2[j] - 1 do one('+', b, at2(k), at2(k + 1));
      i := i + long1[j]
    end;
    while i < end1 do begin one(' ', a, at1(i), at1(i + 1)); inc(i) end;
    p := q + 1
  end
end;
end.
