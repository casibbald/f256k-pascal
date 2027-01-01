{$BARE}
{$CODE $2000,$5FFF} {$DATA $6000,$7FFF} {$STACK $8000,$9FFF}
program Doings;
{ For tests/test_writing.py: does what /doings on the card says, line by line, and says how each went.  The test knows what must be on the card afterwards.
    o S PATH   a new file, as number S of ours       a S PATH   to write behind what is there      r S PATH   to read it
    w S N B    N bytes, beginning with B             g S N      read N bytes and say their sum     c S        close it
    d PATH     take the file away                    n PATH|PATH   another name                    m PATH     a folder      k PATH   take the folder away
    . PATH     go to that folder }
uses Os;
var
  big: array[0..1023] of byte;
  line: string;
  files: array[0..7] of word;
  doings, at, have: word;
  b: array[0..255] of byte;
  p: integer;
  what: char;
  s: byte;
  first, second: string;
  ok: boolean;
function next_line: boolean;
begin
  line := '';
  repeat
    if at = have then begin have := read(doings, @b, 256); at := 0; if have = 0 then begin next_line := line <> ''; exit end end;
    at := at + 1;
    if b[at - 1] = 10 then begin next_line := true; exit end;
    line := line + chr(b[at - 1])
  until false
end;
function number: word;
var n: word;
begin
  while (p <= length(line)) and (line[p] = ' ') do p := p + 1;
  n := 0;
  while (p <= length(line)) and (line[p] in ['0'..'9']) do begin n := n * 10 + ord(line[p]) - 48; p := p + 1 end;
  number := n
end;
procedure written(n: word; c: byte);
var i, k: word; done: word;
begin
  ok := true;
  while ok and (n <> 0) do begin
    k := 1000; if n < k then k := n;
    for i := 0 to k - 1 do begin big[i] := c; c := c * 5 + 17 end;
    done := write(lo(files[s]), @big, k);
    ok := done = k;
    n := n - k
  end
end;
procedure got(n: word);
var i, k: word; sum: word;
begin
  sum := 0;
  repeat
    k := 1000; if n < k then k := n;
    if k <> 0 then k := read(lo(files[s]), @big, k);
    ok := k <> $FFFF;
    if ok and (k <> 0) then for i := 0 to k - 1 do sum := sum * 3 + big[i];
    if ok then n := n - k
  until not ok or (k = 0);
  print(' '); print_number(sum)
end;
begin
  doings := open('/doings');
  if doings = $FFFF then begin print('no /doings'); new_line; quit(1) end;
  at := 0; have := 0;
  for s := 0 to 7 do files[s] := $FFFF;
  while next_line do begin
    what := line[1];
    p := 2;
    if what in ['o', 'a', 'r', 'w', 'g', 'c'] then s := lo(number);
    first := copy(line, p + 1, 255);
    print(what);
    case what of
      'o': begin files[s] := create(first); ok := files[s] <> $FFFF end;
      'a': begin files[s] := append(first); ok := files[s] <> $FFFF end;
      'r': begin files[s] := open(first); ok := files[s] <> $FFFF end;
      'w': begin written(number, lo(number)) end;
      'g': got(number);
      'c': begin close(lo(files[s])); files[s] := $FFFF; ok := true end;
      'd': ok := unlink(first);
      'm': ok := mkdir(first);
      'k': ok := rmdir(first);
      '.': ok := chdir(first);
      'n': begin p := pos('|', first); second := copy(first, p + 1, 255); first := copy(first, 1, p - 1); ok := rename(first, second) end
    end;
    if ok then print(' yes') else begin print(' no '); print_number(errno) end;
    new_line
  end;
  print('done'); new_line;
  repeat yield until false
end.
