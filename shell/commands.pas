unit Commands;
{ The shell's own commands for files and texts.  Their words are in Output.args }
{$B-,R-}
interface
const most_names = 250;
var
  names_n: integer;                             { what find_names found, in order }
procedure find_names(const pattern: string);    { *.pas, src/?.txt;  in the last part only }
procedure name_at(i: integer; var s: string);   { as it has to be typed }
function fits(const s, p: string; i, k: integer): boolean;      { s from i on and the pattern p from k on }
function own_command: boolean;                  { false: there is none of that name }

implementation
uses Folders, Streams, Rooms, Output;
const list = 49152;                             { in the room b, as Git does it }
var
  where: array[0..most_names] of word;
  kinds: array[0..most_names] of boolean;       { a folder? }
  before: string[100];

function fits(const s, p: string; i, k: integer): boolean;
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
procedure text_at(at: word; var s: string);
var i: integer;
begin for i := 0 to get(b, at) do s[i] := chr(get(b, at + i)) end;
procedure name_at(i: integer; var s: string);
begin
  text_at(where[i], s);
  s := before + s
end;
procedure find_names(const pattern: string);
var s, t, p: string; folder: boolean; at: word; i, low, high, mid: integer;
begin
  i := length(pattern);
  while (i > 0) and (pattern[i] <> '/') do dec(i);
  before := copy(pattern, 1, i);
  p := copy(pattern, i + 1, 255);
  names_n := 0;
  at := list;
  if before = '' then t := '.' else t := before;
  if not openfolder(t) then exit;
  while nextfile(s, folder) do
    if fits(s, p, 1, 1) and ((s[1] <> '.') or (p[1] = '.')) and (names_n < most_names) then begin
      for i := 0 to length(s) do put(b, at + i, ord(s[i]));
      low := 0;
      high := names_n;
      while low < high do begin
        mid := (low + high) div 2;
        text_at(where[mid], t);
        if t < s then low := mid + 1 else high := mid
      end;
      for i := names_n downto low + 1 do begin where[i] := where[i - 1]; kinds[i] := kinds[i - 1] end;
      where[low] := at;
      kinds[low] := folder;
      inc(names_n);
      at := at + length(s) + 1
    end
end;

function last_part(const s: string): string;
var i: integer;
begin
  i := length(s);
  while (i > 0) and (s[i] <> '/') do dec(i);
  last_part := copy(s, i + 1, 255)
end;
procedure ls;
var i, k, wide, columns: integer; s, folder, size: string; long: boolean;
begin
  long := false;
  folder := '';
  for i := 1 to args_n do if args[i] = '-l' then long := true else folder := args[i];
  if (folder <> '') and not isfolder(folder) then begin
    if exists(folder) then begin
      if long then begin str(lengthof(folder):8, size); folder := size + '  ' + folder end;
      line(folder)
    end else complain('ls: ' + folder + ' is not there');
    exit
  end;
  if folder <> '' then if folder[length(folder)] <> '/' then folder := folder + '/';
  find_names(folder + '*');
  wide := 1;
  for i := 0 to names_n - 1 do begin text_at(where[i], s); if length(s) + 3 > wide then wide := length(s) + 3 end;
  columns := 78 div wide;
  if columns = 0 then columns := 1;
  for i := 0 to names_n - 1 do begin
    text_at(where[i], s);
    if kinds[i] then s := s + '/';
    if long then begin
      if kinds[i] then line('          ' + s)
      else begin str(lengthof(folder + s):8, size); line(size + '  ' + s) end
    end else if (columns = 1) or not to_screen then line(s)
    else begin
      say(s);
      if (i + 1) mod columns = 0 then line('') else if i < names_n - 1 then for k := length(s) + 1 to wide do say(' ');
    end
  end;
  if not long and to_screen and (columns > 1) and (names_n mod columns <> 0) then line('')
end;
procedure copy_file(const from, to_: string);
var f, g: stream;
begin
  if fullname(from) = fullname(to_) then begin complain(from + ' is that itself'); exit end;
  if not exists(from) then begin complain(from + ' is not there'); exit end;
  if not openread(f, from) then begin complain(from + ' cannot be read'); exit end;
  if not openwrite(g, to_, false) then begin complain(to_ + ' cannot be written'); if shut(f) then; exit end;
  while not ended(f) do putbyte(g, nextbyte(f));
  if not shut(f) then complain('not all of ' + from + ' could be read');
  if not shut(g) then complain('not all of ' + to_ + ' could be written')
end;
procedure cp_or_mv(move_: boolean);
var i: integer; to_, s: string; f: file;
begin
  if args_n < 2 then begin complain(args[0] + ' what where'); exit end;
  for i := 1 to args_n - 1 do begin
    to_ := args[args_n];
    if isfolder(to_) then to_ := to_ + '/' + last_part(args[i])
    else if args_n > 2 then begin complain(to_ + ' is no folder'); exit end;
    if not move_ then copy_file(args[i], to_)
    else if not exists(args[i]) and not isfolder(args[i]) then complain(args[i] + ' is not there')
    else if fullname(args[i]) <> fullname(to_) then begin
      {$I-}
      if exists(to_) then begin assign(f, to_); erase(f); if ioresult <> 0 then status := 1 end;
      assign(f, args[i]);
      rename(f, to_);
      forget;
      if ioresult <> 0 then complain(args[i] + ' could not be moved')
      {$I+}
    end
  end
end;
procedure remove(const s: string; deep: boolean);
var f: file; t: string; folder: boolean;
begin
  if exists(s) then begin
    {$I-}
    assign(f, s);
    erase(f);
    if ioresult <> 0 then complain(s + ' could not be taken away')
    {$I+}
  end else if not isfolder(s) then complain(s + ' is not there')
  else if not deep then complain(s + ' is a folder: rm -r takes it away with everything in it')
  else begin
    while openfolder(s) do begin                { one after the other, for a folder that is being read must not change }
      t := '';
      if not nextfile(t, folder) then t := '';
      closefolder;
      if (t = '') or (status <> 0) then break;
      remove(s + '/' + t, true)
    end;
    if status = 0 then if not rmdir(s) then complain(s + ' could not be taken away')
  end
end;
procedure rm;
var i: integer; deep: boolean;
begin
  deep := args[1] = '-r';
  if args_n < 1 + ord(deep) then complain('rm what');
  for i := 1 + ord(deep) to args_n do
    if fullname(args[i]) = '/' then complain('not the whole card')
    else if (fullname(args[i]) = getdir) or (copy(getdir, 1, length(fullname(args[i])) + 1) = fullname(args[i]) + '/') then complain('we are in there')
    else remove(args[i], deep)
end;
{ all lines of the files from args[i] on, or of what comes in }
var file_at: integer; opened, from_outside: boolean;
function next_line(var s: string): boolean;
begin
  if from_outside then exit(in_line(s));
  repeat
    if not opened then begin
      if file_at > args_n then exit(false);
      opened := from_file(args[file_at]);
      inc(file_at)
    end;
    if opened then begin
      if in_line(s) then exit(true);
      read_;
      opened := false
    end
  until false
end;
procedure lines_from(i: integer);
begin
  file_at := i;
  opened := false;
  from_outside := i > args_n
end;
procedure lines_done;
begin if opened then read_; opened := false end;
function count_word(var i: integer): integer;   { -5 or -n 5 as the word i }
var n, code: integer;
begin
  n := 10;
  if args[i] = '-n' then begin val(args[i + 1], n, code); i := i + 2 end
  else if (length(args[i]) > 1) and (args[i][1] = '-') then begin val(copy(args[i], 2, 9), n, code); inc(i) end;
  count_word := n
end;
procedure head;
var s: string; i, n: integer;
begin
  i := 1;
  n := count_word(i);
  lines_from(i);
  while n > 0 do begin if not next_line(s) then break; line(s); dec(n) end;
  lines_done
end;
procedure tail;
var last: array[0..19] of string[100]; s: string; i, n, all: integer;
begin
  i := 1;
  n := count_word(i);
  if n > 20 then n := 20;
  lines_from(i);
  all := 0;
  while next_line(s) do begin last[all mod 20] := s; inc(all) end;
  lines_done;
  if all < n then n := all;
  for i := all - n to all - 1 do line(last[i mod 20])
end;
procedure wc;
var s: string; lines, words, letters: longint; i, k: integer; only: string;
begin
  lines := 0; words := 0; letters := 0;
  i := 1;
  only := '';
  if args[1][1] = '-' then begin only := args[1]; i := 2 end;
  lines_from(i);
  while next_line(s) do begin
    letters := letters + length(s);
    if not open_end then begin lines := lines + 1; letters := letters + 1 end;
    for k := 1 to length(s) do if s[k] > ' ' then if k = 1 then words := words + 1 else if s[k - 1] <= ' ' then words := words + 1
  end;
  lines_done;
  if only = '-l' then line(number(lines)) else if only = '-w' then line(number(words)) else if only = '-c' then line(number(letters))
  else line(number(lines) + ' lines, ' + number(words) + ' words, ' + number(letters) + ' letters')
end;
procedure grep;
var s, t, p: string; i, k, n: integer; small, other, numbers, found: boolean;
begin
  i := 1;
  small := false; other := false; numbers := false;
  while (i <= args_n) and (args[i][1] = '-') do begin
    for k := 2 to length(args[i]) do case args[i][k] of 'i': small := true; 'v': other := true; 'n': numbers := true end;
    inc(i)
  end;
  if i > args_n then begin complain('grep [-i] [-v] [-n] text files'); exit end;
  p := args[i];
  if small then for k := 1 to length(p) do p[k] := upcase(p[k]);
  lines_from(i + 1);
  n := 0;
  status := 1;
  while next_line(s) do begin
    inc(n);
    t := s;
    if small then for k := 1 to length(t) do t[k] := upcase(t[k]);
    found := pos(p, t) <> 0;
    if found <> other then begin
      status := 0;
      if numbers then say(number(n) + ':');
      if args_n > i + 1 then say(args[file_at - 1] + ': ');
      line(s)
    end
  end;
  lines_done
end;
procedure sort;
var s, t: string; at: word; n, i, low, high, mid: integer;
begin
  lines_from(1);
  n := 0;
  at := 0;
  while next_line(s) do begin
    if (n > most_names) or (at > 48000) then begin complain('sort: too many lines'); break end;
    for i := 0 to length(s) do put(b, at + i, ord(s[i]));
    low := 0;
    high := n;
    while low < high do begin
      mid := (low + high) div 2;
      text_at(where[mid], t);
      if t <= s then low := mid + 1 else high := mid
    end;
    for i := n downto low + 1 do where[i] := where[i - 1];
    where[low] := at;
    at := at + length(s) + 1;
    inc(n)
  end;
  lines_done;
  for i := 0 to n - 1 do begin text_at(where[i], s); line(s) end
end;
procedure cat;
var s: string;
begin
  lines_from(1);
  while next_line(s) do if open_end then say(s) else line(s);
  if open_end and to_screen then line('');
  lines_done
end;
procedure tee;
var s: string; f: stream; i: integer;
begin
  if args_n < 1 then begin complain('tee file'); exit end;
  if not openwrite(f, args[1], false) then begin complain(args[1] + ' cannot be written'); exit end;
  while in_line(s) do begin line(s); for i := 1 to length(s) do putbyte(f, ord(s[i])); putbyte(f, 10) end;
  if not shut(f) then complain('not all of it could be written')
end;
procedure echo;
var i: integer; no_end: boolean;
begin
  no_end := args[1] = '-n';
  for i := 1 + ord(no_end) to args_n do begin if i > 1 + ord(no_end) then say(' '); say(args[i]) end;
  if not no_end then line('')
end;
procedure date;
var y, m, d, h, i, s: integer;
begin
  now(y, m, d, h, i, s);
  line(number(y) + '-' + two(m) + '-' + two(d) + ' ' + two(h) + ':' + two(i) + ':' + two(s))
end;
procedure folders_(make: boolean);
var i: integer;
begin
  for i := 1 to args_n do
    if make then begin if not mkdir(args[i]) then complain(args[i] + ' cannot be made') end
    else if not rmdir(args[i]) then complain(args[i] + ' could not be taken away: is it empty?')
end;
procedure touch;
var i: integer;
begin for i := 1 to args_n do if not exists(args[i]) then if into_file(args[i], false) then written end;
procedure test;                                 { [ a = b ], [ -f name ], [ $n -lt 5 ] }
var x, y: longint; r, no: boolean; i, n, code: integer; op: string[4];
begin
  n := args_n;
  if args[0] = '[' then begin if args[n] <> ']' then begin complain('a ] is missing'); exit end; dec(n) end;
  i := 1;
  no := args[1] = '!';
  if no then inc(i);
  r := false;
  if n - i = 0 then r := args[i] <> ''
  else if n - i = 1 then begin
    op := args[i];
    if op = '-n' then r := args[i + 1] <> '' else if op = '-z' then r := args[i + 1] = ''
    else if op = '-f' then r := exists(args[i + 1]) else if op = '-d' then r := isfolder(args[i + 1])
    else if op = '-e' then r := exists(args[i + 1]) or isfolder(args[i + 1]) else complain('test: what is ' + op)
  end else if n - i = 2 then begin
    op := args[i + 1];
    if op = '=' then r := args[i] = args[i + 2] else if op = '!=' then r := args[i] <> args[i + 2]
    else begin
      val(args[i], x, code);
      if code = 0 then val(args[i + 2], y, code);
      if code <> 0 then begin complain('test: this is no number'); exit end;
      if op = '-eq' then r := x = y else if op = '-ne' then r := x <> y else if op = '-lt' then r := x < y else if op = '-gt' then r := x > y
      else if op = '-le' then r := x <= y else if op = '-ge' then r := x >= y else complain('test: what is ' + op)
    end
  end;
  status := ord(r = no)
end;
procedure help;
begin
  line('pwd cd ls [-l] cat cp mv rm [-r] mkdir rmdir touch      files and folders');
  line('echo head tail wc grep [-inv] sort tee date sleep       texts');
  line('git ...                                                 what was changed: git help');
  line('run program.pgz [file]     starts a program.  The shell is gone then');
  line('sh file, . file            commands out of a file;  name.sh alone does it too');
  line('name=value  $name  $1 $# $* $?  $(command)  $((1 + 2))  "..." ''...''  *.pas');
  line('a && b   a || b   a | b   a; b   > file   >> file   < file');
  line('if a; then b; elif c; then d; else e; fi      [ $x = y ]  [ -f name ]  [ $n -lt 5 ]');
  line('while a; do b; done   until   for x in *.pas; do b; done   break   continue');
  line('name() {{ a; b; }}   return   read x   history   exit')
end;
function own_command: boolean;
var c: string; n, code: integer;
begin
  own_command := true;
  c := args[0];
  status := 0;
  if c = 'ls' then ls else if c = 'cat' then cat else if c = 'echo' then echo else if (c = '[') or (c = 'test') then test
  else if c = 'pwd' then line(getdir)
  else if c = 'cd' then begin
    if args_n = 0 then chdir('/') else if isfolder(args[1]) then chdir(args[1]) else complain('cd: there is no folder ' + args[1])
  end
  else if c = 'cp' then cp_or_mv(false) else if c = 'mv' then cp_or_mv(true) else if c = 'rm' then rm
  else if c = 'mkdir' then folders_(true) else if c = 'rmdir' then folders_(false) else if c = 'touch' then touch
  else if c = 'head' then head else if c = 'tail' then tail else if c = 'wc' then wc else if c = 'grep' then grep
  else if c = 'sort' then sort else if c = 'tee' then tee else if c = 'date' then date else if c = 'help' then help
  else if c = 'clear' then clrscr
  else if (c = 'true') or (c = ':') then status := 0
  else if c = 'false' then status := 1
  else if c = 'sleep' then begin val(args[1], n, code); while n > 0 do begin delay(1000); dec(n) end end
  else if c = 'run' then begin
    if exists(args[1]) then begin if args_n < 2 then args[2] := ''; startprogram(args[1], args[2]) end;
    complain('run: ' + args[1] + ' cannot be started')
  end
  else own_command := false
end;
end.
