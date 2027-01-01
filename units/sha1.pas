unit Sha1;
// The sum of 160 bits that Git calls everything by.  The round is in assembly: about 600 cycles a byte.
{$B-,R-}
interface

type digest = array[0..19] of byte;

procedure sha_begin;
procedure sha_byte(b: byte);
procedure sha_text(const s: string);
procedure sha_end(var d: digest);
function hex(const d: digest): string;
function unhex(const s: string; var d: digest): boolean;        // false: these are not 40 digits

implementation

{ a b c d e lie at $80, $84, $88, $8c, $90, the lowest byte first; the sum of a round at $94.  Nobody else has $80 to $9f }
var
  state: array[0..19] of byte;
  w0, w1, w2, w3: array[0..79] of byte;         { the words of a block: their lowest bytes, ... }
  long: longint;
  used: byte;

procedure block;
begin
  asm
    ldx #19
@in: lda state,x
    sta $80,x
    dex
    bpl @in
    ldy #16
@more:
    lda w0-3,y
    eor w0-8,y
    eor w0-14,y
    eor w0-16,y
    sta $94+0
    lda w1-3,y
    eor w1-8,y
    eor w1-14,y
    eor w1-16,y
    sta $94+1
    lda w2-3,y
    eor w2-8,y
    eor w2-14,y
    eor w2-16,y
    sta $94+2
    lda w3-3,y
    eor w3-8,y
    eor w3-14,y
    eor w3-16,y
    sta $94+3
    asl
    rol $94
    rol $95
    rol $96
    rol $97
    lda $94+0
    sta w0,y
    lda $94+1
    sta w1,y
    lda $94+2
    sta w2,y
    lda $94+3
    sta w3,y
    iny
    cpy #80
    bne @more
    ldy #0
@r0:
    lda $83                         { the sum: a, five to the left, }
    sta $94
    lda $80
    sta $95
    lda $81
    sta $96
    lda $82
    sta $97
    ldx #3
@s0: lda $94
    lsr
    ror $97
    ror $96
    ror $95
    ror $94
    dex
    bne @s0
    clc                             { the mixture of b, c and d, }
    lda $88+0
    eor $8c+0
    and $84+0
    eor $8c+0
    adc $94+0
    sta $94+0
    lda $88+1
    eor $8c+1
    and $84+1
    eor $8c+1
    adc $94+1
    sta $94+1
    lda $88+2
    eor $8c+2
    and $84+2
    eor $8c+2
    adc $94+2
    sta $94+2
    lda $88+3
    eor $8c+3
    and $84+3
    eor $8c+3
    adc $94+3
    sta $94+3
    clc                             { e, }
    lda $90+0
    adc $94+0
    sta $94+0
    lda $90+1
    adc $94+1
    sta $94+1
    lda $90+2
    adc $94+2
    sta $94+2
    lda $90+3
    adc $94+3
    sta $94+3
    clc                             { a number, }
    lda #$99
    adc $94+0
    sta $94+0
    lda #$79
    adc $94+1
    sta $94+1
    lda #$82
    adc $94+2
    sta $94+2
    lda #$5a
    adc $94+3
    sta $94+3
    clc                             { and the word }
    lda w0,y
    adc $94+0
    sta $94+0
    lda w1,y
    adc $94+1
    sta $94+1
    lda w2,y
    adc $94+2
    sta $94+2
    lda w3,y
    adc $94+3
    sta $94+3
    ldx #3                          { all of them move on by one }
@m0: lda $8c,x
    sta $90,x
    lda $88,x
    sta $8c,x
    lda $84,x
    sta $88,x
    lda $80,x
    sta $84,x
    lda $94,x
    sta $80,x
    dex
    bpl @m0
    ldx #2                          { and c, two to the right }
@t0: lda $88
    lsr
    ror $8b
    ror $8a
    ror $89
    ror $88
    dex
    bne @t0
    iny
    cpy #20
    beq @e0
    jmp @r0
@e0:
@r1:
    lda $83                         { the sum: a, five to the left, }
    sta $94
    lda $80
    sta $95
    lda $81
    sta $96
    lda $82
    sta $97
    ldx #3
@s1: lda $94
    lsr
    ror $97
    ror $96
    ror $95
    ror $94
    dex
    bne @s1
    clc                             { the mixture of b, c and d, }
    lda $84+0
    eor $88+0
    eor $8c+0
    adc $94+0
    sta $94+0
    lda $84+1
    eor $88+1
    eor $8c+1
    adc $94+1
    sta $94+1
    lda $84+2
    eor $88+2
    eor $8c+2
    adc $94+2
    sta $94+2
    lda $84+3
    eor $88+3
    eor $8c+3
    adc $94+3
    sta $94+3
    clc                             { e, }
    lda $90+0
    adc $94+0
    sta $94+0
    lda $90+1
    adc $94+1
    sta $94+1
    lda $90+2
    adc $94+2
    sta $94+2
    lda $90+3
    adc $94+3
    sta $94+3
    clc                             { a number, }
    lda #$a1
    adc $94+0
    sta $94+0
    lda #$eb
    adc $94+1
    sta $94+1
    lda #$d9
    adc $94+2
    sta $94+2
    lda #$6e
    adc $94+3
    sta $94+3
    clc                             { and the word }
    lda w0,y
    adc $94+0
    sta $94+0
    lda w1,y
    adc $94+1
    sta $94+1
    lda w2,y
    adc $94+2
    sta $94+2
    lda w3,y
    adc $94+3
    sta $94+3
    ldx #3                          { all of them move on by one }
@m1: lda $8c,x
    sta $90,x
    lda $88,x
    sta $8c,x
    lda $84,x
    sta $88,x
    lda $80,x
    sta $84,x
    lda $94,x
    sta $80,x
    dex
    bpl @m1
    ldx #2                          { and c, two to the right }
@t1: lda $88
    lsr
    ror $8b
    ror $8a
    ror $89
    ror $88
    dex
    bne @t1
    iny
    cpy #40
    beq @e1
    jmp @r1
@e1:
@r2:
    lda $83                         { the sum: a, five to the left, }
    sta $94
    lda $80
    sta $95
    lda $81
    sta $96
    lda $82
    sta $97
    ldx #3
@s2: lda $94
    lsr
    ror $97
    ror $96
    ror $95
    ror $94
    dex
    bne @s2
    clc                             { the mixture of b, c and d, }
    lda $84+0
    ora $88+0
    and $8c+0
    sta $98
    lda $84+0
    and $88+0
    ora $98
    adc $94+0
    sta $94+0
    lda $84+1
    ora $88+1
    and $8c+1
    sta $98
    lda $84+1
    and $88+1
    ora $98
    adc $94+1
    sta $94+1
    lda $84+2
    ora $88+2
    and $8c+2
    sta $98
    lda $84+2
    and $88+2
    ora $98
    adc $94+2
    sta $94+2
    lda $84+3
    ora $88+3
    and $8c+3
    sta $98
    lda $84+3
    and $88+3
    ora $98
    adc $94+3
    sta $94+3
    clc                             { e, }
    lda $90+0
    adc $94+0
    sta $94+0
    lda $90+1
    adc $94+1
    sta $94+1
    lda $90+2
    adc $94+2
    sta $94+2
    lda $90+3
    adc $94+3
    sta $94+3
    clc                             { a number, }
    lda #$dc
    adc $94+0
    sta $94+0
    lda #$bc
    adc $94+1
    sta $94+1
    lda #$1b
    adc $94+2
    sta $94+2
    lda #$8f
    adc $94+3
    sta $94+3
    clc                             { and the word }
    lda w0,y
    adc $94+0
    sta $94+0
    lda w1,y
    adc $94+1
    sta $94+1
    lda w2,y
    adc $94+2
    sta $94+2
    lda w3,y
    adc $94+3
    sta $94+3
    ldx #3                          { all of them move on by one }
@m2: lda $8c,x
    sta $90,x
    lda $88,x
    sta $8c,x
    lda $84,x
    sta $88,x
    lda $80,x
    sta $84,x
    lda $94,x
    sta $80,x
    dex
    bpl @m2
    ldx #2                          { and c, two to the right }
@t2: lda $88
    lsr
    ror $8b
    ror $8a
    ror $89
    ror $88
    dex
    bne @t2
    iny
    cpy #60
    beq @e2
    jmp @r2
@e2:
@r3:
    lda $83                         { the sum: a, five to the left, }
    sta $94
    lda $80
    sta $95
    lda $81
    sta $96
    lda $82
    sta $97
    ldx #3
@s3: lda $94
    lsr
    ror $97
    ror $96
    ror $95
    ror $94
    dex
    bne @s3
    clc                             { the mixture of b, c and d, }
    lda $84+0
    eor $88+0
    eor $8c+0
    adc $94+0
    sta $94+0
    lda $84+1
    eor $88+1
    eor $8c+1
    adc $94+1
    sta $94+1
    lda $84+2
    eor $88+2
    eor $8c+2
    adc $94+2
    sta $94+2
    lda $84+3
    eor $88+3
    eor $8c+3
    adc $94+3
    sta $94+3
    clc                             { e, }
    lda $90+0
    adc $94+0
    sta $94+0
    lda $90+1
    adc $94+1
    sta $94+1
    lda $90+2
    adc $94+2
    sta $94+2
    lda $90+3
    adc $94+3
    sta $94+3
    clc                             { a number, }
    lda #$d6
    adc $94+0
    sta $94+0
    lda #$c1
    adc $94+1
    sta $94+1
    lda #$62
    adc $94+2
    sta $94+2
    lda #$ca
    adc $94+3
    sta $94+3
    clc                             { and the word }
    lda w0,y
    adc $94+0
    sta $94+0
    lda w1,y
    adc $94+1
    sta $94+1
    lda w2,y
    adc $94+2
    sta $94+2
    lda w3,y
    adc $94+3
    sta $94+3
    ldx #3                          { all of them move on by one }
@m3: lda $8c,x
    sta $90,x
    lda $88,x
    sta $8c,x
    lda $84,x
    sta $88,x
    lda $80,x
    sta $84,x
    lda $94,x
    sta $80,x
    dex
    bpl @m3
    ldx #2                          { and c, two to the right }
@t3: lda $88
    lsr
    ror $8b
    ror $8a
    ror $89
    ror $88
    dex
    bne @t3
    iny
    cpy #80
    beq @e3
    jmp @r3
@e3:
    ldy #0
@sum: clc
    ldx #4
@one: lda state,y
    adc $0080,y
    sta state,y
    iny
    dex
    bne @one
    cpy #20
    bne @sum
  end
end;

procedure sha_begin;
const first: array[0..19] of byte = ($01, $23, $45, $67, $89, $ab, $cd, $ef, $fe, $dc, $ba, $98, $76, $54, $32, $10, $f0, $e1, $d2, $c3);
begin
  move(first, state, 20);
  long := 0;
  used := 0
end;
procedure put(b: byte);
var i: byte;
begin
  i := used shr 2;
  case used and 3 of
    0: w3[i] := b;
    1: w2[i] := b;
    2: w1[i] := b;
    3: w0[i] := b
  end;
  inc(used);
  if used = 64 then begin block; used := 0 end
end;
procedure sha_byte(b: byte);
begin
  put(b);
  inc(long)
end;
procedure sha_text(const s: string);
var i: integer;
begin for i := 1 to length(s) do sha_byte(ord(s[i])) end;
procedure sha_end(var d: digest);
var i: integer; n: longint;
begin
  n := long * 8;
  put($80);
  while used <> 56 do put(0);
  for i := 1 to 4 do put(0);
  for i := 3 downto 0 do put(lo(word(n shr (8 * i))));
  for i := 0 to 19 do d[i] := state[i xor 3]
end;
function hex(const d: digest): string;
const digits: string[16] = '0123456789abcdef';
var i: integer;
begin
  Result[0] := #40;
  for i := 0 to 19 do begin
    Result[2 * i + 1] := digits[d[i] shr 4 + 1];
    Result[2 * i + 2] := digits[d[i] and 15 + 1]
  end
end;
function unhex(const s: string; var d: digest): boolean;
var i: integer; c: byte;
begin
  unhex := false;
  if length(s) < 40 then exit;
  for i := 0 to 39 do begin
    c := ord(s[i + 1]);
    if (c >= 48) and (c <= 57) then c := c - 48 else if (c >= 97) and (c <= 102) then c := c - 87 else exit;
    if odd(i) then d[i shr 1] := d[i shr 1] or c else d[i shr 1] := c shl 4
  end;
  unhex := true
end;
end.
