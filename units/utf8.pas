unit Utf8;
{ texts as a Mac, Windows or Linux writes them into a file: letters after
  the first 128 take two, three or four bytes there }
interface
function utf8decode(const s: ansistring): unicodestring;
function utf8encode(const u: unicodestring): ansistring;

implementation

function utf8decode(const s: ansistring): unicodestring;
var i, n, more, k: integer; c: byte; code: longint; bad: boolean;
begin
  setlength(Result, length(s));
  i := 1;
  n := 0;
  while i <= length(s) do begin
    c := ord(s[i]);
    i := i + 1;
    bad := false;
    if c < $80 then begin more := 0; code := c end
    else if (c >= $C2) and (c < $E0) then begin more := 1; code := c and $1F end
    else if (c >= $E0) and (c < $F0) then begin more := 2; code := c and $0F end
    else if (c >= $F0) and (c < $F5) then begin more := 3; code := c and $07 end
    else begin more := 0; bad := true end;
    for k := 1 to more do
      if not bad then begin
        if i > length(s) then bad := true
        else if ord(s[i]) and $C0 <> $80 then bad := true
        else begin code := code * 64 + (ord(s[i]) and $3F); i := i + 1 end
      end;
    if bad then code := $FFFD;            { the sign for "this was no letter" }
    n := n + 1;
    if code > 65535 then begin            { it takes two places in a unicodestring }
      code := code - 65536;
      Result[n] := widechar($D800 + code div 1024);
      n := n + 1;
      Result[n] := widechar($DC00 + code mod 1024)
    end else Result[n] := widechar(code)
  end;
  setlength(Result, n)
end;

function utf8encode(const u: unicodestring): ansistring;
var i: integer; code, low: longint;
begin
  Result := '';
  i := 1;
  while i <= length(u) do begin          { ($D800 would be a negative number, as in Turbo Pascal) }
    code := ord(u[i]);
    i := i + 1;
    if (code >= 55296) and (code < 56320) and (i <= length(u)) then begin
      low := ord(u[i]);
      if (low >= 56320) and (low < 57344) then begin
        code := (code - 55296) * 1024 + (low - 56320) + 65536;
        i := i + 1
      end
    end;
    if code < $80 then Result += chr(code)
    else if code < $800 then
      Result += chr($C0 + code div 64) + chr($80 + code mod 64)
    else if code < $10000 then
      Result += chr($E0 + code div 4096) + chr($80 + code div 64 mod 64) + chr($80 + code mod 64)
    else
      Result += chr($F0 + code div 262144) + chr($80 + code div 4096 mod 64)
        + chr($80 + code div 64 mod 64) + chr($80 + code mod 64)
  end
end;

end.
