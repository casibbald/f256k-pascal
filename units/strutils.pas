unit StrUtils;
// Working with text.
interface

function uppercase(const s: string): string;
function lowercase(const s: string): string;
function trim(const s: string): string;                 // without the spaces at both ends
function inttostr(n: integer): string;
function wordtostr(n: word): string;
function longtostr(n: longint): string;
function floattostr(x: Q12.12): string;                 // 2.5, or whatever has a fixed point
function strtoint(const s: string): integer;            // 0 if it is no number
function strtolong(const s: string): longint;
function repeated(c: char; times: integer): string;
function padleft(const s: string; wide: integer): string;       // spaces before it, until it is so wide
function padright(const s: string; wide: integer): string;
function startswith(const s, first: string): boolean;
function replaced(const s, old, new_: string): string;  // each old one by the new one

implementation

function uppercase(const s: string): string;
begin
  Result := s;
  for var i := 1 to length(s) do Result[i] := upcase(s[i])
end;

function lowercase(const s: string): string;
begin
  Result := s;
  for var i := 1 to length(s) do
    if s[i] in ['A'..'Z'] then Result[i] := chr(ord(s[i]) + 32)
end;

function trim(const s: string): string;
var first: integer = 1;
  last: integer = length(s);
begin
  while (first < last) and (s[first] = ' ') do inc(first);
  while (last >= first) and (s[last] = ' ') do dec(last);
  Result := copy(s, first, last - first + 1)
end;

function inttostr(n: integer): string;
var s: string[7];
begin
  str(n, s);
  Result := s
end;

function wordtostr(n: word): string;
var s: string[7];
begin
  str(n, s);
  Result := s
end;

function longtostr(n: longint): string;
var s: string[12];
begin
  str(n, s);
  Result := s
end;

function floattostr(x: Q12.12): string;
var s: string[16];
begin
  str(x, s);
  Result := s
end;

function strtolong(const s: string): longint;
var n: longint; code: integer;
begin
  val(s, n, code);
  if code = 0 then Result := n else Result := 0
end;

function strtoint(const s: string): integer;
var n, code: integer;
begin
  val(s, n, code);
  if code = 0 then Result := n else Result := 0
end;

function repeated(c: char; times: integer): string;
begin
  Result := '';
  for var i := 1 to times do Result += c
end;

function padleft(const s: string; wide: integer): string;
begin
  Result := repeated(' ', wide - length(s)) + s
end;

function padright(const s: string; wide: integer): string;
begin
  Result := s + repeated(' ', wide - length(s))
end;

function startswith(const s, first: string): boolean;
begin
  Result := copy(s, 1, length(first)) = first
end;

function replaced(const s, old, new_: string): string;
var rest: string = s;
  at: integer;
begin
  Result := '';
  if old = '' then exit(s);
  at := pos(old, rest);
  while at > 0 do begin
    Result += copy(rest, 1, at - 1) + new_;
    delete(rest, 1, at + length(old) - 1);
    at := pos(old, rest)
  end;
  Result += rest
end;

end.
