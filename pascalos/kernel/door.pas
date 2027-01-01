{$BARE}
{$CODE $E000,$F7FF}             { every table of memory shows this block at the same place }
{$DATA $0200,$02FF} {$STACK $0400,$0FFF}
{$R-}
program Door;
{ The way into the kernel and out, and who is next.  It is the only part that runs across a change of memory, and nearly all the assembly there is.

  Programs run with table 0, the only one that reaches all 2 MB;  it is written anew at each change.  The kernel has table 1.
  What a program had lies on its own stack while another one runs.  There are two kinds:
    it called:            $0001, the flags, and where it goes on.  A call may change A, X, Y and the unit that multiplies, so nobody has to keep them
    the clock broke in:   all of that, for it did not expect anything

  When the kernel works it has its own memory and stack.  Interrupts may come then, but they only leave a note: nobody else gets his turn before it is done. }
uses Shared;
var
  door: array[0..2] of byte absolute $FF00;
  vectors: array[0..2] of word absolute $FFFA;
  i, now: byte;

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
    lda #<@returned
    sta returned_at
    lda #>@returned
    sta returned_at + 1
    jmp @done

@none: rti
@work: jmp (work_at)
@go_on: jmp (go_on_at)
@picture: jmp (picture_at)

@clock:                                 { ---- a picture is done ---- }
    pha
    phx
    phy
    lda $0001
    pha
    stz $0001
    lda #1
    sta $D660
    inc ticks
    bne @a
    inc ticks + 1
@a:
    lda inside
    beq @broke
    sta due                             { the kernel looks after it when it is done }
    pla
    sta $0001
    ply
    plx
    pla
    rti
@broke:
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
    ldy current
    lda #1
    sta broken,y
    tsx
    txa
    sta saved,y
    lda #1                              { from here on it is the kernel's memory and stack }
    sta $0000
    ldx #$FF
    txs
    jsr @picture
    jmp @out

@yield:                                 { it gives its turn away.  That needs nothing of the kernel's own, if the next one is not special }
    lda $0001
    pha
    stz $0001
    ldy current
    lda #0
    sta broken,y
    tsx
    txa
    sta saved,y
    jsr @choose
    lda again,x
    ora notice,x
    bne @special
    jmp @out
@special:
    lda #1
    sta $0000
    ldx #$FF
    txs
    jsr @go_on
    jmp @out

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
    lda #1
    sta $0000
    ldx #$FF
    txs
    sta inside
    cli
    jsr @work
    sei
    stz inside
    lda due
    beq @b
    stz due
    jsr @picture
@b:
    ldx current
    lda state,x
    eor #ready
    ora again,x
    ora notice,x
    beq @out                            { nearly always }
    jsr @go_on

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

@returned:                              { ---- the procedure for a signal is done: what was before it lies below on the stack ---- }
    sei
    stz $0001
    ldy current
    pla
    sta result_y,y
    pla
    sta result_x,y
    pla
    sta result_a,y
    pla
    sta broken,y
    lda #0
    sta handling,y
    lda pending,y                       { is there another one already? }
    sta notice,y
    tsx
    txa
    sta saved,y
    lda notice,y
    bne @more
    jmp @out
@more:
    jmp @special
@done:
  end
end;

begin
  poke($0001, 0);
  now := control and 3;                 { the kernel's table: the first 64 KB as they are }
  control := $90 or now;
  for i := 0 to 7 do poke(8 + i, i);
  control := $80 or now;                { and in table 0 this block lies at its place, for ever }
  poke($000F, 7);
  control := 1;
  fillchar(state, $200, 0);
  doors;
  asm jmp $2000 end
end.
