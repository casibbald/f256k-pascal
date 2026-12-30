program CopyFile;
{ Files without a type go in blocks of 128 bytes. }
var
  a, b: file;
  t: text;
  part: array [1..256] of byte;
  i, n, blocks: integer;
  c: char;
begin
  assign(t, 'one.txt');
  rewrite(t);
  for i := 1 to 300 do write(t, chr(ord('a') + i mod 26));
  close(t);

  assign(a, 'one.txt');
  reset(a);
  assign(b, 'two.txt');
  rewrite(b);
  blocks := filesize(a);
  while blocks > 0 do begin
    n := 1;
    if blocks > 1 then n := 2;
    blockread(a, part, n);
    blockwrite(b, part, n);
    blocks := blocks - n
  end;
  writeln('In blocks: ', filesize(b));
  close(a);
  close(b);
  rename(b, 'three.txt');

  assign(t, 'three.txt');
  reset(t);
  n := 0;
  for i := 1 to 300 do begin
    read(t, c);
    if c = 'e' then n := n + 1
  end;
  writeln('The letter e: ', n);
  close(t);
  erase(a);
  erase(t)
end.
