{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$5BFF} {$STACK $5C00,$7FFF}
{$B-,R-} {$DEFINE COMMAND}
program Mv;
{ mv from to, mv from... folder: another name or another place }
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
var i: integer; to_, t, from: string; f: word; gone: boolean;
begin
  to_ := arg(arg_count);
  if arg_count < 2 then complain('from what to what?')
  else if (arg_count > 2) and not is_folder(to_) then complain(to_ + ' is no folder')
  else for i := 1 to arg_count - 1 do begin
    from := arg(i);
    if is_folder(to_) then t := into(to_, last_part(from)) else t := to_;
    if not rename(from, t) then
      if (errno = 17) and not is_folder(t) and not is_folder(from) then begin   { what is there goes, but only when the new one can take its place }
        f := open(from);                        { as long as it is open the kernel does not let it go: so a file cannot be moved onto itself and be lost }
        gone := unlink(t);
        if not gone then if errno = 26 then complain(from + ' is that itself, or somebody has it open') else fails(t);
        close(lo(f));
        if gone then if not rename(from, t) then fails(from)
      end else fails(from)
  end;
  finish(outcome)
end.
