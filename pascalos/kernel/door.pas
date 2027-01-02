{$BARE}
{$CODE $E000,$E9FF}             { every table of memory shows this block at the same place }
{$DATA $0200,$02FF} {$STACK $0400,$0FFF}
{$R-}
program Door;
{ The way into the kernel and out, and who is next.  It is the only part that runs across a change of memory, and nearly all the assembly there is.

  Programs run with table 0, the only one that reaches all 2 MB;  it is written anew at each change.  The kernel has table 1.
  What a program had lies on its own stack while another one runs.  There are two kinds:
    it called:            $0001, the flags, and where it goes on.  A call may change A, X, Y and the unit that multiplies, so nobody has to keep them
    the clock broke in:   all of that, for it did not expect anything

  When the kernel works it has its own memory and stack.  Interrupts may come then, but they only leave a note: nobody else gets his turn before it is done. }
uses Shared, Letters;
var
  door: array[0..2] of byte absolute $FE00;
  doors_before: array[0..243] of byte absolute $FF00;    { those of the kernel before this one: 61 with four bytes each }
  vectors: array[0..2] of word absolute $FFFA;
  i, now: byte;

procedure doors;
begin
  asm
    jmp @doors                          { behind the labels: only so many can be named before they are there }

@next:
    lda #$91
    sta $0000
    lda #older_at
    sta $000C
    lda #1
    sta $0000
    jmp $8000

  { ---- Core2x: copy, anywhere in all memory, 7 cycles for a byte ----
    Bit 3 of $0000 lets long addresses reach all of it.  But then the first 64 KB are seen as they lie, whatever the table says.  This block is the only one of the
    kernel's that is then still at its place: so this stands here, and uses neither the stack nor the zero page }
@mvn:
    db $54, 0, 0                        { mvn into, from }
    db $A9, 0, 0                        { lda #0: one byte, to where it is: so that the bank is 0 again }
    db $A2                              { ldx #move_flags }
    db $A8, $F9
    db $A0
    db $A8, $F9
    db $54, 0, 0
    db $E2, $30                         { sep #$30 }
    sec
    db $FB
    lda $0000
    and #$F7
    sta $0000
    lda move_page
    sta $0001
    lda move_flags
    pha
    plp
    rts
@move:
    php
    pla
    sta move_flags
    sei
    lda move_from_bank
    sta @mvn + 2
    lda move_into_bank
    sta @mvn + 1
    lda $0001
    sta move_page
    lda #4                              { block 6 lies where the registers are seen: they are not, for a moment }
    sta $0001
    lda $0000
    ora #8
    sta $0000
    clc
    db $FB                              { xce: all 16 bits of it }
    db $C2, $30                         { rep #$30 }
    ldx move_from
    ldy move_into
    lda move_count
    db $3A                              { dec a }
    jmp @mvn

@letters:
    lda #1
    sta $D000
    stz $D001
    stz $D010
    lda #$E8                            { color 15, for letters: nearly white }
    sta $D83C
    sta $D83D
    sta $D83E
    lda #$30                            { and 0, behind them: a dark blue }
    sta $D840
    lda #$18
    sta $D841
    lda #$10
    sta $D842
    lda #3
    sta $0001
    stz $80
    lda #$C0
    sta $81
    ldy #0
    ldx #19
    lda #$F0
@color:
    sta ($80),y
    iny
    bne @color
    inc $81
    dex
    bne @color
    stz $0001
    rts
@copy:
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
    beq @done_copy
    jmp @byte
@done_copy:
    rts

@none: rti
@work: jmp (work_at)
@older: jmp (older_work_at)
@go_on: jmp (go_on_at)
@picture: jmp (picture_at)

@clock:                                 { ---- a picture is done ---- }
    pha
    phx
    phy
    lda $0001
    pha
    stz $0001
    lda $D66D                           { only what may interrupt is taken note of: a program may ask for the rest itself }
    eor #$FF
    and $D661
    sta $D661
    lda $D66C
    eor #$FF
    and $D660
    sta $D660
    and #1
    bne @tick
    pla                                 { something else: nobody wants it yet }
    sta $0001
    ply
    plx
    pla
    rti
@tick:
    inc ticks
    bne @a
    inc ticks + 1
@a:
    lda inside
    bne @note
    jmp @broke
@note:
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
    lda his,y
    beq @ours
    lda $0000
    sta his,y
@ours:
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

@call:                                  { ---- a program calls: jsr $FE00, and in A what it wants ---- }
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
    lda his,y
    beq @native
    jmp @theirs
@native:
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
@called:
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

@before_out:                            { Y is who it is }
    tsx
    lda $0104,x
    and #$FE
    ora result_x,y
    sta $0106,x
    lda result_a,y
    sta $0105,x
    pla
    sta $0001
    ply
    plx
    pla
    pla
    plp
    rts

{ ---- a program of the kernel before this one calls: jsr $FF00 + 4 * which ----
  X and Y stay as they are, A is the answer, and the carry says that it did not work.  On its stack: the registers' page, Y, X, flags, where that jsr came from, and
  where the program goes on }
@before:
    php
    sei
    phx
    phy
    lda $0001
    pha
    stz $0001
    tsx
    lda $0105,x
    sec
    sbc #2
    lsr
    lsr
    ldy current
    sta call_a
    cmp #0
    bne @not_next
    lda older_look                      { NextEvent, and there is nothing: most of all calls are that }
    bne @not_next
    sta result_a,y
    inc a
    sta result_x,y
    jmp @before_out
@not_next:
    txa
    sta saved,y
    lda #2
    sta broken,y
    lda $0000
    sta his,y
    lda #1
    sta $0000
    ldx #$FF
    txs
    sta inside
    cli
    jsr @older
    sei
    stz inside
    lda due
    beq @c
    stz due
    jsr @picture
@c:
    jsr @go_on
    jmp @out
@theirs:                                { it has a table of its own }
    ldx saved,y
    sta $0000
    txs
    lda broken,y
    bne @not_called
    jmp @called
@not_called:
    cmp #2
    bne @was_broken
    jmp @before_out
@was_broken:
    jmp @broken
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
@doors:
    lda #<@clock
    sta vectors + 4
    lda #>@clock
    sta vectors + 5
    lda #<@none
    sta vectors
    lda #>@none
    sta vectors + 1
    lda #$4C                            { $FE00: jmp @call }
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
    ldx #0
@each:
    lda #$20                            { jsr @before, and a nop }
    sta doors_before,x
    lda #<@before
    sta doors_before + 1,x
    lda #>@before
    sta doors_before + 2,x
    lda #$EA
    sta doors_before + 3,x
    inx
    inx
    inx
    inx
    cpx #244
    bne @each
    lda #<@next
    sta next_at
    lda #>@next
    sta next_at + 1
    lda #<@letters
    sta letters_at
    lda #>@letters
    sta letters_at + 1
    lda #<@copy
    sta copy_at
    lda #>@copy
    sta copy_at + 1
    lda #<@move
    sta move_at
    lda #>@move
    sta move_at + 1
@done:
  end
end;

begin
  poke($0001, 0);
  now := control and 3;                 { the kernel's table.  (This program itself needs nothing but the block it lies in, and the one it has at $0000) }
  control := $90 or now;
  for i := 1 to 3 do poke(8 + i, code_at - 1 + i);
  poke($000C, starter_at);              { starter.pas begins, then older.pas, then the kernel }
  for i := 5 to 6 do poke(8 + i, i);
  poke($000F, 7);
  poke($0008, home);
  control := $80 or now;                { and in table 0 this block lies at its place, for ever }
  poke($000F, 7);
  fillchar(state, $200, 0);
  doors;
  letters_there;
  older_n := 255;
  says := 'PascalOS';
  asm
    lda #1                              { from here on even $0000 is the kernel's, and nothing of this program is left there }
    sta $0000
    jmp $8000
  end
end.
