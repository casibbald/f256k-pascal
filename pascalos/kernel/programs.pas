unit Programs;
{ Who there is, who waits for what, and signals }
{$R-}
interface
uses Shared, Memory;
const
  nothing = $FFFF;                      { the answer when it is not possible: BSD's -1 }
  { what one can wait for.  0 to 15: the pipe of this number }
  for_child = 32;  for_key = 33;  for_any = 34;         { for_any: select, which looks again at everything }
  { signals, as in BSD }
  s_int = 2; s_kill = 9; s_pipe = 13; s_alarm = 14; s_term = 15; s_child = 20;
var
  parent, code, channel: each;
  was_a, was_x, was_y: each;            { the call that it waits for }
  front: byte;                          { the program that gets the keys, and what RUN/STOP sends }
  alarm: array[0..15] of word;          { so many pictures until its alarm, 0: none }
  nap: array[0..15] of word;            { and until it need not wait in select any longer }
  reply: word;
  args: array[0..3] of word;            { what a call was given beside A, X and Y }

function pid_of(n: byte): word;
function who(number: word): byte;       { the program with this number, 255: there is none }
function place: byte;                   { for one more program, 255: there is none }
procedure new_pid(n: byte);
procedure schedule;
procedure wait_here(what: byte);        { until somebody calls wake: then this call is made again }
procedure wake(what: byte);
procedure start(n, which: byte; argument: word);        { the program in fresh begins with this image;  255: its code is there already }
procedure no_signals(n: byte);          { nothing of its own for any of them }
procedure signals_from(n, from: byte);  { as that one has it }
procedure post(n, signal: byte);        { send it one }
function on_signal(n, signal: byte; what: word): word;  { what: 0 the usual, 1 nothing, else an interrupt procedure.  Gives back what it was }
function deliver(n: byte): byte;        { to one with a notice: 0, or the signal that ends it }

implementation
var
  last_pid: word;
  actions: array[0..127] of word;       { eight for each program }

function pid_of(n: byte): word; begin pid_of := pid[n] + pid2[n] shl 8 end;
function who(number: word): byte;
var n: byte;
begin
  for n := 0 to most - 1 do if (state[n] <> free) and (pid_of(n) = number) then exit(n);
  who := 255
end;
function place: byte;
var n: byte;
begin
  for n := 2 to most - 1 do if state[n] = free then exit(n);
  place := 255
end;
procedure new_pid(n: byte);             { as in BSD: the next number that nobody has }
begin
  repeat
    inc(last_pid);
    if last_pid > 30000 then last_pid := 2
  until who(last_pid) = 255;
  pid[n] := lo(last_pid);
  pid2[n] := hi(last_pid)
end;

procedure schedule;
begin
  asm
    jsr @there
    bra @back
@there:
    jmp (choose_at)
@back:
  end
end;
procedure wait_here(what: byte);
begin
  state[current] := asleep;
  channel[current] := what;
  again[current] := 1;
  was_a[current] := call_a;
  was_x[current] := call_x;
  was_y[current] := call_y
end;
procedure wake(what: byte);
var n: byte;
begin
  for n := init to most - 1 do
    if state[n] = asleep then
      if (channel[n] = what) or (channel[n] = for_any) then state[n] := ready
end;
procedure start(n, which: byte; argument: word);
var i: byte; at: word;
begin
  map(n);
  if which <> 255 then for i := 1 to image[which].codes do copy_block(image[which].first + i - 1, fresh[i]);
  look_at(fresh[0]);                    { as if it had called, just before its first instruction }
  at := window + $1FC;
  poke(at, 0);
  poke(at + 1, $30);
  pokew(at + 2, $1FFF);
  pokew(window + $F0, argument);
  saved[n] := $FB;
  broken[n] := 0;
  handling[n] := 0;
  again[n] := 0;
  state[n] := ready
end;

{ ---- signals ---- }
function bit_of(signal: byte): byte;    { eight of them are enough, 255: that is none of them }
begin
  case signal of
    s_kill: bit_of := 0;
    s_int: bit_of := 1;
    s_term: bit_of := 2;
    s_pipe: bit_of := 3;
    s_alarm: bit_of := 4;
    s_child: bit_of := 5
    else bit_of := 255
  end
end;
procedure no_signals(n: byte);
var i: byte;
begin
  for i := n * 8 to n * 8 + 7 do actions[i] := 0;
  pending[n] := 0;
  notice[n] := 0;
  handling[n] := 0
end;
procedure signals_from(n, from: byte);
var i: byte;
begin
  no_signals(n);
  for i := 0 to 7 do actions[n * 8 + i] := actions[from * 8 + i];
  handling[n] := handling[from]
end;
function on_signal(n, signal: byte; what: word): word;
var b: byte;
begin
  b := bit_of(signal);
  if (b = 255) or (b = 0) then exit(nothing);
  on_signal := actions[n * 8 + b];
  actions[n * 8 + b] := what
end;
procedure post(n, signal: byte);
var b: byte; what: word;
begin
  b := bit_of(signal);
  if (n <= init) or (b = 255) then exit;                { those two are never ended }
  if (state[n] = free) or (state[n] = ended) then exit;
  what := actions[n * 8 + b];
  if (what = 1) or (signal = s_child) and (what = 0) then exit;
  pending[n] := pending[n] or 1 shl b;
  if (b = 0) or (handling[n] = 0) then begin
    notice[n] := 1;
    if state[n] = asleep then state[n] := ready
  end
end;
function deliver(n: byte): byte;
const numbers: array[0..7] of byte = (s_kill, s_int, s_term, s_pipe, s_alarm, s_child, 0, 0);
var b: byte; what, at: word;
begin
  deliver := 0;
  notice[n] := 0;
  if pending[n] = 0 then exit;
  b := 0;
  while pending[n] and (1 shl b) = 0 do inc(b);
  pending[n] := pending[n] and not (1 shl b);
  what := actions[n * 8 + b];
  if what = 0 then exit(numbers[b]);
  if again[n] <> 0 then begin           { it waited: that call comes back without having done anything }
    again[n] := 0;
    nap[n] := 0;
    result_a[n] := $FF;
    result_x[n] := $FF
  end;
  { its stack, from above: where it was, as it lies there; what it would have got; and then as if this procedure were called, and came back to @returned }
  look_at(blocks[n * 8]);
  at := window + $100 + saved[n] - 10;
  poke(at + 10, broken[n]);
  poke(at + 9, result_a[n]);
  poke(at + 8, result_x[n]);
  poke(at + 7, result_y[n]);
  pokew(at + 5, returned_at);
  poke(at + 4, $30);
  pokew(at + 2, what - 1);
  poke(at + 1, $30);
  poke(at, 0);
  saved[n] := saved[n] - 11;
  broken[n] := 0;
  handling[n] := 1
end;
end.
