unit Index;
{ Git's index: which files belong to the next commit, and what was in them when they were added.  It lies in the first half of the room b, in the order that came, and
  a table says in which order by name.  One entry: 20 bytes the sum, 4 the size, 1 a mark, 1 how long the name is, the name.
  The second half of that room:  a text that is compared (from half on), and the names in a folder that is being looked through (from list on) }
{$B-,R-}
interface
uses Folders, Streams, Sha1, Rooms, Objects;
const most = 400; half = 32768; list = 49152;
type name = string[100];
var n: integer;                                 { how many }

procedure clear;
procedure read_index;
procedure write_index;
procedure entry_name(i: integer; var s: string);
procedure entry_sum(i: integer; var d: digest);
function entry_size(i: integer): longint;
function mark(i: integer): byte;
procedure set_mark(i: integer; m: byte);
function same_sum(i: integer; const d: digest): boolean;
function place_of(const s: string): integer;    { the first one whose name is not smaller }
function find(const s: string): integer;        { -1: there is none }
procedure set_entry(const s: string; const d: digest; size: longint; m: byte);
procedure remove(i: integer);
function under(const folder: string): boolean;  { is there one in this folder? }

implementation
var
  where: array[0..most] of word;
  used: word;
  f: stream;

procedure clear;
begin n := 0; used := 0 end;
procedure entry_name(i: integer; var s: string);
var at: word; k: integer;
begin
  at := where[i] + 25;
  for k := 0 to get(b, at) do s[k] := chr(get(b, at + k))
end;
procedure entry_sum(i: integer; var d: digest);
var k: integer;
begin for k := 0 to 19 do d[k] := get(b, where[i] + k) end;
function entry_size(i: integer): longint;
begin entry_size := longint(getword(b, where[i] + 20)) + longint(getword(b, where[i] + 22)) * 65536 end;
function mark(i: integer): byte;
begin mark := get(b, where[i] + 24) end;
procedure set_mark(i: integer; m: byte);
begin put(b, where[i] + 24, m) end;
function same_sum(i: integer; const d: digest): boolean;
var k: integer;
begin
  same_sum := false;
  for k := 0 to 19 do if get(b, where[i] + k) <> d[k] then exit;
  same_sum := true
end;
function place_of(const s: string): integer;
var low, high, mid: integer; t: string;
begin
  low := 0;
  high := n;
  while low < high do begin
    mid := (low + high) div 2;
    entry_name(mid, t);
    if t < s then low := mid + 1 else high := mid
  end;
  place_of := low
end;
function find(const s: string): integer;
var i: integer; t: string;
begin
  find := -1;
  i := place_of(s);
  if i = n then exit;
  entry_name(i, t);
  if t = s then find := i
end;
function under(const folder: string): boolean;
var i: integer; t: string;
begin
  under := false;
  i := place_of(folder + '/');
  if i = n then exit;
  entry_name(i, t);
  under := copy(t, 1, length(folder) + 1) = folder + '/'
end;
procedure set_entry(const s: string; const d: digest; size: longint; m: byte);
var i, k: integer; at: word;
begin
  i := find(s);
  if i < 0 then begin
    if (n = most) or (used + 26 + length(s) >= half) then begin fail('too many files'); exit end;
    i := place_of(s);
    for k := n downto i + 1 do where[k] := where[k - 1];
    inc(n);
    where[i] := used;
    for k := 0 to length(s) do put(b, used + 25 + k, ord(s[k]));
    used := used + 26 + length(s)
  end;
  at := where[i];
  for k := 0 to 19 do put(b, at + k, d[k]);
  putword(b, at + 20, word(size));
  putword(b, at + 22, word(size shr 16));
  put(b, at + 24, m)
end;
procedure remove(i: integer);
var k: integer;
begin
  dec(n);
  for k := i to n - 1 do where[k] := where[k + 1]
end;

function in_: byte;
var c: byte;
begin in_ := nextbyte(f) end;
function in4: longint;
var r: longint; k: integer;
begin
  r := 0;
  for k := 1 to 4 do r := r * 256 + in_;
  in4 := r
end;
procedure read_index;
var i, k, many, long: integer; d: digest; s: string; size: longint; flags: word;
begin
  clear;
  if not openread(f, gitfolder + 'index') then exit;
  if (in4 <> $44495243) or (in4 <> 2) then begin fail('this kind of index is not known here'); if shut(f) then; exit end;
  many := integer(in4);
  for i := 1 to many do begin
    for k := 1 to 36 do flags := in_;           { times, device, number, mode, owner }
    size := in4;
    for k := 0 to 19 do d[k] := in_;
    flags := word(in_) shl 8;
    flags := flags or in_;
    if flags and $3000 <> 0 then fail('a merge is not finished.  That has to be done on the other computer');
    long := flags and $fff;
    s := '';
    for k := 1 to long do s := s + chr(in_);
    for k := 1 to 8 - (62 + long) mod 8 do flags := in_;
    if length(s) > 100 then fail('a name is too long: ' + s);
    if trouble <> '' then begin if shut(f) then; exit end;
    set_entry(s, d, size, 0)
  end;
  if shut(f) then
end;
procedure o(c: byte);
begin putbyte(f, c); sha_byte(c) end;
procedure o4(w: longint);
begin o(lo(word(w shr 24))); o(lo(word(w shr 16))); o(hi(word(w))); o(lo(word(w))) end;
procedure write_index;
var i, k: integer; d: digest; s: string; g: file;
begin
  if not openwrite(f, gitfolder + 'index.new', false) then begin fail('the index could not be written'); exit end;
  sha_begin;
  o4($44495243);
  o4(2);
  o4(n);
  for i := 0 to n - 1 do begin
    entry_sum(i, d);
    entry_name(i, s);
    for k := 1 to 6 do o4(0);                   { no times:  the Git of another computer looks into the file itself then }
    o4(33188);                                  { octal 100644: an ordinary file }
    o4(0);
    o4(0);
    o4(entry_size(i));
    for k := 0 to 19 do o(d[k]);
    o(0);
    o(length(s));
    for k := 1 to length(s) do o(ord(s[k]));
    for k := 1 to 8 - (62 + length(s)) mod 8 do o(0)
  end;
  sha_end(d);
  for k := 0 to 19 do putbyte(f, d[k]);
  if not shut(f) then begin fail('not all of the index could be written'); exit end;
  {$I-}
  assign(g, gitfolder + 'index');
  erase(g);
  if ioresult <> 0 then k := 0;
  assign(g, gitfolder + 'index.new');
  rename(g, gitfolder + 'index');
  if ioresult <> 0 then fail('the index could not be written')
  {$I+}
end;
end.
