{$BARE}
{$CODE $2000,$5FFF} {$DATA $6000,$7FFF} {$STACK $8000,$9FFF}
program Files;
{ For tests/test_os.py: says what it finds on the card, and the test knows what there is.  sum: of all bytes, each step times 3 }
uses Os;
var
  e: entry;
  big: array[0..999] of byte;
  n, k, f, sum, child: word;
  how: byte;
  i: integer;
procedure number(v: word); begin print(' '); print_number(v) end;
function sum_of(f: word; piece: word): word;
var s: word;
begin
  s := 0;
  repeat
    n := read(f, @big, piece);
    if (n <> 0) and (n <> $FFFF) then for i := 0 to n - 1 do s := s * 3 + big[i]
  until (n = 0) or (n = $FFFF);
  if n = $FFFF then print(' CANNOT READ');
  sum_of := s
end;
procedure folder(const path: string);
var f, g: word; name: string;
begin
  f := open(path);
  if f = $FFFF then begin print('no folder '); print(path); number(errno); new_line; exit end;
  while next_entry(f, e) do begin
    name := name_of(e);
    if (name <> '.') and (name <> '..') then begin
      if length(path) > 1 then name := '/' + name;
      print(path + name);
      if e.attributes and 16 <> 0 then begin print(' folder'); new_line; folder(path + name) end
      else begin
        number(e.size2); number(e.size);
        g := open(path + name);
        if g = $FFFF then begin print(' cannot open'); number(errno) end
        else begin number(sum_of(g, 1000)); close(g) end;
        new_line
      end
    end
  end;
  close(f)
end;
procedure tell(const what: string; v: word);
begin print('= '); print(what); number(v); new_line end;
begin
  if texts <> '' then begin print('= got '); print(texts); print(' in '); print(getcwd); new_line; quit(42) end;
  folder('/');
  tell('nothing there', open('/nothing') - $FFFF + errno);
  tell('no folder', open('/a.txt/x') - $FFFF + errno);
  if chdir('/one') then print('= in ') else print('= NOT in ');
  print(getcwd); new_line;
  f := open('two/../deep.txt');
  tell('up and down', sum_of(f, 7));
  if seek(f, 5, 0, 0) then tell('from 5 on', sum_of(f, 100));
  if seek(f, $FFFD, $FFFF, 2) then begin tell('three before the end', place); tell('and there', sum_of(f, 100)) end;
  close(f);
  { two at a time, and one of them in another program }
  n := open('deep.txt');
  k := open('/a.txt');
  sum := read(n, @big, 3);
  sum := read(k, @big[3], 3);
  sum := read(n, @big[6], 3);
  sum := 0;
  for i := 0 to 8 do sum := sum * 3 + big[i];
  tell('in turns', sum);
  close(n);
  close(k);
  child := fork;
  if child = 0 then begin execute_with('../bin/files', 'these words'); quit(lo(errno)) end;
  child := wait(how);
  tell('started from the card, and ended with', how);
  child := fork;
  if child = 0 then begin execute_with('/a.txt', 'x'); quit(lo(errno)) end;
  child := wait(how);
  tell('a text is no program', how);
  n := 0;
  while open('/a.txt') <> $FFFF do inc(n);
  tell('so many at a time', n);
  tell('done', blocks);
  quit(0)
end.
