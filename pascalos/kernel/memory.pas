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

implementation
var
  next: array[0..255] of byte;          { the block that is free behind this one, 0: none }
  low, high: byte;                      { the first free ones }
  core: byte absolute $D6A7;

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
  if from or into > 63 then begin copy_far(0, 0, from, into, $2000); exit end;  { the windows do not reach those.  11 ms }
  control := $91;
  poke($000C, from);
  poke($000D, into);
  control := 1;
  asm
    ldx #0
@byte:
    lda $8000,x
    sta $A000,x
    lda $8100,x
    sta $A100,x
    lda $8200,x
    sta $A200,x
    lda $8300,x
    sta $A300,x
    lda $8400,x
    sta $A400,x
    lda $8500,x
    sta $A500,x
    lda $8600,x
    sta $A600,x
    lda $8700,x
    sta $A700,x
    lda $8800,x
    sta $A800,x
    lda $8900,x
    sta $A900,x
    lda $8A00,x
    sta $AA00,x
    lda $8B00,x
    sta $AB00,x
    lda $8C00,x
    sta $AC00,x
    lda $8D00,x
    sta $AD00,x
    lda $8E00,x
    sta $AE00,x
    lda $8F00,x
    sta $AF00,x
    lda $9000,x
    sta $B000,x
    lda $9100,x
    sta $B100,x
    lda $9200,x
    sta $B200,x
    lda $9300,x
    sta $B300,x
    lda $9400,x
    sta $B400,x
    lda $9500,x
    sta $B500,x
    lda $9600,x
    sta $B600,x
    lda $9700,x
    sta $B700,x
    lda $9800,x
    sta $B800,x
    lda $9900,x
    sta $B900,x
    lda $9A00,x
    sta $BA00,x
    lda $9B00,x
    sta $BB00,x
    lda $9C00,x
    sta $BC00,x
    lda $9D00,x
    sta $BD00,x
    lda $9E00,x
    sta $BE00,x
    lda $9F00,x
    sta $BF00,x
    inx
    beq @done
    jmp @byte
@done:
  end
end;
{ By the processor.  Neither the one nor the other may cross the end of a block.
  With Core2x: its long addresses, of 24 bits, reach all memory while bit 3 of $0000 is set.  With the first core they stay within 64 KB, and there are only 64
  blocks:  so they are seen in two windows }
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
  pokew($80, from and $1FFF + word(from_block) shl 13);
  poke($82, from_block shr 3);
  pokew($83, into and $1FFF + word(into_block) shl 13);
  poke($85, into_block shr 3);
  pokew($86, count);
  asm
    lda $0000
    ora #8
    sta $0000
    ldy #0
    ldx $87
    beq @rest
@page:
    db $B7, $80                         { lda [$80],y }
    db $97, $83                         { sta [$83],y }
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
    db $B7, $80
    db $97, $83
    iny
    dex
    bne @byte
@done:
    lda $0000
    and #$F7
    sta $0000
  end
end;
function least(a, b: word): word;
begin if a < b then least := a else least := b end;
procedure exchange(n: byte; at: word; block: byte; offset, count: word; to_program: boolean);
var k: word; his: byte;
begin
  while count <> 0 do begin
    k := least(count, least($2000 - at and $1FFF, $2000 - offset));
    his := blocks[n * 8 + at shr 13];
    if to_program then copy_far(offset, at, block, his, k) else copy_far(at, offset, his, block, k);
    at := at + k;
    offset := offset + k;
    if offset = $2000 then begin offset := 0; inc(block) end;
    count := count - k
  end
end;
procedure into_block(from: word; block: byte; offset, count: word);
var k: word;
begin
  while count <> 0 do begin
    k := least(count, least($2000 - from and $1FFF, $2000 - offset));
    copy_far(from, offset, from shr 13, block, k);
    from := from + k;
    offset := offset + k;
    count := count - k
  end
end;
procedure from_program(n: byte; at, into, count: word);
begin exchange(n, at, into shr 13, into and $1FFF, count, false) end;
procedure to_program(n: byte; at, from, count: word);
begin exchange(n, at, from shr 13, from and $1FFF, count, true) end;

procedure give_back(block: byte);
begin
  if block < 64 then begin next[block] := low; low := block end
  else begin next[block] := high; high := block end;
  inc(free_n)
end;
function taken(wanted: boolean): byte;
var b: byte;
begin
  if wanted or (high = 0) then begin b := low; if b <> 0 then low := next[b] end
  else begin b := high; high := next[b] end;
  if b <> 0 then dec(free_n);
  taken := b
end;
function enough(count: byte): boolean;
var i, k: byte;
begin
  enough := true;
  for i := 0 to 7 do fresh[i] := 0;
  for i := 0 to count - 1 do begin
    fresh[i] := taken(i = 0);
    if fresh[i] = 0 then begin
      for k := 0 to i do if fresh[k] <> 0 then give_back(fresh[k]);
      enough := false;
      exit
    end
  end
end;
procedure empty(n: byte);
var i: byte;
begin
  for i := n * 8 to n * 8 + 7 do if blocks[i] <> 0 then begin
    give_back(blocks[i]);
    blocks[i] := 0
  end;
  if mapped = n then mapped := 255
end;
procedure map(n: byte);
var i, b: byte; q: word;
begin
  q := 0;
  for i := 7 downto 0 do begin
    b := fresh[i];
    blocks[n * 8 + i] := b;
    if b = 0 then b := fresh[0];        { where it has nothing it sees its own first block: what it spoils there is its own }
    maps[n * 8 + i] := b and 63;
    if i = 7 then b := 0;               { (the door's place) }
    q := q shl 2 or b shr 6
  end;
  quarters[n] := lo(q);
  quarters2[n] := hi(q);
  if mapped = n then mapped := 255
end;
procedure memory_begins;
var i: word;
begin
{$IFDEF TOLD}                            { for the tests: screen.pas keeps there what was written }
  for i := 55 downto image_end do give_back(i);
{$ELSE}
  for i := 63 downto image_end do give_back(i);
{$ENDIF}
  for i := 40 downto 10 do give_back(i);                { 8 and 9 belong to the FAT32 library: card.pas }
  if core > 127 then for i := 255 downto 64 do give_back(i)
end;
end.
