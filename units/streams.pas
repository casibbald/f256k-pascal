unit Streams;
// Files of any length, read or written from the beginning to the end.  Only a piece of 240 bytes lies in the memory, where a file of the language itself
// (text, file of ...) lies in it as a whole:  this is for copying, and for programs that fill the memory with something else.
{$B-,R-}
interface
type
  stream = record
    handle, mode, at, have: byte;                       // mode 0: closed, 1: is read, 2: is written, 3: something went wrong
    data: array[1..240] of byte
  end;
function openread(var s: stream; const name: string): boolean;          // false: it is not there
function openwrite(var s: stream; const name: string; behind: boolean): boolean;        // behind: at the end of what there is
function ended(var s: stream): boolean;
function nextbyte(var s: stream): byte;                 // 0 behind the end
procedure putbyte(var s: stream; b: byte);
function shut(var s: stream): boolean;                  // false: something went wrong, for instance no room on the card
function lengthof(const name: string): longint;         // it reads the whole file for that, for the kernel does not say it

implementation
uses Folders;
var got: array[0..6] of byte;                   { the last answer itself }

{ One call for the kernel and its answer, 0 for none:  with n bytes from p on, or up to n bytes to there }
function asked(call, handle, mode: byte; p: word; n: byte): byte;
var r, good, also: byte; w: word;
begin
  r := 0;                                       { answers can come late, such as the one for the file this program itself came from: only those that belong to this call count }
  good := $2a; also := $28;                     { open: it is, or is not there }
  if call = $60 then begin good := $2c; also := $30 end;        { read: a piece, or the end }
  if call = $64 then begin good := $2e; also := $38 end;
  if call = $68 then begin good := $32; also := $38 end;
  w := word(@got);
  asm
    bra @go
@c: jsr $ff5c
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
    ldy #handle
    lda (bp),y
    sta $f3
    stz $f4
    ldy #mode
    lda (bp),y
    sta $f5
    ldy #call
    lda (bp),y
    cmp #$60
    bne @c
    lda $fd
    sta $f4
    bra @c
@w: jsr $ff00
    bcc @got
    jsr $ff0c
    bra @w
@got: lda ($f0)
    cmp #$38                                    { something went wrong }
    beq @is
    ldy #good
    cmp (bp),y
    beq @is
    ldy #also
    cmp (bp),y
    bne @w
@is: ldy #r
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
    cmp #$2c                                    { a piece is fetched at once, for it is gone when somebody asks for the next event }
    bne @no
    ldy #6
    lda ($f0),y
    beq @no
    sta $fd
    ldy #p
    lda (bp),y
    sta $fb
    iny
    lda (bp),y
    sta $fc
    jsr $ff04
@no:
  end;
  asked := r
end;
function event(at: byte): byte;
begin event := got[at] end;

function open_(var s: stream; const name: string; mode: byte): boolean;
var path: string;
begin
  path := fullname(name);
  s.at := 1;
  s.have := 0;
  s.mode := 0;
  open_ := false;
  if asked($5c, 0, mode, word(@path[2]), length(path) - 1) <> $2a then exit;
  s.handle := event(3);
  open_ := true
end;
procedure fill(var s: stream);
var r: byte;
begin
  s.at := 1;
  s.have := 0;
  if s.mode <> 1 then exit;
  r := asked($60, s.handle, 0, word(@s.data), 240);
  if r = $2c then s.have := event(6)
  else if r <> $30 then s.mode := 3
end;
procedure empty(var s: stream);
var done, n: byte;
begin
  done := 0;
  while (done < s.have) and (s.mode = 2) do begin
    n := 0;
    if asked($64, s.handle, 0, word(@s.data) + done, s.have - done) = $2e then n := event(6);
    if n = 0 then s.mode := 3;
    done := done + n
  end;
  s.have := 0
end;
function openread(var s: stream; const name: string): boolean;
begin
  openread := false;
  if not exists(name) then exit;                { (to try it would spoil something in the kernel: see Folders) }
  if open_(s, name, 0) then begin s.mode := 1; fill(s); openread := true end
end;
function ended(var s: stream): boolean;
begin ended := s.at > s.have end;
function nextbyte(var s: stream): byte;
begin
  if s.at > s.have then exit(0);
  nextbyte := s.data[s.at];
  inc(s.at);
  if s.at > s.have then fill(s)
end;
procedure putbyte(var s: stream; b: byte);
begin
  inc(s.have);
  s.data[s.have] := b;
  if s.have = 240 then empty(s)
end;
function shut(var s: stream): boolean;
var r: byte;
begin
  shut := false;
  if s.mode = 0 then exit;
  if s.mode = 2 then empty(s);
  r := asked($68, s.handle, 0, 0, 0);
  shut := (s.mode <> 3) and (r = $32);
  s.mode := 0
end;
function begun(var s: stream; const name: string): boolean;
begin
  begun := false;
  if isfolder(name) or not isfolder(name + '/..') then exit;
  if open_(s, name, 1) then begin s.mode := 2; begun := true end
end;
function go_on(var s: stream; const name: string): boolean;     { the kernel of today cannot write behind what is there, so the old file gets another name, and is copied }
var old: stream; f: file; io: boolean;
begin
  go_on := false;
  {$I-}
  assign(f, name + '~');
  if exists(name + '~') then begin erase(f); if ioresult <> 0 then exit end;
  assign(f, name);
  rename(f, name + '~');
  if ioresult <> 0 then exit;
  io := openread(old, name + '~');
  if io then if not begun(s, name) then begin io := shut(old); io := false end;
  if not io then begin assign(f, name + '~'); rename(f, name); io := ioresult = 0; exit end;
  while not ended(old) do putbyte(s, nextbyte(old));
  if shut(old) and (s.mode = 2) then begin
    assign(f, name + '~');
    erase(f);
    go_on := ioresult = 0
  end
  {$I+}
end;
function openwrite(var s: stream; const name: string; behind: boolean): boolean;
begin
  if behind and exists(name) then openwrite := go_on(s, name) else openwrite := begun(s, name)
end;
function lengthof(const name: string): longint;
var s: stream; n: longint;
begin
  n := 0;
  if openread(s, name) then begin
    while s.have <> 0 do begin n := n + s.have; fill(s) end;
    if shut(s) then
  end;
  lengthof := n
end;
end.
