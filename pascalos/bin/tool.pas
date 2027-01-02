unit Tool;
{ What all commands need: what they write is collected, lines out of files or whatever comes in, numbers, and what to say when something did not work }
{$B-,R-}
interface
uses Os;
var
  my_name: string[16];
  out_lost: boolean;                            { something could not be written }
  outcome: byte;                                { of this program: complain makes it 1 }
procedure say(const s: string);                 { to 1, when flush comes, or there is a lot }
procedure say_char(c: char);
procedure line(const s: string);
procedure flush;
procedure complain(const s: string);            { to 2, with the name in front }
procedure fails(const s: string);               { complains about that, and says what errno means }
function among(const w, list: string): integer; { the how manieth of these words it is, 0: none of them }
function why_is(n: word): string;
procedure finish(how: integer);                 { the end }
function number(n: integer): string;
function value(const s: string; var n: integer): boolean;       { false: it is no number }
function given_on(const name: string): boolean; { a name with a value: do the programs that are started get it? }
procedure only_given_on;                        { the others go }
procedure no_folder(const s: string);

{ bytes out of a file.  One at a time }
procedure come_from(number: byte);
function next_byte(var c: char): boolean;       { false: that was all }
{ lines out of the files from argument i on, or of what comes in when there is none }
procedure lines_from(i: integer);
function next_line(var s: string): boolean;     { at most 255 letters.  ended says whether a new line was behind it, or there is more }
var ended: boolean; line_file: string;

implementation
const most = 255;
var
  out: array[0..most] of char; out_n: word;
  in_: array[0..511] of char; in_at, in_n: word; in_from: byte;
  file_at: integer; opened: boolean;

procedure flush;
var n, k: word;
begin
  n := 0;
  while n < out_n do begin
    k := write(1, @out[n], out_n - n);
    if (k = $FFFF) or (k = 0) then begin out_lost := true; n := out_n end else n := n + k
  end;
  out_n := 0
end;
procedure say_char(c: char);
begin
  if out_n > most then flush;
  out[out_n] := c;
  inc(out_n)
end;
procedure say(const s: string);
var i: integer;
begin for i := 1 to length(s) do say_char(s[i]) end;
procedure line(const s: string);
begin say(s); say_char(#10) end;
procedure complain(const s: string);
var t: string; n: word;
begin
  flush;
  t := my_name + ': ' + s + #10;
  n := write(2, pointer(word(@t) + 1), length(t));
  outcome := 1
end;
function why_is(n: word): string;
begin
  case n of
    2: why_is := 'is not there';
    5: why_is := 'the card does not answer';
    8: why_is := 'is no program';
    12: why_is := 'there is no memory left';
    17: why_is := 'is there already';
    18: why_is := 'a folder cannot go into another one';
    20: why_is := 'is no folder';
    21: why_is := 'is a folder';
    22: why_is := 'its folder is not there, or there can be no such name';
    23, 24: why_is := 'too many files are open';
    26: why_is := 'somebody has it open';
    28: why_is := 'the card is full';
    30: why_is := 'may only be read';
    66: why_is := 'is not empty'
    else why_is := 'error ' + number(n)
  end
end;
procedure fails(const s: string);
begin complain(s + ': ' + why_is(errno)) end;
function among(const w, list: string): integer;
var i, k, n: integer;
begin
  i := pos(' ' + w + ' ', list);
  n := 0;
  for k := 1 to i do if list[k] = ' ' then inc(n);
  among := n
end;
procedure finish(how: integer);
begin
  flush;
  if out_lost and (how = 0) then begin fails('not all of it could be written'); how := 1 end;
  quit(lo(how))
end;
function number(n: integer): string;
var w: word;
begin
  w := abs(n);
  Result := '';
  repeat Result := chr(48 + w mod 10) + Result; w := w div 10 until w = 0;
  if n < 0 then Result := '-' + Result
end;
function value(const s: string; var n: integer): boolean;
var i: integer; no_: boolean;
begin
  value := false;
  no_ := s[1] = '-';
  i := 1 + ord(no_);
  if i > length(s) then exit;
  n := 0;
  while i <= length(s) do begin
    if (s[i] < '0') or (s[i] > '9') then exit;
    n := n * 10 + ord(s[i]) - 48;
    inc(i)
  end;
  if no_ then n := -n;
  value := true
end;
function given_on(const name: string): boolean;
var at: word; i: integer;
begin
  given_on := false;
  at := $0800;
  while peek(at) <> 0 do begin
    i := 1;
    while (i <= length(name)) and (peek(at + 1 + i) = ord(name[i])) do inc(i);
    if (i > length(name)) and (peek(at + 1 + i) = ord('=')) then exit(peek(at + 1) <> 0);
    at := at + peek(at) + 1
  end
end;
procedure only_given_on;
var at, n, i: word;
begin
  at := $0800;
  while peek(at) <> 0 do
    if peek(at + 1) = 0 then begin n := peek(at) + 1; for i := at to $0FFF - n do poke(i, peek(i + n)) end
    else at := at + peek(at) + 1
end;
procedure no_folder(const s: string);
begin complain(s + ': is a folder') end;

procedure come_from(number: byte);
begin in_from := number; in_at := 0; in_n := 0 end;
function next_byte(var c: char): boolean;
begin
  if in_at = in_n then begin
    in_at := 0;
    in_n := read(in_from, @in_, 512);
    if in_n = $FFFF then begin in_n := 0; fails(line_file) end;
    if in_n = 0 then exit(false)
  end;
  c := in_[in_at];
  inc(in_at);
  next_byte := true
end;
procedure lines_from(i: integer);
begin
  file_at := i;
  opened := i > arg_count;
  line_file := '-';
  come_from(0)
end;
function next_line(var s: string): boolean;
var c: char; f: word;
begin
  s := '';
  ended := false;
  repeat
    if opened then begin
      while length(s) < 255 do begin
        if not next_byte(c) then break;
        if c = #10 then begin ended := true; if s <> '' then if s[length(s)] = #13 then dec(s[0]); exit(true) end;
        inc(s[0]);
        s[length(s)] := c
      end;
      if s <> '' then exit(true);
      if in_from <> 0 then close(in_from);
      opened := false
    end;
    if file_at > arg_count then exit(false);
    line_file := arg(file_at);
    inc(file_at);
    if line_file = '-' then f := 0 else f := open(line_file);
    if f = $FFFF then fails(line_file) else begin come_from(lo(f)); opened := true end
  until false
end;
begin
  my_name := arg(0);
  while pos('/', my_name) > 0 do delete(my_name, 1, pos('/', my_name));
  out_n := 0;
  out_lost := false;
  outcome := 0
end.
