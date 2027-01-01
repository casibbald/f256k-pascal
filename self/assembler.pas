program Assembler;
{ The assembler for the run-time, in Pascal:  it reads the files that stand in run.lst, one in a line, and writes run.bin and run.h.  tools/asm65.py does the same on
  another computer, and says what may be written.

  The text is read once, without its remarks, and kept in blocks of 8 KB.  Then it is gone through again and again.  Each time the labels are where the time before
  has put them, until none of them moves any more;  then the branches that do not reach become one around a jump, and that moves labels again.  The last time the
  bytes are written. }
{$B-,R-}

const
  text_in: array[0..19] of byte = (32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 47, 48, 49, 50, 52, 53);
  most_names = 2503;                            { a prime, for find }
  most_lines = 16000;
  far_bytes = 2000;                             { a bit for each of them }
  most_files = 20;
  none = 0;
  quote = #39;
  split = #1;                                   { between two instructions in one line }

type
  way = (imp, acc, imm, zp, zpx, zpy, izx, izy, izp, rel, abso, abx, aby, ind, iax);      { how an instruction names what it works with }
  operation = record name: string[3]; code: array[way] of byte end;
  short = string[40];

const
  ops: array[0..62] of operation = (
    {                     imp  acc  imm   zp  zpx  zpy  izx  izy  izp  rel  abs  abx  aby  ind  iax }
    (name: 'adc'; code: (  0,   0, $69, $65, $75,   0, $61, $71, $72,   0, $6d, $7d, $79,   0,   0)),
    (name: 'and'; code: (  0,   0, $29, $25, $35,   0, $21, $31, $32,   0, $2d, $3d, $39,   0,   0)),
    (name: 'asl'; code: (  0, $0a,   0, $06, $16,   0,   0,   0,   0,   0, $0e, $1e,   0,   0,   0)),
    (name: 'bcc'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0, $90,   0,   0,   0,   0,   0)),
    (name: 'bcs'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0, $b0,   0,   0,   0,   0,   0)),
    (name: 'beq'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0, $f0,   0,   0,   0,   0,   0)),
    (name: 'bit'; code: (  0,   0, $89, $24, $34,   0,   0,   0,   0,   0, $2c, $3c,   0,   0,   0)),
    (name: 'bmi'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0, $30,   0,   0,   0,   0,   0)),
    (name: 'bne'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0, $d0,   0,   0,   0,   0,   0)),
    (name: 'bpl'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0, $10,   0,   0,   0,   0,   0)),
    (name: 'bra'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0, $80,   0,   0,   0,   0,   0)),
    (name: 'bvc'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0, $50,   0,   0,   0,   0,   0)),
    (name: 'bvs'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0, $70,   0,   0,   0,   0,   0)),
    (name: 'clc'; code: ($18,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'cld'; code: ($d8,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'cli'; code: ($58,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'clv'; code: ($b8,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'cmp'; code: (  0,   0, $c9, $c5, $d5,   0, $c1, $d1, $d2,   0, $cd, $dd, $d9,   0,   0)),
    (name: 'cpx'; code: (  0,   0, $e0, $e4,   0,   0,   0,   0,   0,   0, $ec,   0,   0,   0,   0)),
    (name: 'cpy'; code: (  0,   0, $c0, $c4,   0,   0,   0,   0,   0,   0, $cc,   0,   0,   0,   0)),
    (name: 'dec'; code: (  0, $3a,   0, $c6, $d6,   0,   0,   0,   0,   0, $ce, $de,   0,   0,   0)),
    (name: 'dex'; code: ($ca,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'dey'; code: ($88,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'eor'; code: (  0,   0, $49, $45, $55,   0, $41, $51, $52,   0, $4d, $5d, $59,   0,   0)),
    (name: 'inc'; code: (  0, $1a,   0, $e6, $f6,   0,   0,   0,   0,   0, $ee, $fe,   0,   0,   0)),
    (name: 'inx'; code: ($e8,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'iny'; code: ($c8,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'jmp'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0,   0, $4c,   0,   0, $6c, $7c)),
    (name: 'jsr'; code: (  0,   0,   0,   0,   0,   0,   0,   0,   0,   0, $20,   0,   0,   0,   0)),
    (name: 'lda'; code: (  0,   0, $a9, $a5, $b5,   0, $a1, $b1, $b2,   0, $ad, $bd, $b9,   0,   0)),
    (name: 'ldx'; code: (  0,   0, $a2, $a6,   0, $b6,   0,   0,   0,   0, $ae,   0, $be,   0,   0)),
    (name: 'ldy'; code: (  0,   0, $a0, $a4, $b4,   0,   0,   0,   0,   0, $ac, $bc,   0,   0,   0)),
    (name: 'lsr'; code: (  0, $4a,   0, $46, $56,   0,   0,   0,   0,   0, $4e, $5e,   0,   0,   0)),
    (name: 'nop'; code: ($ea,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'ora'; code: (  0,   0, $09, $05, $15,   0, $01, $11, $12,   0, $0d, $1d, $19,   0,   0)),
    (name: 'pha'; code: ($48,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'php'; code: ($08,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'phx'; code: ($da,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'phy'; code: ($5a,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'pla'; code: ($68,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'plp'; code: ($28,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'plx'; code: ($fa,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'ply'; code: ($7a,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'rol'; code: (  0, $2a,   0, $26, $36,   0,   0,   0,   0,   0, $2e, $3e,   0,   0,   0)),
    (name: 'ror'; code: (  0, $6a,   0, $66, $76,   0,   0,   0,   0,   0, $6e, $7e,   0,   0,   0)),
    (name: 'rti'; code: ($40,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'rts'; code: ($60,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'sbc'; code: (  0,   0, $e9, $e5, $f5,   0, $e1, $f1, $f2,   0, $ed, $fd, $f9,   0,   0)),
    (name: 'sec'; code: ($38,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'sed'; code: ($f8,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'sei'; code: ($78,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'sta'; code: (  0,   0,   0, $85, $95,   0, $81, $91, $92,   0, $8d, $9d, $99,   0,   0)),
    (name: 'stx'; code: (  0,   0,   0, $86,   0, $96,   0,   0,   0,   0, $8e,   0,   0,   0,   0)),
    (name: 'sty'; code: (  0,   0,   0, $84, $94,   0,   0,   0,   0,   0, $8c,   0,   0,   0,   0)),
    (name: 'stz'; code: (  0,   0,   0, $64, $74,   0,   0,   0,   0,   0, $9c, $9e,   0,   0,   0)),
    (name: 'tax'; code: ($aa,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'tay'; code: ($a8,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'trb'; code: (  0,   0,   0, $14,   0,   0,   0,   0,   0,   0, $1c,   0,   0,   0,   0)),
    (name: 'tsb'; code: (  0,   0,   0, $04,   0,   0,   0,   0,   0,   0, $0c,   0,   0,   0,   0)),
    (name: 'tsx'; code: ($ba,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'txa'; code: ($8a,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'txs'; code: ($9a,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)),
    (name: 'tya'; code: ($98,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0)));

var
  { the names: two sums over the letters, which together nobody else has, the value, and when it was seen last, 0: an empty place }
  sum1, sum2, worth: array[0..most_names] of word;
  seen: array[0..most_names] of byte;
  is_far: array[0..far_bytes] of byte;   { a bit for each line: its branch does not reach }
  first: array['a'..'z'] of byte;               { where the operations with this letter begin }
  files: array[1..most_files] of string[64];
  from: array[1..most_files] of integer;        { the number of its first line, counted over all files }
  files_n, exports_n: integer;

  pass: byte;
  final, settled, changed, known, started: boolean;
  pc, start, last1, last2, size: word;
  line, text_part, end_part: integer;
  text_off, text_end: word;

  l: string;                                    { the line in hand, }
  e: string;                                    { and the expression, }
  at: integer;                                  { which is read from here on }
  out: file of byte;
  head: text;                                   { run.h }

{ ---- blocks ----  The block is seen at $8000 only for the one instruction }
function block_get(block: byte; at: word): byte;
var b: byte;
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
    and #$1f
    ora #$80
    sta @it+2
    ldy #block
    lda (bp),y
    ldy $0c
    sta $0c
bra @it
@on: sty $0c
    ldy #b
    sta (bp),y
  end;
  Result := b
end;
procedure block_put(block: byte; at: word; b: byte);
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
    and #$1f
    ora #$80
    sta @it+2
    ldy #b
    lda (bp),y
    tax
    ldy #block
    lda (bp),y
    ldy $0c
    sta $0c
    txa
bra @it
@on: sty $0c
  end
end;

procedure wrong(const what: string);
var f: integer;
begin
  f := files_n;
  while (f > 1) and (from[f] > line) do dec(f);
  writeln;
  writeln(files[f], ', line ', line - from[f] + 1, ': ', what, ': ', l);
  halt
end;

{ ---- the text ---- }
procedure text_put(c: char);
begin
  if text_off = 8192 then begin
    text_off := 0;
    inc(text_part);
    if text_part > 19 then wrong('too much text')
  end;
  block_put(text_in[text_part], text_off, ord(c));
  inc(text_off)
end;
{ where the next c is in s from i on, but not inside quotes or brackets;  behind s: nowhere }
function next_one(const s: string; i: integer; c: char): integer;
var x: char; depth: integer;
begin
  depth := 0;
  while i <= length(s) do begin
    x := s[i];
    if (x = c) and (depth = 0) then break;
    if (x = quote) and (i + 2 <= length(s)) then begin if s[i + 2] = quote then i := i + 2 end      { one letter }
    else if x = '"' then repeat inc(i) until (i >= length(s)) or (s[i] = '"')
    else if x = '(' then inc(depth)
    else if x = ')' then dec(depth);
    inc(i)
  end;
  next_one := i
end;
procedure read_all;                             { all files;  of each line what counts }
var list, f: text; i, k: integer; blank: boolean;
begin
  assign(list, 'run.lst');
  reset(list);
  while not eof(list) do begin
    readln(list, l);
    if l = '' then continue;
    inc(files_n);
    files[files_n] := l;
    from[files_n] := line;
    writeln('  ', l);
    assign(f, l);
    reset(f);
    while not eof(f) do begin
      readln(f, l);
      i := 1;
      blank := true;                            { (several blanks are one, and none at the beginning) }
      while i <= length(l) do begin
        k := i;                                 { the last letter of what belongs together }
        case l[i] of
          ';': break;
          quote: if (i + 2 <= length(l)) and (l[i + 2] = quote) then k := i + 2;
          '"': repeat inc(k) until (k >= length(l)) or (l[k] = '"');
          #9: l[i] := ' ';
          '\': l[i] := split
        end;
        if (l[i] <> ' ') or not blank then for i := i to k do text_put(l[i]);
        blank := (l[k] = ' ') or (l[k] = split);
        i := k + 1
      end;
      text_put(#10);
      inc(line)
    end;
    close(f)
  end;
  close(list);
  end_part := text_part;
  text_end := text_off
end;
{ the next line, or the next piece of one.  false: that was all.  more: another piece of the same line comes }
function next_line(var more: boolean): boolean;
var c, block: byte; n: integer;
begin
  n := 0;
  next_line := false;
  if (text_part = end_part) and (text_off = text_end) then exit;
  block := text_in[text_part];
  repeat
    if text_off = 8192 then begin text_off := 0; inc(text_part); block := text_in[text_part] end;
    c := block_get(block, text_off);
    inc(text_off);
    if (c = 10) or (c = 1) then break;
    inc(n);
    l[n] := chr(c)
  until false;
  while (n > 0) and (l[n] = ' ') do dec(n);
  l[0] := chr(n);
  more := c <> 10;
  next_line := true
end;

{ ---- names ----  Those that begin with @ belong to the plain label before them, so its sums go on }
var
  key1, key2: word;
  place: integer;                               { where find was }

function find(const s: string): boolean;
var i: integer; a, b: word; c: byte;
begin
  if s[1] = '@' then begin a := last1; b := last2 end else begin a := 1; b := 7 end;
  for i := 1 to length(s) do begin
    c := ord(s[i]);
    a := a * 31 + c;
    b := (b xor c) * 251
  end;
  key1 := a;
  key2 := b;
  i := a mod most_names;
  while (seen[i] <> 0) and ((sum1[i] <> a) or (sum2[i] <> b)) do begin
    inc(i);
    if i = most_names then i := 0
  end;
  place := i;
  find := seen[i] <> 0
end;
procedure give(const s: string; value: word; moves: boolean);           { a label, or a name with a value }
begin
  if find(s) then begin
    if seen[place] = pass then wrong('this name is there twice');
    if moves and (worth[place] <> value) then changed := true
  end else begin
    sum1[place] := key1;
    sum2[place] := key2;
    if moves then changed := true
  end;
  worth[place] := value;
  seen[place] := pass
end;

{ ---- expressions ---- }
function in_name(c: char): boolean;
begin in_name := ((c >= 'a') and (c <= 'z')) or ((c >= 'A') and (c <= 'Z')) or ((c >= '0') and (c <= '9')) or (c = '_') end;
function sum: longint; forward;
function number(base: byte): longint;
var v: longint; n, c: byte;
begin
  v := 0;
  n := 0;
  while at <= length(e) do begin
    c := ord(upcase(e[at]));
    if (c >= 48) and (c <= 57) then c := c - 48 else if (c >= 65) and (c <= 70) then c := c - 55 else break;
    if c >= base then break;
    v := v * base + c;
    inc(at);
    inc(n)
  end;
  if n = 0 then wrong('a number is missing');
  number := v
end;
procedure blanks;
begin while (at <= length(e)) and (e[at] = ' ') do inc(at) end;
function factor: longint;
var c: char; i: integer; s: short;
begin
  blanks;
  if at > length(e) then wrong('something is missing');
  c := e[at];
  i := at;
  inc(at);
  case c of
    '(': begin
      factor := sum;
      if (at > length(e)) or (e[at] <> ')') then wrong('a ) is missing');
      inc(at)
    end;
    '-': factor := -factor();
    '$': factor := number(16);
    '%': factor := number(2);
    '*': factor := pc;
    quote: begin factor := ord(e[at]); at := at + 2 end;
    '0'..'9': begin dec(at); factor := number(10) end
  else
    if not in_name(c) and (c <> '@') then wrong('what is this');
    while (at <= length(e)) and in_name(e[at]) do inc(at);
    s := copy(e, i, at - i);
    if find(s) then factor := worth[place]
    else begin
      if final then wrong('this name is unknown');
      known := false;
      factor := 4096
    end
  end;
  blanks
end;
function product: longint;
var v, w: longint; c: char;
begin
  v := factor;
  while at <= length(e) do begin
    c := e[at];
    if (c <> '*') and (c <> '/') then break;
    inc(at);
    w := factor;
    if c = '*' then v := v * w else v := v div w
  end;
  product := v
end;
function sum: longint;
var v: longint; c: char;
begin
  v := product;
  while at <= length(e) do begin
    c := e[at];
    if (c <> '+') and (c <> '-') then break;
    inc(at);
    if c = '+' then v := v + product else v := v - product
  end;
  sum := v
end;
function value(const s: string): longint;       { < and > before it take its low and its high byte.  known: no name in it was new }
var v: longint; c: char;
begin
  e := s;
  at := 1;
  known := true;
  blanks;
  c := ' ';
  if at <= length(e) then c := e[at];
  if (c = '<') or (c = '>') then inc(at);
  v := sum;
  if at <= length(e) then wrong('what is this');
  if c = '<' then value := lo(word(v)) else if c = '>' then value := hi(word(v)) else value := v
end;

{ ---- instructions ---- }
procedure emit(b: byte);
begin
  if final then write(out, b);
  inc(pc)
end;
procedure emit2(w: word);
begin
  emit(lo(w));
  emit(hi(w))
end;
procedure with_zp(op: byte; const s: string);
var v: longint;
begin
  v := value(s);
  if final and ((v < 0) or (v > 255)) then wrong('this is not in the zero page');
  emit(op);
  emit(lo(word(v)))
end;
function is_bit_op(const op: string): boolean;  { rmb0 to smb7, bbr0 to bbs7 }
var s: string[3];
begin
  is_bit_op := false;
  if length(op) <> 4 then exit;
  s := copy(op, 1, 3);
  is_bit_op := ((s = 'rmb') or (s = 'smb') or (s = 'bbr') or (s = 'bbs')) and (op[4] >= '0') and (op[4] <= '7')
end;
procedure bit_op(const op, arg: string);
var i, n: integer; z: byte; v: longint;
begin
  n := 16 * (ord(op[4]) - 48);
  if op[2] = 'm' then begin
    z := lo(word(value(arg)));
    if op[1] = 'r' then emit($07 + n) else emit($87 + n);
    emit(z);
    exit
  end;
  i := next_one(arg, 1, ',');
  z := lo(word(value(copy(arg, 1, i - 1))));
  v := value(copy(arg, i + 1, 255)) - pc - 3;
  if final and ((v < -128) or (v > 127)) then wrong('too far');
  if op[3] = 'r' then emit($0f + n) else emit($8f + n);
  emit(z);
  emit(lo(word(v)))
end;
procedure branch(op: byte; const arg: string);
var v, d: longint; b: byte;
begin
  v := value(arg);
  b := 1 shl (line and 7);
  if is_far[line shr 3] and b <> 0 then begin   { around a jump }
    if op <> $80 then begin emit(op xor $20); emit(3) end;
    emit($4c);
    emit2(word(v));
    exit
  end;
  d := v - pc - 2;
  if settled and ((d < -128) or (d > 127)) then begin
    is_far[line shr 3] := is_far[line shr 3] or b;
    changed := true
  end;
  emit(op);
  emit(lo(word(d)))
end;
function around(const s: string): boolean;      { does the bracket at its beginning end at its end? }
var i, depth: integer;
begin
  depth := 0;
  around := false;
  for i := 1 to length(s) do begin
    if s[i] = '(' then inc(depth) else if s[i] = ')' then dec(depth);
    if (depth = 0) and (i < length(s)) then exit
  end;
  around := true
end;
procedure instruction(const op: string; arg: string);
var i, n: integer; v: longint; x: string[3]; z, b: way; o: ^operation;
begin
  if is_bit_op(op) then begin bit_op(op, arg); exit end;
  i := 255;
  if (length(op) = 3) and (op[1] >= 'a') and (op[1] <= 'z') then i := first[op[1]];
  while i <= high(ops) do begin
    if ops[i].name = op then break;
    inc(i)
  end;
  if i > high(ops) then wrong('no such instruction');
  o := @ops[i];
  if arg = '' then begin
    if o^.code[imp] <> none then emit(o^.code[imp]) else emit(o^.code[acc]);
    exit
  end;
  if ((arg = 'a') or (arg = 'A')) and (o^.code[acc] <> none) then begin emit(o^.code[acc]); exit end;
  if arg[1] = '#' then begin
    v := value(copy(arg, 2, 255));
    if final and ((v < -128) or (v > 255)) then wrong('this number is too large');
    emit(o^.code[imm]);
    emit(lo(word(v)));
    exit
  end;
  if o^.code[rel] <> none then begin branch(o^.code[rel], arg); exit end;
  if pos(quote, arg) = 0 then while pos(' ', arg) <> 0 do delete(arg, pos(' ', arg), 1);
  n := length(arg);
  if arg[1] = '(' then begin
    x := copy(arg, n - 2, 3);
    if (x = ',x)') or (x = ',X)') then begin
      v := value(copy(arg, 2, n - 4));
      if o^.code[izx] <> none then begin emit(o^.code[izx]); emit(lo(word(v))) end
      else begin emit(o^.code[iax]); emit2(word(v)) end;
      exit
    end;
    if (x = '),y') or (x = '),Y') then begin with_zp(o^.code[izy], copy(arg, 2, n - 4)); exit end;
    if around(arg) then begin
      if o^.code[izp] <> none then begin with_zp(o^.code[izp], copy(arg, 2, n - 2)); exit end;
      v := value(copy(arg, 2, n - 2));
      emit(o^.code[ind]);
      emit2(word(v));
      exit
    end
  end;
  z := zp;
  b := abso;
  i := next_one(arg, 1, ',');
  if i <= n then begin
    case arg[i + 1] of
      'x', 'X': begin z := zpx; b := abx end;
      'y', 'Y': begin z := zpy; b := aby end
    else wrong('only x or y can stand there')
    end;
    arg := copy(arg, 1, i - 1)
  end;
  v := value(arg);
  if (o^.code[z] <> none) and ((known and (v < 256)) or (o^.code[b] = none)) then begin
    emit(o^.code[z]);
    emit(lo(word(v)));
    exit
  end;
  if o^.code[b] = none then wrong('this instruction cannot do that');
  emit(o^.code[b]);
  emit2(word(v))
end;

{ ---- lines ---- }
procedure define(const name: string; w: word);  { a line of run.h: where something is that others may use }
const digits: string[16] = '0123456789abcdef';
var i: integer;
begin
  write(head, '#define RT_');
  for i := 1 to length(name) do write(head, upcase(name[i]));
  write(head, ' 0x');
  for i := 3 downto 0 do write(head, digits[(w shr (4 * i)) and 15 + 1]);
  writeln(head)
end;
procedure exported(s: short);
begin
  if not final then exit;
  if not find(s) then wrong('this is exported, and nowhere');
  if copy(s, 1, 3) = 'rt_' then delete(s, 1, 3);
  define(s, worth[place]);
  inc(exports_n)
end;
procedure directive(const op, arg: string);
var i, k: integer; v: longint; s: string;
begin
  if op = '.org' then begin
    pc := word(value(arg));
    if not started then start := pc;
    started := true;
    exit
  end;
  if op = '.res' then begin
    for i := 1 to integer(value(arg)) do emit(0);
    exit
  end;
  i := 1;
  while i <= length(arg) do begin
    k := next_one(arg, i, ',');
    while (i < k) and (arg[i] = ' ') do inc(i);
    s := copy(arg, i, k - i);
    i := k + 1;
    if op = '.export' then exported(s)
    else if s[1] = '"' then begin for k := 2 to length(s) - 1 do emit(ord(s[k])) end
    else begin
      v := value(s);
      if op = '.byte' then emit(lo(word(v))) else if op = '.word' then emit2(word(v)) else wrong('no such directive')
    end
  end
end;
function name_ends: integer;                    { behind the name at the beginning of the line }
var i: integer;
begin
  i := 1;
  if l[1] = '@' then i := 2;
  while (i <= length(l)) and in_name(l[i]) do inc(i);
  name_ends := i
end;
procedure one_line;
var i: integer; op: short;
begin
  if l = '' then exit;
  i := name_ends;
  if (i <= length(l)) and (l[i] = ':') then begin
    op := copy(l, 1, i - 1);
    give(op, pc, true);
    if op[1] <> '@' then begin last1 := key1; last2 := key2 end;
    inc(i);
    while (i <= length(l)) and (l[i] = ' ') do inc(i);
    l := copy(l, i, 255);
    if l = '' then exit;
    i := name_ends
  end;
  op := copy(l, 1, i - 1);
  while (i <= length(l)) and (l[i] = ' ') do inc(i);
  if (op <> '') and (i <= length(l)) and (l[i] = '=') then begin
    give(op, word(value(copy(l, i + 1, 255))), false);
    exit
  end;
  i := pos(' ', l);
  if i = 0 then i := length(l) + 1;
  op := copy(l, 1, i - 1);
  if op[1] = '.' then directive(op, copy(l, i + 1, 255)) else instruction(op, copy(l, i + 1, 255))
end;
procedure go_through;
var more: boolean;
begin
  inc(pass);
  write(pass, ' ');
  pc := 0;
  started := false;
  changed := false;
  last1 := 1;
  last2 := 7;
  line := 0;
  text_part := 0;
  text_off := 0;
  while next_line(more) do begin
    one_line;
    if not more then inc(line)
  end
end;

var i: integer; c: char;
begin
  for c := 'a' to 'z' do first[c] := 255;
  for i := high(ops) downto 0 do first[ops[i].name[1]] := i;
  read_all;
  repeat
    go_through;
    if not changed then begin
      if settled then break;
      settled := true                           { now the branches that do not reach are made long }
    end else settled := false;
    if pass = 60 then wrong('it does not settle')
  until false;
  final := true;
  assign(out, 'run.bin');
  rewrite(out);
  assign(head, 'run.h');
  rewrite(head);
  writeln(head, '/* made by tools/asm65.py */');
  go_through;
  size := word(filesize(out));
  define('START', start);
  define('END', start + size);
  close(out);
  close(head);
  writeln;
  writeln('run.bin: ', size, ' bytes, ', exports_n, ' names')
end.
