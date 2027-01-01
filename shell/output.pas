unit Output;
{ What commands write and read, and the words that they are given.  That goes to the screen, into a file, or into a text that the shell works with, and comes from the
  keyboard or a file: a command need not know.  Ways can lie within one another, as in  (ls; cat x > y) | wc }
{$B-,R-}
interface
const most_words = 24; most_ways = 4;
type
  word_text = string[100];
  words = array[0..most_words] of word_text;
var
  args: words;                                      { 0 is the command }
  args_n: integer;                              { the last one }
  status: integer;                              { 0: it went well }
  open_end: boolean;                            { the line that in_line gave was only a part of a long one, or the last, and nothing ended it }
  grown: string;                                { what was written for $( ), at most 255 letters }

procedure say(const s: string);
procedure line(const s: string);
procedure complain(const s: string);            { always on the screen, and the status is 1 }
function into_file(const name: string; behind: boolean): boolean;
procedure into_text;
procedure into_screen;                          { whatever is around it }
procedure written;                              { back to where it went before }
function from_file(const name: string): boolean;
procedure read_;                                { back to where it came from before }
function to_screen: boolean;
function has_input: boolean;                    { not from the keyboard }
function in_line(var s: string): boolean;       { the next line;  false: that was all }
function number(n: longint): string;
function two(n: integer): string;               { 07 }

implementation
uses Folders, Streams;
var
  outs, ins: array[1..most_ways] of stream;
  kinds: array[0..most_ways] of (screen, a_file, a_text);
  out_n, in_n: integer;

function to_screen: boolean;
begin to_screen := kinds[out_n] = screen end;
procedure say(const s: string);
var i: integer;
begin
  case kinds[out_n] of
    screen: if pos(#10, s) = 0 then write(s) else for i := 1 to length(s) do if s[i] = #10 then writeln else write(s[i]);
    a_file: for i := 1 to length(s) do putbyte(outs[out_n], ord(s[i]));
    a_text: if length(grown) + length(s) < 256 then grown := grown + s
  end
end;
procedure line(const s: string);
begin
  say(s);
  if kinds[out_n] = screen then writeln else say(#10)
end;
procedure complain(const s: string);
begin
  writeln(s);
  status := 1
end;
procedure written;
begin
  if kinds[out_n] = a_file then if not shut(outs[out_n]) then begin writeln('not all of it could be written'); status := 1 end;
  dec(out_n)
end;
function into_file(const name: string; behind: boolean): boolean;
begin
  into_file := false;
  if out_n = most_ways then begin complain('too many files at a time'); exit end;
  if not openwrite(outs[out_n + 1], name, behind) then begin complain(name + ' cannot be written'); exit end;
  inc(out_n);
  kinds[out_n] := a_file;
  into_file := true
end;
procedure into_text;
begin
  if out_n = most_ways then exit;
  inc(out_n);
  kinds[out_n] := a_text;
  grown := ''
end;
procedure into_screen;
begin
  while out_n > 0 do written;
  while in_n > 0 do read_
end;
function from_file(const name: string): boolean;
begin
  from_file := false;
  if in_n = most_ways then begin complain('too many files at a time'); exit end;
  if not openread(ins[in_n + 1], name) then begin complain(name + ' is not there'); exit end;
  inc(in_n);
  open_end := false;
  from_file := true
end;
procedure read_;
begin
  if not shut(ins[in_n]) then complain('not all of it could be read');
  dec(in_n)
end;
function has_input: boolean;
begin has_input := in_n > 0 end;
function in_line(var s: string): boolean;
var c: byte;
begin
  in_line := false;
  if in_n = 0 then begin if eof(input) then exit; readln(s) end
  else begin
    if ended(ins[in_n]) then exit;
    open_end := true;
    s := '';
    while not ended(ins[in_n]) do begin
      c := nextbyte(ins[in_n]);
      if c = 10 then begin open_end := false; break end;
      inc(s[0]);
      s[length(s)] := chr(c);
      if length(s) = 255 then break
    end;
    if (s <> '') and not open_end then if s[length(s)] = #13 then dec(s[0])
  end;
  in_line := true
end;
function number(n: longint): string;
var s: string;
begin str(n, s); number := s end;
function two(n: integer): string;
begin if n < 10 then two := '0' + number(n) else two := number(n) end;
begin
  out_n := 0;
  in_n := 0;
  kinds[0] := screen;
  status := 0
end.
