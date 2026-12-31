unit Headings;
{ headings.c: what parameters a procedure has, wherever that is written: names.h }
{$B-,R-}
interface
uses Kinds, Outside, Names, Expr;

procedure heading_of(h: pheading; s: psym);
procedure heading_type(h: pheading; t: byte);
procedure param(h: pheading);

implementation



procedure heading_of(h: pheading; s: psym);
var
  w: word;
begin
  h^.n := s^.n;
  h^.gives := s^.typ;
  h^.t := 0;
  h^.at := 0;
  if s^.link = 65535 then begin
    h^.row := s^.n;
    h^.at := s^.ext;
    w := store_in(h^.row);
    h^.n := far_get(w + h^.at);
    words_out;
    inc(h^.at);
  end else h^.p := follow(s);
end;

procedure heading_type(h: pheading; t: byte);
var
  y: ptyp;
begin
  y := @types[t];
  h^.n := y^.index;
  h^.gives := y^.hi_;
  h^.t := word(y^.hi_) shr 8;
  h^.at := 0;
  h^.row := 0;
end;

{ the next one: p_kind, p_type }
procedure param(h: pheading);
var
  w: pbyte;
  f: word;
begin
  if h^.t <> 0 then begin
    w := listed(h^.t, h^.row);
    inc(h^.row);
    p_kind := w[0];
    p_type := w[1];
  end else if h^.at <> 0 then begin
    f := store_in(h^.row) + h^.at;
    p_kind := far_get(f);
    p_type := far_get(f + 1);
    words_out;
    inc(h^.at, 2);
  end else begin
    p_kind := h^.p^.kind;
    p_type := h^.p^.typ;
    h^.p := follow(h^.p);
  end;
end;

begin
  go_heading_of := heading_of;
  go_heading_type := heading_type;
  go_param := param;
end.
