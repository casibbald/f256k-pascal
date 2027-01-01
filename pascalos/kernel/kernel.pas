{$BARE}
{$CODE $E000,$F7FF}             { all of it in one block, which every table of memory shows at the same place }
{$DATA $F800,$FEFF}             { its variables too, so that they are there whoever runs }
{$STACK $0400,$0FFF}            { and its stack in its own memory }
{$R-}
program Kernel;
{ PascalOS, step 2, first part: programs start others, end, and take turns;  memory is given out and comes back.  KERNEL.md tells how it works.

  Programs run with table 0, the only one that reaches all 2 MB;  it is written anew at each change.  The kernel has table 1, which never changes but for the window.
  What a program had lies on its own stack while another one runs.  There are two kinds:
    it called:            $0001, the flags, and where it goes on.  A call may change A, X, Y and the unit that multiplies, so nobody has to keep them
    the clock broke in:   all of that, for it did not expect anything
  The kernel itself is never interrupted. }

const
  most = 16;                            { programs }
  turn = 2;                             { so many pictures long a turn is, at most }
  window = $A000;                       { here the kernel sees a block of somebody else's }
  nothing = $FFFF;                      { the answer when it is not possible: BSD's -1 }
  { state }
  free = 0; ready = 1; asleep = 2; ended = 3;           { ended: but nobody has asked yet how }
  { calls.  programs/os.pas has the same numbers }
  c_yield = 0; c_getpid = 1; c_ticks = 2; c_exit = 3; c_fork = 4; c_wait = 5; c_exec = 6; c_blocks = 7; c_images = 8; c_getppid = 9;
  { programs that are always there }
  idle = 0;                             { runs when nobody else can }
  init = 1;                             { starts the others, and adopts those whose parent has ended }

type
  each = array[0..15] of byte;          { one for each program }

var
  state, saved, broken: each;           { saved: its stack pointer;  broken: 1: the clock broke in }
  result_a, result_x, result_y: each;   { what its call gives back }
  quarters, quarters2: each;            { the upper two bits of the numbers of its first four blocks, and of the others }
  maps: array[0..127] of byte;          { eight for each: the lower bits, as table 0 gets them }
  blocks: array[0..127] of byte;        { eight for each: the numbers of its blocks, 0: none at this place }
  pid, pid2: each;                      { its number, and the upper half of that }
  parent, code, again: each;            { again: when it is its turn, the call that it waits for is made once more: }
  was_a, was_x, was_y: each;
  next: array[0..255] of byte;          { the block that is free behind this one, 0: none }
  low, high: byte;                      { the first free ones.  The first block of a program must be low, for the kernel looks into it }
  free_n, last_pid, reply: word;
  current, left: byte;
  mapped: byte;                         { whose memory table 0 shows, 255: nobody's any more }
  call_a, call_x, call_y: byte;         { what the program had in A, X and Y }
  ticks: word;
  out_at, choose_at: word;
  fresh: array[0..7] of byte;           { blocks for a program that is being made }

  { from tools/make_os.py: the programs that lie in memory ready to be started }
  images: byte absolute $FF10;
  image_end: byte absolute $FF11;       { the first block behind them }
  at_start: byte absolute $FF12;        { so many of them are started by init }
  image: array[0..15] of record
    name: array[0..7] of char;
    first, codes, all, zero: byte       { its first block;  how many have code;  how many it needs when it runs }
  end absolute $FF14;

  door: array[0..2] of byte absolute $FF00;
  vectors: array[0..2] of word absolute $FFFA;
  control: byte absolute $0000;
  masked: array[0..3] of byte absolute $D66C;
  pending: array[0..3] of byte absolute $D660;
  timer0: byte absolute $D650;
  core: byte absolute $D6A7;
  dma: array[0..15] of byte absolute $DF00;
  name: array[0..7] of char;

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
procedure address(at, block: byte; offset: word);
begin
  dma[at] := lo(offset);
  dma[at + 1] := (hi(offset) and $1F) or (block shl 5);
  dma[at + 2] := block shr 3
end;
procedure copy(from: byte; offset: word; into: byte; offset2, count: word);     { by the DMA, which reaches everything }
begin
  dma[0] := 1;
  address(4, from, offset);
  address(8, into, offset2);
  dma[12] := lo(count);
  dma[13] := hi(count);
  dma[14] := 0;
  dma[0] := $81;
  while peek($DF01) and $80 <> 0 do;
  dma[0] := 0
end;
procedure give_back(block: byte);
begin
  if block < 64 then begin next[block] := low; low := block end
  else begin next[block] := high; high := block end;
  inc(free_n)
end;
function taken(wanted: boolean): byte;  { a block, 0: there is none.  wanted: it must be a low one }
var b: byte;
begin
  if wanted or (high = 0) then begin b := low; if b <> 0 then low := next[b] end
  else begin b := high; high := next[b] end;
  if b <> 0 then dec(free_n);
  taken := b
end;
function enough(count: byte): boolean;  { that many go into fresh, or none }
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
procedure empty(n: byte);               { all that a program has }
var i: byte;
begin
  for i := n * 8 to n * 8 + 7 do if blocks[i] <> 0 then begin
    give_back(blocks[i]);
    blocks[i] := 0
  end
end;
procedure map(n: byte);                 { fresh is what it has now }
var i, b: byte; q: word;
begin
  q := 0;
  for i := 7 downto 0 do begin
    b := fresh[i];
    blocks[n * 8 + i] := b;
    if b = 0 then b := fresh[0];        { where it has nothing it sees its own first block: what it spoils there is its own }
    maps[n * 8 + i] := b and 63;
    if i = 7 then b := 0;               { (the kernel's place) }
    q := q shl 2 or b shr 6;
  end;
  quarters[n] := lo(q);
  quarters2[n] := hi(q);
  mapped := 255
end;

{ ---- programs ---- }
function pid_of(n: byte): word; begin pid_of := pid[n] + pid2[n] shl 8 end;
procedure schedule;                     { who is next: @choose, in doors }
begin
  asm
    jsr @there
    bra @back
@there:
    jmp (choose_at)
@back:
  end
end;
function place: byte;                   { for one more program, 255: there is none }
var n: byte;
begin
  for n := 2 to most - 1 do if state[n] = free then exit(n);
  place := 255
end;
procedure wait_here;                    { until somebody calls wake: then this call is made again }
begin
  state[current] := asleep;
  again[current] := 1;
  was_a[current] := call_a;
  was_x[current] := call_x;
  was_y[current] := call_y
end;
procedure wake(n: byte);
begin if state[n] = asleep then state[n] := ready end;

procedure begins(n, which: byte; argument: word);       { the program in fresh begins with this image }
var i: byte; at: word;
begin
  map(n);
  for i := 1 to image[which].codes do copy(image[which].first + i - 1, 0, fresh[i], 0, $2000);
  look_at(fresh[0]);                    { as if it had called, just before its first instruction }
  at := window + $1FC;
  poke(at, 0);
  poke(at + 1, $30);
  pokew(at + 2, $1FFF);
  pokew(window + $F0, argument);
  saved[n] := $FB;
  broken[n] := 0;
  state[n] := ready
end;
procedure first(n: byte);               { at the start there is nobody who could call fork }
begin
  if enough(image[n].all) then begins(n, n, 0);
  pid[n] := n;
  parent[n] := init
end;

procedure do_exit(how: byte);
var n: byte;
begin
  empty(current);
  mapped := 255;
  code[current] := how;
  state[current] := ended;
  for n := 2 to most - 1 do if (state[n] <> free) and (parent[n] = current) then begin
    parent[n] := init;
    if state[n] = ended then wake(init)
  end;
  wake(parent[current])
end;
procedure new_pid;                      { as in BSD: the next number that nobody has }
var n: byte; same: boolean;
begin
  repeat
    inc(last_pid);
    if last_pid > 30000 then last_pid := 2;
    same := false;
    for n := 0 to most - 1 do if (state[n] <> free) and (pid_of(n) = last_pid) then same := true
  until not same
end;
procedure do_fork;
var n, i, count: byte;
begin
  reply := nothing;
  n := place;
  if n = 255 then exit;
  count := 0;
  for i := 0 to 7 do if blocks[current * 8 + i] <> 0 then count := i + 1;
  if not enough(count) then exit;
  for i := 0 to count - 1 do copy(blocks[current * 8 + i], 0, fresh[i], 0, $2000);
  map(n);
  saved[n] := saved[current];
  broken[n] := 0;
  result_a[n] := 0;
  result_x[n] := 0;
  again[n] := 0;
  parent[n] := current;
  new_pid;
  pid[n] := lo(last_pid);
  pid2[n] := hi(last_pid);
  state[n] := ready;
  reply := last_pid
end;
procedure do_wait;                      { A and X: who has ended, Y: how }
var n: byte; any: boolean;
begin
  any := false;
  for n := 2 to most - 1 do if (state[n] <> free) and (parent[n] = current) then begin
    any := true;
    if state[n] = ended then begin
      reply := pid_of(n);
      result_y[current] := code[n];
      state[n] := free;
      exit
    end
  end;
  if any then wait_here else reply := nothing
end;
function byte_of(at: word): byte;       { in the memory of who calls }
begin
  copy(blocks[current * 8 + at shr 13], at, 7, word(@name[0]), 1);
  byte_of := ord(name[0])
end;
function named: byte;                   { the image whose name lies where X and Y say;  Y = 0: X is its number;  255: there is none }
var i, k: byte; at: word; n: array[0..7] of byte; same: boolean;
begin
  if call_y = 0 then begin
    if call_x < images then named := call_x else named := 255;
    exit
  end;
  at := call_x + call_y shl 8;
  for i := 0 to 7 do n[i] := byte_of(at + i);
  for i := 0 to images - 1 do begin
    same := true;
    for k := 0 to 7 do if ord(image[i].name[k]) <> n[k] then same := false;
    if same then exit(i)
  end;
  named := 255
end;
procedure do_exec;                      { comes back only if it was not possible }
var which: byte; argument: word;
begin
  reply := nothing;
  which := named;
  if which = 255 then exit;
  look_at(blocks[current * 8]);
  argument := peekw(window + $F0);
  if not enough(image[which].all) then exit;
  empty(current);
  begins(current, which, argument)
end;

{ ---- calls ---- }
var me: byte;
procedure work;                         { call_a says what the current program wants.  The first three are answered in doors }
begin
  me := current;
  reply := 0;
  case call_a of
    c_exit: do_exit(call_x);
    c_fork: do_fork;
    c_wait: do_wait;
    c_exec: do_exec;
    c_blocks: reply := free_n;
    c_images: reply := at_start;
    c_getppid: reply := pid_of(parent[me])
    else reply := nothing
  end;
  result_a[me] := lo(reply);
  result_x[me] := hi(reply)
end;
procedure go_on;                        { until somebody is there who can }
begin
  repeat
    if state[current] <> ready then schedule;
    if again[current] = 0 then exit;
    again[current] := 0;
    call_a := was_a[current];
    call_x := was_x[current];
    call_y := was_y[current];
    work
  until false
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
    lda #<@choose
    sta choose_at
    lda #>@choose
    sta choose_at + 1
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
    bra @next

@yield:                                 { it gives its turn away }
    lda $0001
    pha
    stz $0001
    lda #0
@next:
    ldy current
    sta broken,y
    tsx
    txa
    sta saved,y
    jsr @choose
    lda again,x
    bne @again
    jmp @out
@again:
    lda #1                              { its call waited for something, and is made once more }
    sta $0000
    ldx #$FF
    txs
    jsr go_on
    bra @out

@choose:                                { who is next: to current, and X }
    ldx current
    ldy #most
@look:
    inx
    cpx #most
    bcc @is
    ldx #init
@is:
    lda state,x
    cmp #ready
    beq @he
    dey
    bne @look
    ldx #idle                           { nobody }
@he:
    stx current
    lda #turn
    sta left
    rts

@number:                                { c_getpid }
    ldy current
    ldx pid2,y
    lda pid,y
    plp
    rts
@time:                                  { c_ticks }
    lda ticks
    ldx ticks + 1
    plp
    rts

@call:                                  { ---- a program calls: jsr $FF00, and in A what it wants ---- }
    php
    sei
    cmp #1
    bcc @yield
    beq @number
    cmp #c_ticks
    beq @time
    sta call_a
    stx call_x
    sty call_y
    lda $0001
    pha
    stz $0001
    tsx
    txa
    ldy current
    sta saved,y
    lda #0
    sta broken,y
    lda #1                              { from here on it is the kernel's memory and stack }
    sta $0000
    ldx #$FF
    txs
    jsr work
    ldx current
    lda state,x
    eor #ready
    ora again,x
    beq @out                            { nearly always }
    jsr go_on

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
    ldx result_x,y
    lda result_y,y
    pha
    lda result_a,y
    ply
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

var i: word;
begin
  page_0;
  for i := 0 to 3 do begin masked[i] := 255; pending[i] := 255 end;
  tables;
  doors;
  for i := 63 downto image_end do give_back(i);
  for i := 40 downto 8 do give_back(i);
  if core > 127 then for i := 255 downto 64 do give_back(i);
  first(idle);
  first(init);
  last_pid := init;
  clear;
  timer0 := 11;                         { from 0 on, upwards, for ever: 25 million a second }
  schedule;
  masked[0] := 254;
  asm jmp (out_at) end
end.
