unit Rare;
{ rare.c: what is not needed at every word, from scan.c, names.c and expr.c.  Others call it without the _ at the
  end: rare.h. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Names;

procedure unit_file(s: psym);
procedure from_unit;
procedure new_text;
function scan_away(p: pscan_place; unit_: psym): byte;
procedure scan_back(p: pscan_place);

implementation

const
  T_ID = 1;
  UNITS = 254;
  pas: array[0..3] of byte = (46, 112, 97, 115);


{ include_name: Math.Vector is in math/vector.pas }
procedure unit_file(s: psym);
var
  i, n, c: byte;
begin
  n := s^.len;
  if n > 60 then n := 60;
  i := 0;
  while i <> n do begin
    c := s^.name[i];
    if c = ord('.') then c := ord('/');
    if (c >= ord('A')) and (c <= ord('Z')) then c := c + 32;
    include_name[lo(i + 1)] := c;
    inc(i);
  end;
  i := 0;
  while i <> 4 do begin
    inc(n);
    include_name[n] := pas[i];
    inc(i);
  end;
  include_name[0] := n;
end;

{ a name that is not known, but may be that of a unit, with one of its names behind it;  or Q8.8 }
procedure from_unit;
var
  s: psym;
  from, first, end_: byte;
begin
  from := word_col;
  first := at;
  if (tname[0] = ord('Q')) and ((tname_len = 2) or (tname_len = 3)) then begin
    s := nil;
    if letter(lin[at + 1]) = 2 then begin
      inc(at);
      tname[tname_len] := ord('.');
      name_more(tname_len + 1);
      s := find(0);
    end;
    if s <> nil then begin
      tsym := s;
      exit;
    end;
    at := from;
    name_more(0);
  end;
  while true do begin
    s := find(UNITS);
    end_ := at;
    if (s <> nil) and (lin[at] = ord('.')) and (letter(lin[at + 1]) = 1) then begin
      if (lo(s^.val_) = unit_now) or (sees[lo(s^.val_)] and unit_depth <> 0) then begin
        inc(at);
        name_more(0);
        only_unit := s^.val_;
        tsym := find(0);
        if tsym <> nil then exit;
        only_unit := 255;
        at := from;
        name_more(0);
        while at <> end_ do dropped := another;
      end;
    end;
    if another = 0 then break;
  end;
  at := from;  { it was nothing of that kind }
  name_more(0);
  at := first;
end;

procedure new_text;
begin
  line := 0;
  at := 0;
  lin[0] := 0;
  ended := 0;
  word_line := 1;
  word_col := 0;
  opt_index := 1;
  opt_range := 0;
  opt_io := 1;
  opt_short := 0;
end;

function scan_away(p: pscan_place; unit_: psym): byte;
begin
  unit_file(unit_);
  if src_unit(@include_name[0], @p^.src) = 0 then exit(0);
  p^.line := line;
  p^.word_line := word_line;
  p^.at := at;
  p^.word_col := word_col;
  p^.index := opt_index;
  p^.range := opt_range;
  p^.io := opt_io;
  p^.shorter := opt_short;
  new_text;
  Result := 1;
end;

procedure scan_back(p: pscan_place);
begin
  src_return(@p^.src);
  dropped := src_line(@lin[0]);
  line := p^.line;
  word_line := p^.word_line;
  before_line := word_line;
  at := p^.at;
  word_col := p^.word_col;
  before_col := word_col;
  opt_index := p^.index;
  opt_range := p^.range;
  opt_io := p^.io;
  opt_short := p^.shorter;
  ended := 0;
  tok := T_ID;
end;

begin
  go_unit_file := unit_file;
  go_from_unit := from_unit;
  go_new_text := new_text;
end.
