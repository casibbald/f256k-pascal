unit Outside;
{ what the compiler needs from the machine: the text it reads, room for the code it makes, and tables, all in blocks of 8 KB that a program cannot see.
  Written by hand; the other units come from the C sources, by tools/c2pas.py }
{$B-,R-}
interface
uses Kinds;

function far_get(a: word): byte;                { the store of names, and behind it, from 16384 on, the words known from the beginning }
procedure far_put(a: word; b: byte);
function store_in(row: byte): word;
function words_in: word;
procedure words_out;
function src_line(line_to: pbyte): byte;
function src_include(name: pbyte): byte;
function src_unit(name: pbyte; p: psrc_place): byte;
procedure src_return(p: psrc_place);
procedure src_back;
procedure src_begin;
procedure code_put(at: word; b: byte);
function code_get(at: word): byte;
function text_to_real(letters: pbyte; r: pbyte): byte;
function piece_get(at: word): byte;              { the pieces of the run-time for programs without it: behind the words }
function note_get(at: word): byte;               { what is remembered from one time to the next: gen.c }
procedure note_put(at: word; b: byte);
function block_get(block: byte; at: word): byte;
procedure code_ends;                            { the last block goes to its file too }
procedure file_name(const name: string);
procedure file_new;                             { a file with that name, to be written;  one at a time }
procedure file_put(b: byte);
procedure file_done;
function loaded(const name: string): byte;       { the program's text;  0: it is not there }
procedure alone_out(const name: string);        { the same for a program without the run-time;  name ends with .pgz, or .bin for the plain bytes }
procedure program_out(const name: string);      { what was compiled and all that it needs, as the K2's own loader wants it }

var
  folder: string;                               { of the program.  Its units and include files are there too, and what is put aside meanwhile }
  file_wrong: byte;                             { not 0: the card did not take it }

implementation

const
  { The compiler's own code is in 16 to 31, in 37 and from 40 on, the run-time in 51, 54, 55 and 58, and files need 46 }
  text_in: array[0..7] of byte = (32, 33, 34, 35, 36, 45, 47, 48);
  store_at: array[0..2] of byte = (49, 50, 52);         { the names of units, and the words }
  near_out: array[0..4] of byte = (53, 56, 57, 59, 60);
  far_out = 61;                                 { the block that is being filled;  those that are full go to files }
var
  filling, end_n: byte;                         { which block that is, 0: none }
  waiting, failed: byte;
  text_end, text_pos, line_pos, main_pos, main_end: longint;
  text_more, line_more, main_more: byte;
  ends: array[0..15] of longint;
  { where the run-time has what follows.  It says so itself: the numbers RT_... are those of the run-time that programs are made for }
  its_open: word absolute $28f;                 { five jumps: open, read, write, close, delete }
  its_text: word absolute $291;                 { names, and what is read and written: 256 bytes }
  its_file: word absolute $293;                 { which file is meant, when several are open }

{ The block is seen at $8000 only for the one instruction.  Whatever lies there, the stack too, is not needed meanwhile }
function block_get(block: byte; at: word): byte;
var b: byte;
begin
  asm
    bra @go
@it: lda $8000
    bra @on
@go: ldy #at
    lda (bp),y
    sta @it+1
    iny
    lda (bp),y
    and #$1f
    ora #$80
    sta @it+2
    ldy #block
    lda (bp),y
    ldy $0c
    sta $0c
bra @it
@on: sty $0c
    ldy #b
    sta (bp),y
  end;
  Result := b
end;
procedure block_put(block: byte; at: word; b: byte);
begin
  asm
    bra @go
@it: sta $8000
    bra @on
@go: ldy #at
    lda (bp),y
    sta @it+1
    iny
    lda (bp),y
    and #$1f
    ora #$80
    sta @it+2
    ldy #b
    lda (bp),y
    tax
    ldy #block
    lda (bp),y
    ldy $0c
    sta $0c
    txa
bra @it
@on: sty $0c
  end
end;

function far_get(a: word): byte;
begin far_get := block_get(store_at[hi(a) shr 5], a) end;
procedure far_put(a: word; b: byte);
begin block_put(store_at[hi(a) shr 5], a, b) end;
function piece_get(at: word): byte;
begin piece_get := far_get(18688 + at) end;
function note_get(at: word): byte;
begin note_get := block_get(9 + byte(at shr 13), at) end;
procedure note_put(at: word; b: byte);
begin block_put(9 + byte(at shr 13), at, b) end;
function store_in(row: byte): word;
begin if row < 16 then store_in := 0 else store_in := 8192 end;
function words_in: word;
begin words_in := 16384 end;
procedure words_out;
begin end;

{ ---- files ----
  A Pascal file lies in memory as a whole while it is open, and there is no room for that here.  So this uses what the run-time itself uses.  That lies in a block
  which is seen at $2000 only while it is called.  This unit may stand at $2000 itself, so the call is made by a few instructions among the variables. }
const
  ask_open = 0; ask_read = 3; ask_write = 6; ask_close = 9; ask_delete = 12;
  steps: array[0..17] of byte = ($a8, $a5, $09, $48, $a9, 55, $85, $09, $98, $20, 0, 0, $a8, $68, $85, $09, $98, $60);
var
  caller: array[0..17] of byte;
function file_call(which: word; a: byte): byte;
var r: byte;
begin
  which := which + its_open;
  move(steps, caller, 18);
  caller[10] := lo(which);
  caller[11] := hi(which);
  asm
    ldy #a
    lda (bp),y
    jsr caller
    ldy #r
    sta (bp),y
    lda #0
    rol
    sta failed
  end;
  file_call := r
end;
procedure file_name(const name: string);
var i: integer;
begin for i := 0 to length(name) do mem[its_text + i] := ord(name[i]) end;
procedure file_new;
begin
  dropped := file_call(ask_open, 1);
  waiting := 0
end;
var held: array[1..240] of byte;
procedure file_out;
var i: integer;
begin
  for i := 1 to waiting do mem[its_text + i] := held[i];
  if (waiting <> 0) and (failed = 0) then dropped := file_call(ask_write, waiting);
  waiting := 0
end;
procedure file_put(b: byte);
begin
  inc(waiting);
  held[waiting] := b;
  if waiting = 240 then file_out
end;
procedure file_done;
begin
  file_out;
  dropped := file_call(ask_close, 0)
end;

{ ---- the text ---- }
function text_get(at: longint): byte;
begin text_get := block_get(text_in[integer(at div 8192)], word(at)) end;
procedure text_put(at: longint; b: byte);
begin block_put(text_in[integer(at div 8192)], word(at), b) end;
procedure text_ends(at: longint);
var n: byte;
begin
  text_end := at;
  n := 32 + integer((at - 1) div 8192);
  if n > text_high then text_high := n
end;
function src_line(line_to: pbyte): byte;
var n, c, block, part: byte; off: word;
begin
  line_pos := text_pos;
  line_more := text_more;
  if text_more = 0 then exit(0);
  part := integer(text_pos div 8192);
  off := word(text_pos) and 8191;
  block := text_in[part];
  n := 0;
  while true do begin
    c := block_get(block, off);
    if (c = 0) or (c = 26) then begin text_more := 0; break end;
    inc(off);
    if off = 8192 then begin off := 0; inc(part); block := text_in[part] end;
    if c = 10 then break;
    if (c <> 13) and (n <> 255) then begin
      line_to[n] := c;
      inc(n)
    end
  end;
  text_pos := longint(part) * 8192 + off;
  line_to[n] := 0;
  src_line := 1
end;
{ the file goes behind the text that is there;  0: it is not there, or too long }
function read_behind(const name: string): byte;
var at, most: longint; i, n: byte;
begin
  file_name(name);
  dropped := file_call(ask_open, 0);
  if failed <> 0 then exit(0);
  if unit_n <> 0 then most := longint(far_low - 32) * 8192 else most := 65536;
  at := text_end;
  while true do begin
    n := file_call(ask_read, 0);
    if (n = 0) or (failed <> 0) then break;
    for i := 1 to n do begin
      if at < 65536 then text_put(at, mem[its_text + i]);
      at := at + 1
    end
  end;
  dropped := file_call(ask_close, 0);
  if at + 1 > most then exit(0);
  text_put(at, 0);
  text_pos := text_end;
  text_ends(at + 1);
  text_more := 1;
  read_behind := 1
end;
function name_of(p: pbyte): string;
var i: integer;
begin
  Result := '';
  for i := 1 to p^ do Result := Result + chr(p[i])
end;
function src_include(name: pbyte): byte;
var at: longint; more: byte;
begin
  main_end := text_end;
  main_pos := text_pos;
  main_more := text_more;
  src_include := read_behind(folder + name_of(name))
end;
procedure src_back;
begin
  text_end := main_end;
  text_pos := main_pos;
  text_more := main_more
end;
function src_unit(name: pbyte; p: psrc_place): byte;
var before, line_at: longint; more: byte;
begin
  before := text_end;
  line_at := line_pos;
  more := line_more;
  if read_behind(folder + name_of(name)) = 0 then
    if read_behind('/Applications/Programming/Pascal/Units/' + name_of(name)) = 0 then exit(0);
  ends[end_n] := before;
  inc(end_n);
  p^.at := word(line_at);
  p^.block := integer(line_at div 65536);
  p^.more := more;
  src_unit := 1
end;
procedure src_return(p: psrc_place);
begin
  dec(end_n);
  text_end := ends[end_n];
  text_pos := longint(p^.at) + longint(p^.block) * 65536;
  text_more := p^.more
end;
var program_end: longint;
procedure empty_block;
var i: integer;
begin for i := 0 to 8191 do block_put(far_out, i, 0) end;
procedure src_begin;
begin
  text_pos := 0;
  text_more := 1;
  text_high := 32;
  text_end := program_end;
  end_n := 0;
  if filling <> 0 then empty_block;
  filling := 0
end;
function loaded(const name: string): byte;
begin
  text_end := 0;
  text_high := 32;
  unit_n := 0;
  loaded := read_behind(name);
  program_end := text_end
end;

{ ---- the code ---- }
procedure its_name(block: byte);                { the name of what is put aside: far16.bin }
var name: string[3];
begin
  str(block, name);
  file_name(folder + 'far' + name + '.bin')
end;
procedure put_away;
var i: integer;
begin
  its_name(filling);
  file_new;
  for i := 0 to 8191 do file_put(block_get(far_out, i));
  file_done;
  empty_block
end;
procedure code_ends;
begin
  if filling <> 0 then put_away;
  filling := 0
end;
function block_for(at: word): byte;
begin
  if (far_now <> 0) and (at >= 40960) then begin
    if filling <> far_now then begin
      if filling <> 0 then put_away;
      filling := far_now
    end;
    block_for := far_out
  end else block_for := near_out[hi(at) shr 5 - 1]
end;
procedure code_put(at: word; b: byte);
begin at := at - code_shift; block_put(block_for(at), at, b) end;
function code_get(at: word): byte;
begin at := at - code_shift; code_get := block_get(block_for(at), at) end;

function text_to_real(letters: pbyte; r: pbyte): byte;
var s: string; v: real; i, code: integer; from: pbyte;
begin
  s := name_of(letters);
  val(s, v, code);
  if code <> 0 then exit(0);
  from := pbyte(@v);
  for i := 0 to 5 do r[i] := from[i];
  text_to_real := 1
end;

procedure words_there;                          { the table lies in a file beside the compiler }
var at: word; i, n: byte;
begin
  file_name('words.bin');
  dropped := file_call(ask_open, 0);          { (in pascal.pgz it is there already) }
  at := 0;
  while failed = 0 do begin
    n := file_call(ask_read, 0);
    if n = 0 then break;
    for i := 1 to n do begin far_put(16384 + at, mem[its_text + i]); at := at + 1 end
  end;
  if at <> 0 then dropped := file_call(ask_close, 0)
end;

{ ---- a program for the card ----
  Z;  of each piece where it goes and how long it is, three bytes each, and then the piece;  at the end where to begin, and 0.

  Other files are read while that one is open: what was put aside, and what goes with the program.  For stars.pas that stands in stars.with, a file and where it goes in
  each line:  "40 music.bin" is the block 40, from its beginning on.  "run run.bin" is another run-time than the one that is here. }
var
  ours, theirs: byte;                           { the numbers of the two files }
  chunk: array[1..240] of byte;
  used, have: byte;
  run_name: string[64];
  goes_n: byte;
  goes_to: array[0..7] of byte;
  goes: array[0..7] of string[64];

procedure mean(which: byte);
begin block_put(55, its_file, which) end;
procedure other_open;                           { the one whose name was given }
begin
  dropped := file_call(ask_open, 0);
  file_wrong := file_wrong or failed;
  theirs := block_get(55, its_file);
  have := 0;
  used := 0;
  mean(ours)
end;
procedure other_read;
var i: integer;
begin
  mean(theirs);
  have := file_call(ask_read, 0);
  if failed <> 0 then have := 0;
  for i := 1 to have do chunk[i] := mem[its_text + i];
  used := 0;
  mean(ours)
end;
function other_byte: byte;
begin
  if used = have then other_read;
  if have = 0 then begin file_wrong := 1; exit(0) end;
  inc(used);
  other_byte := chunk[used]
end;
procedure other_close;
begin
  mean(theirs);
  dropped := file_call(ask_close, 0);
  mean(ours)
end;
procedure what_goes_with(const name: string);   { before the program's file is there }
var s, w: string; i, k: integer;
begin
  run_name := '';
  goes_n := 0;
  file_name(name);
  ours := block_get(55, its_file);
  dropped := file_call(ask_open, 0);
  if failed <> 0 then exit;
  theirs := block_get(55, its_file);
  other_read;
  other_close;
  s := '';
  for i := 1 to have do if chunk[i] <> 13 then s := s + chr(chunk[i]);
  s := s + #10;
  while pos(#10, s) <> 0 do begin
    w := copy(s, 1, pos(#10, s) - 1);
    delete(s, 1, length(w) + 1);
    i := pos(' ', w);
    if i = 0 then continue;
    if copy(w, 1, i - 1) = 'run' then run_name := folder + copy(w, i + 1, 64)
    else if goes_n < 8 then begin
      goes[goes_n] := folder + copy(w, i + 1, 64);
      val(copy(w, 1, i - 1), k, i);
      goes_to[goes_n] := k;
      if i <> 0 then file_wrong := 1;
      inc(goes_n)
    end
  end
end;

procedure three(w: word; high: byte);
begin file_put(lo(w)); file_put(hi(w)); file_put(high) end;
procedure piece(block: byte; at, long: word);   { at: where it begins in the block }
begin
  three(word(block and 7) shl 13 or at, block shr 3);
  three(long, 0)
end;
procedure out_of(block: byte; at, last: word);
var b: byte; i: word;
begin
  at := at and 8191;
  last := last - 8192;                          { (it is seen at $2000) }
  piece(block, at, last - at);
  while at <> last do begin
    if run_name <> '' then b := other_byte else b := block_get(block, at);
    i := at - (RT_FOLDER - 8192);
    if (block = RT_FARS) and (i < 66) then b := ord(folder[i]);         { where it looks for its files: beside itself }
    file_put(b);
    inc(at)
  end
end;
procedure all_of_it(const name: string; block: byte);           { a file that goes into a block, and those behind it }
var long: word;
begin
  file_name(name);
  other_open;
  long := 0;
  repeat other_read; long := long + have until have = 0;
  other_close;
  piece(block, 0, long);
  file_name(name);
  other_open;
  while long <> 0 do begin file_put(other_byte); dec(long) end;
  other_close
end;
{ one that has no run-time: its bytes, the vectors, and where it begins.  machines/f256k2/tools/pack_self.py does the same }
procedure alone_out(const name: string);
var a: word; i: byte;
begin
  file_name(name);
  file_new;
  file_wrong := failed;
  if failed <> 0 then exit;
  if pos('.bin', name) = 0 then begin
    file_put(ord('Z'));
    three(bare_base, 0);
    three(here - bare_base, 0)
  end;
  a := bare_base;
  while a <> here do begin file_put(code_get(a)); inc(a) end;
  if pos('.bin', name) = 0 then begin
    if bare_vectors <> 0 then begin
      three($fffa, 0);
      three(6, 0);
      for i := 0 to 2 do begin file_put(lo(bare_vector[i])); file_put(hi(bare_vector[i])) end
    end;
    three(bare_base, 0);
    three(0, 0)
  end;
  file_done;
  file_wrong := file_wrong or failed
end;
procedure program_out(const name: string);
var
  a: word;
  i, b: byte;
  head: array[0..15] of byte;
begin
  head[0] := lo(code_main);  head[1] := hi(code_main);          { as core.s has them, from $0280 on }
  head[2] := lo(here);       head[3] := hi(here);
  head[4] := lo(data_top);   head[5] := hi(data_top);
  head[6] := 0;              if far_mode <> 0 then head[7] := $a0 else head[7] := $c0;
  for i := 8 to 12 do head[i] := 0;
  head[13] := far_low;       head[14] := far_pic;
  file_wrong := 0;
  what_goes_with(copy(name, 1, length(name) - 3) + 'with');
  file_name(name);
  file_new;
  file_wrong := file_wrong or failed;
  if failed <> 0 then exit;
  ours := block_get(55, its_file);
  file_put(ord('Z'));
  three($280, 0);
  three(RT_LOW_END - $280, 0);
  if run_name <> '' then begin file_name(run_name); other_open end;
  for a := $280 to RT_LOW_END - 1 do begin
    if run_name <> '' then b := other_byte else b := mem[a];
    if a < $28f then b := head[a - $280];
    file_put(b)
  end;
  out_of(RT_FARS, $2000, RT_FAR_END);
  out_of(RT_G_BLOCK, $3000, RT_GFX_END);
  out_of(RT_L_BLOCK, $3700, RT_LONG_END);
  out_of(RT_H_BLOCK, $2000, RT_HEAP_END);
  if run_name <> '' then other_close;
  piece(11, 0, here - RT_CODE);
  a := RT_CODE;
  while a <> here do begin file_put(code_get(a)); inc(a) end;
  for b := 16 to 63 do begin
    if b < 32 then begin if b - 16 >= far_pic then continue end
    else if b < 39 then begin if (b < far_low) or (b = 38) then continue end
    else if (b > far_more) or (b = 39) or (b = 46) or (b = 51) or (b = 54) or (b = 55) or (b = 58) then continue;
    piece(b, 0, 8192);
    its_name(b);
    other_open;
    for a := 1 to 8192 do file_put(other_byte);
    other_close;
    its_name(b);
    dropped := file_call(ask_delete, 0)
  end;
  if goes_n <> 0 then for i := 0 to goes_n - 1 do all_of_it(goes[i], goes_to[i]);
  three(RT_BOOT, 0);
  three(0, 0);
  file_done;
  file_wrong := file_wrong or failed
end;
begin
  folder := '';
  words_there
end.
