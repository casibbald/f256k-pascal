unit Objects;
{ Git's objects, one file each, as the Git of every other computer writes and reads them:  the kind, a blank, how long it is, 0, and then the bytes;  all that packed by
  zlib, in a file whose name is the sum (Sha1) of it.  Written here without making it smaller, which zlib allows;  read in all three ways. }
{$B-,R-}
interface
uses Folders, Streams, Sha1, Rooms;

var
  gitfolder: string;                            { /Projects/game/.git/ }
  trouble: string;                              { not '': what went wrong }
  kind: string[8];                              { of the object that load found: blob, tree, commit, tag }
  size: word;                                   { and how long it is;  its bytes are in the room a }

procedure fail(const what: string);             { the first one counts }
function object_name(const d: digest): string;
function has(const d: digest): boolean;
function load(const d: digest): boolean;
{ Writing: what it is and how long, its bytes, and then what it is called.  The bytes come twice: the name is only known when all were seen }
procedure sum_begin(const what: string; long: longint);
procedure sum_byte(c: byte);
procedure sum_end(var d: digest);
function store_file(const name: string; var d: digest; keep: boolean): boolean;         { keep: false: only the sum }
procedure store_room(const what: string; room: byte; from, long: word; var d: digest);

implementation

procedure fail(const what: string);
begin if trouble = '' then trouble := what end;
function object_name(const d: digest): string;
var s: string;
begin
  s := hex(d);
  object_name := gitfolder + 'objects/' + copy(s, 1, 2) + '/' + copy(s, 3, 38)
end;
function has(const d: digest): boolean;
begin has := exists(object_name(d)) end;

{ ---- unpacking ---- }
type codes = record                             { how many codes there are of each length, and what they mean, in order }
  many: array[0..15] of integer;
  means: array[0..287] of integer
end;
var
  f: stream;
  bits: word;                                   { those that were read and not used yet, }
  left: byte;                                   { so many }
  at: longint;                                  { where the next byte goes, before the head was taken off }
  head: string;                                 { 'blob 12' }
  in_head, bad: boolean;
  letters, ways: codes;

function next_byte: byte;
begin
  if ended(f) then bad := true;
  next_byte := nextbyte(f)
end;
function take(n: byte): word;                   { the next n bits, up to 13 }
var r: word; c: byte;
begin
  r := 0;
  c := 0;
  while n <> 0 do begin
    if left = 0 then begin bits := next_byte; left := 8 end;
    if odd(bits) then r := r or 1 shl c;
    bits := bits shr 1;
    dec(left);
    inc(c);
    dec(n)
  end;
  take := r
end;
procedure give(c: byte);                        { a byte of the object }
begin
  if in_head then begin
    if c = 0 then in_head := false else head := head + chr(c);
    if length(head) > 30 then bad := true
  end else begin
    if at > 65535 then bad := true else put(a, word(at), c);
    at := at + 1
  end
end;
procedure make(var k: codes; const long: array of byte; from, n: integer);      { the codes, from how long each is }
var i: integer; where: array[0..15] of integer;
begin
  for i := 0 to 15 do k.many[i] := 0;
  for i := 0 to n - 1 do inc(k.many[long[from + i]]);
  k.many[0] := 0;
  where[1] := 0;
  for i := 1 to 14 do where[i + 1] := where[i] + k.many[i];
  for i := 0 to n - 1 do if long[from + i] <> 0 then begin
    k.means[where[long[from + i]]] := i;
    inc(where[long[from + i]])
  end
end;
function decode(var k: codes): integer;
var code, first, index, n: integer; i: byte;
begin
  code := 0; first := 0; index := 0;
  for i := 1 to 15 do begin
    if left = 0 then begin bits := next_byte; left := 8 end;
    code := code or (bits and 1);
    bits := bits shr 1;
    dec(left);
    n := k.many[i];
    if code - n < first then exit(k.means[index + code - first]);
    index := index + n;
    first := (first + n) shl 1;
    code := code shl 1
  end;
  bad := true;
  decode := 256
end;
procedure packed_block;
const
  long0: array[0..28] of integer = (3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258);
  long1: array[0..28] of byte = (0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0);
  far0: array[0..29] of integer = (1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577);
  far1: array[0..29] of byte = (0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13);
var c, n: integer; back: longint; i: integer; ahead: string;
begin
  repeat
    c := decode(letters);
    if bad then exit;
    if c < 256 then give(c)
    else if c > 256 then begin
      c := c - 257;
      if c > 28 then begin bad := true; exit end;
      n := long0[c] + integer(take(long1[c]));
      c := decode(ways);
      if bad or (c > 29) then begin bad := true; exit end;
      back := longint(far0[c]) + take(far1[c]);
      for i := 1 to n do
        if in_head then begin give(ord(head[length(head) + 1 - integer(back)])) end
        else if back > at then begin            { it reaches into the head, which ends with a 0 }
          c := integer(back - at) - 1;
          if c = 0 then give(0) else if c <= length(head) then give(ord(head[length(head) + 1 - c])) else bad := true;
          if bad then exit
        end else give(get(a, word(at - back)))
    end
  until c = 256
end;
procedure own_codes;                            { the codes stand before the block }
const order: array[0..18] of byte = (16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15);
var long: array[0..319] of byte; n, m, i, c, k: integer; last: byte;
begin
  n := take(5) + 257;
  m := take(5) + 1;
  k := take(4) + 4;
  for i := 0 to 18 do long[i] := 0;
  for i := 0 to k - 1 do long[order[i]] := take(3);
  make(letters, long, 0, 19);
  i := 0;
  last := 0;
  while i < n + m do begin
    c := decode(letters);
    if bad then exit;
    k := 1;
    if c < 16 then last := c
    else if c = 16 then k := 3 + take(2)
    else begin
      last := 0;
      if c = 17 then k := 3 + take(3) else k := 11 + take(7)
    end;
    while (k > 0) and (i < 320) do begin long[i] := last; inc(i); dec(k) end
  end;
  make(letters, long, 0, n);
  make(ways, long, n, m)
end;
procedure fixed_codes;
var long: array[0..287] of byte; i: integer;
begin
  for i := 0 to 287 do if i < 144 then long[i] := 8 else if i < 256 then long[i] := 9 else if i < 280 then long[i] := 7 else long[i] := 8;
  make(letters, long, 0, 288);
  for i := 0 to 29 do long[i] := 5;
  make(ways, long, 0, 30)
end;
function load(const d: digest): boolean;
var last: boolean; n: word; i, code: integer; w: longint;
begin
  load := false;
  if not has(d) then begin fail('there is no object ' + copy(hex(d), 1, 10) + '.  (Packs are not read yet: git unpack-objects on the other computer)'); exit end;
  if not openread(f, object_name(d)) then begin fail('an object cannot be read'); exit end;
  left := 0;
  at := 0;
  head := '';
  in_head := true;
  bad := next_byte and 15 <> 8;
  if next_byte and 32 <> 0 then bad := true;
  if not bad then repeat
    last := take(1) = 1;
    case take(2) of
      0: begin
        left := 0;
        n := next_byte;
        n := n or word(next_byte) shl 8;
        w := next_byte + next_byte;
        while (n <> 0) and not bad do begin give(next_byte); dec(n) end
      end;
      1: begin fixed_codes; packed_block end;
      2: begin own_codes; if not bad then packed_block end;
      3: bad := true
    end
  until last or bad;
  if shut(f) then;
  i := pos(' ', head);
  kind := copy(head, 1, i - 1);
  val(copy(head, i + 1, 20), w, code);
  if bad or (code <> 0) or (w <> at) then begin
    if at > 65535 then fail('an object is longer than 64 KB') else fail('the object ' + copy(hex(d), 1, 10) + ' is broken');
    exit
  end;
  size := word(at);
  load := true
end;

{ ---- writing ---- }
var
  out: stream;
  low, high: word;                              { zlib's own sum }
  block_left, all_left: longint;

procedure sum_begin(const what: string; long: longint);
var s: string[12];
begin
  str(long, s);
  sha_begin;
  sha_text(what + ' ' + s);
  sha_byte(0)
end;
procedure sum_byte(c: byte);
begin sha_byte(c) end;
procedure sum_end(var d: digest);
begin sha_end(d) end;

procedure o(c: byte);
begin putbyte(out, c) end;
procedure out_word(w: word);
begin
  o(lo(w));
  o(hi(w))
end;
procedure out_byte(c: byte);
var n: word;
begin
  if block_left = 0 then begin                  { a block that is not packed: whether it is the last, how long, and that once more the other way round }
    n := 65535;
    if all_left < 65535 then n := word(all_left);
    block_left := n;
    if n = all_left then o(1) else o(0);
    out_word(n);
    out_word(not n)
  end;
  o(c);
  low := low + c;                               { both modulo 65521 }
  if (low < c) or (low >= 65521) then low := low + 15;
  n := high;
  high := high + low;
  if (high < n) or (high >= 65521) then high := high + 15;
  block_left := block_left - 1;
  all_left := all_left - 1
end;
function out_begin(const what: string; long: longint; const d: digest): boolean;        { false: it is there already }
var s: string[24]; i: integer;
begin
  out_begin := false;
  if has(d) then exit;
  str(long, s);
  s := what + ' ' + s + #0;
  if not isfolder(gitfolder + 'objects/' + copy(hex(d), 1, 2)) then
    if not mkdir(gitfolder + 'objects/' + copy(hex(d), 1, 2)) then begin fail('no folder can be made for the objects'); exit end;
  if not openwrite(out, object_name(d), false) then begin fail('an object could not be written'); exit end;
  o($78);
  o($01);
  low := 1;
  high := 0;
  block_left := 0;
  all_left := long + length(s);
  for i := 1 to length(s) do out_byte(ord(s[i]));
  out_begin := true
end;
procedure out_end;
begin
  o(hi(high));
  o(lo(high));
  o(hi(low));
  o(lo(low));
  if not shut(out) then fail('not all of an object could be written')
end;
function store_file(const name: string; var d: digest; keep: boolean): boolean;
var g: stream; n: longint; i: word;
begin
  store_file := false;
  if not exists(name) then begin fail(name + ' is not there'); exit end;
  n := lengthof(name);
  if n > 65500 then begin fail(name + ' is longer than 64 KB'); exit end;      { nobody could read it here again }
  if not openread(g, name) then begin fail(name + ' cannot be read'); exit end;
  sum_begin('blob', n);
  for i := 1 to word(n) do sha_byte(nextbyte(g));
  if shut(g) then;
  sum_end(d);
  if keep then
    if out_begin('blob', n, d) then begin
      if openread(g, name) then for i := 1 to word(n) do out_byte(nextbyte(g));
      if shut(g) then;
      out_end
    end;
  store_file := trouble = ''
end;
procedure store_room(const what: string; room: byte; from, long: word; var d: digest);
var i: word;
begin
  sum_begin(what, long);
  i := 0;
  while i <> long do begin sha_byte(get(room, from + i)); inc(i) end;
  sum_end(d);
  if out_begin(what, long, d) then begin
    i := 0;
    while i <> long do begin out_byte(get(room, from + i)); inc(i) end;
    out_end
  end
end;
begin
  trouble := ''
end.
