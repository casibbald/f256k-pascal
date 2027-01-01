unit Values;
{ value.c: procedures as values, and their types. }
{$B-,R-}
interface
uses Kinds, Scan, Names, Gen, Expr;

function alike(a: pheading; b: pheading): byte;
function same_heading(t: byte; u: byte): byte;
function heading_spec: byte;
procedure a_procedure(t: byte);

implementation

const
  K_NONE = 0;
  K_PTR = 10;
  K_FILE = 11;
  O_CONST = 0;
  S_VAR = 3;
  S_PROP = 8;
  S_PROC = 9;
  T_ID = 1;
  T_LPAR = 15;
  T_COLON = 21;
  T_AT = 30;
  T_FUNCTION = 47;


function alike(a: pheading; b: pheading): byte;
var
  n, k, t: byte;
begin
  n := a^.n;
  if (n <> b^.n) or (a^.gives <> b^.gives) then exit(0);
  while n <> 0 do begin
    go_param(a);
    k := p_kind;
    t := p_type;
    go_param(b);
    if (k <> p_kind) or (t <> p_type) then exit(0);
    dec(n);
  end;
  Result := 1;
end;

function same_heading(t: byte; u: byte): byte;
var
  a, b: heading;
begin
  go_heading_type(@a, t);
  go_heading_type(@b, u);
  Result := alike(@a, @b);
end;

{ procedure(x: integer), function: real, as a type }
function heading_spec: byte;
var
  s: psym;
  is_function, t, i, n, gives: byte;
  w: pbyte;
  mark_, outer: word;
begin
  is_function := ord(tok = T_FUNCTION);
  gives := 0;
  mark_ := names_top;
  outer := params_size;
  tname[0] := 32;
  tname_len := 1;
  s := add(0, S_PROC, 0, 0);
  inc(level);
  params_size := 0;
  next;
  go_parameters(s);
  dec(level);
  if is_function <> 0 then begin
    need(T_COLON, 2);
    gives := named_type;
    i := cls(gives);
    if i = K_FILE then err(48);
    next;
  end;
  params_size := outer;
  if error <> 0 then exit(0);
  n := s^.n;
  t := new_type(K_PTR, 0, 2, 1, integer(word(gives or word(type_n) shl 8)));
  types[t].hi_ := integer(word(gives or word(type_n) shl 8));
  types[t].index := n;
  s := follow(s);
  i := 0;
  while i <> n do begin
    if i and 3 = 0 then dropped := new_type(K_NONE, 0, 0, 0, 0);
    w := listed(t + 1, i);
    w[0] := s^.kind;
    w[1] := s^.typ;
    s := follow(s);
    inc(i);
  end;
  names_drop(mark_, 0);
  Result := t;
end;

{ A value for something of the type t, which is one of procedures: the name of one, with or without @, or another
  variable }
procedure a_procedure(t: byte);
var
  a, b: heading;
  s: psym;
  sign, lev, gives: byte;
begin
  sign := ord(tok = T_AT);
  if sign <> 0 then next;
  if tok = T_ID then begin
    s := known;
    if s = nil then exit;
    if s^.kind = S_PROC then begin
      lev := s^.lev;
      gives := s^.typ;
      set_(O_CONST, t, s^.val_);
      tp_uses(found.v);
      go_heading_of(@a, s);
      go_heading_type(@b, t);
      if alike(@a, @b) <> 0 then begin
        if (lev <> 1) or (s^.owner <> 0) then begin
          err(215);
          exit;
        end;
        next;
        exit;
      end;
      if (sign <> 0) or (a_heading(gives) = 0) then begin
        err(216);
        exit;
      end;
      expr;  { a function that gives one back }
      go_conform(t);
      exit;
    end;
    if (s^.kind >= S_VAR) and (s^.kind <= S_PROP) and (sign = 0) then begin
      next;
      variable(s);
      if error <> 0 then exit;
      if (a_heading(found.t) <> 0) and (tok = T_LPAR) then go_call_value();
      ready := 1;
    end;
  end;
  if sign <> 0 then begin
    err(44);
    exit;
  end;
  expr;
  go_conform(t);
end;

begin
  go_same_heading := same_heading;
  go_a_procedure := a_procedure;
end.
