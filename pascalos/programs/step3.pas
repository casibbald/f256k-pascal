{$BARE}
{$CODE $2000,$5FFF} {$DATA $6000,$7FFF} {$STACK $8000,$9FFF}
program Step3;
{ The card, to be seen: all of it is walked through, the file big is read and looked at, and a program is started from there.
  big and hello lie in the folder /PascalOS/Steps, or /PascalOS, or / }
uses Os;
const piece = 4096;
var
  e: entry;
  big: array[0..4095] of byte;
  path, home: string;
  files, folders, cannot: word;
  f, n, from, took, p, wrong, child: word;
  i: integer;
  how: byte;
procedure walk;                         { path, and all below it.  Only one path for all depths: the stack is small }
var f: word; long_: integer; name: string;
begin
  f := open(path);
  if f = $FFFF then begin inc(cannot); print('cannot open '); print(path); print(': error '); print_number(errno); new_line; exit end;
  long_ := length(path);
  while next_entry(f, e) do begin
    name := name_of(e);
    if (name <> '.') and (name <> '..') then begin
      if e.attributes and 16 = 0 then inc(files)
      else begin
        inc(folders);
        if long_ > 1 then path := path + '/';
        path := path + name;
        walk;
        path := copy(path, 1, long_)
      end
    end
  end;
  close(f)
end;
begin
  print('PascalOS, step 3: the card'); new_line;
  print_number(blocks); print(' blocks of 8 KB are free'); new_line;
  path := '/';
  from := ticks;
  walk;
  took := ticks - from;
  print_number(files); print(' files in '); print_number(folders); print(' folders, seen in '); print_number(took); print(' pictures'); new_line;
  if cannot <> 0 then begin print_number(cannot); print(' folders could not be opened: WRONG'); new_line end;

  if chdir('/PascalOS/Steps') then home := '/PascalOS/Steps/' else if chdir('/PascalOS') then home := '/PascalOS/' else home := '/';
  f := open(home + 'big');
  if f = $FFFF then begin print('There is no file big: error '); print_number(errno); new_line; quit(1) end;
  from := ticks;
  for p := 1 to 32 do n := read(f, @big, piece);
  took := ticks - from;
  print('128 KB took '); print_number(took); print(' pictures'); new_line;
  if seek(f, 0, 0, 0) then ;
  wrong := 0; p := 0;
  repeat
    n := read(f, @big, piece);
    if n = $FFFF then begin print('error '); print_number(errno); new_line; wrong := wrong + 1; n := 0 end;
    if n <> 0 then for i := 0 to n - 1 do if big[i] <> lo(i + hi(i) * 7 + p * 13) then wrong := wrong + 1;
    p := p + 1
  until n = 0;
  close(f);
  print('big: '); print_number((p - 1) * 4); print(' KB looked at, wrong: '); print_number(wrong); new_line;

  child := fork;
  if child = 0 then begin execute_with(home + 'hello', 'Good evening'); quit(lo(errno)) end;
  child := wait(how);
  print('The program from the card ended with '); print_number(how);
  if how = 42 then print(': right') else print(': WRONG');
  new_line; new_line;
  print('That was all.'); new_line;
  quit(0)
end.
