unit Language;
{ What the shell carries out: words, values, and the commands that lead to others.  The text lies in text, from at to stop }
{$B-,R-}
interface
uses Os, Tool;
const
  most_own = 10;  text_end = 2300;
  stack_at = $D000;                             { as sh.pas says }
  first_word = $1000;  last_word = $2000;
  star = #1; any_one = #2;                      { * and ? that stand in quotes }
type
  short = string[40];
  name_text = string[80];
var
  text: array[0..text_end] of char;             { scripts, one behind the other when one calls another }
  own_names: array[1..most_own] of string[20];  { procedures: where they begin }
  own_at: array[1..most_own] of word;
  own_n: integer;
  kept: word;                                   { before this lies what procedures need }
  at, stop: word;                               { what is being carried out: from here to there }
  given, top_word: word;                        { lists of words: $0 $1 ..., and the next free place }
  given_n: integer;
  loops, status: integer;
  leaving: (no, a_break, a_continue, a_return); { on the way out of something }
  bad: boolean;                                 { the text makes no sense, and that was said }
  only_looking: boolean;                        { enough: nothing is carried out or said }
  ends_early, the_end: boolean;
  for_itself: boolean;                          { this is a shell that was started for one command, and ends after it: a program may take its place }
  by_hand: boolean;                             { somebody types }
  jobs: integer;                                { so many work by themselves }
  behind: word;                                 { the last program that works by itself: $! }
  ways_n: integer;                              { > and <: what these numbers led to before }
  way, way_before: array[1..10] of byte;
  own_words: word;                              { behind those that the shell was given }
  seen_from, seen_to: array[0..31] of word;     { commands that were only read over: where they begin and end }

var e: entry; lost: boolean;                     { lost: a file that was named is not there: then nothing is done }
  read_to: word;
function word_of(list: word; i: integer): string;       { the first one is 0 }
procedure push(const s: string);
procedure too_much(which: byte);
procedure what_is(ch: char);
function here: char;
function find_names(const pattern: string): integer;    { words behind top_word, so many }
function text_from(const name: string): boolean;        { the script, behind everything that is there: from stop to read_to }
procedure ways_back(n: integer);                { to what it was when there were n }
function after_(who: word): integer;            { waits for it }
function run_list(live: boolean): byte;         { until a word comes that ends it: which one of these, or 0: a ) or the end }
const w_then = 1; w_elif = 2; w_else = 3; w_fi = 4; w_do = 5; w_done = 6; w_brace = 7;

implementation
procedure nonsense(const what: string);
begin
  if not bad and not only_looking then begin complain(what); status := 2 end;
  bad := true
end;
const closers: string[32] = ' then elif else fi do done } ';
function name_of_word(which: byte): short;
var i: integer;
begin
  i := 1;
  while which > 1 do begin repeat inc(i) until closers[i] = ' '; dec(which) end;
  Result := '';
  repeat inc(i); if closers[i] <> ' ' then Result := Result + closers[i] until closers[i] = ' '
end;
procedure too_much(which: byte);
begin nonsense('there is a ' + name_of_word(which) + ' too much') end;
procedure what_is(ch: char);
begin nonsense('what is ' + ch + ' here') end;
procedure early(const what: short);             { the text ends before it is complete }
begin
  ends_early := true;
  nonsense(what + ' is missing')
end;

{ ---- lists of words: from a place on, each with its length in front ---- }
procedure push(const s: string);
var i: integer;
begin
  if top_word + length(s) >= last_word then begin nonsense('too many words'); exit end;
  for i := 0 to length(s) do poke(top_word + i, ord(s[i]));
  top_word := top_word + length(s) + 1
end;
function word_of(list: word; i: integer): string;       { the first one is 0 }
begin
  while i > 0 do begin list := list + peek(list) + 1; dec(i) end;
  for i := 0 to peek(list) do Result[i] := chr(peek(list + i))
end;

{ ---- names with values ---- }
procedure set_value(const name, value: string);
begin if not setenv(name, value, given_on(name)) then nonsense('no room for more names') end;
function value_of(const name: string): string;
var i: integer;
begin
  Result := '';
  case name[1] of
    '?': value_of := number(status);
    '#': value_of := number(given_n);
    '$': value_of := number(getpid);
    '!': value_of := number(behind);
    '*', '@': for i := 1 to given_n do begin if i > 1 then Result := Result + ' '; Result := Result + word_of(given, i) end;
    '0'..'9': begin i := ord(name[1]) - 48; if i <= given_n then value_of := word_of(given, i) end
  else if name = 'PWD' then value_of := getcwd else value_of := getenv(name)
  end
end;

{ ---- letters ---- }
function letter(i: word): char;
begin if i >= stop then letter := #0 else letter := text[i] end;
function here: char;
begin here := letter(at) end;
function in_name(ch: char): boolean;
begin in_name := ((ch >= 'a') and (ch <= 'z')) or ((ch >= 'A') and (ch <= 'Z')) or ((ch >= '0') and (ch <= '9')) or (ch = '_') end;
function ends_word(ch: char): boolean;
begin ends_word := (ch <= ' ') or (ch = ';') or (ch = '|') or (ch = '&') or (ch = '<') or (ch = '>') or (ch = '(') or (ch = ')') end;
procedure blanks;
begin
  while (here = ' ') or (here = #9) or ((here = '\') and (letter(at + 1) = #10)) do if here = '\' then at := at + 2 else inc(at);
  if here = '#' then while (at < stop) and (here <> #10) do inc(at)
end;
procedure blank_lines;
begin
  blanks;
  while (here = #10) or (here = ';') do begin inc(at); blanks end
end;
function plain_word: short;                    { the next one as it stands there; at stays }
var i: word; s: short;
begin
  i := at;
  s := '';
  while not ends_word(letter(i)) and (length(s) < 40) do begin s := s + letter(i); inc(i) end;
  plain_word := s
end;

{ ---- $(( )) ---- }
var sum_text: string; sum_at: integer;
function sum_level(level: integer): integer; forward;
function sum_atom: integer;                     { a number, a name, or something in brackets }
var v: integer; name: short; known: boolean;
begin
  while sum_text[sum_at] = ' ' do inc(sum_at);
  known := sum_text[sum_at] = '$';
  if known then inc(sum_at);
  name := '';
  while in_name(sum_text[sum_at]) and (length(name) < 40) do begin inc(name[0]); name[length(name)] := sum_text[sum_at]; inc(sum_at) end;
  if name = '' then begin nonsense('a number is missing in ' + sum_text); exit(0) end;
  if known or (name[1] < '0') or (name[1] > '9') then name := value_of(name);
  v := 0;
  if name <> '' then if not value(name, v) then nonsense(name + ' is no number');
  sum_atom := v
end;
function operation(var op: char; var two_: boolean): integer;   { the level of the one that comes, 0: none }
begin
  while sum_text[sum_at] = ' ' do inc(sum_at);
  op := sum_text[sum_at];
  two_ := sum_text[sum_at + 1] = '=';
  case op of
    '<', '>': operation := 1;
    '=', '!': operation := ord(two_);
    '+', '-': operation := 2;
    '*', '/', '%': operation := 3
  else operation := 0
  end;
  if (op <> '<') and (op <> '>') and (op <> '=') and (op <> '!') then two_ := false
end;
function sum_level(level: integer): integer;
var v, w: integer; op: char; two_: boolean;
begin
  if level = 4 then begin
    while sum_text[sum_at] = ' ' do inc(sum_at);
    if sum_text[sum_at] = '-' then begin inc(sum_at); exit(-sum_level(4)) end;
    if sum_text[sum_at] <> '(' then exit(sum_atom);
    inc(sum_at);
    v := sum_level(1);
    while sum_text[sum_at] = ' ' do inc(sum_at);
    inc(sum_at);
    exit(v)
  end;
  v := sum_level(level + 1);
  while (operation(op, two_) = level) and not bad do begin
    sum_at := sum_at + 1 + ord(two_);
    w := sum_level(level + 1);
    if (w = 0) and ((op = '/') or (op = '%')) then begin nonsense('one cannot divide by 0'); w := 1 end;
    case op of
      '+': v := v + w;
      '-': v := v - w;
      '*': v := v * w;
      '/': v := v div w;
      '%': v := v mod w;
      '<': if two_ then v := ord(v <= w) else v := ord(v < w);
      '>': if two_ then v := ord(v >= w) else v := ord(v > w);
      '=': v := ord(v = w);
      '!': v := ord(v <> w)
    end
  end;
  sum_level := v
end;

{ ---- words ---- }

var last_child: word;
procedure ended_by(how: integer); forward;
procedure wants(found, wanted: byte);
begin if found = wanted then exit; if found = 0 then early(name_of_word(wanted)) else if wanted = 0 then too_much(found) else nonsense(name_of_word(wanted) + ' is missing before ' + name_of_word(found)) end;
var gives: string;                              { what dollar found }
{ ---- other programs ---- }
function child(behind_: boolean): boolean;      { from here on there are two.  True in the new one.  last_child is its number }
var n: word; k: byte;
begin
  n := fork;
  child := n = 0;
  last_child := n;
  if n = $FFFF then begin nonsense('there is no room for one more program'); last_child := 0; exit end;
  if n <> 0 then exit;
  by_hand := false;
  for_itself := true;
  if signal(s_int, 0) = 0 then;
  if not behind_ then exit;
  k := lo(open('/dev/null'));
  if dup2(k, 0) = 0 then;
  close(k)
end;
{ until all of these n have ended.  Gives how the last one did }
type pids = array[1..8] of word;
function ended(var who_: pids; n: integer): integer;
var who: word; how: byte; i, left, tries: integer;
begin
  left := n;
  ended := 0;
  tries := 0;
  while (left > 0) and (tries < 3) do begin
    who := wait(how);
    if who = $FFFF then inc(tries);             { RUN/STOP, or there is none }
    i := n;
    while (i > 0) and (who_[i] <> who) do dec(i);
    if i = 0 then begin if who <> $FFFF then dec(jobs) end;
    if i > 0 then begin
      who_[i] := 0;
      dec(left);
      if i = n then begin
        ended := how;
        if how >= 128 then for i := 1 to n do if who_[i] <> 0 then if kill(who_[i], how - 128) = 0 then   { then the others need not go on either }
      end;
      tries := 0
    end
  end
end;
function after_(who: word): integer;
var one: pids; how: integer;
begin
  one[1] := who;
  how := ended(one, 1);
  after_ := how;
  ended_by(how)
end;
{ A new shell for what stands within brackets, up to the one that closes them.  It never comes back, so it can begin with an empty stack }
procedure list_and_end;
begin
  for_itself := false;
  wants(run_list(true), 0);
  finish(status)
end;
procedure new_shell;
begin
  asm
    lda #<stack_at
    sta $10
    lda #>stack_at
    sta $11
    ldx #$FF
    txs
    jsr list_and_end
  end
end;
procedure commands_within;                      { $( ): another shell does them, and what it writes is the value }
var from, into: byte; n, i: word; top: word; b: array[0..63] of char; much: boolean;
begin
  gives := '';
  if not pipe(from, into) then begin nonsense('there is no room for a pipe'); exit end;
  top := at;
  if child(false) then begin
    if dup2(into, 1) = 1 then;
    close(from);
    close(into);
    new_shell
  end;
  close(into);
  n := last_child;
  if n <> 0 then to_front(n);
  at := top;
  wants(run_list(false), 0);
  gives := '';                                  { (that may have found others within) }
  much := false;
  if not bad then repeat
    n := read(from, @b, 64);
    if n = $FFFF then n := 0;
    if n > 0 then for i := 0 to n - 1 do if length(gives) < 255 then gives := gives + b[i] else much := true
  until n = 0;
  close(from);
  if last_child <> 0 then status := after_(last_child);
  if much then complain('$( ) gives more than 255 letters: the rest is lost');
  while (gives <> '') and (gives[length(gives)] = #10) do dec(gives[0])
end;
procedure closed;
begin if here = ')' then inc(at) else early(')') end;
procedure brace_missing;
begin early('}}') end;
procedure sums(const s: string);
begin
  sum_text := s + #0#0;
  sum_at := 1;
  gives := number(sum_level(1));
  if not bad and (sum_at <= length(s)) then nonsense('what is that: ' + s)
end;
procedure value_wanted(const s: string);
begin gives := value_of(s) end;
{ what stands behind the $;  live false: it is only read over }
procedure more(var s: name_text; c: char);
begin if length(s) < 80 then begin inc(s[0]); s[length(s)] := c end end;
procedure dollar(live: boolean);
var s: name_text; depth, k: integer;
begin
  gives[0] := #0;
  s[0] := #0;
  inc(at);
  if (here = '(') and (letter(at + 1) = '(') then begin
    at := at + 2;
    depth := 0;
    while not ((depth = 0) and (here = ')') and (letter(at + 1) = ')')) do begin
      if at >= stop then begin closed; exit end;
      if here = '$' then begin dollar(live); for k := 1 to length(gives) do more(s, gives[k]); continue end;
      if here = '(' then inc(depth) else if here = ')' then dec(depth);
      more(s, here);
      inc(at)
    end;
    at := at + 2;
    if not live then exit;
    sums(s)
  end else if here = '(' then begin
    inc(at);
    if live then commands_within else wants(run_list(false), 0);
    closed
  end else if here = '{' then begin
    inc(at);
    while (here <> '}') and (at < stop) do begin more(s, here); inc(at) end;
    if at >= stop then brace_missing else inc(at);
    if live then value_wanted(s)
  end else begin
    if in_name(here) and not ((here >= '0') and (here <= '9')) then while in_name(here) do begin more(s, here); inc(at) end
    else if in_name(here) or (here = '?') or (here = '#') or (here = '$') or (here = '!') or (here = '*') or (here = '@') then begin more(s, here); inc(at) end;
    if length(s) = 0 then begin gives[0] := #1; gives[1] := '$' end else if live then value_wanted(s)
  end
end;
{ ---- names of files: *.pas, src/?.txt, in the last part only.  All that fit become words, in order ---- }
function fits(const s, p: string; i, k: integer): boolean;      { s from i on and the pattern p from k on }
begin
  fits := false;
  while k <= length(p) do begin
    if p[k] = '*' then begin
      while i <= length(s) + 1 do begin if fits(s, p, i, k + 1) then exit(true); inc(i) end;
      exit
    end;
    if (i > length(s)) or ((p[k] <> s[i]) and (p[k] <> '?')) then exit;
    inc(i);
    inc(k)
  end;
  fits := i = length(s) + 1
end;
var s1, s2: string;
function find_names(const pattern: string): integer;
var i, n, big: integer; list, old, f: word; folder: string[120];
begin
  find_names := 0;
  i := length(pattern);
  while (i > 0) and (pattern[i] <> '/') do dec(i);
  folder := copy(pattern, 1, i);
  s2 := copy(pattern, i + 1, 255);
  if folder = '' then f := open('.') else f := open(folder);
  if f = $FFFF then exit;
  list := top_word;
  n := 0;
  while next_entry(lo(f), e) and not bad do begin
    s1 := name_of(e);
    if s1[1] <> '.' then if fits(s1, s2, 1, 1) then begin push(folder + s1); inc(n) end
  end;
  close(lo(f));
  if bad then exit;
  find_names := n;
  while n > 1 do begin                          { the largest one goes to the end, and then that of the others }
    big := 0;
    s1 := word_of(list, 0);
    for i := 1 to n - 1 do begin s2 := word_of(list, i); if s2 > s1 then begin s1 := s2; big := i end end;
    old := list;
    for i := 1 to big do old := old + peek(old) + 1;
    f := old;
    for i := big to n - 1 do f := f + peek(f) + 1;              { behind the last one that is not in order yet }
    while old + length(s1) + 1 < f do begin poke(old, peek(old + length(s1) + 1)); inc(old) end;
    for i := 0 to length(s1) do poke(old + i, ord(s1[i]));
    dec(n)
  end
end;
procedure quote_missing;
begin early('a quote') end;
{ the next word, and what it becomes: none, one or several, each one more in the list that is being made }
procedure next_words(live: boolean; var n: integer; split: boolean);
var s: string; some, pattern: boolean; i: integer;
  procedure one;
  var i: integer;
  begin
    if not some and (s = '') then exit;
    if pattern and live and split then i := find_names(s) else i := 0;
    n := n + i;
    if i = 0 then begin
      for i := 1 to length(s) do if s[i] = star then s[i] := '*' else if s[i] = any_one then s[i] := '?';
      inc(n);
      push(s)
    end;
    s := '';
    some := false;
    pattern := false
  end;
  procedure add(ch: char);
  begin if length(s) < 255 then begin inc(s[0]); s[length(s)] := ch end end;
  procedure quoted(ch: char);
  begin
    if ch = '*' then ch := star else if ch = '?' then ch := any_one;
    add(ch)
  end;
  procedure each(const t: string);
  var i: integer;
  begin for i := 1 to length(t) do quoted(t[i]) end;
begin
  s := '';
  some := false;
  pattern := false;
  while not ends_word(here) and not bad do
    case here of
      #39: begin
        inc(at);
        some := true;
        while (here <> #39) and (at < stop) do begin quoted(here); inc(at) end;
        if at >= stop then quote_missing;
        inc(at)
      end;
      '"': begin
        inc(at);
        some := true;
        while (here <> '"') and (at < stop) and not bad do
          if (here = '$') and (letter(at + 1) = '@') then begin       { each of them a word of its own }
            at := at + 2;
            if live then for i := 1 to given_n do begin s1 := word_of(given, i); each(s1); if i < given_n then one; some := true end
          end else if here = '$' then begin dollar(live); for i := 1 to length(gives) do quoted(gives[i]) end
          else begin
            if (here = '\') and ((letter(at + 1) = '"') or (letter(at + 1) = '$') or (letter(at + 1) = '\')) then inc(at);
            quoted(here);
            inc(at)
          end;
        if at >= stop then quote_missing;
        inc(at)
      end;
      '\': begin inc(at); quoted(here); inc(at); some := true end;
      '$': begin
        dollar(live);
        for i := 1 to length(gives) do
          if split and ((gives[i] = ' ') or (gives[i] = #10)) then one
          else begin if (gives[i] = '*') or (gives[i] = '?') then pattern := true; add(gives[i]) end
      end
    else
      if (here = '*') or (here = '?') then pattern := true;
      add(here);
      inc(at)
    end;
  one
end;

{ ---- commands ---- }
{ > >> < and where to, or >& and a number; a number may stand before it.  True: there was one }
function other_way(live: boolean): boolean;
var ch: char; more: boolean; name: string; n: integer; list, f: word; which: byte;
begin
  blanks;
  ch := here;
  which := 255;
  if (ch >= '0') and (ch <= '9') and ((letter(at + 1) = '<') or (letter(at + 1) = '>')) then begin which := ord(ch) - 48; inc(at); ch := here end;
  other_way := (ch = '<') or (ch = '>');
  if (ch <> '<') and (ch <> '>') then exit;
  if which = 255 then which := ord(ch = '>');
  inc(at);
  more := (ch = '>') and (here = '>');
  if more then inc(at);
  if here = '&' then begin
    inc(at);
    f := ord(here) - 48;
    inc(at);
    if f > 9 then begin nonsense('a number has to stand behind &'); exit end;
    if live then f := dup(lo(f))
  end else begin
    blanks;
    n := 0;
    list := top_word;
    f := at;
    next_words(live, n, true);
    if not live then n := ord(at <> f);         { (what a $x becomes is not known then) }
    if live and (n = 1) then name := word_of(list, 0);
    top_word := list;
    if n <> 1 then begin if at >= stop then early('the name of a file') else nonsense('one name of a file has to stand behind ' + ch); exit end;
    if not live then exit;
    if ch = '<' then f := open(name) else if more then f := append(name) else f := create(name);
    if more and (f = $FFFF) then if errno = 2 then f := create(name);
    if f = $FFFF then begin fails(name); status := 1; lost := true; exit end
  end;
  if not live then exit;
  if (ways_n = 10) or (f = $FFFF) then begin nonsense('too many files at a time'); exit end;
  flush;
  inc(ways_n);
  way[ways_n] := which;
  way_before[ways_n] := lo(dup(which));
  if dup2(lo(f), which) = 0 then;
  close(lo(f))
end;
procedure ways_back(n: integer);                { to what it was when there were n }
begin
  flush;
  while ways_n > n do begin
    if way_before[ways_n] = 255 then close(way[ways_n])
    else begin if dup2(way_before[ways_n], way[ways_n]) = 0 then; close(way_before[ways_n]) end;
    dec(ways_n)
  end
end;

procedure call_text(from, to_, list: word; n: integer); { with these words as $1 ... }
var old_at, old_stop, old: word; old_n, old_loops: integer; s: byte;
begin
  old_at := at; old_stop := stop; old := given; old_n := given_n; old_loops := loops;
  at := from;
  stop := to_;
  given_n := n;
  given := list;
  loops := 0;
  s := run_list(true);
  if (s <> 0) and (s <> w_brace) then too_much(s);
  if leaving = a_return then leaving := no;
  at := old_at; stop := old_stop; given := old; given_n := old_n; loops := old_loops
end;
function text_from(const name: string): boolean;        { the script, behind everything that is there: from stop to read_to }
var f, n: word;
begin
  text_from := false;
  f := open(name);
  if f = $FFFF then begin fails(name); status := 1; exit end;
  n := read(lo(f), @text[stop], text_end - stop);
  close(lo(f));
  if n = $FFFF then begin fails(name); status := 1; exit end;
  if n = text_end - stop then begin complain(name + ': the scripts are too long'); status := 1; exit end;
  read_to := stop + n;
  for n := 0 to 31 do seen_from[n] := $FFFF;
  text_from := true
end;

{ another program in the place of this one }
procedure arguments(list: word; n: integer);    { words for a program.  One of the older kernel gets them as one text }
var i: integer;
begin
  s1 := '';
  for i := 0 to n do begin
    s2 := word_of(list, i);
    if not add_arg(s2) then begin complain('too many words'); quit(126) end;
    if i > 0 then s1 := s1 + s2;
    if (i > 0) and (i < n) then s1 := s1 + ' '
  end;
  for i := 0 to length(s1) do poke($0200 + i, ord(s1[i]))
end;
procedure become(list: word; n: integer);
var k: integer; where: string; b: word;
begin
  flush;
  for k := 3 to 15 do close(k);
  args_begin;
  arguments(list, n);
  s1 := word_of(list, 0);
  s2 := s1;
  where := '';
  if pos('/', s1) = 0 then where := getenv('PATH') + ':';
  repeat
    k := pos(':', where);
    if k > 0 then begin s2 := copy(where, 1, k - 1) + '/' + s1; delete(where, 1, k) end;
    go(s2);
    b := errno
  until (b <> 2) or (where = '');
  if b = 8 then begin                           { no program, so it is a script }
    args_begin;
    where := s2;
    if add_arg('sh') and add_arg(where) then;
    if n > 0 then arguments(list + peek(list) + 1, n - 1);
    go('/bin/sh')
  end;
  complain(word_of(list, 0) + ': ' + why_is(b));
  quit(126 + ord(b = 2))
end;
procedure ended_by(how: integer);
begin
  if how < 128 then exit;
  if how = 128 + s_int then begin if by_hand then new_line else quit(how) end
  else if (how <> 128 + s_pipe) and by_hand then complain('ended by signal ' + number(how - 128))
end;

{ ---- what the shell does itself ---- }
procedure test(list: word; n: integer);         { [ a = b ], [ -f name ], [ $n -lt 5 ] }
var x, y, i, k: integer; r, no: boolean; a: string;
begin
  if word_of(list, 0) = '[' then begin if word_of(list, n) <> ']' then begin nonsense('a ] is missing'); exit end; dec(n) end;
  i := 1;
  no := false;
  if n > 0 then no := (word_of(list, 1) = '!');
  if no then inc(i);
  r := false;
  k := 1;
  if n - i = 0 then r := word_of(list, i) <> ''
  else if n - i = 1 then begin
    a := word_of(list, i + 1);
    k := among(word_of(list, i), ' -n -z -e -f -d -s ');
    if k > 2 then begin
      if stat(a, e) then r := (k = 3) or ((e.attributes and 16 <> 0) = (k = 5));
      if k = 6 then r := r and (e.size or e.size2 <> 0)
    end else r := (a = '') = (k = 2)
  end else if n - i = 2 then begin
    k := among(word_of(list, i + 1), ' = != -eq -ne -lt -gt -le -ge ');
    if k < 3 then r := (word_of(list, i) = word_of(list, i + 2)) = (k = 1)
    else if not (value(word_of(list, i), x) and value(word_of(list, i + 2), y)) then k := 0
    else case k of
      3: r := x = y;
      4: r := x <> y;
      5: r := x < y;
      6: r := x > y;
      7: r := x <= y;
      8: r := x >= y
    end
  end else k := 0;
  if k = 0 then begin complain('test: what is that'); status := 2; exit end;
  if not bad then status := ord(r = no)
end;
var before, f_: integer; b_: byte;
function own_command(list: word; n: integer): boolean;
var a: string; i, k, which: integer; f: word;
begin
  a := word_of(list, 0);
  which := among(a, ' echo [ test true : false pwd cd break continue return exit export shift read wait kill exec . ');
  own_command := which <> 0;
  i := 1;
  k := 1;
  if n > 0 then a := word_of(list, 1) else a := '';
  case which of
    1: begin
      if a = '-n' then k := 2;
      for i := k to n do begin if i > k then say(' '); say(word_of(list, i)) end;
      if k = 1 then say_char(#10);
      flush;
      status := ord(out_lost)
    end;
    2, 3: test(list, n);
    6: status := 1;
    7: begin line(getcwd); flush end;
    8: begin
      if a = '' then a := getenv('HOME');
      if a = '' then a := '/';
      if not chdir(a) then begin fails('cd: ' + a); status := 1 end
    end;
    9, 10: if loops = 0 then nonsense('this belongs into a loop') else if which = 9 then leaving := a_break else leaving := a_continue;
    11, 12: begin
      status := before;
      if n > 0 then if not value(a, status) then status := 2;
      leaving := a_return;
      the_end := the_end or (which = 12)
    end;
    13: for i := 1 to n do begin
      a := word_of(list, i);
      k := pos('=', a);
      if k = 0 then begin s1 := value_of(a); k := length(a) + 1 end else s1 := copy(a, k + 1, 255);
      if not setenv(copy(a, 1, k - 1), s1, true) then nonsense('no room for more names')
    end;
    14: if given_n > 0 then begin given := given + peek(given) + 1; dec(given_n) end else status := 1;
    15: begin
      s1 := '';
      repeat
        f := read(0, @a[1], 1);
        if (f = 1) and (a[1] <> #10) and (a[1] <> #13) then s1 := s1 + a[1]
      until (f <> 1) or (a[1] = #10);
      status := ord((f <> 1) and (s1 = ''));
      for i := 1 to n do begin
        k := pos(' ', s1);
        if (i = n) or (k = 0) then k := length(s1) + 1;
        set_value(word_of(list, i), copy(s1, 1, k - 1));
        delete(s1, 1, k)
      end
    end;
    16:
      if n > 0 then begin if value(a, k) then status := after_(k) else status := 2 end
      else while jobs > 0 do begin f := wait(b_); if f = $FFFF then jobs := 0 else dec(jobs) end;
    17: begin
      k := s_term;
      for i := 1 to n do begin
        a := word_of(list, i);
        if a[1] = '-' then begin if not value(copy(a, 2, 9), k) then status := 2 end
        else if not value(a, f_) then status := 2
        else if kill(f_, lo(k)) <> 0 then begin complain('kill: there is no program ' + a); status := 1 end
      end
    end;
    18: if n > 0 then become(list + peek(list) + 1, n - 1);
    19: if text_from(a) then begin
      f := stop;
      call_text(f, read_to, list + peek(list) + 1, n - 1);
      if (kept <= f) and (own_n > 0) then kept := read_to
    end
  end
end;
procedure run_words(list: word; n: integer);    { the first one is the command }
var what: short; i: integer;
begin
  before := status;
  status := 0;
  what := word_of(list, 0);
  for i := 1 to own_n do if own_names[i] = what then begin for_itself := false; call_text(own_at[i], kept, list, n); exit end;
  if own_command(list, n) then exit;
  if for_itself then become(list, n);
  if child(false) then become(list, n);
  if last_child = 0 then exit;
  to_front(last_child);
  status := after_(last_child)
end;
function named(live: boolean): boolean;         { name=value }
var s, name: short; i, k: integer; list: word; within: boolean;
begin
  named := false;
  s := plain_word;
  i := pos('=', s);
  if (i < 2) or ((s[1] >= '0') and (s[1] <= '9')) then exit;
  name := copy(s, 1, i - 1);
  for k := 1 to length(name) do if not in_name(name[k]) then exit;
  at := at + i;
  k := 0;
  within := (here = '$') and (letter(at + 1) = '(');
  list := top_word;
  next_words(live, k, false);
  if live then begin
    if k > 0 then set_value(name, word_of(list, 0)) else set_value(name, '');
    if not within then status := 0
  end;
  top_word := list;
  named := true
end;
procedure simple(live: boolean);
var n, ways: integer; list: word;
begin
  list := top_word;
  n := -1;
  ways := ways_n;
  lost := false;
  repeat
    blanks;
    if bad then break;
    if n = -1 then if named(live) then continue;
    if other_way(live) then continue;
    if bad or ends_word(here) then break;
    next_words(live, n, true)
  until false;
  if live and not bad and not lost then if n >= 0 then run_words(list, n);
  top_word := list;
  ways_back(ways);
  if (here = '(') and not bad then what_is('(')
end;

function open_word(const s: short): byte;
begin open_word := among(s, ' if while until for {{ ( ') end;
function close_word(const s: short): byte;
begin close_word := among(s, closers) end;

procedure if_(live: boolean);
var s: byte; now_, done: boolean;
begin
  done := not live;                             { one part was carried out, or none shall be }
  repeat
    s := run_list(not done and (leaving = no));
    wants(s, w_then);
    if bad then exit;
    now_ := not done and (status = 0) and (leaving = no);
    if not done and (leaving = no) then status := 0;
    s := run_list(now_);
    done := done or now_;
    if bad then exit
  until s <> w_elif;
  if s = w_else then begin s := run_list(not done and (leaving = no)); done := true end;
  wants(s, w_fi)
end;
{ the body of a loop, from do to done.  False: no more rounds }
function round_(live: boolean): boolean;
var s: byte;
begin
  if live then inc(loops);
  s := run_list(live);
  if live then dec(loops);
  wants(s, w_done);
  if leaving = a_continue then leaving := no;
  round_ := live and not bad and (leaving = no);
  if leaving = a_break then leaving := no
end;
procedure while_(live, until_: boolean);
var top: word; s: byte; go: boolean; last: integer;
begin
  top := at;
  last := 0;
  repeat
    at := top;
    s := run_list(live);
    wants(s, w_do);
    if bad then exit;
    go := live and ((status = 0) <> until_) and (leaving = no);
    if not go and live then status := last;
    go := round_(go);
    last := status
  until not go
end;
procedure for_(live: boolean);
var n, i: integer; name: short; s: byte; top, list, was: word; go: boolean;
begin
  blanks;
  name := plain_word;
  at := at + length(name);
  blanks;
  n := 0;
  was := top_word;
  list := top_word;
  if plain_word = 'in' then begin
    at := at + 2;
    blanks;
    while not ends_word(here) and not bad do begin next_words(live, n, true); blanks end
  end else if given_n > 0 then begin n := given_n; list := given + peek(given) + 1 end;
  blank_lines;
  s1 := plain_word;
  at := at + length(s1);
  wants(close_word(s1), w_do);
  if bad then exit;
  top := at;
  i := 1;
  if live then status := 0;
  repeat
    at := top;
    if live and (i <= n) then begin s1 := word_of(list, i - 1); set_value(name, s1) end;
    go := round_(live and (i <= n));
    inc(i)
  until not go or bad;
  top_word := was
end;
{ These say something and so need room for texts, which those that call themselves must not take }
procedure told_number;
begin if by_hand then line('[' + number(behind) + ']'); flush end;
procedure no_brace;
begin if at >= stop then early('{{') else nonsense('{{ is missing') end;
procedure compound(which: byte; live: boolean); { behind its first word }
begin
  if live then for_itself := false;
  case which of
    1: if_(live);
    2, 3: while_(live, which = 3);
    4: for_(live);
    5: wants(run_list(live), w_brace);
    6: begin
      if live then if child(false) then new_shell
      else begin if last_child <> 0 then begin to_front(last_child); status := after_(last_child) end end;
      wants(run_list(false), 0);
      closed
    end
  end
end;
procedure command(live: boolean);               { one, without what stands behind a | }
var s: short; from, end_, begins: word; ways, i: integer; which: byte;
begin
  blanks;
  from := at;
  if not live then if seen_from[at and 31] = at then begin at := seen_to[at and 31]; exit end;
  s := plain_word;
  if here = '(' then s := '(';
  which := open_word(s);
  if which <> 0 then begin
    ways := ways_n;
    lost := false;
    begins := at + length(s);
    at := begins;
    compound(which, false);
    while not bad and other_way(live) do begin end;     { > behind its end counts from its beginning on }
    if not bad then begin seen_from[from and 31] := from; seen_to[from and 31] := at end;
    if live and not bad and not lost then begin
      end_ := at;
      at := begins;
      compound(which, true);
      at := end_
    end;
    ways_back(ways);
    exit
  end;
  which := close_word(s);
  if which <> 0 then begin too_much(which); exit end;
  from := at + length(s);
  if (letter(from) = '(') and (letter(from + 1) = ')') and (s <> '') then begin        { name(), and then the commands in braces }
    at := from + 2;
    blank_lines;
    if here <> '{' then begin no_brace; exit end;
    inc(at);
    from := at;
    wants(run_list(false), w_brace);
    if not live or bad then exit;
    i := 1;
    while (i <= own_n) and (own_names[i] <> s) do inc(i);
    if i > most_own then begin nonsense('too many procedures'); exit end;
    if i > own_n then own_n := i;
    own_names[i] := s;
    own_at[i] := from;
    if at >= kept then kept := at + 1;          { with the end of the line or the ; behind it, which ends its last word }
    status := 0;
    exit
  end;
  simple(live)
end;
procedure pipeline(live: boolean);
var from: word; more, no_: boolean; n: integer; last, r, w: byte; who_: pids;
begin
  blanks;
  no_ := false;
  if (here = '!') and (letter(at + 1) = ' ') then begin no_ := true; inc(at); blanks end;
  n := 0;
  last := 255;
  repeat
    blank_lines;
    from := at;
    command(false);
    blanks;
    more := (here = '|') and (letter(at + 1) <> '|');
    if bad then break;
    if live then begin
      if not more and (n = 0) then begin at := from; command(true); blanks end
      else begin
        if more then if not pipe(r, w) or (n = 8) then begin nonsense('the line has too many |'); break end;
        if child(false) then begin
          if last <> 255 then begin if dup2(last, 0) = 0 then; close(last) end;
          if more then begin if dup2(w, 1) = 0 then; close(r); close(w) end;
          at := from;
          command(true);
          finish(status)
        end;
        if last <> 255 then close(last);
        last := 255;
        if more then begin close(w); last := r end;
        inc(n);
        who_[n] := last_child
      end
    end;
    if more then inc(at)
  until not more or bad;
  if last <> 255 then close(last);
  if n > 0 then begin if not bad then to_front(who_[n]); status := ended(who_, n); ended_by(status) end;
  if no_ and live then status := ord(status = 0)
end;
procedure and_or(live: boolean);
begin
  pipeline(live);
  repeat
    blanks;
    if (here = '&') and (letter(at + 1) = '&') then begin at := at + 2; blank_lines; if at >= stop then early('a command'); pipeline(live and (status = 0) and (leaving = no)) end
    else if (here = '|') and (letter(at + 1) = '|') then begin at := at + 2; blank_lines; if at >= stop then early('a command'); pipeline(live and (status <> 0) and (leaving = no)) end
    else break
  until bad
end;
function run_list(live: boolean): byte;        { until a word comes that ends it, a ) or the end }
var s: byte; go: boolean; from: word;
begin
  run_list := 0;
  repeat
    blank_lines;
    if (at >= stop) or bad or (here = ')') then exit;
    s1 := plain_word;
    s := close_word(s1);
    if s <> 0 then begin at := at + length(s1); exit(s) end;
    go := live and (leaving = no);
    from := at;
    and_or(false);                              { is there a & at its end? }
    blanks;
    if go and not bad then
      if here = '&' then begin
        if child(true) then begin at := from; for_itself := false; and_or(true); finish(status) end;
        behind := last_child;
        inc(jobs);
        told_number;
        status := 0
      end else begin
        at := from;
        and_or(true);
        blanks
      end;
    if here = '&' then inc(at)
    else if not bad and (at < stop) and (here <> #10) and (here <> ';') and (here <> ')') then what_is(here)
  until false
end;

end.
