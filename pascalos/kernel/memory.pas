unit Memory;
{ Blocks of 8 KB: given out, taken back, seen, copied }
{$R-}
interface
uses Shared;
const window = $A000;                   { here the kernel sees a block of somebody else's, if it is one of the first 64 }
var
  blocks: array[0..127] of byte;        { eight for each program: the numbers of its blocks, 0: none at this place }
  fresh: array[0..7] of byte;           { those for a program that is being made }
  free_n: word;
  pure: byte;                           { for enough: so many, behind the first, will be shared and need not be found }
  users: array[0..255] of byte;         { of a block with code: so many programs more than one have it }
procedure memory_begins;
procedure look_at(block: byte);
function taken(wanted: boolean): byte;  { a block, 0: there is none.  wanted: it must be one of the first 64 }
procedure give_back(block: byte);
function enough(count: byte): boolean;  { that many go into fresh, or none }
procedure empty(n: byte);               { all that a program has }
procedure map(n: byte);                 { fresh is what it has now }
procedure copy_block(from, into: byte);
{ count bytes between the memory of a program and a block, or what lies in the kernel's memory }
procedure exchange(n: byte; at: word; block: byte; offset, count: word; to_program: boolean);
procedure into_block(from: word; block: byte; offset, count: word);     { from the kernel's memory }
procedure from_program(n: byte; at, into, count: word);
procedure to_program(n: byte; at, from, count: word);
function block_of(n: byte; at: word): byte;             { where the program has this address }
{ a program of the kernel before this one may use all of the first 64 blocks that nobody has }
procedure claim;
function claimed(block: byte): boolean;
procedure unclaim;

implementation
var
  next: array[0..255] of byte;          { the block that is free behind this one, 0: none }
  low, high: byte;                      { the first free ones }
  theirs: byte;                         { and the first claimed one }
  core: byte absolute $D6A7;
  m_i, m_k: byte; m_q: word;            { of the procedures below.  Of their own they would cost much more code }

procedure look_at(block: byte);
begin
  control := $91;                       { table 1 is in use, and is the one that can be changed }
  poke($000D, block);
  control := 1
end;
{ If they are among the first 64, both are seen in windows, and the processor copies: 9 cycles for a byte, so 6 ms with Core2x and 12 with the first core.
  Not by the DMA.  A real K2 (not the emulator) put two wrong bytes into most blocks, 1 KB behind their beginning: seen on 1 January 2027 with one that was asked
  all the time whether it is done.  And it works only between two pictures, so it is not faster }
procedure copy_far(from, into: word; from_block, into_block: byte; count: word); forward;
procedure copy_block(from, into: byte);
begin
  if from or into > 63 then begin copy_far(0, 0, from, into, $2000); exit end;  { the windows do not reach those.  5 ms }
  control := $91;
  poke($000C, from);
  poke($000D, into);
  control := 1;
  asm
    jsr @there
    bra @back
@there:
    jmp (copy_at)
@back:
  end
end;
{ By the processor.  Neither the one nor the other may cross the end of a block.
  With Core2x: see door.pas.  The first core's long addresses stay within 64 KB, and there are only 64 blocks:  so they are seen in two windows }
procedure copy_near(from, into: word; from_block, into_block: byte; count: word);
begin
  control := $91;
  poke($000C, from_block);
  poke($000D, into_block);
  control := 1;
  pokew($80, $8000 + from and $1FFF);
  pokew($83, $A000 + into and $1FFF);
  pokew($86, count);
  asm
    ldy #0
    ldx $87
    beq @rest
@page:
    lda ($80),y
    sta ($83),y
    iny
    bne @page
    inc $81
    inc $84
    dex
    bne @page
@rest:
    ldx $86
    beq @done
@byte:
    lda ($80),y
    sta ($83),y
    iny
    dex
    bne @byte
@done:
  end
end;
procedure copy_far(from, into: word; from_block, into_block: byte; count: word);
begin
  if core < 128 then begin copy_near(from, into, from_block, into_block, count); exit end;
  if count = 0 then exit;
  move_from := from and $1FFF + word(from_block) shl 13;
  move_from_bank := from_block shr 3;
  move_into := into and $1FFF + word(into_block) shl 13;
  move_into_bank := into_block shr 3;
  move_count := count;
  asm
    jsr @there
    bra @back
@there:
    jmp (move_at)
@back:
  end
end;
function least(a, b: word): word;
begin if a < b then least := a else least := b end;
function block_of(n: byte; at: word): byte;
begin
  if his[n] = 0 then exit(blocks[n * 8 + at shr 13]);
  control := $B1;
  block_of := peek(8 + at shr 13);
  control := 1
end;
var e_k: word; e_b: byte;                { of these two.  Of their own they would cost much more code }
procedure exchange(n: byte; at: word; block: byte; offset, count: word; to_program: boolean);
begin
  while count <> 0 do begin
    e_k := least(count, least($2000 - at and $1FFF, $2000 - offset));
    e_b := block_of(n, at);
    if his[n] <> 0 then begin           { (it may have put a block of the flash there: only the windows show those) }
      if to_program then copy_near(offset, at, block, e_b, e_k) else copy_near(at, offset, e_b, block, e_k)
    end else if to_program then copy_far(offset, at, block, e_b, e_k) else copy_far(at, offset, e_b, block, e_k);
    at := at + e_k;
    offset := offset + e_k;
    if offset = $2000 then begin offset := 0; inc(block) end;
    count := count - e_k
  end
end;
function own(at: word): byte;           { the block in which the kernel has this address }
var slot: byte;
begin
  slot := at shr 13;
  if slot = 0 then own := home else if slot = 7 then own := 7 else own := code_at - 1 + slot
end;
procedure into_block(from: word; block: byte; offset, count: word);
begin
  while count <> 0 do begin
    e_k := least(count, least($2000 - from and $1FFF, $2000 - offset));
    copy_far(from, offset, own(from), block, e_k);
    from := from + e_k;
    offset := offset + e_k;
    count := count - e_k
  end
end;
procedure from_program(n: byte; at, into, count: word);
begin exchange(n, at, own(into), into and $1FFF, count, false) end;
procedure to_program(n: byte; at, from, count: word);
begin exchange(n, at, own(from), from and $1FFF, count, true) end;

procedure give_back(block: byte);
begin
  if users[block] <> 0 then begin dec(users[block]); exit end;
  if block < 64 then begin next[block] := low; low := block end
  else begin next[block] := high; high := block end;
  inc(free_n)
end;
var take_b: byte;
function taken(wanted: boolean): byte;
begin
  if wanted or (high = 0) then begin take_b := low; if take_b <> 0 then low := next[take_b] end
  else begin take_b := high; high := next[take_b] end;
  if take_b <> 0 then dec(free_n);
  taken := take_b
end;
function enough(count: byte): boolean;
begin
  enough := true;
  for m_i := 0 to 7 do fresh[m_i] := 0;
  for m_i := 0 to count - 1 do if (m_i = 0) or (m_i > pure) then begin
    fresh[m_i] := taken(m_i = 0);
    if fresh[m_i] = 0 then begin
      for m_k := 0 to m_i do if fresh[m_k] <> 0 then give_back(fresh[m_k]);
      enough := false;
      exit
    end
  end
end;
procedure empty(n: byte);
begin
  for m_i := n * 8 to n * 8 + 7 do if blocks[m_i] <> 0 then begin
    give_back(blocks[m_i]);
    blocks[m_i] := 0
  end;
  if mapped = n then mapped := 255
end;
procedure map(n: byte);
begin
  m_q := 0;
  for m_i := 7 downto 0 do begin
    m_k := fresh[m_i];
    blocks[n * 8 + m_i] := m_k;
    if m_k = 0 then m_k := fresh[0];        { where it has nothing it sees its own first block: what it spoils there is its own }
    maps[n * 8 + m_i] := m_k and 63;
    if m_i = 7 then m_k := 0;               { (the door's place) }
    m_q := m_q shl 2 or m_k shr 6
  end;
  quarters[n] := lo(m_q);
  quarters2[n] := hi(m_q);
  if mapped = n then mapped := 255
end;
var clai_b: byte;
procedure claim;
begin
  theirs := low;
  low := 0;
  clai_b := theirs;
  while clai_b <> 0 do begin dec(free_n); clai_b := next[clai_b] end
end;
function claimed(block: byte): boolean;
begin
  claimed := true;
  clai_b := theirs;
  while clai_b <> 0 do begin if clai_b = block then exit; clai_b := next[clai_b] end;
  claimed := block = 0                  { (0 cannot be in such a list, and nobody else gets it) }
end;
var uncl_b: byte;
procedure unclaim;                      { behind those that are free by now, so that the lowest ones are last again }
begin
  uncl_b := theirs;
  while uncl_b <> 0 do begin inc(free_n); uncl_b := next[uncl_b] end;
  if low = 0 then low := theirs
  else begin
    uncl_b := low;
    while next[uncl_b] <> 0 do uncl_b := next[uncl_b];
    next[uncl_b] := theirs
  end;
  theirs := 0
end;
var memo_i: word;
procedure memory_begins;
begin
  { What is given back last is taken first.  So first those that programs of the kernel before this one want: theirs is what nobody else has.  Forge, its programs
    and the Editor use 0 to 5, 8 to 39, 51 to 55, 62 and 63.  Idle, init and desk fit into 47 and 56 to 61.  (Pascal within the Editor uses nearly all
    blocks: it has to wait until the kernel's code lies in the cartridge) }
  for memo_i := 1 to 5 do give_back(memo_i);
  for memo_i := code_at - 1 downto 8 do give_back(memo_i);
{$IFNDEF TOLD}                           { for the tests: screen.pas keeps from 56 on what was written }
  give_back(63);
  give_back(62);
{$ENDIF}
  for memo_i := 55 downto 51 do if memo_i >= image_end then give_back(memo_i);
{$IFNDEF TOLD}
  for memo_i := 61 downto 56 do if memo_i >= image_end then give_back(memo_i);
{$ENDIF}
  for memo_i := 50 downto image_end do give_back(memo_i);
  give_back(door_waits);
  if core > 127 then for memo_i := 255 downto 64 do give_back(memo_i)
end;
end.
