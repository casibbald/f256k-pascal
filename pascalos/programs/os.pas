unit Os;
{ What a program can ask the kernel, step 1;  and numbers on the screen, which all programs share for now }
{$R-}
interface
procedure yield;                        { the next one, please }
function getpid: word;                  { its number }
function getppid: word;                 { and that of who started it }
function argument: word;                { what execute gave it }
function fork: word;                    { two of it go on from here: one gets 0, the other one the number of the new one.  $FFFF: no room }
procedure execute(const name: string; argument: word);  { that program takes the place of this one.  It comes back only if it was not possible }
procedure execute_number(n, argument: word);
function images: word;                  { so many programs init starts, itself and idle counted }
function wait(var code: byte): word;    { until one that it started has ended: which one, and how.  $FFFF: there is none }
procedure quit(code: byte);             { 0: all went well.  A program ends with this }
function blocks: word;                  { so many pieces of 8 KB are free }
function ticks: word;                   { pictures since the start }
procedure say(row, column: integer; const s: string);
procedure show(row, column: integer; n: word);  { five digits }

implementation
const
  call = $FF00;
  page = $0001;

procedure yield;
begin asm lda #0; jsr call end end;
function asked(what: byte): word;
var low, high: byte;
begin
  asm
    ldy #what
    lda (bp),y
    jsr call
    ldy #low
    sta (bp),y
    txa
    ldy #high
    sta (bp),y
  end;
  asked := low + high shl 8
end;
function getpid: word; begin getpid := asked(1) end;
function getppid: word; begin getppid := asked(9) end;
function blocks: word; begin blocks := asked(7) end;
function images: word; begin images := asked(8) end;
function fork: word; begin fork := asked(4) end;
function argument: word; begin argument := peekw($F0) end;
procedure execute_number(n, argument: word);
begin
  pokew($F0, argument);
  asm
    ldy #n
    lda (bp),y
    tax
    ldy #0
    lda #6
    jsr call
  end
end;
procedure execute(const name: string; argument: word);
var n: array[0..7] of char; i: integer; at: word;
begin
  for i := 0 to 7 do if i < length(name) then n[i] := name[i + 1] else n[i] := ' ';
  pokew($F0, argument);
  at := word(@n);
  asm
    ldy #at
    lda (bp),y
    tax
    iny
    lda (bp),y
    tay
    lda #6
    jsr call
  end
end;
function wait(var code: byte): word;
var low, high, how: byte;
begin
  asm
    lda #5
    jsr call
    phy
    ldy #low
    sta (bp),y
    txa
    ldy #high
    sta (bp),y
    pla
    ldy #how
    sta (bp),y
  end;
  code := how;
  wait := low + high shl 8
end;
procedure quit(code: byte);
begin
  asm
    ldy #code
    lda (bp),y
    tax
    lda #3
    jsr call
  end
end;
procedure failed(number, place: integer);       { the compiler calls this at a mistake }
begin quit(lo(number)) end;
function ticks: word; begin ticks := asked(2) end;

procedure put(at: word; c: char);
begin
  poke(page, 2);
  poke(at, ord(c));
  poke(page, 0)
end;
procedure say(row, column: integer; const s: string);
var i: integer;
begin for i := 1 to length(s) do put($BFFF + row * 80 + column + i, s[i]) end;
procedure show(row, column: integer; n: word);
var i: byte; at: word;
begin
  at := $C004 + row * 80 + column;
  for i := 0 to 4 do begin
    put(at - i, chr(48 + n mod 10));
    n := n div 10
  end
end;
end.
