program Scanner;
{ A piece of our compiler in its own Pascal: names.c, and the words of scan.c.  It reads its own source. }
{$R-}
const
  POOLBYTES = 8192;
  FIXED = 13;
  SKEY = 0; SVAR = 3;
type
  symptr = ^sym;
  sym = record
    link, val, ext: integer;
    owner, kind, typ, lev, n, flag: byte;
    name: string[127];          { its length first }
  end;
  token = (tEof, tId, tInt, tStr, tPlus, tMinus, tStar, tSlash, tEq, tNe, tLt, tGe, tGt, tLe, tLpar, tRpar, tLbra, tRbra,
    tComma, tSemi, tColon, tAssign, tDot, tRange, tCaret, tBad, tKey);
var
  pool: array [0..8191] of byte;
  poolN: integer;
  rows: array [0..31] of integer;
  level: byte;
  tname: string[127];
  inhand: string;
  lin: string;
  at: byte;
  line, tval, error: integer;
  tok: token;
  tsym: symptr;
  ended: boolean;
  source: text;

procedure err(n: integer);
begin
  if error = 0 then error := n
end;

function symAt(a: integer): symptr;
begin
  symAt := ptr(addr(pool) + a)
end;

function row: byte;
begin
  row := (ord(tname[1]) + ord(tname[length(tname)]) * 3 + length(tname)) and 31
end;

function find(owner: byte): symptr;
var a: integer; s: symptr;
begin
  a := rows[row];
  while a <> 0 do begin
    s := symAt(a);
    if s^.owner = owner then
      if s^.name = tname then exit(s);
    a := s^.link
  end;
  find := nil
end;

function even(n: integer): integer;
begin
  even := (n + 1) and $FFFE
end;

function add(owner, kind, typ: byte; val: integer): symptr;
var s: symptr; r: byte;
begin
  s := find(owner);
  if s <> nil then
    if s^.lev = level then err(43);
  if poolN > POOLBYTES - 300 then begin
    err(99);
    poolN := POOLBYTES - 300
  end;
  s := symAt(poolN);
  r := row;
  s^.link := rows[r];
  rows[r] := poolN;
  s^.owner := owner;
  s^.kind := kind;
  s^.typ := typ;
  s^.val := val;
  s^.ext := 0;
  s^.lev := level;
  s^.n := 0;
  s^.flag := 0;
  move(tname, s^.name, length(tname) + 1);
  poolN := even(poolN + FIXED + length(tname));
  add := s
end;

function follow(s: symptr): symptr;
begin
  follow := ptr(ord(s) + even(FIXED + length(s^.name)))
end;

procedure namesDrop(mark: integer; keep: byte);
var r: byte; a: integer; s: symptr;
begin
  for r := 0 to 31 do begin
    a := rows[r];
    while (a >= mark) and (a <> 0) do begin
      s := symAt(a);
      a := s^.link
    end;
    rows[r] := a
  end;
  while keep > 0 do begin
    s := symAt(mark);
    mark := mark + even(FIXED + length(s^.name));
    dec(keep)
  end;
  poolN := mark
end;

function letter(c: char): byte;
begin
  case c of
    'a'..'z', 'A'..'Z', '_': letter := 1;
    '0'..'9': letter := 2
  else letter := 0
  end
end;

procedure nextLine;
begin
  if eof(source) then begin
    ended := true;
    lin := ''
  end else begin
    readln(source, lin);
    inc(line)
  end;
  lin := lin + chr(0);
  at := 1
end;

procedure comment(star: boolean);
begin
  while true do begin
    if lin[at] = chr(0) then begin
      nextLine;
      if ended then exit
    end else begin
      if star then begin
        if (lin[at] = '*') and (lin[at + 1] = ')') then begin at := at + 2; exit end
      end else if lin[at] = '}' then begin inc(at); exit end;
      inc(at)
    end
  end
end;

procedure blanks;
var c: char;
begin
  while true do begin
    c := lin[at];
    if c = chr(0) then begin
      if ended then exit;
      nextLine
    end else if c <= ' ' then inc(at)
    else if c = '{' then begin inc(at); comment(false) end
    else if (c = '(') and (lin[at + 1] = '*') then begin at := at + 2; comment(true) end
    else if (c = '/') and (lin[at + 1] = '/') then
      while lin[at] <> chr(0) do inc(at)
    else exit
  end
end;

function hex(c: char): byte;
begin
  c := upcase(c);
  case c of
    '0'..'9': hex := ord(c) - 48;
    'A'..'F': hex := ord(c) - 55
  else hex := 255
  end
end;

procedure number;
var v: integer; d: byte;
begin
  v := 0;
  tok := tInt;
  if lin[at] = '$' then begin
    inc(at);
    while true do begin
      d := hex(lin[at]);
      if d = 255 then break;
      if (v and $F000) <> 0 then begin err(56); exit end;
      v := v shl 4 + d;
      inc(at)
    end;
    tval := v;
    exit
  end;
  while letter(lin[at]) = 2 do begin
    if v > 3276 then err(56);
    v := v * 10 + ord(lin[at]) - 48;
    inc(at)
  end;
  tval := v
end;

procedure letters;
var n: byte; c: char;
begin
  n := 0;
  while lin[at] = '''' do begin
    inc(at);
    while true do begin
      c := lin[at];
      if c = chr(0) then begin err(55); exit end;
      inc(at);
      if c = '''' then begin
        if lin[at] <> '''' then break;
        inc(at)
      end;
      inc(n);
      inhand[n] := c
    end
  end;
  inhand[0] := chr(n);
  tok := tStr
end;

procedure name;
var n: byte;
begin
  n := 0;
  while letter(lin[at]) <> 0 do begin
    if n < 127 then begin
      inc(n);
      tname[n] := upcase(lin[at])
    end;
    inc(at)
  end;
  tname[0] := chr(n);
  tok := tId;
  tsym := find(0);
  if tsym <> nil then
    if tsym^.kind = SKEY then tok := tKey
end;

function two(c: char; yes, no: token): token;
begin
  inc(at);
  if lin[at] = c then begin
    inc(at);
    two := yes
  end else two := no
end;

procedure next;
var c: char;
begin
  blanks;
  c := lin[at];
  if c = chr(0) then begin tok := tEof; exit end;
  if letter(c) = 1 then begin name; exit end;
  if (letter(c) = 2) or (c = '$') then begin number; exit end;
  case c of
    '''': begin letters; exit end;
    '+': tok := tPlus;
    '-': tok := tMinus;
    '*': tok := tStar;
    '/': tok := tSlash;
    '=': tok := tEq;
    ')': tok := tRpar;
    '[': tok := tLbra;
    ']': tok := tRbra;
    ',': tok := tComma;
    ';': tok := tSemi;
    '^': tok := tCaret;
    '(': begin tok := two('.', tLbra, tLpar); exit end;
    ':': begin tok := two('=', tAssign, tColon); exit end;
    '>': begin tok := two('=', tGe, tGt); exit end;
    '<': begin
        if lin[at + 1] = '>' then begin at := at + 2; tok := tNe; exit end;
        tok := two('=', tLe, tLt); exit
      end;
    '.': begin
        if lin[at + 1] = ')' then begin at := at + 2; tok := tRbra; exit end;
        tok := two('.', tRange, tDot); exit
      end
  else tok := tBad
  end;
  inc(at)
end;

{ MAIN }
procedure key(s: string);
var k: symptr;
begin
  tname := s;
  k := add(0, SKEY, 0, 0)
end;

var i, words, keys, new: integer; s: symptr;
begin
  poolN := 2;
  for i := 0 to 31 do rows[i] := 0;
  key('BEGIN'); key('END'); key('IF'); key('THEN'); key('ELSE'); key('WHILE'); key('DO'); key('PROCEDURE'); key('FUNCTION'); key('VAR');
  level := 1;
  assign(source, 'scanner.pas');
  reset(source);
  nextLine;
  words := 0; keys := 0; new := 0;
  repeat
    next;
    if tok <> tEof then inc(words);
    if tok = tKey then inc(keys);
    if (tok = tId) and (tsym = nil) then begin
      s := add(0, SVAR, 0, line);
      inc(new)
    end
  until (tok = tEof) or (error <> 0);
  writeln(line, ' lines, ', words, ' words, ', keys, ' keys, ', new, ' names, mistake ', error);
  tname := 'SYMAT'; s := find(0); writeln(s^.name, ' first in line ', s^.val);
  s := follow(s); writeln('then ', s^.name);
  namesDrop(2, 0); writeln(find(0) = nil)
end.
