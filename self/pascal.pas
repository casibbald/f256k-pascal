program Pascal;
{ The compiler for the K2, in the language that it compiles:  asks for a program on the card, and makes a .pgz of it, that starts from the K2's own list of files.
  make build/pascalc.pgz }
{$B-,R-}
uses
  Kinds, Outside, Scan, Names, Gen, Alone, Little, Rare, Tables, Arrays, Large, Words, Expr, Values, Terms, Logic, Typed,
  Wide, Whole, Headings, Calls, Own, Asm65, Classes, Func, Std, Stmt, Begins, Defines, Units, Decl;      { each only needs those before it, so no text waits for another one }

const
  sentences = 8;                                { in this block: a number, the words, 0;  a number ... }

var
  name, out, answer: string;
  e, c: byte;
  i, blocks: integer;
  at: word;
  quick: boolean;

procedure told(number: byte);
begin
  at := 0;
  repeat
    c := block_get(sentences, at);
    inc(at);
    if c = 0 then begin writeln('mistake ', number); exit end;
    if c = number then begin
      repeat
        c := block_get(sentences, at);
        inc(at);
        if c <> 0 then write(chr(c))
      until c = 0;
      writeln;
      exit
    end;
    repeat c := block_get(sentences, at); inc(at) until c = 0
  until false
end;

{ the line of the mistake, out of the text that is still there, and a sign below the place }
procedure shown(line: word; col: byte);
var n: word;
begin
  src_begin;
  n := 0;
  while (n < line) and (src_line(@lin[0]) <> 0) do inc(n);
  if (n <> line) or (col > 76) then exit;
  i := 0;
  while (lin[i] <> 0) and (i < 76) do begin write(chr(lin[i])); inc(i) end;
  writeln;
  for i := 1 to col do write(' ');
  writeln('^')
end;

begin
  writeln('Pascal for the K2, which makes programs that start from the card.');
  repeat
    writeln;
    write('Which program?  (only ENTER: none)  ');
    readln(name);
    if name = '' then break;
    if pos('.', name) = 0 then name := name + '.pas';
    folder := '';
    for i := 1 to length(name) do if name[i] = '/' then folder := copy(name, 1, i);
    out := copy(name, 1, pos('.', name) - 1) + '.pgz';
    if loaded(name) = 0 then begin writeln('It is not on the card, or longer than 64 KB.'); continue end;
    write('Small and quick, which takes about three times as long?  (y or n)  ');
    readln(answer);
    quick := (answer = 'y') or (answer = 'Y');
    if quick then tight_wanted := 2 else tight_wanted := 0;
    far_more := 39;
    e := compile_all(RT_CODE, 0, 0, 255);
    code_ends;
    if e <> 0 then begin
      write('Line ', mistake_line);
      if mistake_in <> 0 then begin
        write(', in line ', mistake_in, ' of ');
        for i := 1 to include_name[0] do write(chr(include_name[i]))
      end;
      write(': ');
      told(e);
      if mistake_in = 0 then shown(mistake_line, mistake_col);
      continue
    end;
    if bare <> 0 then begin                     { from $C000 on the K2's own kernel is in the way, so it cannot start that }
      if bare_base >= $c000 then out := copy(out, 1, pos('.', out)) + 'bin';
      alone_out(out);
      writeln(out, ': ', here - bare_base, ' bytes without the run-time, from ', bare_base, ' on.');
      if file_wrong <> 0 then writeln('The card did not take it: is there room, and is the name right?');
      continue
    end;
    program_out(out);
    if file_wrong <> 0 then writeln('The card did not take it: is there room, and is the name right?')
    else begin
      blocks := far_pic + (38 - far_low);
      for i := 40 to far_more do if not (i in [46, 51, 54, 55, 58]) then inc(blocks);
      writeln(out, ': ', here - RT_CODE, ' bytes, and blocks of 8 KB: ', blocks)
    end
  until false
end.
