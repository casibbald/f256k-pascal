{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Calls;
{ How long does a call take that changes nothing?  Start this and nothing else }
uses Os;
var row, i: integer; from, dots: longint;
    timer: longint absolute $D650;      { the count is in the upper three bytes }
    low: array[0..3] of byte absolute from; high: array[0..3] of byte absolute dots;
    each: word;
begin
  row := 4 + 2 * argument;
  say(row, 0, 'a call');
  say(row + 2, 0, 'one inside');
  say(row, 20, 'tenths of a dot; 250 are 1 us');
  repeat
    from := timer;
    for i := 1 to 2000 do asm lda #1; jsr $FF00 end;
    dots := timer;
    { the difference, without the lowest byte of the count: 256 dots a step, 2000 calls, so 1.28 tenths of a dot each }
    each := (high[2] + high[3] shl 8) - (low[2] + low[3] shl 8);
    show(row, 12, each + each div 4 + each div 32);
    from := timer;
    for i := 1 to 2000 do asm lda #7; jsr $FF00 end;
    dots := timer;
    each := (high[2] + high[3] shl 8) - (low[2] + low[3] shl 8);
    show(row + 2, 12, each + each div 4 + each div 32)
  until false
end.
