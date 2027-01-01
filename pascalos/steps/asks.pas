{$BARE}
{$CODE $2000,$4FFF} {$DATA $5000,$5FFF} {$STACK $6000,$6FFF}
{$R-}
program Asks;
{ Asks a kernel all that Forge and its programs ask, at the addresses of 2022, and keeps every answer from $7000 on.  It runs under the old kernel and under ours:
  tests/test_older.py starts it under both, and the answers must be the same.
  Each answer: a letter, how many bytes, the bytes }
const
  nextevent = 0; readdata = 1; readext = 2; yield_ = 3; runnamed = 6;
  f_open = 23; f_read = 24; f_write = 25; f_close = 26; f_rename = 27; f_delete = 28; f_seek = 29;
  d_open = 30; d_read = 31; d_close = 32; d_mkdir = 33; d_rmdir = 34;
  gettime = 55; settimer = 60;
var
  at: word absolute $7FFE;              { where the next answer goes }
  event, two: array[0..15] of byte;
  data: array[0..255] of byte;
  name, other_name: array[0..127] of char;
  a, c, x, y, stream, other: byte;
  i: integer;
  n, least_: byte;
procedure log_begin(what: char; n: byte); begin poke(at, ord(what)); poke(at + 1, n); at := at + 2 end;
procedure put(b: byte); begin poke(at, b); at := at + 1 end;
procedure say(const s: string); var i: byte; begin log_begin('"', length(s)); for i := 1 to length(s) do put(ord(s[i])) end;
procedure ask(k: byte);                 { and A, the carry, X and Y afterwards }
var low: byte;
begin
  low := k * 4;
  asm
    bra @go
@jump:
    jmp $FF00
@go:
    ldy #low
    lda (bp),y
    sta @jump + 1
    ldx #$5A
    ldy #$A5
    lda #$77
    jsr @jump
    sta a
    stx x
    sty y
    lda #0
    rol
    sta c
  end
end;
procedure told;  begin log_begin('=', 4); put(a); put(c); put(x); put(y) end;
procedure quiet; begin log_begin('c', 1); put(c) end;   { A says nothing when it is not promised }
procedure args(const s: string);        { a name }
var i: byte;
begin
  for i := 1 to length(s) do name[i - 1] := s[i];
  pokew($FB, word(@name)); poke($FD, length(s))
end;
function frames: byte; begin poke($F3, 128); ask(settimer); frames := a end;
function next(pictures: byte): boolean; { an event, if there is one within that time.  Keys and the like are passed over }
var from: byte;
begin
  from := frames;
  repeat
    ask(nextevent);
    if c = 0 then if (event[0] >= 40) and ((event[0] <> $52) or (least_ = 1)) then exit(true);     { (the old kernel makes some timers of its own accord) }
    if c <> 0 then ask(yield_)
  until byte(frames - from) >= pictures;
  next := false
end;
procedure events(how_many, pictures: byte);
var k, i: byte;
begin
  for k := 1 to how_many do
    if next(pictures) then begin
      log_begin('e', 7);
      put(event[0]); put(ord(event[1] <> 0)); put(ord(event[2] <> 0));
      for i := 3 to 6 do put(event[i])
    end else begin log_begin('-', 0); exit end
end;
procedure contents(what: byte; n: byte; mark: char);
var i: byte;
begin
  for i := 0 to 255 do data[i] := $EE;
  pokew($FB, word(@data)); poke($FD, n);
  ask(what);
  log_begin(mark, n); for i := 0 to n - 1 do put(data[i])
end;
procedure sum(n: byte);                 { of what was read: n bytes, 0 is 256 }
var s: word; i: integer;
begin
  for i := 0 to 255 do data[i] := 0;
  pokew($FB, word(@data)); poke($FD, n);
  ask(readdata);
  s := 0;
  for i := 0 to 255 do s := s * 3 + data[i];
  log_begin('s', 2); put(lo(s)); put(hi(s))
end;
function open(const s: string; mode, cookie: byte): byte;
begin args(s); poke($F3, 0); poke($F4, cookie); poke($F5, mode); ask(f_open); quiet; open := a end;
procedure close(s: byte); begin poke($F3, s); ask(f_close); quiet; events(1, 30) end;
procedure read(s, n: byte);
begin
  poke($F3, s); poke($F4, n); ask(f_read); quiet;
  if c = 0 then begin events(1, 30); if event[0] = $2C then sum(event[6]) end
end;
procedure folder(const s: string);
var k: byte; n: word;
begin
  say(s);
  args(s); poke($F3, 0); poke($F4, 9); ask(d_open); quiet; stream := a; events(1, 30);
  if event[0] <> $3C then exit;
  n := 0;
  repeat
    poke($F3, stream); poke($F4, 0); ask(d_read); quiet;
    if c <> 0 then exit;
    event[0] := 0;
    if not next(30) then exit;
    k := event[0];
    log_begin('e', 7); put(k); put(ord(event[1] <> 0)); put(ord(event[2] <> 0)); for i := 3 to 6 do put(event[i]);
    if (k = $3E) or (k = $40) then begin y := event[5]; contents(readdata, y, 'n') end;
    if (k >= $3E) and (k <= $42) then contents(readext, 8, 'x');
    inc(n)
  until (k < $3E) or (k > $42) or (n > 60);
  poke($F3, stream); ask(d_read); quiet; events(1, 30);
  poke($F3, stream); ask(d_close); quiet; events(1, 30)
end;
{$IFDEF WRITES}
procedure write(s: byte; n: byte; first: byte);
var i: integer;
begin
  for i := 0 to 255 do data[i] := first + i * 7;
  poke($F3, s); pokew($FB, word(@data)); poke($FD, n); ask(f_write); quiet; events(1, 30)
end;
procedure change(k: byte; const s: string);
begin say(s); args(s); poke($F3, 0); poke($F4, 21); ask(k); quiet; events(1, 30) end;
procedure rename(const s, to_: string);
var i: byte;
begin
  say(s); say(to_);
  args(s); poke($F3, 0); poke($F4, 22);
  for i := 1 to length(to_) do other_name[i - 1] := to_[i];
  pokew($F8, word(@other_name)); poke($FA, length(to_));
  ask(f_rename); quiet; events(1, 30)
end;
procedure writes;
begin
  stream := open('new.txt', 1, 5); events(1, 30);
  write(stream, 10, 1); write(stream, 200, 9); write(stream, 255, 77); write(stream, 1, 3); close(stream);
  stream := open('new.txt', 0, 5); events(1, 30); read(stream, 255); read(stream, 255); read(stream, 255); close(stream);
  say('again'); stream := open('NEW.txt', 1, 6); events(1, 30); write(stream, 40, 2); close(stream);
  say('nothing in it'); stream := open('one/Nothing in it', 1, 6); events(1, 30); close(stream);
  say('longer'); stream := open('one/long.bin', 1, 6); events(1, 30); for n := 1 to 30 do write(stream, 250, n); close(stream);
  say('two'); stream := open('two.a', 1, 7); events(1, 30); other := open('two.b', 1, 8); events(1, 30);
  write(stream, 100, 5); write(other, 200, 6); write(stream, 200, 7); write(other, 100, 8); close(stream); write(other, 77, 9); close(other);
  say('not there'); n := open('no/a', 1, 9); events(1, 30);
  { (not asked: 'one' to be written on, a folder.  The old kernel takes the folder away with all that is in it, and ours does not do that) }
  change(d_mkdir, 'made'); change(d_mkdir, 'made'); change(d_mkdir, 'made/Inside of it'); change(d_mkdir, 'no/a');
  stream := open('made/in.txt', 1, 7); events(1, 30); write(stream, 100, 5); close(stream);
  change(d_rmdir, 'made'); change(d_rmdir, 'made/inside of it'); change(d_rmdir, 'no'); change(d_rmdir, 'a.txt');
  rename('two.a', 'two.c'); rename('no.a', 'no.b'); rename('two.b', 'two.c'); rename('made/in.txt', 'A longer name.text'); rename('made/in.txt', 'made/out.txt'); rename('made', 'remade');
  change(f_delete, 'two.b'); change(f_delete, 'two.b'); change(f_delete, 'one'); change(f_delete, 'one/two/Deep Name.txt');
  folder(''); folder('one'); folder('made'); folder('remade')
end;
{$ELSE}
procedure reads;
begin
  folder(''); folder('one'); folder('one/two'); folder('nothing');
  say('files');
  stream := open('a.txt', 0, 5); events(1, 30); read(stream, 3); read(stream, 200); read(stream, 200); read(stream, 200); close(stream);
  say('longer');
  stream := open('one/long.bin', 0, 6); events(1, 30);
  for n := 1 to 3 do read(stream, 255);
  poke($F3, stream); poke($F4, 44); poke($F5, 1); pokew($F6, 0); ask(f_seek); quiet; events(1, 30); read(stream, 100);
  poke($F3, stream); poke($F4, 44); poke($F5, 19); pokew($F6, 0); ask(f_seek); quiet; events(1, 30);
  for n := 1 to 5 do read(stream, 255);
  read(stream, 128); close(stream);
  say('two');
  stream := open('one/long.bin', 0, 7); events(1, 30);
  other := open('a.txt', 0, 8); events(1, 30); read(other, 4); read(stream, 100); read(other, 4); close(other); close(stream);
  say('not there'); n := open('no.txt', 0, 11); events(1, 30);
  n := open('one/no/a.txt', 0, 12); events(1, 30);
  n := open('one', 0, 13); events(1, 30);
  say('empty'); stream := open('empty.txt', 0, 14); events(1, 30); read(stream, 10); close(stream);
  say('Name'); stream := open('ONE/Long.BIN', 0, 15); events(1, 30); read(stream, 5); close(stream);
  say('named'); args('nobody'); ask(runnamed); quiet
end;
{$ENDIF}
begin
  at := $7000;
  log_begin('m', 16); for i := 0 to 15 do put(peek(i));
  poke($0001, 0);                       { the multiplier is there only then }
  log_begin('a', 16); for i := $F0 to $FF do put(peek(i));
  x := peek($FA); y := 0;
  if (x < 32) and (peek($F9) < $C0) then begin
    log_begin('l', x); for i := 0 to x - 1 do put(peek(peekw($F8) + i));
    log_begin('T', 128); for i := 0 to 127 do put(peek($0200 + i))
  end;
  pokew($F0, word(@event));
  repeat ask(nextevent) until c <> 0;
  quiet; say('pending'); log_begin('d', 1); put(peek($F2));
  say('yield'); ask(yield_); quiet;
  poke($F3, 128); ask(settimer); quiet; n := a; ask(yield_); ask(yield_); ask(yield_);
  poke($F3, 128); ask(settimer); log_begin('d', 1); put(ord(byte(a - n) >= 1)); 
  poke($F3, 129); ask(settimer); quiet; say('seconds'); log_begin('d', 1); put(ord(a < 60));
  n := frames;
  poke($F3, 0); poke($F4, n + 10); poke($F5, 77); ask(settimer); quiet;
  say('timer'); least_ := 1; repeat until not next(30) or (event[4] = 77); least_ := 0; log_begin('e', 2); put(event[0]); put(event[4]); log_begin('d', 1); put(ord(byte(frames - n) in [9..13]));
  pokew($FB, word(@data)); poke($FD, 8); ask(gettime); quiet; log_begin('t', 6); for i := 0 to 5 do put(data[i]);
{$IFDEF WRITES} writes {$ELSE} reads {$ENDIF};
  say('end');
  poke($7FFD, $5A);
  { and from now on the keys: raw, letter, flags;  128 in front: let go }
  repeat
    ask(nextevent);
    if c <> 0 then ask(yield_)
    else if ((event[0] = 8) or (event[0] = 10)) and (at < $7FF0) then begin log_begin('k', 4); put(event[0]); put(event[4]); put(event[5]); put(event[6]) end
  until false
end.
