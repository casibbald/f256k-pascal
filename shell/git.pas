unit Git;
{ Git, as far as one needs it at the K2: everything stays on the card, in the same folder .git as on other computers, and those can go on with it.
  The words are in Output.args: git commit -m "..." }
{$B-,R-}
interface
procedure git_command;

implementation
uses Folders, Streams, Sha1, Rooms, Objects, Index, Output, Differ;

var
  root: string[64];                             { /Projects/game/ }
  prefix: string[64];                           { where we are in it: src/ }
  branch: string[64];                           { '': HEAD is a commit itself }
  head: digest;
  has_head: boolean;                            { false: there is no commit yet }

{ ---- small files: HEAD, branches, config ---- }
function first_line(const name: string): string;
var f: text; s: string;
begin
  first_line := '';
  if not exists(name) then exit;
  assign(f, name);
  reset(f);
  s := '';
  if not eof(f) then readln(f, s);
  close(f);
  first_line := s
end;
procedure one_line(const name, s: string);
var f: text;
begin
  {$I-}
  assign(f, name);
  rewrite(f);
  write(f, s, #10);
  close(f);
  if ioresult <> 0 then fail(name + ' could not be written')
  {$I+}
end;
function setting(const part, name: string): string;     { [part]  name = value }
var f: text; s: string; here: boolean; i: integer;
begin
  setting := '';
  if not exists(gitfolder + 'config') then exit;
  assign(f, gitfolder + 'config');
  reset(f);
  here := false;
  while not eof(f) do begin
    readln(f, s);
    while (s <> '') and ((s[1] = ' ') or (s[1] = #9)) do delete(s, 1, 1);
    while (s <> '') and ((s[length(s)] = ' ') or (s[length(s)] = #13)) do dec(s[0]);
    if copy(s, 1, 1) = '[' then here := s = '[' + part + ']'
    else if here then begin
      i := pos('=', s);
      if i > 0 then begin
        if (copy(s, 1, length(name)) = name) and ((s[length(name) + 1] = ' ') or (i = length(name) + 1)) then begin
          delete(s, 1, i);
          while copy(s, 1, 1) = ' ' do delete(s, 1, 1);
          setting := s
        end
      end
    end
  end;
  close(f)
end;
function branch_sum(const name: string; var d: digest): boolean;
var f: text; s: string;
begin
  branch_sum := unhex(first_line(gitfolder + 'refs/heads/' + name), d);
  if exists(gitfolder + 'refs/heads/' + name) or not exists(gitfolder + 'packed-refs') then exit;
  assign(f, gitfolder + 'packed-refs');
  reset(f);
  while not eof(f) do begin
    readln(f, s);
    if copy(s, 42, 255) = 'refs/heads/' + name then branch_sum := unhex(s, d)
  end;
  close(f)
end;
function find_root: boolean;
var s: string;
begin
  find_root := false;
  s := getdir;
  repeat
    if s = '/' then s := '';
    if isfolder(s + '/.git') then break;
    if s = '' then begin fail('this is no folder of Git''s: git init makes it one'); exit end;
    while s[length(s)] <> '/' do dec(s[0]);
    dec(s[0])
  until false;
  root := s + '/';
  gitfolder := root + '.git/';
  s := getdir + '/';
  prefix := copy(s, length(root) + 1, 64);
  s := first_line(gitfolder + 'HEAD');
  branch := '';
  if copy(s, 1, 16) = 'ref: refs/heads/' then begin
    branch := copy(s, 17, 64);
    has_head := branch_sum(branch, head)
  end else has_head := unhex(s, head);
  find_root := true
end;

{ ---- commits ---- }
{ the next line of the object in the room a, from at on }
function object_line(var at: word; var s: string): boolean;
var c: byte;
begin
  s := '';
  object_line := at < size;
  while at < size do begin
    c := get(a, at);
    inc(at);
    if c = 10 then exit;
    if length(s) < 255 then s := s + chr(c)
  end
end;
var tree, parent: digest; has_parent: boolean; author: string; message_at: word;
function load_commit(const d: digest): boolean;
var at: word; s: string;
begin
  load_commit := false;
  has_parent := false;
  if not load(d) then exit;
  if kind <> 'commit' then begin fail('this is no commit'); exit end;
  at := 0;
  while object_line(at, s) do begin
    if s = '' then break;
    if copy(s, 1, 5) = 'tree ' then begin if not unhex(copy(s, 6, 40), tree) then fail('a broken commit') end
    else if (copy(s, 1, 7) = 'parent ') and not has_parent then has_parent := unhex(copy(s, 8, 40), parent)
    else if copy(s, 1, 7) = 'author ' then author := copy(s, 8, 255)
  end;
  message_at := at;
  load_commit := true
end;
{ a branch, HEAD, HEAD~2, or the beginning of a sum }
function revision(s: string; var d: digest): boolean;
var i, back, code: integer; t, found: string; folder: boolean;
begin
  revision := false;
  back := 0;
  i := pos('~', s);
  if i > 0 then begin val(copy(s, i + 1, 5), back, code); if code <> 0 then back := 1; s := copy(s, 1, i - 1) end;
  if s = 'HEAD' then begin if not has_head then begin fail('there is no commit yet'); exit end; d := head end
  else if not branch_sum(s, d) then
    if not unhex(s, d) then begin
      found := '';
      if length(s) >= 4 then
        if openfolder(gitfolder + 'objects/' + copy(s, 1, 2)) then
          while nextfile(t, folder) do if copy(t, 1, length(s) - 2) = copy(s, 3, 40) then found := copy(s, 1, 2) + t;
      if not unhex(found, d) then begin fail('nobody knows ' + s); exit end
    end;
  while back > 0 do begin
    if not load_commit(d) then exit;
    if not has_parent then begin fail('there is nothing before that'); exit end;
    d := parent;
    dec(back)
  end;
  revision := true
end;

{ ---- trees ---- }
type visitor = procedure(const name: string; const d: digest);
{ each file in a tree, with its whole name.  Who is told of one may use the room a }
procedure walk(const d: digest; const before: string; tell: visitor);
var at: word; c: byte; s: string; e: digest; folder: boolean; k: integer;
begin
  at := 0;
  repeat
    if not load(d) then exit;
    if at >= size then exit;
    folder := get(a, at) = ord('4');
    while get(a, at) <> 32 do inc(at);
    inc(at);
    s := before;
    repeat
      c := get(a, at);
      inc(at);
      if c <> 0 then s := s + chr(c)
    until c = 0;
    for k := 0 to 19 do e[k] := get(a, at + k);
    at := at + 20;
    if folder then walk(e, s + '/', tell) else tell(s, e);
    if trouble <> '' then exit
  until false
end;
{ the tree of all entries from i on that begin with before.  The room a is a heap of trees that are not done: this one begins at from }
procedure make_tree(const before: string; var i: integer; from: word; var d: digest);
var at: word; s: string; k, long: integer; e: digest;
  procedure add(const t: string);
  var k: integer;
  begin for k := 1 to length(t) do begin put(a, at, ord(t[k])); inc(at) end end;
begin
  at := from;
  long := length(before);
  while i < n do begin
    entry_name(i, s);
    if copy(s, 1, long) <> before then break;
    delete(s, 1, long);
    k := pos('/', s);
    if k = 0 then begin
      entry_sum(i, e);
      inc(i);
      add('100644 ' + s + #0)
    end else begin
      make_tree(before + copy(s, 1, k), i, at, e);
      add('40000 ' + copy(s, 1, k - 1) + #0)
    end;
    for k := 0 to 19 do begin put(a, at, e[k]); inc(at) end
  end;
  store_room('tree', a, from, at - from, d)
end;

{ ---- what was changed ---- }
var changes, different: integer;
procedure against_head(const name: string; const d: digest);    { mark 1: it is in the last commit, too;  2: with something else in it }
var i: integer;
begin
  i := find(name);
  if i < 0 then begin inc(changes); if different > 0 then line('  deleted:   ' + name) end
  else if same_sum(i, d) then set_mark(i, 1)
  else set_mark(i, 2)
end;
procedure compare_head(show: boolean);
var i: integer; s: string;
begin
  changes := 0;
  different := ord(show);
  for i := 0 to n - 1 do set_mark(i, 0);
  if has_head then if load_commit(head) then walk(tree, '', against_head);
  for i := 0 to n - 1 do if mark(i) <> 1 then begin
    inc(changes);
    entry_name(i, s);
    if show then if mark(i) = 0 then line('  new file:  ' + s) else line('  changed:   ' + s)
  end
end;
function state(i: integer): byte;               { of the file itself: 0 as in the index, 1 changed, 2 gone }
var s: string; d: digest;
begin
  entry_name(i, s);
  s := root + s;
  state := 2;
  if not exists(s) then exit;
  state := 1;
  if lengthof(s) <> entry_size(i) then exit;
  if store_file(s, d, false) then if same_sum(i, d) then state := 0
end;

{ ---- .gitignore: names, *.ext, folder/ ---- }
var ignored: array[1..16] of string[24]; ignored_n: integer;
procedure read_ignored;
var f: text; s: string;
begin
  ignored_n := 0;
  if not exists(root + '.gitignore') then exit;
  assign(f, root + '.gitignore');
  reset(f);
  while not eof(f) and (ignored_n < 16) do begin
    readln(f, s);
    while (s <> '') and ((s[length(s)] <= ' ') or (s[length(s)] = '/')) do dec(s[0]);
    if copy(s, 1, 1) = '/' then delete(s, 1, 1);
    if (s <> '') and (s[1] <> '#') then begin inc(ignored_n); ignored[ignored_n] := s end
  end;
  close(f)
end;
function fits(const s, p: string; i, k: integer): boolean;      { from i and from k on;  * stands for any letters, ? for one }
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
function is_ignored(const s: string): boolean;
var i: integer;
begin
  is_ignored := true;
  if s = '.git' then exit;
  for i := 1 to ignored_n do if fits(s, ignored[i], 1, 1) then exit;
  is_ignored := false
end;
{ everything in a folder that is not ignored.  A folder can only be read at one go, so its names are put aside first, from at on }
type finder = procedure(const name: string; folder: boolean);
var list_end: word;                             { behind the names that are put aside }
procedure look_through(const folder: string; at: word; deep: boolean; tell: finder);
var s: string; is_folder: boolean; to_, k: word; i: integer;
begin
  to_ := at;
  if not openfolder(root + folder) then exit;
  while nextfile(s, is_folder) do
    if not is_ignored(s) then begin
      if to_ > 65000 then begin fail('too many names in a folder'); exit end;
      put(b, to_, ord(is_folder));
      for i := 0 to length(s) do put(b, to_ + 1 + i, ord(s[i]));
      to_ := to_ + 2 + length(s)
    end;
  k := at;
  while k <> to_ do begin
    is_folder := get(b, k) = 1;
    for i := 0 to get(b, k + 1) do s[i] := chr(get(b, k + 1 + i));
    k := k + 2 + length(s);
    list_end := to_;
    if is_folder and (deep or under(folder + s)) then look_through(folder + s + '/', to_, deep, tell)
    else tell(folder + s, is_folder);
    if trouble <> '' then exit
  end
end;

{ ---- the commands ---- }
function inside(const s: string): string;       { a name that was typed, from the root on;  '': all }
var t: string;
begin
  t := fullname(s) + '/';
  if copy(t, 1, length(root)) <> root then fail(s + ' is not in here');
  t := copy(t, length(root) + 1, 255);
  if t <> '' then dec(t[0]);
  inside := t
end;
procedure add_one(const s: string; folder: boolean);
var d: digest; i: integer; size: longint;
begin
  if folder then exit;
  i := find(s);
  size := lengthof(root + s);
  if i >= 0 then if size = entry_size(i) then begin
    if not store_file(root + s, d, false) then exit;
    if same_sum(i, d) then exit
  end;
  if store_file(root + s, d, true) then set_entry(s, d, size, 0)
end;
procedure add;
var i, k: integer; s, t: string;
begin
  read_index;
  read_ignored;
  if args_n < 2 then fail('git add which file?  (git add . for all)');
  for i := 2 to args_n do if trouble = '' then begin
    s := inside(args[i]);
    if trouble <> '' then exit;
    if s = '' then look_through('', list, true, add_one)
    else if isfolder(root + s) then look_through(s + '/', list, true, add_one)
    else if exists(root + s) then add_one(s, false)
    else if (find(s) < 0) and not under(s) then fail(args[i] + ' is not there');
    for k := n - 1 downto 0 do begin            { what is gone }
      entry_name(k, t);
      if (s = '') or (t = s) or (copy(t, 1, length(s) + 1) = s + '/') then if not exists(root + t) then remove(k)
    end
  end;
  if trouble = '' then write_index
end;
procedure rm;
var i, k: integer; s: string; f: file; keep: boolean;
begin
  read_index;
  keep := false;
  for i := 2 to args_n do
    if args[i] = '--cached' then keep := true
    else begin
      s := inside(args[i]);
      k := find(s);
      if k < 0 then begin fail(args[i] + ' is not one of Git''s files'); exit end;
      remove(k);
      if not keep and exists(root + s) then begin assign(f, root + s); erase(f) end
    end;
  write_index
end;
var any_file: boolean;
procedure count_it(const s: string; folder: boolean);
begin if not folder then any_file := true end;
procedure not_known(const s: string; folder: boolean);
begin
  if find(s) >= 0 then exit;
  if folder then begin                          { an empty one is nothing to Git }
    any_file := false;
    look_through(s + '/', list_end, true, count_it);
    if not any_file then exit
  end;
  if changes = 0 then line('Not known to Git (git add takes them in):');
  inc(changes);
  if folder then line('  ' + s + '/') else line('  ' + s)
end;
procedure show_status;
var i, any: integer; s: string; what: byte;
begin
  if branch <> '' then line('On branch ' + branch) else line('HEAD is at ' + copy(hex(head), 1, 7));
  read_index;
  read_ignored;
  compare_head(false);
  any := changes;
  if changes > 0 then begin line('For the next commit:'); compare_head(true) end;
  changes := 0;
  for i := 0 to n - 1 do begin
    what := state(i);
    if what <> 0 then begin
      if changes = 0 then line('Changed since then, or not added:');
      inc(changes);
      entry_name(i, s);
      if what = 1 then line('  changed:   ' + s) else line('  deleted:   ' + s)
    end
  end;
  any := any + changes;
  changes := 0;
  look_through('', list, false, not_known);
  if any + changes = 0 then line('Nothing was changed.')
end;

function seconds: longint;                      { since 1970, for the clock as it stands }
var y, m, d, h, i, s, k: integer; days: longint;
const before: array[1..12] of integer = (0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334);
begin
  now(y, m, d, h, i, s);
  if (m < 1) or (m > 12) then m := 1;
  days := longint(y - 1970) * 365 + (y - 1969) div 4 + before[m] + d - 1;
  if (m > 2) and (y mod 4 = 0) then days := days + 1;
  seconds := days * 86400 + longint(h) * 3600 + longint(i) * 60 + s
end;
function zone: string;                          { [k2] zone = +0200: what the clock shows }
var s: string;
begin
  s := setting('k2', 'zone');
  if length(s) <> 5 then s := '+0000';
  zone := s
end;
function zone_seconds(const z: string): longint;
var r: longint;
begin
  r := (longint(ord(z[2]) - 48) * 10 + ord(z[3]) - 48) * 3600 + longint((ord(z[4]) - 48) * 10 + ord(z[5]) - 48) * 60;
  if z[1] = '-' then zone_seconds := -r else zone_seconds := r
end;
procedure commit;
var i: integer; at: word; d, top: digest; who, message, when: string;
  procedure add(const t: string);
  var k: integer;
  begin for k := 1 to length(t) do begin put(a, at, ord(t[k])); inc(at) end; put(a, at, 10); inc(at) end;
begin
  message := '';
  i := 2;
  while i <= args_n do begin
    if (args[i] = '-m') and (i < args_n) then begin if message <> '' then message := message + #10#10; message := message + args[i + 1]; inc(i) end
    else if args[i] = '-a' then begin end
    else begin fail('git commit -m "what was done"'); exit end;
    inc(i)
  end;
  who := setting('user', 'name');
  if (who = '') or (setting('user', 'email') = '') then begin fail('who are you?  git config user.name "..."  and  git config user.email ...'); exit end;
  read_index;
  if args[2] = '-a' then
    for i := n - 1 downto 0 do case state(i) of
      1: begin entry_name(i, when); add_one(when, false) end;
      2: remove(i)
    end;
  compare_head(false);
  if trouble <> '' then exit;
  if changes = 0 then begin fail('nothing was added, so there is nothing to commit'); exit end;
  if message = '' then begin write('What was done?  '); readln(message) end;
  if message = '' then begin fail('without a word of it there is no commit'); exit end;
  i := 0;
  make_tree('', i, 0, top);
  str(seconds - zone_seconds(zone), when);
  when := who + ' <' + setting('user', 'email') + '> ' + when + ' ' + zone;
  at := 0;
  add('tree ' + hex(top));
  if has_head then add('parent ' + hex(head));
  add('author ' + when);
  add('committer ' + when);
  add('');
  add(message);
  store_room('commit', a, 0, at, d);
  if trouble <> '' then exit;
  write_index;
  if branch = '' then one_line(gitfolder + 'HEAD', hex(d)) else one_line(gitfolder + 'refs/heads/' + branch, hex(d));
  i := pos(#10, message);
  if i > 0 then message := copy(message, 1, i - 1);
  line('[' + branch + ' ' + copy(hex(d), 1, 7) + '] ' + message)
end;

procedure date_of(const author: string);        { Name <mail> 1798798496 +0200 }
const days_in: array[1..12] of byte = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31);
var i, y, m, code: integer; t, day: longint; z: string;
begin
  i := pos('> ', author);
  line('Author: ' + copy(author, 1, i));
  z := copy(author, i + 2, 40);
  i := pos(' ', z);
  val(copy(z, 1, i - 1), t, code);
  z := copy(z, i + 1, 5);
  t := t + zone_seconds(z);
  day := t div 86400;
  t := t - day * 86400;
  y := 1970;
  while day >= 365 + ord(y mod 4 = 0) do begin day := day - 365 - ord(y mod 4 = 0); inc(y) end;
  m := 1;
  while day >= days_in[m] + ord((m = 2) and (y mod 4 = 0)) do begin day := day - days_in[m] - ord((m = 2) and (y mod 4 = 0)); inc(m) end;
  line('Date:   ' + number(y) + '-' + two(m) + '-' + two(integer(day) + 1) + ' ' + two(integer(t div 3600)) + ':' + two(integer(t div 60 mod 60)) + ' ' + z)
end;
procedure log;
var d: digest; most_, code: integer; at: word; s: string; short: boolean; i: integer;
begin
  most_ := 32767;
  short := false;
  s := 'HEAD';
  for i := 2 to args_n do
    if args[i] = '--oneline' then short := true
    else if args[i][1] = '-' then val(copy(args[i], 2, 5), most_, code)
    else s := args[i];
  if not revision(s, d) then exit;
  while most_ > 0 do begin
    if not load_commit(d) then exit;
    at := message_at;
    if short then begin if object_line(at, s) then line(copy(hex(d), 1, 7) + ' ' + s) end
    else begin
      line('commit ' + hex(d));
      date_of(author);
      line('');
      while object_line(at, s) do line('    ' + s);
      line('')
    end;
    if not has_parent then exit;
    d := parent;
    dec(most_)
  end
end;

procedure write_out(const name: string; const d: digest);       { the file, as it is in this blob }
var i: word; k: integer; f: stream; s: string;
begin
  if not load(d) then exit;
  for k := 1 to length(name) do if name[k] = '/' then begin
    s := root + copy(name, 1, k - 1);
    if not isfolder(s) then if not mkdir(s) then begin fail('no folder ' + s); exit end
  end;
  if not openwrite(f, root + name, false) then begin fail(name + ' could not be written'); exit end;
  i := 0;
  while i <> size do begin putbyte(f, get(a, i)); inc(i) end;
  if not shut(f) then fail('not all of ' + name + ' could be written')
end;
procedure of_target(const name: string; const d: digest);       { mark 3: it belongs there }
var i: integer;
begin
  i := find(name);
  if i >= 0 then if same_sum(i, d) then begin set_mark(i, 3); exit end;
  write_out(name, d);
  if trouble = '' then set_entry(name, d, size, 3)
end;
procedure go_to(const d: digest);
var i: integer; s: string; f: file;
begin
  if not load_commit(d) then exit;
  for i := 0 to n - 1 do set_mark(i, 0);
  walk(tree, '', of_target);
  if trouble <> '' then exit;
  for i := n - 1 downto 0 do if mark(i) <> 3 then begin
    entry_name(i, s);
    if exists(root + s) then begin assign(f, root + s); erase(f) end;
    while pos('/', s) <> 0 do begin             { and folders that are empty now }
      while s[length(s)] <> '/' do dec(s[0]);
      dec(s[0]);
      if not rmdir(root + s) then break
    end;
    remove(i)
  end;
  write_index
end;
procedure new_branch(const name: string; const d: digest);
var k: integer; s: string; old: digest;
begin
  if branch_sum(name, old) then begin fail('there is a branch ' + name + ' already'); exit end;
  for k := 1 to length(name) do if name[k] = '/' then begin s := gitfolder + 'refs/heads/' + copy(name, 1, k - 1); if not isfolder(s) then if not mkdir(s) then fail('no folder') end;
  one_line(gitfolder + 'refs/heads/' + name, hex(d))
end;
procedure switch;
var d: digest; name: string; i: integer; is_branch, fresh: boolean;
begin
  fresh := (args[2] = '-c') or (args[2] = '-b');
  name := args[2 + ord(fresh)];
  if args_n < 2 + ord(fresh) then begin fail('git switch where?'); exit end;
  if fresh then begin
    if has_head then new_branch(name, head);
    if trouble <> '' then exit;
    one_line(gitfolder + 'HEAD', 'ref: refs/heads/' + name);
    line('Now on the new branch ' + name);
    exit
  end;
  is_branch := branch_sum(name, d);
  if not is_branch then if not revision(name, d) then exit;
  read_index;
  compare_head(false);
  for i := 0 to n - 1 do if state(i) <> 0 then inc(changes);
  if changes > 0 then begin fail('something was changed and is in no commit yet: git status.  (Commit it, or git restore)'); exit end;
  go_to(d);
  if trouble <> '' then exit;
  if is_branch then begin one_line(gitfolder + 'HEAD', 'ref: refs/heads/' + name); line('Now on branch ' + name) end
  else begin one_line(gitfolder + 'HEAD', hex(d)); line('Now at ' + copy(hex(d), 1, 7) + ', on no branch') end
end;
procedure restore;
var i, k: integer; s, t: string; d: digest; any: boolean;
begin
  read_index;
  if args_n < 2 then fail('git restore which file?');
  for i := 2 to args_n do begin
    s := inside(args[i]);
    any := false;
    for k := 0 to n - 1 do if trouble = '' then begin
      entry_name(k, t);
      if (s = '') or (t = s) or (copy(t, 1, length(s) + 1) = s + '/') then begin
        any := true;
        entry_sum(k, d);
        if state(k) <> 0 then write_out(t, d)
      end
    end;
    if not any then fail(args[i] + ' is not one of Git''s files')
  end
end;
procedure branches(const folder: string);
var s: string; is_folder: boolean; names: array[1..20] of string[40]; kinds: array[1..20] of boolean; i, k, m: integer;
begin
  i := 0;
  if openfolder(gitfolder + 'refs/heads/' + folder) then
    while nextfile(s, is_folder) do if i < 20 then begin inc(i); names[i] := s; kinds[i] := is_folder end;
  for k := 2 to i do begin                      { in order }
    m := k;
    while m > 1 do begin
      if names[m - 1] <= names[m] then break;
      s := names[m]; names[m] := names[m - 1]; names[m - 1] := s;
      is_folder := kinds[m]; kinds[m] := kinds[m - 1]; kinds[m - 1] := is_folder;
      dec(m)
    end
  end;
  for k := 1 to i do
    if kinds[k] then branches(folder + names[k] + '/')
    else if folder + names[k] = branch then line('* ' + folder + names[k]) else line('  ' + folder + names[k])
end;
procedure packed_branches;                      { those that the Git of another computer has put into one file }
var f: text; s: string;
begin
  if not exists(gitfolder + 'packed-refs') then exit;
  assign(f, gitfolder + 'packed-refs');
  reset(f);
  while not eof(f) do begin
    readln(f, s);
    if copy(s, 42, 11) = 'refs/heads/' then begin
      delete(s, 1, 52);
      if not exists(gitfolder + 'refs/heads/' + s) then if s = branch then line('* ' + s) else line('  ' + s)
    end
  end;
  close(f)
end;
procedure branch_command;
var f: file;
begin
  if args_n < 2 then begin branches(''); packed_branches; exit end;
  if (args[2] = '-d') or (args[2] = '-D') then begin
    if args[3] = branch then begin fail('you are on it'); exit end;
    if not exists(gitfolder + 'refs/heads/' + args[3]) then begin fail('there is no branch ' + args[3]); exit end;
    assign(f, gitfolder + 'refs/heads/' + args[3]);
    erase(f);
    exit
  end;
  if has_head then new_branch(args[2], head) else fail('there is no commit yet')
end;
procedure diff;
var i, k: integer; s, want: string; d: digest;
begin
  read_index;
  want := '';
  if args_n >= 2 then want := inside(args[2]);
  for i := 0 to n - 1 do if trouble = '' then begin
    entry_name(i, s);
    if (want = '') or (s = want) or (copy(s, 1, length(want) + 1) = want + '/') then
      if state(i) <> 0 then begin
        entry_sum(i, d);
        line('diff --git a/' + s + ' b/' + s);
        if load(d) then begin
          if exists(root + s) then begin line('--- a/' + s); line('+++ b/' + s) end
          else begin line('deleted file mode 100644'); line('--- a/' + s); line('+++ /dev/null') end;
          differences(size, root + s)
        end
      end
  end
end;
procedure show_tree;
var at: word; s: string; c: byte; k: integer; d: digest;
begin
  at := 0;
  while at < size do begin
    s := '';
    repeat c := get(a, at); inc(at); if c <> 0 then s := s + chr(c) until c = 0;
    for k := 0 to 19 do begin d[k] := get(a, at); inc(at) end;
    k := pos(' ', s);
    line(copy(s, 1, k) + hex(d) + '  ' + copy(s, k + 1, 255))
  end
end;
var listing: digest; wanted: string;
procedure one_wanted(const name: string; const d: digest);
begin if name = wanted then listing := d end;
procedure show;
var d: digest; at: word; s: string; i: integer;
begin
  if args_n < 2 then begin fail('git show HEAD:FILE'); exit end;
  s := args[args_n];
  i := pos(':', s);
  if i > 0 then begin                           { HEAD:main.pas }
    wanted := copy(s, i + 1, 255);
    if not revision(copy(s, 1, i - 1), d) then exit;
    for i := 0 to 19 do listing[i] := 0;
    if load_commit(d) then walk(tree, '', one_wanted);
    d := listing
  end else if not revision(s, d) then exit;
  if not load(d) then exit;
  if args[2] = '-t' then begin line(kind); exit end;
  if kind = 'tree' then show_tree
  else begin at := 0; while object_line(at, s) do line(s) end
end;
procedure files;
var i: integer; s: string;
begin
  read_index;
  for i := 0 to n - 1 do begin entry_name(i, s); line(s) end
end;
procedure config;
var i: integer; f, g: text; part, name, s: string; here, done: boolean;
begin
  i := pos('.', args[2]);
  if i = 0 then begin fail('git config user.name "..."'); exit end;
  part := copy(args[2], 1, i - 1);
  name := copy(args[2], i + 1, 80);
  if args_n < 3 then begin line(setting(part, name)); exit end;
  assign(g, gitfolder + 'config.new');
  rewrite(g);
  done := false;
  here := false;
  if exists(gitfolder + 'config') then begin
    assign(f, gitfolder + 'config');
    reset(f);
    while not eof(f) do begin
      readln(f, s);
      if copy(s, 1, 1) = '[' then begin
        if here and not done then begin writeln(g, #9, name, ' = ', args[3]); done := true end;
        here := copy(s, 1, length(part) + 2) = '[' + part + ']'
      end;
      i := pos(name, s);
      if here and (i > 0) and (i < 4) and (pos('=', s) > 0) then begin s := #9 + name + ' = ' + args[3]; done := true end;
      writeln(g, s)
    end;
    close(f);
    erase(f)
  end;
  if not done then begin if not here then writeln(g, '[', part, ']'); writeln(g, #9, name, ' = ', args[3]) end;
  close(g);
  rename(g, gitfolder + 'config')
end;
procedure init;
var s: string;
begin
  s := getdir;
  if s = '/' then s := '';
  gitfolder := s + '/.git/';
  if isfolder(s + '/.git') then begin fail('it is one of Git''s folders already'); exit end;
  if not (mkdir(s + '/.git') and mkdir(gitfolder + 'objects') and mkdir(gitfolder + 'refs') and mkdir(gitfolder + 'refs/heads') and mkdir(gitfolder + 'refs/tags')) then begin
    fail('no folder can be made here');
    exit
  end;
  one_line(gitfolder + 'HEAD', 'ref: refs/heads/main');
  one_line(gitfolder + 'config', '[core]'#10#9'repositoryformatversion = 0'#10#9'filemode = false'#10#9'bare = false'#10#9'logallrefupdates = false');
  line('This folder is one of Git''s now.  The branch is main.')
end;
procedure help;
begin
  line('git init                      this folder gets a history');
  line('git config user.name "..."    who you are; also user.email, and k2.zone +0200');
  line('git status                    what was changed');
  line('git add FILES                 they belong to the next commit;  . is everything');
  line('git commit -m "..."           keeps them as they are now;  -a: all that Git knows');
  line('git log [--oneline] [-5]      what was kept');
  line('git diff [FILE]               line by line, since it was added');
  line('git restore FILES             as they were when they were added');
  line('git switch BRANCH             -c: a new one;  git branch lists them, -d forgets one');
  line('git show HEAD:FILE            as it was;  HEAD~2 is two before, 3f2a91 is a sum');
  line('git rm FILES, git ls-files')
end;

procedure git_command;
var c: string;
begin
  trouble := '';
  c := args[1];
  if args_n = 0 then c := 'help';
  if not fromcard then fail('Git needs memory that the Editor has: start the shell from the card')
  else if c = 'help' then help
  else if c = 'init' then init
  else if find_root then begin
    if c = 'add' then add
    else if c = 'rm' then rm
    else if c = 'status' then show_status
    else if c = 'commit' then commit
    else if c = 'log' then log
    else if c = 'diff' then diff
    else if (c = 'switch') or (c = 'checkout') then switch
    else if c = 'restore' then restore
    else if c = 'branch' then branch_command
    else if (c = 'show') or (c = 'cat-file') then show
    else if c = 'ls-files' then files
    else if c = 'config' then config
    else fail('git ' + c + ' is not known here: git help')
  end;
  if trouble <> '' then complain('git: ' + trouble)
end;
end.
