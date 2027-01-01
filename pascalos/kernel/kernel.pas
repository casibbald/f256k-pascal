{$BARE}
{$CODE $E000,$F7FF}             { all of it in one block, which every table of memory shows at the same place }
{$DATA $F800,$FEFF}             { its variables too, so that they are there whoever runs }
{$STACK $0400,$0FFF}            { and its stack in its own memory }
{$R-}
program Kernel;
{ PascalOS, step 1: several programs take turns, where they agree and when the clock says so.

  Programs run with table 0, the only one that reaches all 2 MB;  it is written anew at each change.  The kernel has table 1, which never changes but for the window.
  What a program had lies on its own stack while another one runs.  There are two kinds:
    it called:            $0001, the flags, and where it goes on.  A call may change A, X, Y and the unit that multiplies, so nobody has to keep them
    the clock broke in:   all of that, for it did not expect anything
  The kernel itself is never interrupted. }

const
  most = 8;                             { programs }
  turn = 2;                             { so many pictures long a turn is, at most }
  free = 0;                             { state }
  ready = 1;
  window = $A000;                       { here the kernel sees a block of somebody else's }
  { calls }
  c_yield = 0; c_getpid = 1; c_ticks = 2;

var
  state: array[0..7] of byte;
  saved: array[0..7] of byte;           { its stack pointer }
  maps: array[0..63] of byte;           { eight for each: its blocks, from 0 on.  The last one is never used: there the kernel lies }
  broken: array[0..7] of byte;          { 1: the clock broke in }
  result_a: array[0..7] of byte;        { what its call gives back: A }
  result_x: array[0..7] of byte;        { and X }
  quarters: array[0..7] of byte;        { and the upper two bits of the numbers of the first four, }
  quarters2: array[0..7] of byte;       { and of the others }
  current, many, left: byte;
  caller: byte;                         { who has called, }
  reply: word;                          { and what he gets }
  mapped: byte;                         { whose memory table 0 shows }
  call_a, call_x, call_y: byte;         { what the program had in A, X and Y }
  ticks: word;
  out_at: word;

  given: array[0..15] of byte absolute $FF10;   { from tools/make_os.py: how many programs, and the first block of each.  + 128: it belongs into the upper memory }
  door: array[0..2] of byte absolute $FF00;
  vectors: array[0..2] of word absolute $FFFA;
  control: byte absolute $0000;
  masked: array[0..3] of byte absolute $D66C;
  pending: array[0..3] of byte absolute $D660;
  timer0: byte absolute $D650;
  core: byte absolute $D6A7;
  dma: array[0..15] of byte absolute $DF00;

procedure page_0; begin poke($0001, 0) end;
procedure clear;                        { the screen }
var i: word;
begin
  poke($0001, 2);
  for i := $C000 to $D2BF do poke(i, 32);
  poke($0001, 0)
end;

{ ---- memory ---- }
procedure look_at(block: byte);         { it can be seen in the window }
begin
  control := $91;                       { table 1 is in use, and is the one that can be changed }
  poke($000D, block);
  control := 1
end;
procedure block_address(at: integer; block: word);
begin
  dma[at] := 0;
  dma[at + 1] := lo(block shl 5);
  dma[at + 2] := lo(block shr 3)
end;
procedure copy_block(from, into: word);         { by the DMA, which reaches everything }
begin
  dma[0] := 1;
  block_address(4, from);
  block_address(8, into);
  dma[12] := 0;
  dma[13] := $20;
  dma[14] := 0;
  dma[0] := $81;
  while peek($DF01) and $80 <> 0 do;
  dma[0] := 0
end;

{ ---- programs ---- }
procedure schedule;                     { who is next }
begin
  repeat
    inc(current);
    if current = many then current := 0
  until state[current] <> free;
  left := turn
end;
procedure called;                       { call_a says what is wanted }
begin
  case call_a of
    c_yield: schedule;
    c_getpid: reply := current;
    c_ticks: reply := ticks
  end
end;
procedure start(n, block: byte; up: boolean);   { a program whose code lies in the block behind the given one begins at $2000 }
var i: integer; at: word;
begin
  for i := 0 to 7 do maps[n * 8 + i] := block + 3;
  for i := 0 to 2 do maps[n * 8 + i] := block + i;
  if up then begin                      { all but its first block go behind the first 512 KB }
    for i := 1 to 3 do copy_block(block + i, 64 + 4 * word(n) + i);
    for i := 1 to 7 do maps[n * 8 + i] := 4 * n + 3;
    for i := 1 to 2 do maps[n * 8 + i] := 4 * n + i;
    quarters[n] := $54;
    quarters2[n] := $15              { (the kernel's place is never in there) }
  end;
  look_at(block);                       { as if it had called, just before its first instruction }
  at := window + $1FC;
  poke(at, 0);
  poke(at + 1, $30);
  pokew(at + 2, $1FFF);
  saved[n] := $FB;
  state[n] := ready
end;

{ ---- the way in and out.  All the assembly there is ---- }
procedure doors;
begin
  asm
    lda #<@clock
    sta vectors + 4
    lda #>@clock
    sta vectors + 5
    lda #<@none
    sta vectors
    lda #>@none
    sta vectors + 1
    lda #$4C                            { $FF00: jmp @call }
    sta door
    lda #<@call
    sta door + 1
    lda #>@call
    sta door + 2
    lda #<@out
    sta out_at
    lda #>@out
    sta out_at + 1
    jmp @done

@none: rti

@clock:                                 { ---- a picture is done ---- }
    pha
    phx
    phy
    lda $0001
    pha
    stz $0001
    lda #1
    sta pending
    inc ticks
    bne @a
    inc ticks + 1
@a:
{$IFNDEF AGREED}
    dec left
    beq @over
{$ENDIF}
@back:
    pla
    sta $0001
    ply
    plx
    pla
    rti

@over:                                  { its turn is over }
    lda $DE00                           { what the program was multiplying or dividing }
    pha
    lda $DE01
    pha
    lda $DE02
    pha
    lda $DE03
    pha
    lda $DE04
    pha
    lda $DE05
    pha
    lda $DE06
    pha
    lda $DE07
    pha
    lda #1
    ldy current
    sta broken,y
    tsx
    txa
    sta saved,y
    lda #1                              { from here on it is the kernel's memory and stack }
    sta $0000
    ldx #$FF
    txs
    jsr schedule
    bra @out

@call:                                  { ---- a program calls: jsr $FF00 ---- }
    php
    sei
    sta call_a
    stx call_x
    sty call_y
    lda $0001
    pha
    stz $0001
    tsx
    txa
    ldy current
    sty caller
    sta saved,y
    lda #0
    sta broken,y
    lda #1
    sta $0000
    ldx #$FF
    txs
    jsr called
    ldy caller
    lda reply
    sta result_a,y
    lda reply + 1
    sta result_x,y

@out:                                   { ---- and out, to whoever is current ---- }
    ldy current
    cpy mapped
    beq @there
    sty mapped
    lda #$81                            { table 0 is to be changed }
    sta $0000
    tya
    asl
    asl
    asl
    tax
    lda quarters,y
    sta $0002
    lda quarters2,y
    sta $0003
    lda maps,x
    sta $0008
    lda maps + 1,x
    sta $0009
    lda maps + 2,x
    sta $000A
    lda maps + 3,x
    sta $000B
    lda maps + 4,x
    sta $000C
    lda maps + 5,x
    sta $000D
    lda maps + 6,x
    sta $000E
@there:
    ldx saved,y
    stz $0000                           { and now it is used }
    txs
    lda broken,y
    bne @broken
    pla
    sta $0001
    lda result_x,y
    tax
    lda result_a,y
    plp
    rts

@broken:
{$IFDEF SPOIL}                           { to see that the tests notice it }
    pla
    pla
    pla
    pla
    pla
    pla
    pla
    pla
{$ELSE}
    pla
    sta $DE07
    pla
    sta $DE06
    pla
    sta $DE05
    pla
    sta $DE04
    pla
    sta $DE03
    pla
    sta $DE02
    pla
    sta $DE01
    pla
    sta $DE00
{$ENDIF}
    pla
    sta $0001
    ply
    plx
    pla
    rti
@done:
  end
end;
procedure tables;                       { the kernel's own: the first 64 KB as they are }
var i, now: byte;
begin
  now := control and 3;
  control := $90 or now;
  for i := 0 to 7 do poke(8 + i, i);
  control := $80 or now;                { and in table 0 the kernel lies at its place, for ever }
  poke($000F, 7);
  control := 1
end;

procedure failed(number, place: integer);       { step 2 makes a page of that }
begin
  poke($0001, 2);
  poke($C000, ord('!'));
  poke($C001, 48 + number shr 4);
  halt
end;

var i: byte;
begin
  page_0;
  for i := 0 to 3 do begin masked[i] := 255; pending[i] := 255 end;
  tables;
  doors;
  for i := 1 to given[0] do start(i - 1, given[i] and 127, (given[i] > 127) and (core > 127));
  clear;
  timer0 := 11;                         { from 0 on, upwards, for ever: 25 million a second }
  mapped := 255;
  many := given[0];
  current := many - 1;
  schedule;
  masked[0] := 254;
  asm jmp (out_at) end
end.
