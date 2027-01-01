unit Os;
{ What a program can ask the kernel, step 1;  and numbers on the screen, which all programs share for now }
{$R-}
interface
procedure yield;                        { the next one, please }
function getpid: integer;               { which one am I? }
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
function getpid: integer; begin getpid := asked(1) end;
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
