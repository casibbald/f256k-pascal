{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$5BFF} {$STACK $5C00,$7FFF}
{$B-,R-} {$DEFINE COMMAND}
program Cp;
{ cp from to, cp from... folder;  -r: whole folders }
uses Os, Tool;
function last_part(s: string): string;
begin
  if length(s) > 1 then if s[length(s)] = '/' then dec(s[0]);
  while pos('/', s) > 0 do delete(s, 1, pos('/', s));
  last_part := s
end;
function is_folder(const s: string): boolean;
var e: entry;
begin is_folder := false; if stat(s, e) then is_folder := e.attributes and 16 <> 0 end;
function into(const where, name: string): string;
begin if where[length(where)] = '/' then into := where + name else into := where + '/' + name end;
var block: array[0..4095] of byte;
function copied(const from, to_: string): boolean;
var f, g, n: word; ok: boolean;
begin
  copied := false;
  f := open(from);
  if f = $FFFF then begin fails(from); exit end;
  g := create(to_);
  if g = $FFFF then begin if errno = 26 then complain(from + ' is that itself, or somebody has it open') else fails(to_); close(lo(f)); exit end;
  ok := true;
  repeat
    n := read(lo(f), @block, 4096);
    if n = $FFFF then begin fails(from); ok := false; n := 0 end;
    if n > 0 then if write(lo(g), @block, n) <> n then begin fails(to_); ok := false; n := 0 end
  until n = 0;
  close(lo(f));
  close(lo(g));
  if not ok then if unlink(to_) then;
  copied := ok
end;
procedure tree(const from, to_: string); forward;
procedure one(const from, to_: string; deep: boolean);
begin
  if not is_folder(from) then begin if copied(from, to_) then end
  else if not deep then complain(from + ' is a folder: cp -r copies it with all that is in it')
  else tree(from, to_)
end;
procedure tree(const from, to_: string);
var f: word; e: entry; i, n: integer; s: string[120];
begin
  if not is_folder(to_) then if not mkdir(to_) then begin fails(to_); exit end;
  n := 0;
  repeat                                        { the n-th one: nothing stays open meanwhile, for only eight files can be }
    f := open(from);
    if f = $FFFF then begin fails(from); exit end;
    i := -1;
    while i < n do if next_entry(lo(f), e) then inc(i) else break;
    close(lo(f));
    if i = n then begin s := name_of(e); if (s <> '.') and (s <> '..') then one(into(from, s), into(to_, s), true) end;
    inc(n)
  until i < n - 1
end;
var i, k: integer; deep: boolean; to_: string;
begin
  deep := arg(1) = '-r';
  k := 1 + ord(deep);
  to_ := arg(arg_count);
  if arg_count < k + 1 then complain('from what to what?')
  else if (arg_count > k + 1) and not is_folder(to_) then complain(to_ + ' is no folder')
  else for i := k to arg_count - 1 do
    if is_folder(to_) then one(arg(i), into(to_, last_part(arg(i))), deep) else one(arg(i), to_, deep);
  finish(outcome)
end.
