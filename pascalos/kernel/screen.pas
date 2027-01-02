unit Screen;
{ Letters on the screen, for what programs write.  One screen for all, and of it the rows from top to bottom }
{$R-}
interface
uses Shared, Memory;
procedure clear;
procedure area(first, last: byte);       { these rows, and nothing in them }
procedure cursor(on: byte);
procedure letters_again;                { after a program that had the screen for itself }
procedure put_letter(c: byte);          { 10: a new line;  13: to its beginning;  8: one back;  12: an empty screen }
implementation
const left = 4; right = 76;        { a television may cut off some at each side }
var row, column, top, bottom, top_: byte;
{$IFDEF TOLD}
  told: word;
{$ENDIF}

var clea_i: word;
procedure clear;
begin
  poke($0001, 2);
  for clea_i := $C000 to $D2BF do poke(clea_i, 32);
  poke($0001, 0);
  row := top;
  column := left
end;
procedure cursor(on: byte);
begin poke($D010, on); poke($D012, 95); pokew($D014, column); pokew($D016, row) end;
procedure letters_again;                { door.pas does the most of it }
begin
  asm
    jsr @there
    bra @back
@there:
    jmp (letters_at)
@back:
  end;
  clear
end;
procedure area(first, last: byte);
begin top := first; bottom := last; letters_again end;
var put_at: word;
procedure put_letter(c: byte);
begin
{$IFDEF TOLD}
  if told < $FFF0 then begin look_at(56 + told shr 13); poke(window + told and $1FFF, c); inc(told) end;
{$ENDIF}
  put_at := $C000 + row * 80 + column;
  if c = 8 then begin if column > left then dec(column); exit end;
  if c = 13 then begin column := left; exit end;
  if c = 12 then begin clear; exit end;
  if c = 10 then begin column := left; inc(row) end
  else begin
    poke($0001, 2);
    poke(put_at, c);
    poke($0001, 0);
    inc(column);
    if column = right then begin column := left; inc(row) end
  end;
  if row > bottom then begin
    row := bottom;
    poke($0001, 2);
    pokew($80, $C000 + top * 80);
    pokew($82, $C050 + top * 80);
    top_ := bottom - top;
    asm
      ldx top_
@row:
      ldy #79
@letter:
      lda ($82),y
      sta ($80),y
      dey
      bpl @letter
      clc
      lda $82
      sta $80
      adc #80
      sta $82
      lda $83
      sta $81
      adc #0
      sta $83
      dex
      bne @row
      ldy #79
      lda #32
@empty:
      sta ($80),y
      dey
      bpl @empty
    end;
    poke($0001, 0)
  end
end;
end.
