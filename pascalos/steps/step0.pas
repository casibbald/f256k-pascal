{$BARE}                         { no run-time and no kernel: only this }
{$CODE $2000,$3FFF}
{$DATA $4000,$47FF}
{$STACK $4800,$4FFF}
{$R-}                           { no questions whether an index is right: smaller and faster }
program Step0;
{ The K2 has nothing but this program.  An interrupt comes 60 or 70 times a second, when a picture is done, and counts;  the program itself counts as fast as it can.
  Both are to be seen, so both run.  Only switching off ends it.

  python tools/pack_self.py build/os/step0.pgz pascalos/steps/step0.pas        or on the K2 itself: pascalc }
type
  words = array[1..11] of char;
var
  page: byte absolute $0001;            { what is seen from $C000 to $DFFF: 0 the registers, 2 the letters of the screen }
  pending: array[0..3] of byte absolute $D660;
  masked: array[0..3] of byte absolute $D66C;
  screen: array[0..2399] of char absolute $C000;     { 30 rows of 80 }
  row2: words absolute $C0A0;
  row4: words absolute $C140;
  row5: words absolute $C190;
  pictures, rounds: word;

{ Five digits that end there.  The K2 divides with registers, and these are seen only while the letters are not }
procedure show(at: integer; n: word);
var last: integer; c: char;
begin
  last := at - 5;
  repeat
    c := chr(48 + n mod 10);
    n := n div 10;
    page := 2;
    screen[at] := c;
    page := 0;
    at := at - 1
  until at = last
end;

procedure picture_done; interrupt $FFFE;
var before: byte;
begin
  before := page;
  page := 0;
  pending[0] := 1;                      { seen: it need not ask again }
  inc(pictures);
  show(344, pictures);
  page := before
end;

procedure failed(number, place: integer);
begin
  page := 0;
  show(584, number);
  show(664, word(place));
  halt
end;

begin
  asm
    lda $0000                           { the table of blocks that is in use ... }
    and #3
    sta $80
    asl
    asl
    asl
    asl
    ora $80
    ora #$80                            { ... is the one that can be changed now }
    sta $0000
    lda #7
    sta $000F                           { from $E000 on: memory instead of the old kernel.  There lie the vectors }
    lda $80
    sta $0000
  end;
  page := 2;
  fillchar(screen, 2400, ' ');
  row2 := 'PascalOS: 0';
  row4 := 'Interrupts:';
  row5 := 'Beside it: ';
  page := 0;
  fillchar(masked, 4, 255);
  masked[0] := 254;                     { only this one may interrupt }
  asm cli end;
  repeat
    inc(rounds);
    asm sei end;                        { the K2 has one divider only, and the interrupt divides too }
    show(424, rounds);
    asm cli end
  until false
end.
