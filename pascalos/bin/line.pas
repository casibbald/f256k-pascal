{$BARE}
{$CODE $2000,$5FFF} {$DATA $6000,$8FFF} {$STACK $9000,$9FFF}
{$B-,R-} {$DEFINE COMMAND}
program Line;
{ Asks for a line, and lets it be corrected: arrows, earlier lines, TAB for the rest of a name.  The shell starts it and talks with it through two pipes.  From 3 comes what
  to say in front, a text with its length;  to 4 goes one letter, l: a line, h: RUN/STOP, e: CONTROL D, and then the line in the same way }
uses Os, Tool;
const most = 24; widest = 240;
var
  old: array[1..most] of string[widest];        { the newest one is the first }
  old_n, which, at, shown: integer;             { at: so many letters stand before the cursor;  shown: so many there are on the screen }
  s, ask: string;
  c: char;
  tabs: integer;
  e: entry;

procedure back(n: integer);
begin while n > 0 do begin say_char(#8); dec(n) end end;
procedure rest;                                 { what stands from the cursor on, and the cursor goes back }
var i, n: integer;
begin
  for i := at + 1 to length(s) do say_char(s[i]);
  n := shown - length(s);
  for i := 1 to n do say_char(' ');
  if n < 0 then n := 0;
  back(length(s) - at + n);
  shown := length(s)
end;
procedure another(const t: string);
begin
  back(at);
  s := t;
  at := 0;
  rest;
  while at < length(s) do begin inc(at); say_char(s[at]) end
end;
procedure put(const t: string);                 { at the cursor }
var i: integer;
begin
  if length(s) + length(t) > widest then exit;
  insert(t, s, at + 1);
  say(t);
  at := at + length(t);
  rest
end;
procedure name_wanted;                          { TAB }
var from, i, n: integer; folder, part, one, first: string[128]; f: word; a_command, a_folder: boolean;
begin
  from := at;
  while (from > 0) and not (s[from] in [' ', '>', '<', '|', ';', '&', '=', '(']) do dec(from);
  part := copy(s, from + 1, at - from);
  i := from;
  while (i > 0) and (s[i] = ' ') do dec(i);
  a_command := (pos('/', part) = 0) and ((i = 0) or (s[i] in ['|', ';', '&', '(']));
  i := length(part);
  while (i > 0) and (part[i] <> '/') do dec(i);
  folder := copy(part, 1, i);
  delete(part, 1, i);
  if folder = '' then folder := '.';
  if a_command then folder := '/bin';
  for i := 1 to 1 + ord(tabs > 1) do begin      { the second TAB shows which there are }
    f := open(folder);
    if f = $FFFF then exit;
    n := 0;
    while next_entry(lo(f), e) do begin
      one := name_of(e);
      if (copy(one, 1, length(part)) = part) and ((one[1] <> '.') or (part <> '')) then begin
        inc(n);
        if n = 1 then begin first := one; a_folder := e.attributes and 16 <> 0 end
        else while copy(one, 1, length(first)) <> first do dec(first[0]);
        if i = 2 then begin if n = 1 then say_char(#10); say(one); say('  ') end
      end
    end;
    close(lo(f));
    if (n = 0) or (length(first) > length(part)) then break
  end;
  if n = 0 then exit;
  if length(first) > length(part) then begin put(copy(first, length(part) + 1, 255)); tabs := 0 end
  else if (n > 1) and (tabs > 1) then begin say_char(#10); say(ask); shown := 0; i := at; at := 0; rest; while at < i do begin inc(at); say_char(s[at]) end; exit end;
  if n = 1 then if a_folder and not a_command then put('/') else put(' ')
end;
procedure remember;
var i: integer;
begin
  if s = '' then exit;
  if old_n > 0 then if old[1] = s then exit;
  if old_n < most then inc(old_n);
  for i := old_n downto 2 do old[i] := old[i - 1];
  old[1] := s
end;
procedure caught; interrupt; begin end;
procedure edit;                                 { c is how it ended }
begin
  say(ask);
  s := ''; at := 0; shown := 0; which := 0; tabs := 0;
  repeat
    flush;
    if read(0, @c, 1) <> 1 then begin c := 'h'; break end;
    if c = #9 then inc(tabs) else tabs := 0;
    case c of
      #13: begin while at < length(s) do begin inc(at); say_char(s[at]) end; c := 'l'; break end;
      #4: if s = '' then begin c := 'e'; break end;
      #8, #127: if at > 0 then begin delete(s, at, 1); dec(at); back(1); rest end;
      #2: if at > 0 then begin dec(at); back(1) end;
      #6: if at < length(s) then begin inc(at); say_char(s[at]) end;
      #1: begin back(at); at := 0 end;
      #5: while at < length(s) do begin inc(at); say_char(s[at]) end;
      #16: if which < old_n then begin inc(which); another(old[which]) end;
      #14: if which > 0 then begin dec(which); if which = 0 then another('') else another(old[which]) end;
      #21: another('');
      #12: begin say_char(#12); say(ask); which := at; at := 0; shown := 0; rest; while at < which do begin inc(at); say_char(s[at]) end; which := 0 end;
      #9: name_wanted
    else if (c >= ' ') and (c < #127) then put(c)
    end
  until false;
  say_char(#10);
  flush
end;
var n: word;
begin
  old_n := 0;
  if signal(s_int, word(@caught)) = 0 then;
  while read(3, @ask, 1) = 1 do begin
    if length(ask) > 0 then n := read(3, @ask[1], length(ask));
    edit;
    if c = 'l' then remember else s := '';
    to_front(getppid);
    n := write(4, @c, 1);
    n := write(4, @s, length(s) + 1)
  end
end.
