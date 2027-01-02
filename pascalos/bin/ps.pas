{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Ps;
{ ps: which programs there are, what each is doing, and how much memory it has }
uses Os, Tool;
{ The kernel keeps that in the block that everybody sees: kernel/shared.pas }
const state = $F800; pid = $F8C0; pid2 = $F8D0; his = $F8E0; maps = $F900; quarters = $F860; called = $FB00;
var n, i, k: integer; s: string; first: byte;
begin
  line('  PID   KB  DOES    NAME');
  for n := 0 to 15 do if peek(state + n) <> 0 then begin
    s := number(peek(pid + n) + peek(pid2 + n) shl 8);
    while length(s) < 5 do s := ' ' + s;
    say(s);
    k := 0;
    for i := 0 to 6 do if (i = 0) or (peek(maps + n * 8 + i) <> peek(maps + n * 8)) then inc(k);
    s := number(k * 8);
    if peek(his + n) <> 0 then s := '-';
    while length(s) < 5 do s := ' ' + s;
    say(s);
    case peek(state + n) of
      1: say('  runs    ');
      2: say('  waits   ');
      3: say('  ended   ')
    end;
    if n = 0 then line('idle') else if n = 1 then line('init')
    else begin
      if peek(called + n * 16) = 0 then say('(came with the kernel)');
      i := 0;
      while (i < 15) and (peek(called + n * 16 + i) <> 0) do begin say_char(chr(peek(called + n * 16 + i))); inc(i) end;
      say_char(#10)
    end
  end;
  line(number(blocks * 8) + ' KB are free');
  finish(0)
end.
