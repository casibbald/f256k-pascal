program PSh;
{ A shell for the K2, in its own Pascal: commands for the card, a language for scripts much like that of ksh, and Git.  Start it from the card.  docs/SHELL.md }
{$B-,R-}
uses Folders, Streams, Sha1, Rooms, Objects, Index, Output, Differ, Git, Commands, Scripts;
const most_old = 12;
var
  old: array[1..most_old] of string[100];       { what was typed before }
  old_n: integer;
  s: string;
  first: boolean;

procedure history;
var i: integer;
begin for i := 1 to old_n do writeln(old[i]) end;
{ a line, with the arrows for earlier ones and TAB for the name of a file }
function typed(const ask: string): string;
var s, t, w: string; ch: char; at, i, k, from: integer;
  procedure shown(const new_: string);
  var i, was: integer;
  begin
    was := length(s);
    for i := 1 to at - 1 do write(#8);
    s := copy(new_, 1, 75 - length(ask));
    write(s);
    for i := length(s) + 1 to was do write(' ');
    for i := length(s) + 1 to was do write(#8);
    at := length(s) + 1
  end;
begin
  write(ask);
  s := '';
  at := 1;
  k := old_n + 1;
  repeat
    read(kbd, ch);
    case ch of
      #8, #127: if s <> '' then begin dec(s[0]); dec(at); write(#8, ' ', #8) end;
      #16: if k > 1 then begin dec(k); shown(old[k]) end;
      #14: if k <= old_n then begin inc(k); if k > old_n then shown('') else shown(old[k]) end;
      #9: begin
        from := length(s);
        while (from > 0) and (s[from] <> ' ') and (s[from] <> '>') and (s[from] <> '<') do dec(from);
        w := copy(s, from + 1, 255);
        find_names(w + '*');
        if names_n > 0 then begin
          name_at(0, t);
          for i := 1 to names_n - 1 do begin name_at(i, w); while copy(w, 1, length(t)) <> t do dec(t[0]) end;
          if names_n = 1 then if isfolder(t) then t := t + '/' else t := t + ' ';
          shown(copy(s, 1, from) + t)
        end
      end
    else
      if (ch >= ' ') and (at + length(ask) < 77) then begin s := s + ch; inc(at); write(ch) end
    end
  until ch = #13;
  writeln;
  typed := s
end;
procedure remember(const s: string);
var i: integer;
begin
  if s = '' then exit;
  if old_n > 0 then if old[old_n] = s then exit;
  if old_n = most_old then begin for i := 2 to most_old do old[i - 1] := old[i]; dec(old_n) end;
  inc(old_n);
  old[old_n] := s
end;

begin
  old_n := 0;
  if not fromcard then begin writeln('Make this a program first, and start it from the card: it needs memory that the Editor has.'); halt end;
  writeln('psh, a shell for the K2.  help says what there is, exit ends it.');
  args_n := 0;
  args[0] := 'psh';
  run_script('/profile.sh');
  while not the_end do begin
    new_text;
    first := true;
    repeat
      if first then s := typed(getdir + ' $ ') else s := typed('> ');
      first := false;
      remember(s);
      more_text(s)
    until enough('');
    if s = 'history' then history else carry_out
  end
end.
