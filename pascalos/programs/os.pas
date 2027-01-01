unit Os;
{ What a program can ask the kernel;  and numbers on the screen, which all programs share for now }
{$R-}
interface
procedure yield;                        { the next one, please }
function getpid: word;                  { its number }
function getppid: word;                 { and that of who started it }
function argument: word;                { what execute gave it }
function fork: word;                    { two of it go on from here: one gets 0, the other one the number of the new one.  $FFFF: no room }
procedure execute(const name: string; argument: word);  { that program takes the place of this one.  It comes back only if it was not possible.
  First those that lie in memory, and then it is a path on the card }
procedure execute_with(const name, texts: string);      { the same, and what it gets are texts }
function texts: string;
procedure execute_number(n, argument: word);
function images: word;                  { so many programs init starts, itself and idle counted }
function wait(var code: byte): word;    { until one that it started has ended: which one, and how.  $FFFF: there is none }
procedure quit(code: byte);             { 0: all went well.  A program ends with this }
function blocks: word;                  { so many pieces of 8 KB are free }
function ticks: word;                   { pictures since the start }

{ signals }
const
  s_int = 2; s_kill = 9; s_pipe = 13; s_alarm = 14; s_term = 15; s_child = 20;         { RUN/STOP sends the first one, and the second when it is held }
function kill(who: word; signal: byte): word;           { send it one.  0: is there such a program?  Gives back 0, or $FFFF }
function signal(which: byte; what: word): word;         { what: 0 the usual, which is the end;  1 nothing;  else word(@p), p being an interrupt procedure }
function alarm(pictures: word): word;   { s_alarm after that time, 0: not any more.  Gives back what was left }
procedure to_front(who: word);          { this one gets the keys, and what RUN/STOP sends }
{ whoever waits in a call when his procedure for a signal is called gets $FFFF from that call }

{ reading and writing.  0: the keys, 1 and 2: the screen, unless whoever started it has changed that }
function pipe(var from, into: byte): boolean;
function read(number: byte; into: pointer; count: word): word;          { how many it got, perhaps fewer.  0: there is nothing more }
function write(number: byte; from: pointer; count: word): word;
procedure close(number: byte);
function dup(number: byte): word;
function dup2(number, as_: byte): word; { as_ leads from now on to the same as number }
function select(numbers, pictures: word): word;         { until one of them has something to read, at most so long, $FFFF for ever.  A bit for each }

{ the card.  Names as in Unix, from / on or from the folder that the program is in }
type
  entry = record
    attributes: byte;                   { 16: a folder;  1: only to be read }
    size, size2: word;                  { the lower half, and the upper one }
    when_: array[0..5] of byte;         { year from 1980 on, month, day, hour, minute, second }
    name: array[0..127] of char         { and a 0 }
  end;
function open(const name: string): word;                { a file to be read, or a folder.  Gives its number, $FFFF: no, and errno says why }
function seek(number: byte; low, high: word; from: byte): boolean;      { from 0: the beginning, 1: here, 2: the end.  high = $FFFF: backwards }
var place, place2: word;                { where that was }
function next_entry(number: byte; var e: entry): boolean;       { the next one of a folder }
function stat(const name: string; var e: entry): boolean;
function chdir(const name: string): boolean;
function getcwd: string;
function create(const name: string): word;              { a new one, in place of what was there, to be written }
function append(const name: string): word;              { to write behind what is there.  One can write or read, not both }
function unlink(const name: string): boolean;           { takes a file off the card }
function rename(const name, to_: string): boolean;      { to_ must not be there yet.  A file may go to another folder, a folder may not }
function mkdir(const name: string): boolean;
function rmdir(const name: string): boolean;            { an empty one }
function errno: word;                   { 2: not there, 5: the card, 8: no program, 9: no such number, 19: no card, 20: no folder, 21: a folder, 23, 24: too many,
                                          17: there already, 18: a folder stays where it is, 22: no such name is possible, or its folder is not there, 26: somebody has it open, 28: the card is full, 30: only to be read, 66: not empty }
function name_of(var e: entry): string;
procedure sleep(pictures: word);
procedure print(const s: string);       { to 1 }
procedure print_number(n: word);
procedure new_line;

{ columns from 0 to 71: a television may cut off some at each side }
procedure say(row, column: integer; const s: string);
procedure show(row, column: integer; n: word);  { five digits }

implementation
const
  call = $FE00;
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
var named: array[0..127] of char;      { a name as the kernel wants it: letters and a 0 }
procedure name_it(const name: string);
var i: integer;
begin
  for i := 1 to length(name) do if i < 128 then named[i - 1] := name[i];
  named[length(name) and 127] := #0
end;
procedure go(const name: string);
var at: word;
begin
  name_it(name);
  at := word(@named);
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
procedure execute(const name: string; argument: word);
begin
  pokew($F0, argument);
  poke($0200, 0);
  go(name)
end;
procedure execute_with(const name, texts: string);
var i: integer;
begin
  for i := 0 to length(texts) do poke($0200 + i, ord(texts[i]));
  go(name)
end;
function texts: string;
var i: integer;
begin
  Result := '';
  for i := 1 to peek($0200) do Result := Result + chr(peek($0200 + i))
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
var given: array[0..3] of word;         { the kernel finds there what does not fit into X and Y }
function with_given(what: byte): word;
var low, high: byte; at: word;
begin
  at := word(@given);
  asm
    ldy #at
    lda (bp),y
    tax
    iny
    lda (bp),y
    pha
    ldy #what
    lda (bp),y
    ply
    jsr call
    ldy #low
    sta (bp),y
    txa
    ldy #high
    sta (bp),y
  end;
  with_given := low + high shl 8
end;
function kill(who: word; signal: byte): word;
begin given[0] := who; given[1] := signal; kill := with_given(10) end;
function signal(which: byte; what: word): word;
begin given[0] := which; given[1] := what; signal := with_given(11) end;
function alarm(pictures: word): word;
begin given[0] := pictures; alarm := with_given(12) end;
var dropped: word;
procedure to_front(who: word);
begin given[0] := who; dropped := with_given(13) end;
function pipe(var from, into: byte): boolean;
var both: word;
begin
  both := with_given(14);
  from := lo(both);
  into := hi(both);
  pipe := both <> $FFFF
end;
function read(number: byte; into: pointer; count: word): word;
begin given[0] := number; given[1] := word(into); given[2] := count; read := with_given(15) end;
function write(number: byte; from: pointer; count: word): word;
begin given[0] := number; given[1] := word(from); given[2] := count; write := with_given(16) end;
procedure close(number: byte);
begin given[0] := number; dropped := with_given(17) end;
function dup(number: byte): word;
begin given[0] := number; dup := with_given(18) end;
function dup2(number, as_: byte): word;
begin given[0] := number; given[1] := as_; dup2 := with_given(19) end;
function select(numbers, pictures: word): word;
begin given[0] := numbers; given[1] := pictures; select := with_given(20) end;
function open_as(const name: string; how: word): word;
begin name_it(name); given[0] := word(@named); given[1] := how; open_as := with_given(21) end;
function open(const name: string): word; begin open := open_as(name, 0) end;
function create(const name: string): word; begin create := open_as(name, 1) end;
function append(const name: string): word; begin append := open_as(name, 2) end;
function named_call(const name: string; what: byte): boolean;
begin name_it(name); given[0] := word(@named); named_call := with_given(what) <> $FFFF end;
function unlink(const name: string): boolean; begin unlink := named_call(name, 28) end;
function mkdir(const name: string): boolean; begin mkdir := named_call(name, 30) end;
function rmdir(const name: string): boolean; begin rmdir := named_call(name, 31) end;
function rename(const name, to_: string): boolean;
var i: integer; other: array[0..127] of char;
begin
  name_it(to_);
  for i := 0 to 127 do other[i] := named[i];
  given[1] := word(@other);
  rename := named_call(name, 29)
end;
function seek(number: byte; low, high: word; from: byte): boolean;
begin
  given[0] := number; given[1] := low; given[2] := high; given[3] := from;
  seek := with_given(22) <> $FFFF;
  place := given[1];
  place2 := given[2]
end;
function next_entry(number: byte; var e: entry): boolean;
begin given[0] := number; given[1] := word(@e); next_entry := with_given(23) = 1 end;
function stat(const name: string; var e: entry): boolean;
begin name_it(name); given[0] := word(@named); given[1] := word(@e); stat := with_given(24) <> $FFFF end;
function chdir(const name: string): boolean;
begin name_it(name); given[0] := word(@named); chdir := with_given(25) <> $FFFF end;
function text_of(at: pointer): string;
var i: integer; p: ^char;
begin
  Result := '';
  p := at;
  while p^ <> #0 do begin Result := Result + p^; inc(p) end
end;
function getcwd: string;
begin given[0] := word(@named); dropped := with_given(26); getcwd := text_of(@named) end;
function errno: word; begin errno := with_given(27) end;
function name_of(var e: entry): string; begin name_of := text_of(@e.name) end;
procedure sleep(pictures: word);
begin dropped := select(0, pictures) end;
procedure print(const s: string);
begin dropped := write(1, pointer(word(@s) + 1), length(s)) end;
procedure print_number(n: word);
var s: string[6];
begin
  s := '';
  repeat s := chr(48 + n mod 10) + s; n := n div 10 until n = 0;
  print(s)
end;
procedure new_line;
begin print(#10) end;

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
begin for i := 1 to length(s) do put($C003 + row * 80 + column + i, s[i]) end;
procedure show(row, column: integer; n: word);
var i: byte; at: word;
begin
  at := $C008 + row * 80 + column;
  for i := 0 to 4 do begin
    put(at - i, chr(48 + n mod 10));
    n := n div 10
  end
end;
end.
