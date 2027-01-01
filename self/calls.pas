unit Calls;
{ calls.c: calls, and what is given with them.  Headings are in own.c. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Gen, Tables, Arrays, Large, Words, Expr, Logic, Headings;

procedure calls_begin;
procedure given_back(t: byte);
procedure call(s: psym);
procedure call_value;
procedure property_(f: psym);

implementation

const
  JOB_BORROW = 3;
  JOB_GIVE_BACK = 4;
  JOB_FAR_BEGIN = 6;
  JOB_OPEN = 10;
  JOB_LAST = 11;
  JOB_GIVEN = 16;
  K_REAL = 5;
  K_STRING = 6;
  K_ARRAY = 7;
  K_RECORD = 8;
  K_SET = 9;
  K_DYN = 13;
  K_LONG = 15;
  MOST_TEMPS = 6;
  O_GLOB = 1;
  O_ADR = 3;
  O_AX = 5;
  O_FAC = 6;
  O_STK = 7;
  O_TEXT = 10;
  O_FAR = 13;
  PROP_GETS = 1;
  PROP_SETS = 2;
  PROP_NO_READ = 4;
  PROP_NO_WRITE = 8;
  RT_COPY = $9ed;
  RT_FARCALL = $3e9;
  RT_FPUSH = $1c0a;
  RT_L = $2a;
  RT_LPUSH = $834;
  RT_P1 = $22;
  RT_PUSH1 = $8cb;
  RT_PUSH2 = $8d4;
  RT_PUSHVAL = $9bd;
  RT_R = $28;
  RT_RTERROR = $2fd;
  RT_SETPAR = $18a9;
  RT_SPAR = $152a;
  RT_VCALL = $1a06;
  S_VAR = 3;
  S_REF = 4;
  S_CREF = 6;
  S_PROP = 8;
  SLOT_INTERRUPT = 255;
  T_ID = 1;
  T_STR = 4;
  T_LPAR = 15;
  T_RPAR = 16;
  T_COMMA = 19;
  T_SEMI = 20;
  T_ASSIGN = 22;
  T_CARET = 25;
  T_ADDTO = 26;
  T_DIVTO = 29;
  T_ELSE = 41;
  T_END = 42;
  T_UNTIL = 71;
  TY_NONE = 0;
  TY_STR = 6;
var
  places: array[0..5] of opnd;
  places_n: byte;
  temps: byte;
  bytes: word;


procedure calls_begin;
begin
  places_n := 0;
  temps := 0;
  dropped := array_job_at(JOB_FAR_BEGIN, 0);
end;

{ E into such a place, and that is E then }
procedure put_aside(t: byte);
var
  h: opnd;
begin
  if t <> TY_STR then hidden(@h, t)
  else begin
    if temps = MOST_TEMPS then begin
      err(97);
      exit;
    end;
    if temps = places_n then begin
      hidden(@places[places_n], TY_STR);
      inc(places_n);
    end;
    copy_opnd(@h, @places[temps]);
    inc(temps);
  end;
  store(@h);
  copy_opnd(@found, @h);
end;

{ the address of the array in E, and its highest index }
procedure open_argument(t: byte; var_: byte);
var
  i: byte;
begin
  if (cls(found.t) = K_DYN) and (types[found.t].base = types[t].base) then begin
    dropped := large_words_at(JOB_OPEN, var_);
    exit;
  end;
  if (cls(found.t) <> K_ARRAY) or (types[found.t].base <> types[t].base) then begin
    err(44);
    exit;
  end;
  i := found.t;
  address;
  jsr(RT_PUSH2);
  if open_array(i) <> 0 then begin
    open_high;
    load;
  end else begin
    i := types[i].index;
    ax_const(types[i].hi_ - types[i].lo_);
  end;
  jsr(RT_PUSH2);
end;

procedure settled;
begin
  if (fresh <> 0) and (found.k = O_ADR) and (error = 0) then given_back(found.t);
end;

procedure const_argument(t: byte);
var
  text_word: byte;
begin
  text_word := ord((tok = T_STR) or (tok = T_CARET));
  expr;
  settled;
  if error <> 0 then exit;
  if open_array(t) <> 0 then begin
    if (found.k > O_ADR) and (cls(found.t) <> K_DYN) then begin
      err(44);
      exit;
    end;
    open_argument(t, 0);
    exit;
  end;
  if cls(t) = K_STRING then begin
    if letters(found.t) = 0 then begin
      err(44);
      exit;
    end;
    if (found.k = O_TEXT) and (far_now = 0) then begin
      string_address;  { (code in a block of its own is not to be seen from everywhere) }
    end else if (cls(found.t) <> K_STRING) or (found.k > O_ADR) then put_aside(TY_STR);
  end else begin
    conform(t);
    if (text_word <> 0) and (far_now <> 0) and (error = 0) then put_aside(t);
  end;
  if error <> 0 then exit;
  address;
  jsr(RT_PUSH2);
end;

procedure argument(kind: byte; t: byte);
var
  k: byte;
  y: ptyp;
  s: psym;
  v1_: integer;
begin
  k := cls(t);
  y := @types[t];
  if kind = S_REF then begin
    if tok <> T_ID then begin
      err(41);
      exit;
    end;
    s := known;
    if s = nil then exit;
    if (s^.kind < S_VAR) or (s^.kind > S_PROP) then begin
      err(41);
      exit;
    end;
    next;
    variable(s);
    if read_only <> 0 then err(213);
    if error <> 0 then exit;
    if found.k = O_FAR then dropped := array_job_at(JOB_BORROW, 1);
    if open_array(t) <> 0 then begin
      open_argument(t, 1);
      exit;
    end;
    if (found.t <> t) and ((k <> K_STRING) or (cls(found.t) <> K_STRING) or (y^.hi_ <> types[found.t].hi_)) then begin
      err(44);
      exit;
    end;
    address;
    jsr(RT_PUSH2);
    exit;
  end;
  if kind = S_CREF then begin
    const_argument(t);
    exit;
  end;
  value_for(t);
  settled;
  if error <> 0 then exit;
  if (large_used <> 0) and (large_job_at(JOB_GIVEN, t) <> 0) then exit;
  if k = K_STRING then begin
    string_address;
    drop(found.tmp);
    b2($a0, y^.hi_);
    jsr(RT_SPAR);
    exit;
  end;
  load;
  if k = K_REAL then jsr(RT_FPUSH)
  else if k >= K_LONG then jsr(RT_LPUSH)
  else if k = K_SET then begin
    b2($a9, y^.size);
    b2($a2, word(y^.lo_) shr 3);
    jsr(RT_SETPAR);
  end else if (k = K_ARRAY) or (k = K_RECORD) then begin
    const_to(RT_R, y^.size);
    jsr(RT_PUSHVAL);
  end else begin
    if y^.size = 1 then low_only;
    if y^.size = 1 then v1_ := RT_PUSH1 else v1_ := RT_PUSH2;
    jsr(v1_);
  end;
end;

function lent_before: byte;
var
  v1_: byte;
begin
  if large_used <> 0 then v1_ := array_job_at(JOB_GIVE_BACK, 255) else v1_ := 0;
  Result := v1_;
end;

{ things of arrays that can grow were given to var parameters }
procedure lent_back(n: byte; gives: byte);
begin
  if lent_before = n then exit;
  if gives <> 0 then b2($48, $da);
  dropped := array_job_at(JOB_GIVE_BACK, n);
  if gives <> 0 then b2($fa, $68);
end;

{ call it.  slot: a virtual one, so the object knows where that is; its address lies below the parameters }
procedure go(to_: word; slot: byte);
begin
  if slot <> 0 then begin
    if bytes > 253 then err(99);
    b2($a9, bytes + 2);
    b2($a0, 2 * slot + 2);
    jsr(RT_VCALL);
    exit;
  end;
  tp_uses(to_);
  if (far_now <> 0) and (code_get(to_ + 3) = far_now) and (code_get(to_) = $20) and (code_get(to_ +
      1) = lo(RT_FARCALL)) and (code_get(to_ + 2) = RT_FARCALL shr 8) then begin
    slot := code_get(to_ + 5);  { it lies in the same block: then there directly.  (0: its body is still to come) }
    if slot <> 0 then to_ := code_get(to_ + 4) or word(slot) shl 8;
  end;
  jsr(to_);
end;

procedure arguments(h: pheading; owner: byte);
var
  so_far: word;
  n, kind, t: byte;
begin
  so_far := 0;
  n := h^.n;
  bytes := 0;
  if n = 0 then begin
    no_arguments;
    exit;
  end;
  need(T_LPAR, 4);
  while true do begin
    deeper(12);
    param(h);
    kind := p_kind;
    t := p_type;
    inc(so_far, place_of(kind, t));
    argument(kind, t);
    dec(deep, 12);
    if error <> 0 then exit;
    dec(n);
    if n = 0 then break;
    need(T_COMMA, 3);
  end;
  bytes := so_far;
  need(T_RPAR, 5);
  if owner <> 0 then begin
    exit;  { (methods: RT_VCALL needs A) }
  end;
  p_kind := kind;
  p_type := t;
  dropped := table_job_at(JOB_LAST, 0);
end;

{ Arrays, records and sets: AX is the address of the
  function's own variable.  Its place on the stack is free already, but the bytes are still there; so they are copied, unless the statement ends here and takes them at once }
procedure given_back(t: byte);
var
  h: opnd;
  k, v1_, v2_, v3_: byte;
begin
  k := cls(t);
  if t = 0 then exit;
  if (k = K_ARRAY) or (k = K_RECORD) or (k = K_SET) then begin
    set_(O_ADR, t, 0);
    if k = K_SET then begin  { (store would take it by the stack) }
      hidden(@h, t);
      variable_to(RT_R, @h);
      const_to(RT_L, types[t].size);
      jsr(RT_COPY);
      copy_opnd(@found, @h);
      exit;
    end;
    if (fresh = 0) and ((tok = T_SEMI) or (tok = T_END) or (tok = T_ELSE) or (tok = T_UNTIL)) then begin
      fresh := 1;
      exit;
    end;
    fresh := 0;
    put_aside(t);
    exit;
  end;
  if (k = K_REAL) or (k >= K_LONG) then begin
    v2_ := O_FAC
  end else begin
    if k = K_STRING then v1_ := O_STK else v1_ := O_AX;
    v2_ := v1_
  end;
  if k = K_STRING then v3_ := TY_STR else v3_ := t;
  set_(v2_, v3_, 0);
  if counted(t) <> 0 then found.tmp := 1;
end;

procedure call(s: psym);
var
  h: heading;
  before, slot, lent: byte;
  to_: word;
begin
  before := temps;
  slot := s^.slot;
  lent := lent_before;
  to_ := s^.val_;
  if direct <> 0 then slot := 0;
  direct := 0;
  if s^.slot = SLOT_INTERRUPT then begin
    err(218);
    exit;
  end;
  heading_of(@h, s);
  arguments(@h, s^.owner);
  go(to_, slot);
  lent_back(lent, h.gives);
  temps := before;
  given_back(h.gives);
end;

{ E is a variable with a procedure in it.  When it is nil, the program stops.  (The jump is behind the call: the
  65C02 has no jsr of that kind.) }
procedure call_value;
var
  h: heading;
  l: opnd;
  before, lent: byte;
  at: word;
begin
  before := temps;
  lent := lent_before;
  at := found.v;
  heading_type(@h, found.t);
  l.k := found.k;
  if l.k <> O_GLOB then begin
    load;
    b2($e0, 0);
  end else b3($ad, at + 1);
  b2($d0, 5);
  b2($a9, 147);
  jsr(RT_RTERROR);
  dropped := label_;
  if l.k <> O_GLOB then begin
    push_ax(@l);
    l.k := O_AX;
  end;
  arguments(@h, 0);
  if l.k <> O_GLOB then begin
    at := RT_P1;
    pull_to(RT_P1);
  end;
  jsr(here + 5);
  b2($80, 3);
  b3($6c, at);
  dropped := label_;
  lent_back(lent, h.gives);
  temps := before;
  given_back(h.gives);
end;

{ The property f of the record E;  the word behind its name is in hand, and tells whether it gets a value.  A field:
  E is that.  By a method: E is what it gives back, or a TY_NONE when it was written }
procedure property_(f: psym);
var
  how, t, k, slot: byte;
  at: word;
begin
  how := f^.flag;
  t := f^.typ;
  k := f^.lev;
  slot := f^.n;
  at := f^.val_;
  if (tok = T_ASSIGN) or (tok >= T_ADDTO) and (tok <= T_DIVTO) then begin
    if how and PROP_NO_WRITE <> 0 then begin
      err(213);
      exit;
    end;
    at := f^.ext;
    slot := f^.slot;
    if how and PROP_SETS <> 0 then begin
      if tok <> T_ASSIGN then begin
        err(226);
        exit;
      end;
      address;
      jsr(RT_PUSH2);
      next;
      argument(k, t);
      bytes := place_of(k, t);
      go(at, slot);
      set_(O_AX, TY_NONE, 0);
      exit;
    end;
  end else begin
    if how and PROP_NO_READ <> 0 then begin
      err(227);
      exit;
    end;
    if how and PROP_GETS <> 0 then begin
      address;
      jsr(RT_PUSH2);
      bytes := 0;
      go(at, slot);
      given_back(t);
      exit;
    end;
  end;
  inc(found.v, at);
  found.t := t;
end;

begin
  go_call := call;
  go_call_value := call_value;
  go_property := property_;
end.
