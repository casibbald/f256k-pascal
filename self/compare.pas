program Compare;
{ The compiler in its own language, for tests/test_self.py: what pascal.pas is for people.  It reads in.pas and writes out.bin: what was wrong, or the program.
  When the first line it is given is "tight", it takes more time for smaller code }
{$B-,R-}
uses
  Kinds, Outside, Scan, Names, Gen, Alone, Little, Rare, Tables, Arrays, Large, Words, Expr, Values, Terms, Logic, Typed,
  Wide, Whole, Headings, Calls, Own, Asm65, Classes, Func, Std, Stmt, Begins, Defines, Units, Decl;      { each only needs those before it, so no text waits for another one }
var
  e: byte;
  a: word;
  wish: string;

procedure putw(w: word);
begin file_put(lo(w)); file_put(hi(w)) end;

begin
  if loaded('in.pas') = 0 then begin writeln('no in.pas'); halt end;
  far_more := 39;                               { a program so large that it needs them may have all blocks }
  readln(wish);
  if wish = 'tight' then tight_wanted := 2;
  e := compile_all(RT_CODE, 0, 0, 255);
  code_ends;
  file_name('out.bin');
  file_new;
  file_put(e); putw(error_line); putw(mistake_line); file_put(mistake_col); putw(mistake_in);
  putw(code_main); putw(here - code_shift); putw(data_top); file_put(far_mode); file_put(far_low); file_put(far_pic);
  if e = 0 then begin
    a := RT_CODE + code_shift;
    while a <> here do begin file_put(code_get(a)); a := a + 1 end
  end;
  file_done;
  if e = 0 then writeln('ok, ', here - RT_CODE, ' bytes')
  else begin
    write('mistake ', e, ' in line ', mistake_line);
    if mistake_in <> 0 then write(', and there line ', mistake_in);
    write(', last file: ');
    for a := 1 to include_name[0] do write(chr(include_name[a]));
    writeln
  end
end.
