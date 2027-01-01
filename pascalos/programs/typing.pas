{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
program Typing;
{ Writes what is typed.  RUN/STOP ends the one in front, a counter in an endless loop; the next one catches it and says so; held for a second it ends that one too }
uses Os;
var
  child, n: word; how: byte; i: integer;
  letters: array[0..15] of byte;
  times: byte;
procedure stopped; interrupt;
begin times := times + 1 end;
begin
  say(2, 0, 'PascalOS, step 2: press RUN/STOP');
  child := fork;
  if child = 0 then repeat inc(n); show(4, 12, n) until false;
  say(4, 0, 'endless');
  to_front(child);
  n := wait(how);
  say(4, 20, 'it was ended by signal');
  show(4, 44, how - 128);
  say(6, 0, 'again: this one catches it.  Hold the key for a second');
  child := fork;
  if child = 0 then begin
    n := signal(s_int, word(@stopped));
    repeat show(8, 12, times) until false
  end;
  say(8, 0, 'caught');
  to_front(child);
  n := wait(how);
  say(8, 20, 'it was ended by signal');
  show(8, 44, how - 128);
  to_front(getpid);
  n := signal(s_int, 1);
  say(10, 0, 'Now type:');
  repeat
    n := read(0, @letters, 16);
    for i := 0 to n - 1 do begin
      if letters[i] = 13 then letters[i] := 10;
      if (letters[i] < 32) and (letters[i] <> 10) and (letters[i] <> 8) or (letters[i] > 126) then begin
        print('<'); print_number(letters[i]); print('>')
      end else n := write(1, @letters[i], 1)
    end
  until false
end.
