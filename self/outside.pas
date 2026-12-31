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
function block_get(block: byte; at: word): byte;
procedure code_ends;                            { the last block goes to its file too }
procedure file_name(const name: string);
procedure file_new;                             { a file with that name, to be written;  one at a time }
procedure file_put(b: byte);
procedure file_done;
function loaded: byte;                          { the program's text;  0: it is not there }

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
  steps: array[0..17] of byte = ($a8, $a5, $09, $48, $a9, RT_FARS, $85, $09, $98, $20, 0, 0, $a8, $68, $85, $09, $98, $60);
var
  caller: array[0..17] of byte;
function file_call(which: word; a: byte): byte;
var r: byte;
begin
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
begin for i := 0 to length(name) do mem[RT_STRBUF + i] := ord(name[i]) end;
procedure file_new;
begin
  dropped := file_call(RT_P_FOPEN, 1);
  waiting := 0
end;
procedure file_out;
begin
  if (waiting <> 0) and (failed = 0) then dropped := file_call(RT_P_FWRITE, waiting);
  waiting := 0
end;
procedure file_put(b: byte);
begin
  inc(waiting);
  mem[RT_STRBUF + waiting] := b;
  if waiting = 240 then file_out
end;
procedure file_done;
begin
  file_out;
  dropped := file_call(RT_P_FCLOSE, 0)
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
  dropped := file_call(RT_P_FOPEN, 0);
  if failed <> 0 then exit(0);
  if unit_n <> 0 then most := longint(far_low - 32) * 8192 else most := 65536;
  at := text_end;
  while true do begin
    n := file_call(RT_P_FREAD, 0);
    if (n = 0) or (failed <> 0) then break;
    for i := 1 to n do begin
      if at < 65536 then text_put(at, mem[RT_STRBUF + i]);
      at := at + 1
    end
  end;
  dropped := file_call(RT_P_FCLOSE, 0);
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
  src_include := read_behind(name_of(name))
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
  if read_behind(name_of(name)) = 0 then exit(0);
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
function loaded: byte;
begin
  text_end := 0;
  text_high := 32;
  unit_n := 0;
  loaded := read_behind('in.pas');
  program_end := text_end
end;

{ ---- the code ---- }
procedure put_away;                             { into a file of its own: far16.bin }
var i: integer; name: string[12];
begin
  str(filling, name);
  file_name('far' + name + '.bin');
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
begin block_put(block_for(at), at, b) end;
function code_get(at: word): byte;
begin code_get := block_get(block_for(at), at) end;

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
  dropped := file_call(RT_P_FOPEN, 0);
  at := 0;
  while failed = 0 do begin
    n := file_call(RT_P_FREAD, 0);
    if n = 0 then break;
    for i := 1 to n do begin far_put(16384 + at, mem[RT_STRBUF + i]); at := at + 1 end
  end;
  dropped := file_call(RT_P_FCLOSE, 0)
end;
begin
  words_there
end.
