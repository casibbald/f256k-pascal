unit Rooms;
{ Two rooms of 64 KB, a and b, and a smaller one, in blocks that are free only when the program was started from the card (Folders.fromcard).  Git and the shell keep in them what is too
  large for variables:  the object in hand, texts that are compared, what goes from one command to the next }
{$B-,R-}
interface
const a = 0; b = 8; c = 16;                     { c has 32 KB: the shell's scripts }
function get(room: byte; at: word): byte;
procedure put(room: byte; at: word; what: byte);
function getword(room: byte; at: word): word;
procedure putword(room: byte; at, w: word);

implementation
const blocks: array[0..19] of byte = (40, 41, 42, 43, 44, 45, 47, 48, 49, 50, 52, 53, 56, 57, 59, 60, 61, 8, 9, 10);

function get(room: byte; at: word): byte;
begin
  room := blocks[room + hi(at) shr 5];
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
    ldy #room
    lda (bp),y
    ldy $0c
    sta $0c
    bra @it
@on: sty $0c
    ldy #room
    sta (bp),y
  end;
  get := room
end;
procedure put(room: byte; at: word; what: byte);
begin
  room := blocks[room + hi(at) shr 5];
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
    ldy #what
    lda (bp),y
    tax
    ldy #room
    lda (bp),y
    ldy $0c
    sta $0c
    txa
    bra @it
@on: sty $0c
  end
end;
function getword(room: byte; at: word): word;
begin getword := get(room, at) or word(get(room, at + 1)) shl 8 end;
procedure putword(room: byte; at, w: word);
begin
  put(room, at, lo(w));
  put(room, at + 1, hi(w))
end;
end.
