unit Folders;
// Folders on the card, and the K2's clock.  A name without a / in front is looked for in the folder that chdir chose; at first that is where the program lies.
{$B-,R-}
interface

procedure chdir(const name: string);                    // from now on names begin there.  '..' leads one up, '/' to the top.  ioresult does not know: ask isfolder first
function getdir: string;                                // where that is now: /Projects/game, or /
function fullname(const name: string): string;          // from the top: /Projects/game/main.pas.  . and .. are worked out
function mkdir(const name: string): boolean;            // false: that was not possible
function rmdir(const name: string): boolean;            // only an empty one
function openfolder(const name: string): boolean;       // to read what is in it, and then, again and again:
function nextfile(var name: string; var folder: boolean): boolean;      // false: that was all.  Only one folder at a time
procedure closefolder;                                  // only needed before the end was reached
function exists(const name: string): boolean;           // a file
function isfolder(const name: string): boolean;
procedure forget;                                       // say so after a folder got another name
function fromcard: boolean;                             // was the program started from the card, and not in the Editor?  Then blocks 40 to 61 are free, too
procedure now(var year, month, day, hour, minute, second: integer);
procedure startprogram(const name, forit: string);      // a .pgz, and a file for it to open, or ''.  It comes back only if that was not possible

implementation

var
  places: array[0..1] of word absolute $0295;   { the run-time says here where its folder is, and who called the program }
  stream: byte;
  reading: boolean;
  done: byte;
  path: string;
  data: array[0..255] of byte;                  { the name, and how many pieces of 256 bytes }
  long: array[0..2] of byte;
  got: array[0..6] of byte;                     { the last answer itself }
  full, seen: string;
  listed: string;                               { the folder that nextfile reads, without the / in front }
  known: string[80];                            { a folder that was there the last time }

function far_get(at: word): byte;               { from the block of the run-time, which is seen at $2000 only while it runs }
begin
  asm
    bra @go
@it: lda $8000
    bra @on
@go: ldy #at
    lda (bp),y
    sta @it+1
    iny
    lda (bp),y
    clc
    adc #$60
    sta @it+2
    lda #55
    ldy $0c
    sta $0c
    bra @it
@on: sty $0c
    ldy #at
    sta (bp),y
  end;
  far_get := lo(at)
end;
procedure far_put(at: word; b: byte);
begin
  asm
    bra @go
@it: sta $8000
    bra @on
@go: ldy #at
    lda (bp),y
    sta @it+1
    iny
    lda (bp),y
    clc
    adc #$60
    sta @it+2
    ldy #b
    lda (bp),y
    tax
    lda #55
    ldy $0c
    sta $0c
    txa
    bra @it
@on: sty $0c
  end
end;

function getdir: string;
var i, n: integer;
begin
  n := far_get(places[0]);
  Result := '/';
  for i := 1 to n do Result := Result + chr(far_get(places[0] + i));
  if copy(Result, 1, 2) = '//' then delete(Result, 1, 1);
  if (length(Result) > 1) and (Result[length(Result)] = '/') then delete(Result, length(Result), 1)
end;
function fullname(const name: string): string;
var rest, part: string; i: integer;
begin
  rest := name + '/';
  if name[1] = '/' then Result := '' else Result := getdir;
  if name = '' then Result := getdir;
  if Result = '/' then Result := '';
  while rest <> '' do begin
    i := pos('/', rest);
    part := copy(rest, 1, i - 1);
    delete(rest, 1, i);
    if part = '..' then begin
      i := length(Result);
      while (i > 0) and (Result[i] <> '/') do dec(i);
      if i > 0 then Result := copy(Result, 1, i - 1)
    end else if (part <> '') and (part <> '.') then Result := Result + '/' + part
  end;
  if Result = '' then Result := '/'
end;
procedure chdir(const name: string);
var s: string; i: integer;
begin
  s := fullname(name);
  delete(s, 1, 1);
  if s <> '' then s := s + '/';
  if length(s) > 64 then exit;
  for i := 0 to length(s) do far_put(places[0] + i, ord(s[i]))
end;

{ asks the kernel, and waits until it says something about folders: what, or 0.  Nothing may come between, for a loop of Pascal looks for RUN STOP, and would take the answer }
function asked(call: byte): byte;
var r, n, arg: byte; p, q, e, w: word;
begin
  arg := 0;                                     { the drive;  or which folder is being read }
  if (call = $7c) or (call = $80) then arg := stream;
  p := word(@path[1]);
  n := length(path);
  q := word(@data);
  e := word(@long);
  w := word(@got);
  r := 0;
  asm
    bra @go
@c: jsr $ff78
    bcc @w
    jmp @no
@go: ldy #call
    lda (bp),y
    sta @c+1
    ldy #p
    lda (bp),y
    sta $fb
    iny
    lda (bp),y
    sta $fc
    ldy #n
    lda (bp),y
    sta $fd
    ldy #arg
    lda (bp),y
    sta $f3
    stz $f4
    stz $f5
    bra @c
@w: jsr $ff00
    bcc @got
    jsr $ff0c
    bra @w
@got: lda ($f0)
    cmp #$3c
    bcc @w
    cmp #$4e
    bcs @w
    ldy #r
    sta (bp),y
    ldy #w
    lda (bp),y
    sta $fb
    iny
    lda (bp),y
    sta $fc
    ldy #6
@k: lda ($f0),y
    sta ($fb),y
    dey
    bpl @k
    lda ($f0)
    cmp #$40                                    { a name:  it, and how long the file is, are fetched at once, for they are gone when somebody asks for the next event }
    beq @name
    cmp #$3e
    bne @no
@name: ldy #q
    lda (bp),y
    sta $fb
    iny
    lda (bp),y
    sta $fc
    ldy #5
    lda ($f0),y
    beq @none
    sta $fd
    jsr $ff04
@none: ldy #e
    lda (bp),y
    sta $fb
    iny
    lda (bp),y
    sta $fc
    lda #3
    sta $fd
    jsr $ff08
@no:
  end;
  asked := r
end;
function event(at: byte): byte;                 { of the last answer }
begin event := got[at] end;
procedure name_it(const name: string);
begin
  path := fullname(name);
  delete(path, 1, 1)
end;
function mkdir(const name: string): boolean;
begin name_it(name); mkdir := asked($84) = $4a end;
function rmdir(const name: string): boolean;
begin known := ''; name_it(name); rmdir := asked($88) = $4c end;
procedure closefolder;
begin
  if reading then done := asked($80);
  reading := false
end;

{ What is there: 0 nothing, 1 a file, 2 a folder.  The names in the folder are read for that.  To try to open it would be quicker, but the kernel of November 2025 spoils
  its list of open files when it cannot open something, and some time later two files are one.  (It is mended in the kernel's sources since.) }
function next(var name: string): byte;          { the next name, and what it is:  0 that was all, 1 a file, 2 a folder, 3 a folder or an empty file, which that kernel does not tell }
var what, flags: byte;
begin
  while reading do begin
    what := asked($7c);
    if what = $40 then begin
      name[0] := chr(event(5));
      flags := event(6);
      move(data, name[1], length(name));
      if (name <> '.') and (name <> '..') then begin
        if flags and $80 <> 0 then exit(1);     { a newer kernel does tell }
        if flags and $10 <> 0 then exit(2);
        if (long[0] or long[1] or long[2]) <> 0 then exit(1);
        exit(3)
      end
    end else if (what <> $3e) and (what <> $42) then closefolder
  end;
  next := 0
end;
function doubtful: byte;                        { path is a folder or an empty file }
var i, n: integer; dot: boolean; before, r: byte;
begin
  dot := false;
  n := length(path);
  for i := 2 to n do if path[i] = '.' then begin if path[i - 1] <> '/' then dot := true end else if path[i] = '/' then dot := false;
  r := 1;
  if dot then begin                             { x.y is a file, most likely.  If a folder can be made in it, it is one }
    path := path + '/~~';
    if asked($84) = $4a then begin r := 2; done := asked($88) end
  end else begin
    before := stream;
    if asked($78) = $3c then begin
      r := 2;
      stream := event(3);
      done := asked($80)
    end;
    stream := before
  end;
  doubtful := r
end;
function nextfile(var name: string; var folder: boolean): boolean;
var r: byte;
begin
  r := next(name);
  if r = 3 then begin path := listed + name; r := doubtful end;
  folder := r = 2;
  nextfile := r <> 0
end;
function look(from, to_: integer): byte;        { the folder is full as far as from - 1, and the name goes on to to_ }
var i: integer; r, before: byte; was: boolean;
begin
  look := 0;
  before := stream;
  was := reading;
  path := copy(full, 2, from - 2);
  reading := asked($78) = $3c;
  stream := event(3);
  repeat
    r := next(seen);
    if (r <> 0) and (length(seen) = to_ - from) then begin
      i := 1;
      while i <= length(seen) do begin
        if seen[i] <> full[from + i] then if upcase(seen[i]) <> upcase(full[from + i]) then break;
        inc(i)
      end;
      if i > length(seen) then begin
        closefolder;
        if r = 3 then begin path := copy(full, 2, to_ - 1); r := doubtful end;
        look := r;
        r := 0
      end
    end
  until r = 0;
  stream := before;
  reading := was
end;
function kind_of(const name: string): byte;
var i, k: integer; r: byte;
begin
  full := fullname(name);
  if (full = '/') or (full = known) then exit(2);
  i := 1;
  if known <> '' then if (copy(full, 1, length(known)) = known) and (full[length(known) + 1] = '/') then i := length(known) + 1;
  repeat
    k := i + 1;
    while (k <= length(full)) and (full[k] <> '/') do inc(k);
    r := look(i, k - 1);
    if k > length(full) then exit(r);
    if r <> 2 then exit(0);
    known := copy(full, 1, k - 1);
    i := k
  until false
end;
function exists(const name: string): boolean;
begin exists := kind_of(name) = 1 end;
function isfolder(const name: string): boolean;
begin isfolder := kind_of(name) = 2 end;
procedure forget;
begin known := '' end;
function openfolder(const name: string): boolean;
begin
  openfolder := false;
  closefolder;
  if kind_of(name) <> 2 then exit;
  name_it(name);
  listed := path;
  if listed <> '' then listed := listed + '/';
  reading := asked($78) = $3c;
  stream := event(3);
  openfolder := reading
end;
function fromcard: boolean;
begin fromcard := peek(places[1]) = 5 end;

procedure now(var year, month, day, hour, minute, second: integer);
var t: array[0..7] of byte; p: word; i: integer;
begin
  p := word(@t);
  asm
    ldy #p
    lda (bp),y
    sta $fb
    iny
    lda (bp),y
    sta $fc
    lda #8
    sta $fd
    jsr $ffdc
  end;
  for i := 0 to 7 do t[i] := (t[i] shr 4) * 10 + (t[i] and 15);
  year := t[0] * 100 + t[1];
  month := t[2];
  day := t[3];
  hour := t[4];
  minute := t[5];
  second := t[6]
end;

{ The K2's own loader is called -, and gets words as a program for it would: a list of where they are, at the lower end of the stack }
procedure startprogram(const name, forit: string);
const call: array[0..28] of byte = (
    $a2, $04,                                   { ldx #4          what is in the five places from $2000 to $BFFF: }
    $b5, $09, $48,                              { lda 9,x   pha }
    $8a, $1a, $95, $09,                         { txa   inc a   sta 9,x }
    $ca, $10, $f6,                              { dex   bpl }
    $20, $18, $ff,                              { jsr $ff18       it does not come back, or }
    $a2, $00,                                   { ldx #0 }
    $68, $95, $09, $e8, $e0, $05, $d0, $f8,     { pla   sta 9,x   inx   cpx #5   bne }
    $60, $00, $00, $00);                        { rts }
var s: string; i, at, many: integer;
begin
  s := fullname(name);
  delete(s, 1, 1);
  s := s + #0;
  many := 4;
  at := length(s);
  if forit <> '' then begin s := s + copy(fullname(forit), 2, 255) + #0; many := 6 end;
  if length(s) > 120 then exit;
  poke($100, ord('-'));
  poke($101, 0);
  for i := 1 to length(s) do poke($109 + i, ord(s[i]));
  pokew($102, $100);
  pokew($104, $10a);
  pokew($106, 0);
  if many = 6 then begin pokew($106, $10a + at); pokew($108, 0) end;
  { the call is made from $0200, where a line that is read would be: with the memory as it was before this program, for the kernel looks through all of it }
  for i := 0 to high(call) do poke($200 + i, call[i]);
  poke($f8, 2); poke($f9, 1); poke($fa, many);
  poke($fb, 0); poke($fc, 1); poke($fd, 1);
  asm
    jsr $0200
  end
end;

begin
  reading := false;
  known := ''
end.
