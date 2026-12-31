unit Scan;
{ scan.c: the source as words. }
{$B-,R-}
interface
uses Kinds, Outside;

procedure err(n: byte);
function letter(c: byte): byte;
function upper(c: byte): byte;
function next_line: byte;
procedure control_text;
procedure text_on;
function text_alone: byte;
procedure name_more(n: byte);
function another: byte;
procedure dotted;
procedure next;
procedure need_name;
procedure need(t: byte; n: byte);
procedure deeper(n: byte);
procedure scan_begin;

implementation

const
  S_KEY = 0;
  S_WORD = 14;
  T_EOF = 0;
  T_ID = 1;
  T_PLUS = 5;
  T_MINUS = 6;
  T_STAR = 7;
  T_SLASH = 8;
  T_EQ = 9;
  T_NE = 10;
  T_LT = 11;
  T_GE = 12;
  T_GT = 13;
  T_LE = 14;
  T_LPAR = 15;
  T_RPAR = 16;
  T_LBRA = 17;
  T_RBRA = 18;
  T_COMMA = 19;
  T_SEMI = 20;
  T_COLON = 21;
  T_ASSIGN = 22;
  T_DOT = 23;
  T_RANGE = 24;
  T_CARET = 25;
  T_ADDTO = 26;
  T_SUBTO = 27;
  T_MULTO = 28;
  T_DIVTO = 29;
  T_AT = 30;
  T_BAD = 31;
  T_ABSOLUTE = 32;
var
  after_dot: byte;
  main_line: word;


procedure err(n: byte);
var
  v1_, v2_: word;
begin
  if error <> 0 then exit;
  error_line := line;
  if (ended <> 0) and (tok = T_EOF) and (n <> 255) then begin
    n := 91;
    inc(error_line);
  end;
  error := n;
  { a word that is wrong in itself, or something is missing or does not fit before it }
  if (n = 41) or (n >= 50) or (word_line = before_line) then begin
    mistake_line := word_line;
    mistake_col := word_col;
  end else begin
    mistake_line := before_line;
    mistake_col := before_col;
  end;
  mistake_in := 0;
  if (included = 1) or (unit_now <> 0) then begin  { the line to show is the one that asked for the file }
    if n = 255 then v1_ := error_line else v1_ := mistake_line;
    mistake_in := v1_;
    if unit_now <> 0 then v2_ := unit_line else v2_ := main_line;
    mistake_line := v2_;
    error_line := mistake_line;
    mistake_col := 0;
    if included <> 1 then go_unit_file(unit_sym);
  end;
  tok := T_EOF;
end;

{ what a name is made of: 1 letter, 2 digit }
function letter(c: byte): byte;
begin
  if (c >= ord('a')) and (c <= ord('z')) then exit(1);
  if (c >= ord('A')) and (c <= ord('Z')) then exit(1);
  if c = ord('_') then exit(1);
  if (c >= ord('0')) and (c <= ord('9')) then exit(2);
  Result := 0;
end;

function upper(c: byte): byte;
var
  v1_: byte;
begin
  if (c >= ord('a')) and (c <= ord('z')) then v1_ := lo(c - 32) else v1_ := c;
  Result := v1_;
end;

{ 0: that was all }
function next_line: byte;
var
  more: byte;
begin
  if included = 2 then begin
    included := 1;
    main_line := line;
    line := 0;
  end;
  more := src_line(@lin[0]);
  if (more = 0) and (included <> 0) then begin
    included := 0;
    line := main_line;
    src_back;
    more := src_line(@lin[0]);
  end;
  if more = 0 then begin
    lin[0] := 0;
    at := 0;
    ended := 1;
    exit(0);
  end;
  inc(line);
  at := 0;
  Result := 1;
end;

{ at is behind its beginning }
procedure comment(star: byte);
begin
  if lin[at] = ord('$') then begin
    in_star := star;
    go_directive();
    star := in_star;
  end;
  while true do begin
    if lin[at] = 0 then begin
      if next_line = 0 then exit;
      continue;
    end;
    if star <> 0 then begin
      if (lin[at] = ord('*')) and (lin[at + 1] = ord(')')) then begin
        inc(at, 2);
        exit;
      end;
    end else if lin[at] = 125 then begin
      inc(at);
      exit;
    end;
    inc(at);
  end;
end;

procedure blanks;
var
  c: byte;
begin
  while true do begin
    c := lin[at];
    if c = 0 then begin
      if ended <> 0 then exit;
      dropped := next_line;
    end else if (c = 32) or (c < 32) then inc(at)
    else if c = 123 then begin
      inc(at);
      comment(0);
    end else if (c = ord('(')) and (lin[at + 1] = ord('*')) then begin
      inc(at, 2);
      comment(1);
    end else if (c = ord('/')) and (lin[at + 1] = ord('/')) then while lin[at] <> 0 do inc(at)
    else exit;
  end;
end;

{ the word was ^, and a string is wanted }
procedure control_text;
begin
  dec(at);
  go_text(0);
end;

(* the word is the } behind a value *)
procedure text_on;
begin
  mixed := 0;
  if (tok <> T_BAD) or (lin[lo(at - 1)] <> 125) then begin
    err(214);
    exit;
  end;
  go_text(1);
end;

{ does nothing but a comma or a bracket come behind the text with values in hand? }
function text_alone: byte;
var
  i: byte;
begin
  i := at;
  while true do begin
    if lin[i] = 0 then exit(0);
    if lin[i] = 39 then begin
      inc(i);
      if lin[i] <> 39 then break;
    end;
    inc(i);
  end;
  while lin[i] = 32 do inc(i);
  Result := ord((lin[i] = ord(',')) or (lin[i] = ord(')')));
end;

{ the letters and digits that come now are tname from n on }
procedure name_more(n: byte);
begin
  while letter(lin[at]) <> 0 do begin
    if n < 127 then begin
      tname[n] := upper(lin[at]);
      inc(n);
    end;
    inc(at);
  end;
  tname_len := n;
end;

{ a dot and a name come now: they too are tname }
function another: byte;
var
  n: byte;
begin
  n := tname_len;
  if (lin[at] <> ord('.')) or (letter(lin[at + 1]) <> 1) or (n > 120) then exit(0);
  inc(at);
  tname[n] := ord('.');
  name_more(n + 1);
  Result := 1;
end;

procedure dotted;
begin
  while another <> 0 do;
end;

procedure name;
var
  k: byte;
begin
  name_more(0);
  tok := T_ID;
  only_unit := 255;
  tsym := go_find(0);
  if (tsym = nil) and ((unit_n <> 0) or (unit_sym <> nil) or (tname[0] = ord('Q'))) and (lin[at] = ord('.')) and
      (after_dot = 0) then if go_in_with() = 0 then go_from_unit();
  if tsym <> nil then begin
    k := tsym^.kind;
    if k = S_KEY then tok := tsym^.typ;
    if k = S_WORD then word_is := tsym^.val_;
  end;
end;

{ a sign of one letter or, when c follows, of two }
function two(c: byte; yes: byte; no: byte): byte;
begin
  inc(at);
  if lin[at] = c then begin
    inc(at);
    exit(yes);
  end;
  Result := no;
end;

procedure next;
var
  c: byte;
begin
  if mixed <> 0 then begin
    err(214);  { no value can stand here }
  end;
  if error <> 0 then begin
    tok := T_EOF;
    exit;
  end;
  before_line := word_line;
  before_col := word_col;
  after_dot := ord(tok = T_DOT);
  word_is := 0;
  blanks;
  word_line := line;
  word_col := at;
  c := lin[at];
  if c = 0 then begin
    tok := T_EOF;
    exit;
  end;
  if letter(c) = 1 then begin
    name;
    exit;
  end;
  if (letter(c) = 2) or (c = ord('$')) or (c = ord('%')) then begin
    go_number();
    exit;
  end;
  case c of
    39 { ' }, 35 { # }: begin
      go_text(0);
      exit;
    end;
    43 { + }: begin
      tok := two(ord('='), T_ADDTO, T_PLUS);
      exit;
    end;
    45 { - }: begin
      tok := two(ord('='), T_SUBTO, T_MINUS);
      exit;
    end;
    42 { * }: begin
      tok := two(ord('='), T_MULTO, T_STAR);
      exit;
    end;
    47 { / }: begin
      tok := two(ord('='), T_DIVTO, T_SLASH);
      exit;
    end;
    64 { @ }: tok := T_AT;
    61 { = }: tok := T_EQ;
    41 { ) }: tok := T_RPAR;
    91 { [ }: tok := T_LBRA;
    93 { ] }: tok := T_RBRA;
    44 { , }: tok := T_COMMA;
    59 { ; }: tok := T_SEMI;
    94 { ^ }: tok := T_CARET;
    40 { ( }: begin
      tok := two(ord('.'), T_LBRA, T_LPAR);
      exit;
    end;
    58 { : }: begin
      tok := two(ord('='), T_ASSIGN, T_COLON);
      exit;
    end;
    62 { > }: begin
      tok := two(ord('='), T_GE, T_GT);
      exit;
    end;
    60 { < }: begin
      if lin[at + 1] = ord('>') then begin
        inc(at, 2);
        tok := T_NE;
        exit;
      end;
      tok := two(ord('='), T_LE, T_LT);
      exit;
    end;
    46 { . }: begin
      if lin[at + 1] = ord(')') then begin
        inc(at, 2);
        tok := T_RBRA;
        exit;
      end;
      tok := two(ord('.'), T_RANGE, T_DOT);
      exit;
    end;
    34 { " }: err(205);
    else
      tok := T_BAD;
  end;
  inc(at);
end;

{ a new name must come now }
procedure need_name;
begin
  if (tok = T_ID) or (error <> 0) then exit;
  if tok >= T_ABSOLUTE then begin
    next;
    err(53);
  end else err(58);
end;

{ this must come now, else it is mistake n }
procedure need(t: byte; n: byte);
begin
  if tok <> t then begin
    err(n);
    exit;
  end;
  next;
end;

{ n: about the bytes of the 65C02's stack that it takes }
procedure deeper(n: byte);
begin
  inc(deep, n);
  if deep > 184 then err(99);
end;

procedure scan_begin;
begin
  deep := 0;
  mixed := 0;
  error := 0;
  error_line := 0;
  mistake_line := 0;
  mistake_col := 0;
  included := 0;
  mistake_in := 0;
  tok := T_SEMI;
  go_defines_begin();
  go_new_text();
end;

end.
