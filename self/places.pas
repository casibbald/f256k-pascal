program Places;
{ When the run-time was changed, its pieces lie elsewhere, and the compiler's units have to know:  this reads run.h, which the assembler wrote, and puts the new numbers
  into the files that stand in units.lst, wherever a line says  RT_SOMETHING = $1234; }
{$B-,R-}
const
  most = 400;
type
  name = string[15];
var
  names: array[1..most] of name;
  places: array[1..most] of string[4];
  n, changed: integer;

procedure read_places;
var f: text; l: string; i: integer;
begin
  assign(f, 'run.h');
  reset(f);
  while not eof(f) do begin
    readln(f, l);
    if copy(l, 1, 11) <> '#define RT_' then continue;
    delete(l, 1, 11);
    i := pos(' ', l);
    inc(n);
    names[n] := copy(l, 1, i - 1);
    places[n] := copy(l, i + 3, 4)
  end;
  close(f)
end;
function place_of(const s: name): integer;
var i: integer;
begin
  place_of := 0;
  for i := 1 to n do if names[i] = s then exit(i)
end;
{ the numbers stand there without zeros in front }
function plain(const s: string): string;
var i: integer;
begin
  i := 1;
  while (i < length(s)) and (s[i] = '0') do inc(i);
  plain := copy(s, i, 4)
end;
procedure one_file(const which: string);
var f, g: text; l, old: string; i, k, before: integer;
begin
  before := changed;
  assign(f, which);
  reset(f);
  assign(g, which + '.new');
  rewrite(g);
  while not eof(f) do begin
    readln(f, l);
    if copy(l, 1, 5) = '  RT_' then begin
      i := pos(' = $', l);
      if i <> 0 then begin
        k := place_of(copy(l, 6, i - 6));
        if k = 0 then writeln(which, ': nobody has RT_', copy(l, 6, i - 6))
        else begin
          old := l;
          l := copy(l, 1, i + 3) + plain(places[k]) + ';';
          if l <> old then inc(changed)
        end
      end
    end;
    writeln(g, l)
  end;
  close(f);
  close(g);
  if changed = before then erase(g)
  else begin erase(f); rename(g, which) end
end;

var list: text; l: string;
begin
  read_places;
  assign(list, 'units.lst');
  reset(list);
  while not eof(list) do begin
    readln(list, l);
    if l <> '' then begin write(l, ' '); one_file(l) end
  end;
  close(list);
  writeln;
  writeln(changed, ' places are new')
end.
