{$BARE}
{$CODE $2000,$5FFF} {$DATA $6000,$7FFF} {$STACK $8000,$9FFF}
program Step5;
{ Writes to the card, and looks whether it is there.  Everything happens in one new folder, Tried, in /PascalOS or in /;  nothing else is touched.
  What it leaves there, a Mac or a PC can look at:  big, 200 KB;  the files one to nine;  and told, which a program wrote that thinks it writes to the screen }
uses Os;
const piece = 4096;
var
  e: entry;
  big: array[0..4095] of byte;
  f, g, n, from, took, p, wrong, child: word;
  i: integer;
  how, k: byte;
  name: string;
procedure must(ok: boolean; const what: string);
begin
  print(what);
  if ok then print(': right') else begin print(': WRONG, error '); print_number(errno); inc(wrong) end;
  new_line
end;
procedure pattern(p: word);             { as build/os/big has it }
begin for i := 0 to piece - 1 do big[i] := lo(i + hi(i) * 7 + p * 13) end;
function count: word;                   { how many files are here }
var d, n: word;
begin
  d := open('.'); n := 0;
  while next_entry(d, e) do if e.attributes and 16 = 0 then inc(n);
  close(d);
  count := n
end;
function digit(k: byte): string; begin digit := 'file ' + chr(48 + k) end;
begin
  wrong := 0;
  print('PascalOS, step 5: writing to the card'); new_line;
  if not chdir('/PascalOS') then must(chdir('/'), 'the folder');
  if chdir('Tried') then begin          { from the last time }
    if unlink('big') then; if unlink('told') then; if unlink('two') then;
    for k := 0 to 9 do if unlink(digit(k)) then;
    if rmdir('In here') then
  end else begin must(mkdir('Tried'), 'a new folder'); must(chdir('Tried'), 'and into it') end;

  f := create('big');
  must(f <> $FFFF, 'a new file');
  n := piece; took := 0;
  for p := 0 to 49 do if n = piece then begin pattern(p); from := ticks; n := write(f, @big, piece); took := took + ticks - from end;
  from := ticks; close(f); took := took + ticks - from;
  must(n = piece, '200 KB written');
  print('  in '); print_number(took); print(' pictures'); new_line;
  f := open('big');
  g := 0;
  for p := 0 to 49 do begin
    n := read(f, @big, piece);
    if n <> piece then inc(g)
    else for i := 0 to piece - 1 do if big[i] <> lo(i + hi(i) * 7 + p * 13) then inc(g)
  end;
  must((g = 0) and (read(f, @big, piece) = 0), 'and read again, every byte');
  close(f);

  for k := 1 to 9 do begin              { two at a time, in turns }
    f := create(digit(k)); g := create('two');
    for i := 0 to 99 do big[i] := k;
    for i := 1 to 7 do begin n := write(f, @big, 100); n := write(g, @big, 100) end;
    close(f); close(g)
  end;
  must(count = 11, 'nine small files, and another one beside them');
  f := append('file 9');
  must(write(f, @big, 100) = 100, 'written on, behind what was there');
  must(not unlink('file 9') and (errno = 26), 'an open file cannot be taken away');
  close(f);
  must(stat('file 9', e) and (e.size = 800), 'now it has 800 bytes');
  must(unlink('two') and (count = 10), 'one file away');
  must(mkdir('In here') and rename('file 1', 'In here/one') and (count = 9), 'one file into another folder');
  must(not rmdir('In here') and (errno = 66), 'that folder is not empty, so it stays');
  must(rename('In here/one', 'file 1') and rmdir('In here') and (count = 10), 'the file back, and the folder away');

  child := fork;
  if child = 0 then begin               { what it prints goes into a file }
    f := create('told');
    if dup2(lo(f), 1) = $FFFF then quit(1);
    for i := 1 to 20 do begin print('This is line '); print_number(i); new_line end;
    quit(0)
  end;
  child := wait(how);
  must((how = 0) and stat('told', e) and (e.size = 311), 'what a program prints, in a file');

  new_line;
  if wrong = 0 then print('All of it is right.  The folder Tried is for another computer to look at') else begin print_number(wrong); print(' things were WRONG') end;
  new_line;
  print('Press the reset button when you have seen it');
  repeat yield until false
end.
