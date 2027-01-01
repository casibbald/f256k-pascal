unit Scripts;
{ The shell's language, much as in ksh.  The text of scripts lies in the room c, one behind the other when one calls another, and is carried out from there, without
  being translated first.  A piece that is not to be carried out (the other half of an if) is read in the same way, with live false. }
{$B-,R-}
interface
var
  the_end: boolean;                             { exit was said }

procedure set_value(const name, value: string);
function value_of(const name: string): string;
function enough(const text: string): boolean;   { false: an if without its fi, or a text that is not closed }
procedure carry_out;                            { what was put together with more_text }
procedure new_text;
procedure more_text(const s: string);           { one more line }
procedure run_script(const name: string);       { with args from 1 on as $1 ... }

implementation
uses Folders, Streams, Rooms, Output, Commands, Git;

const
  most_values = 24; most_own = 10;
  star = #1; any_one = #2;                      { * and ? that stand in quotes }
type
  short = string[40];
var
  names: array[1..most_values] of string[12];
  values_n: integer;
  own_names: array[1..most_own] of string[12];  { procedures: where they begin }
  own_at: array[1..most_own] of word;
  own_n: integer;
  kept: word;                                   { before this lies what procedures need }

  at, stop: word;                               { what is being carried out: from here to there }
  given, top_word: word;                        { lists of words lie behind the scripts: $0 $1 ..., and the next free place }
  given_n: integer;
  loops: integer;
  leaving: (no, a_break, a_continue, a_return); { on the way out of something }
  bad: boolean;                                 { the text makes no sense, and that was said }
  only_looking: boolean;                        { enough: nothing is carried out or said }
  ends_early: boolean;
  pipes: integer;

procedure nonsense(const what: string);
begin
  if not bad and not only_looking then complain('psh: ' + what);
  bad := true
end;
procedure too_much(const s: short);
begin nonsense('there is a ' + s + ' too much') end;
procedure what_is(ch: char);
begin nonsense('what is ' + ch + ' here') end;
procedure early(const what: short);             { the text ends before it is complete }
begin
  ends_early := true;
  nonsense(what + ' is missing')
end;

{ ---- lists of words: from a place on, each with its length in front ---- }
const
  first_value = 22000;                          { 100 letters for each name, and its value lies there }
  first_word = 25000;
procedure push(const s: string);
var i: integer;
begin
  if top_word + length(s) > 32000 then begin nonsense('too many words'); exit end;
  for i := 0 to length(s) do put(c, top_word + i, ord(s[i]));
  top_word := top_word + length(s) + 1
end;
function word_of(list: word; i: integer): string;       { the first one is 0 }
var k: integer; s: string;
begin
  while i > 0 do begin list := list + get(c, list) + 1; dec(i) end;
  for k := 0 to get(c, list) do s[k] := chr(get(c, list + k));
  word_of := s
end;

{ ---- names with values ---- }
procedure set_value(const name, value: string);
var i, k: integer;
begin
  i := 1;
  while (i <= values_n) and (names[i] <> name) do inc(i);
  if i > most_values then begin nonsense('too many names'); exit end;
  if i > values_n then values_n := i;
  names[i] := name;
  for k := 0 to length(value) do if k <= 100 then put(c, first_value + 101 * i + k, ord(value[k]));
  if length(value) > 100 then put(c, first_value + 101 * i, 100)
end;
function value_of(const name: string): string;
var i: integer; s: string;
begin
  value_of := '';
  if name = '?' then value_of := number(status)
  else if name = '#' then value_of := number(given_n)
  else if (name = '*') or (name = '@') then begin
    s := '';
    for i := 1 to given_n do begin if i > 1 then s := s + ' '; s := s + word_of(given, i) end;
    value_of := s
  end else if name = 'PWD' then value_of := getdir
  else if (name[1] >= '0') and (name[1] <= '9') then begin i := ord(name[1]) - 48; if i <= given_n then value_of := word_of(given, i) end
  else for i := 1 to values_n do if names[i] = name then value_of := word_of(first_value + 101 * i, 0)
end;

{ ---- letters ---- }
function letter(i: word): char;
begin if i >= stop then letter := #0 else letter := chr(get(c, i)) end;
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
function sum_level(level: integer): longint; forward;
function sum_atom: longint;                     { a number, a name, or something in brackets }
var v: longint; name: string[12]; code: integer; known: boolean;
begin
  while sum_text[sum_at] = ' ' do inc(sum_at);
  known := sum_text[sum_at] = '$';
  if known then inc(sum_at);
  name := '';
  while in_name(sum_text[sum_at]) and (length(name) < 12) do begin inc(name[0]); name[length(name)] := sum_text[sum_at]; inc(sum_at) end;
  if name = '' then begin nonsense('a number is missing in ' + sum_text); exit(0) end;
  if known or (name[1] < '0') or (name[1] > '9') then name := value_of(name);
  v := 0;
  if name <> '' then begin val(name, v, code); if code <> 0 then nonsense(name + ' is no number') end;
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
function sum_level(level: integer): longint;
var v, w: longint; op: char; two_: boolean;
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
function run_list(live: boolean): short; forward;

procedure wants(const found, wanted: short);
begin if found = wanted then exit; if found = '' then early(wanted) else nonsense(wanted + ' is missing before ' + found) end;
var gives: string;                              { what dollar found }
procedure commands_within(live: boolean);       { $( ): they are carried out, and what they write is the value }
var had: string;
begin
  had := grown;
  into_text;
  bad := (run_list(live) <> '') or bad;
  written;
  gives := grown;
  grown := had;
  while (gives <> '') and (gives[length(gives)] = #10) do dec(gives[0])
end;
{ what stands behind the $;  live false: it is only read over }
procedure dollar(live: boolean);
var s: string[80]; depth: integer;
begin
  gives := '';
  s := '';
  inc(at);
  if (here = '(') and (letter(at + 1) = '(') then begin
    at := at + 2;
    depth := 0;
    while not ((depth = 0) and (here = ')') and (letter(at + 1) = ')')) do begin
      if at >= stop then begin early('))'); exit end;
      if here = '(' then inc(depth) else if here = ')' then dec(depth);
      s := s + here;
      inc(at)
    end;
    at := at + 2;
    if not live then exit;
    sum_text := s + #0#0;
    sum_at := 1;
    gives := number(sum_level(1));
    if not bad and (sum_at <= length(s)) then nonsense('what is that: ' + s)
  end else if here = '(' then begin
    inc(at);
    if live then commands_within(true) else wants(run_list(false), '');
    if here = ')' then inc(at) else early(')')
  end else if here = '{' then begin
    inc(at);
    while (here <> '}') and (at < stop) do begin s := s + here; inc(at) end;
    if at >= stop then early('}') else inc(at);
    if live then gives := value_of(s)
  end else begin
    if in_name(here) and not ((here >= '0') and (here <= '9')) then while in_name(here) do begin s := s + here; inc(at) end
    else if in_name(here) or (here = '?') or (here = '#') or (here = '*') or (here = '@') then begin s := here; inc(at) end;
    if s = '' then gives := '$' else if live then gives := value_of(s)
  end
end;
{ the next word, and what it becomes: none, one or several, each one more in the list that is being made }
procedure next_words(live: boolean; var n: integer; split: boolean);
var s: string; some, pattern: boolean; i: integer;
  procedure one;
  var i: integer; v: string;
  begin
    if not some and (s = '') then exit;
    if pattern and live and split then find_names(s) else names_n := 0;
    if names_n > 0 then begin
      for i := 0 to names_n - 1 do begin name_at(i, v); inc(n); push(v) end
    end else begin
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
        if at >= stop then early(#39);
        inc(at)
      end;
      '"': begin
        inc(at);
        some := true;
        while (here <> '"') and (at < stop) and not bad do
          if (here = '$') and (letter(at + 1) = '@') then begin       { each of them a word of its own }
            at := at + 2;
            if live then for i := 1 to given_n do begin each(word_of(given, i)); if i < given_n then one; some := true end
          end else if here = '$' then begin dollar(live); for i := 1 to length(gives) do quoted(gives[i]) end
          else begin
            if (here = '\') and ((letter(at + 1) = '"') or (letter(at + 1) = '$') or (letter(at + 1) = '\')) then inc(at);
            quoted(here);
            inc(at)
          end;
        if at >= stop then early('"');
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
{ > >> < and where to.  True: there was one.  outs, ins: how many ways are to be closed later }
function other_way(live: boolean; var outs, ins: integer): boolean;
var ch: char; behind: boolean; name: string; n: integer; list: word;
begin
  blanks;
  ch := here;
  other_way := (ch = '<') or (ch = '>');
  if (ch <> '<') and (ch <> '>') then exit;
  inc(at);
  behind := (ch = '>') and (here = '>');
  if behind then inc(at);
  blanks;
  n := 0;
  list := top_word;
  next_words(live, n, true);
  if n = 1 then name := word_of(list, 0);
  top_word := list;
  if n <> 1 then begin if at >= stop then early('the name of a file') else nonsense('one name of a file has to stand behind ' + ch); exit end;
  if not live then exit;
  if ch = '<' then begin if from_file(name) then inc(ins) else bad := true end
  else if into_file(name, behind) then inc(outs) else bad := true
end;
procedure close_ways(outs, ins: integer);
begin
  while outs > 0 do begin written; dec(outs) end;
  while ins > 0 do begin read_; dec(ins) end
end;

procedure call_text(from, to_, list: word; n: integer); { with these words as $1 ... }
var old_at, old_stop, old: word; old_n, old_loops: integer; s: short;
begin
  old_at := at; old_stop := stop; old := given; old_n := given_n; old_loops := loops;
  at := from;
  stop := to_;
  given_n := n;
  given := list;
  loops := 0;
  s := run_list(true);
  if (s <> '') and (s <> '}') then too_much(s);
  if leaving = a_return then leaving := no;
  at := old_at; stop := old_stop; given := old; given_n := old_n; loops := old_loops
end;
function text_from(const name: string; var long: word): boolean;        { the script, behind everything that is there }
var f: stream; ch: byte; i: word;
begin
  text_from := false;
  long := 0;
  if not openread(f, name) then begin complain(name + ' cannot be read'); exit end;
  i := stop;
  while not ended(f) do begin
    ch := nextbyte(f);
    if ch <> 13 then begin put(c, i, ch); inc(i) end;
    if i >= first_value then begin nonsense('the scripts are too long'); if shut(f) then; exit end
  end;
  if shut(f) then;
  long := i - stop;
  text_from := true
end;
procedure script(const name: string; list: word; n: integer; inside: boolean);      { inside: . file, its procedures are kept }
var long, i, from: word;
begin
  if not text_from(name, long) then exit;
  from := stop;
  if inside and (at >= kept) and (kept = 0) then from := stop;
  call_text(from, from + long, list, n);
  if inside then kept := from + long
end;

type after = (done_, its_own, a_script, inside);
var script_name: string[100];
{ everything but what leads to more commands;  that is told, and done from a place where less lies on the stack }
function run_one(list: word; n: integer; var which: integer): after;
var i, code: integer; s: string; what: short;
begin
  run_one := done_;
  what := word_of(list, 0);
  for i := 1 to own_n do if own_names[i] = what then begin which := i; exit(its_own) end;
  if (what = 'break') or (what = 'continue') then begin
    if loops = 0 then nonsense(what + ' belongs into a loop') else if what = 'break' then leaving := a_break else leaving := a_continue;
    exit
  end;
  if (what = 'return') or (what = 'exit') then begin
    if n > 0 then val(word_of(list, 1), status, code);
    leaving := a_return;
    if what = 'exit' then the_end := true;
    exit
  end;
  if what = 'read' then begin
    status := ord(not in_line(s));
    for i := 1 to n do begin
      code := pos(' ', s);
      if (i = n) or (code = 0) then code := length(s) + 1;
      set_value(word_of(list, i), copy(s, 1, code - 1));
      delete(s, 1, code)
    end;
    exit
  end;
  if (what = 'sh') or (what = '.') then begin
    if n = 0 then begin complain(what + ' which file?'); exit end;
    script_name := word_of(list, 1);
    if not exists(script_name) then begin complain(script_name + ' is not there'); exit end;
    which := 1;
    if what = '.' then run_one := inside else run_one := a_script;
    exit
  end;
  if n > most_words then begin nonsense('too many words for one command: for x in ... takes more'); exit end;
  for i := 0 to most_words do if i <= n then args[i] := word_of(list, i) else args[i] := '';
  args_n := n;
  if own_command then exit;
  if args[0] = 'git' then begin git_command; exit end;
  which := 0;
  script_name := args[0];
  if copy(script_name, length(script_name) - 2, 3) <> '.sh' then script_name := script_name + '.sh';
  if exists(script_name) then begin run_one := a_script; exit end;
  complain(args[0] + ': nobody knows that.  help says what there is');
  status := 127
end;
procedure run_words(list: word; n: integer);    { the first one is the command }
var what: after; which: integer;
begin
  what := run_one(list, n, which);
  if what = its_own then call_text(own_at[which], first_value, list, n)
  else if what <> done_ then begin
    if which = 1 then begin list := list + get(c, list) + 1; dec(n) end;
    script(script_name, list, n, what = inside)
  end
end;
function named(live: boolean): boolean;         { name=value }
var s: short; name: string[12]; i, k: integer; list: word; within: boolean;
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
var n, outs, ins: integer; list: word;
begin
  list := top_word;
  n := -1;
  outs := 0;
  ins := 0;
  repeat
    blanks;
    if bad then break;
    if n = -1 then if named(live) then continue;
    if other_way(live, outs, ins) then continue;
    if bad or ends_word(here) then break;
    next_words(live, n, true)
  until false;
  if live and not bad then if n >= 0 then begin status := 0; run_words(list, n) end;
  top_word := list;
  close_ways(outs, ins);
  if (here = '(') and not bad then what_is('(')
end;

function open_word(const s: short): boolean;
begin open_word := (s = 'if') or (s = 'while') or (s = 'until') or (s = 'for') or (s = '{') end;
function close_word(const s: short): boolean;
begin close_word := (s = 'then') or (s = 'elif') or (s = 'else') or (s = 'fi') or (s = 'do') or (s = 'done') or (s = '}') end;

procedure if_(live: boolean);
var s: short; now_, done: boolean;
begin
  done := not live;                             { one part was carried out, or none shall be }
  repeat
    s := run_list(not done and (leaving = no));
    wants(s, 'then');
    if bad then exit;
    now_ := not done and (status = 0) and (leaving = no);
    if not done and (leaving = no) then status := 0;
    s := run_list(now_);
    done := done or now_;
    if bad then exit
  until s <> 'elif';
  if s = 'else' then begin s := run_list(not done and (leaving = no)); done := true end;
  wants(s, 'fi')
end;
{ the body of a loop, from do to done.  False: no more rounds }
function round_(live: boolean): boolean;
var s: short;
begin
  if live then inc(loops);
  s := run_list(live);
  if live then dec(loops);
  wants(s, 'done');
  if leaving = a_continue then leaving := no;
  round_ := live and not bad and (leaving = no);
  if leaving = a_break then leaving := no
end;
procedure while_(live, until_: boolean);
var top: word; s: short; go: boolean; last: integer;
begin
  top := at;
  last := 0;
  repeat
    at := top;
    s := run_list(live);
    wants(s, 'do');
    if bad then exit;
    go := live and ((status = 0) <> until_) and (leaving = no);
    if not go and live then status := last;
    go := round_(go);
    last := status
  until not go
end;
procedure for_(live: boolean);
var n, i: integer; name, s: short; top, list, was: word; go: boolean;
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
  end else if given_n > 0 then begin n := given_n; list := given + get(c, given) + 1 end;
  blank_lines;
  s := plain_word;
  at := at + length(s);
  wants(s, 'do');
  if bad then exit;
  top := at;
  i := 1;
  if live then status := 0;
  repeat
    at := top;
    if live and (i <= n) then set_value(name, word_of(list, i - 1));
    go := round_(live and (i <= n));
    inc(i)
  until not go or bad;
  top_word := was
end;
procedure compound(const s: short; live: boolean);
var word: short;
begin
  at := at + length(s);
  if s = 'if' then if_(live) else if s = 'for' then for_(live) else if s = '{' then begin word := run_list(live); wants(word, '}') end else while_(live, s = 'until')
end;
procedure command(live: boolean);               { one, without what stands behind a | }
var s, old: short; from, end_: word; outs, ins, i: integer;
begin
  blanks;
  s := plain_word;
  if open_word(s) then begin
    outs := 0;
    ins := 0;
    from := at;
    compound(s, false);
    while not bad and other_way(live, outs, ins) do begin end;          { > behind its end counts from its beginning on }
    if live and not bad then begin
      end_ := at;
      at := from;
      compound(s, true);
      at := end_
    end;
    close_ways(outs, ins);
    exit
  end;
  if close_word(s) then begin too_much(s); exit end;
  from := at + length(s);
  if (letter(from) = '(') and (letter(from + 1) = ')') and (s <> '') then begin        { name(), and then the commands in braces }
    at := from + 2;
    blank_lines;
    if here <> '{' then begin if at >= stop then early('{') else nonsense('{ is missing'); exit end;
    inc(at);
    from := at;
    old := run_list(false);
    wants(old, '}');
    if not live or bad then exit;
    i := 1;
    while (i <= own_n) and (own_names[i] <> s) do inc(i);
    if i > most_own then begin nonsense('too many procedures'); exit end;
    if i > own_n then own_n := i;
    own_names[i] := s;
    own_at[i] := from;
    if at > kept then kept := at;
    status := 0;
    exit
  end;
  simple(live)
end;
{ The room on the stack for texts is only taken while these work: what calls itself must be small }
function pipe_name(i: integer): short;
begin pipe_name := '/pipe' + number(i) + '.tmp' end;
function pipe_in(i: integer): boolean;
begin pipe_in := from_file(pipe_name(i)) end;
function pipe_out(i: integer): boolean;
begin pipe_out := into_file(pipe_name(i), false) end;
procedure pipe_gone(i: integer);
var f: file;
begin if exists(pipe_name(i)) then begin assign(f, pipe_name(i)); erase(f) end end;
procedure pipeline(live: boolean);
var from: word; more, no_: boolean; mine, turn: integer;
begin
  blanks;
  no_ := false;
  if (here = '!') and (letter(at + 1) = ' ') then begin no_ := true; inc(at); blanks end;
  mine := 0;
  turn := 0;
  repeat
    blank_lines;
    more := false;
    if live then begin                          { does another one come behind it? }
      from := at;
      command(false);
      blanks;
      more := (here = '|') and (letter(at + 1) <> '|');
      at := from
    end;
    if bad then exit;
    if more or (turn > 0) then begin
      if turn = 0 then begin pipes := pipes + 2; mine := pipes end;
      if turn > 0 then if not pipe_in(mine - turn mod 2) then exit;
      if more then if not pipe_out(mine - (turn + 1) mod 2) then exit;
      command(live);
      if more then written;
      if turn > 0 then read_;
      inc(turn)
    end else command(live);
    blanks;
    if not live then more := (here = '|') and (letter(at + 1) <> '|');
    if more then inc(at)
  until not more or bad;
  if mine > 0 then begin
    pipe_gone(mine);
    pipe_gone(mine - 1);
    pipes := pipes - 2
  end;
  if no_ and live then status := ord(status = 0)
end;
function run_list(live: boolean): short;       { until a word comes that ends it, a ) or the end }
var s: short; go: boolean;
begin
  run_list := '';
  repeat
    blank_lines;
    if (at >= stop) or bad or (here = ')') then exit;
    s := plain_word;
    if close_word(s) then begin at := at + length(s); exit(s) end;
    go := live and (leaving = no);
    pipeline(go);
    repeat
      blanks;
      if (here = '&') and (letter(at + 1) = '&') then begin at := at + 2; blank_lines; if at >= stop then early('a command'); pipeline(go and (status = 0) and (leaving = no)) end
      else if (here = '|') and (letter(at + 1) = '|') then begin at := at + 2; blank_lines; if at >= stop then early('a command'); pipeline(go and (status <> 0) and (leaving = no)) end
      else break
    until bad;
    blanks;
    if not bad and (at < stop) and (here <> #10) and (here <> ';') and (here <> ')') then what_is(here)
  until false
end;

{ ---- from outside ---- }
procedure new_text;
begin stop := kept end;
procedure more_text(const s: string);
var i: integer;
begin
  for i := 1 to length(s) do begin put(c, stop, ord(s[i])); inc(stop) end;
  put(c, stop, 10);
  inc(stop)
end;
procedure begins;
begin
  at := kept;
  bad := false;
  ends_early := false;
  leaving := no;
  loops := 0;
  pipes := 0;
  top_word := first_word;
  given_n := 0
end;
function enough(const text: string): boolean;
var s: string;
begin
  begins;
  only_looking := true;
  s := run_list(false);
  only_looking := false;
  enough := not ends_early
end;
procedure carry_out;
var s: string; from: word;
begin
  begins;
  from := kept;
  s := run_list(true);
  if (s <> '') and not bad then too_much(s)
  else if not bad and (at < stop) then what_is(here);
  into_screen
end;
procedure run_script(const name: string);
begin
  new_text;
  begins;
  push('psh');
  given := first_word;
  if exists(name) then script(name, given, 0, true)
end;

begin
  the_end := false;
  values_n := 0;
  own_n := 0;
  kept := 0;
  given_n := 0;
  only_looking := false
end.
