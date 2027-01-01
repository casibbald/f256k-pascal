{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Turns;
{ How long does a change take?  Start two of these and nothing else: each gives its turn away 1000 times, so there are 2000 changes between two looks at the timer }
uses Os;
var row, i: integer; from, dots: longint;
    timer: longint absolute $D650;      { the count is in the upper three bytes }
    low: array[0..3] of byte absolute from; high: array[0..3] of byte absolute dots;
    each: word;
begin
  row := 4 + 2 * argument;
  say(row, 0, 'a change');
  say(row, 20, 'tenths of a dot; 250 are 1 us');
  repeat
    from := timer;
    for i := 1 to 1000 do asm lda #0; jsr $FF00 end;
    dots := timer;
    { the difference, without the lowest byte of the count: 256 dots a step, 2000 changes, so 1.28 tenths of a dot each }
    each := (high[2] + high[3] shl 8) - (low[2] + low[3] shl 8);
    show(row, 12, each + each div 4 + each div 32)
  until false
end.
