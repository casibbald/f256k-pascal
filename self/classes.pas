unit Classes;
{ class.c: classes, their properties, and what is done with objects;  try and raise.  A variable of a class is a
  pointer whose lo is 2.  What it points to is a record of its own: base is that of the ancestor, lo how many virtual
    methods there are, hi the type of the pointer.  The pointer's hi is where the class's table lies
      (src/run/65c02/objects.s). }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Names, Gen, Expr, Values, Headings, Calls, Asm65;

function object_job(job: byte; x: byte; y: byte): byte;

implementation

const
  F_CREATE = 16;
  K_RECORD = 8;
  K_PTR = 10;
  O_CONST = 0;
  O_GLOB = 1;
  O_LOC = 2;
  O_ADR = 3;
  O_IDX = 4;
  O_AX = 5;
  P_ASSERT = 64;
  PROP_GETS = 1;
  PROP_SETS = 2;
  PROP_NO_READ = 4;
  PROP_NO_WRITE = 8;
  RT_ERROR_CODE = $288;
  RT_EXCOBJ = $1aae;
  RT_EXCODE = $1ab0;
  RT_FREEOBJ = $1a3e;
  RT_ISOBJ = $1a84;
  RT_L = $2a;
  RT_NEWOBJ = $19d9;
  RT_NODESTROY = $1a78;
  RT_PUSH2 = $8d4;
  RT_R = $28;
  RT_RAISE = $1b24;
  RT_RTERROR = $2fd;
  RT_TRYIN = $1ab1;
  RT_TRYOUT = $1b0d;
  S_TYPE = 2;
  S_VAR = 3;
  S_FIELD = 7;
  S_PROP = 8;
  S_PROC = 9;
  S_DEV = 12;
  T_ID = 1;
  T_LPAR = 15;
  T_RPAR = 16;
  T_SEMI = 20;
  T_COLON = 21;
  T_DO = 39;
  T_ELSE = 41;
  T_END = 42;
  T_UNTIL = 71;
  TY_NONE = 0;
  TY_BYTE = 2;
  TY_BOOL = 4;
  TY_WORD = 11;
  W_VIRTUAL = 13;
  W_ABSTRACT = 15;
  W_EXCEPT = 24;
  W_FINALLY = 25;
  W_ON = 27;
  t_write: array[0..5] of byte = (87, 82, 73, 84, 69, 0);
  t_read: array[0..4] of byte = (82, 69, 65, 68, 0);
  t_create: array[0..6] of byte = (67, 82, 69, 65, 84, 69, 0);
  t_free: array[0..4] of byte = (70, 82, 69, 69, 0);
  t_destroy: array[0..7] of byte = (68, 69, 83, 84, 82, 79, 89, 0);
var
  old_heading: heading;
  old_slot: byte;
  handling: byte;
  caught_object: opnd;
  caught_number: opnd;


function is_word(w: pbyte): byte;
var
  i: byte;
begin
  i := 0;
  while w[i] <> 0 do begin
    if (i = tname_len) or (tname[i] <> w[i]) then exit(0);
    inc(i);
  end;
  Result := ord(i = tname_len);
end;

function table_word(at_: word; high_: byte): byte;
begin
  Result := code_get(at_ + high_);
end;

{ The table of a class whose names begin at mark }
procedure class_table(t: byte; mark_: word);
var
  r, old, n, i, high_: byte;
  from, at_: word;
  s, end_: psym;
begin
  r := types[t].base;
  old := 0;
  n := lo_of(r);
  from := 0;
  at_ := here;
  i := types[r].base;
  if i <> 0 then begin
    old := lo_of(i);
    i := hi_of(i);
    from := table_of(i);
  end;
  dropped := label_;
  types[t].hi_ := integer(at_);
  w2(from);
  w2(types[r].size);
  i := 1;
  while i <= n do begin
    if i <= old then begin
      inc(from, 2);
      high_ := table_word(from + 2, 1);
      b1(table_word(from + 2, 0));
      b1(high_);
    end else w2(RT_NODESTROY);
    inc(i);
  end;
  s := names_at(mark_);
  end_ := names_at(names_top);
  while (s <> end_) and (error = 0) do begin
    i := 0;
    if s^.kind = S_PROC then begin
      i := s^.n;
      if (s^.owner = r) and (s^.slot <> 0) then patch(at_ + 2 + 2 * s^.slot, s^.val_);
    end;
    s := follow(s);
    while i <> 0 do begin
      s := follow(s);
      dec(i);
    end;
  end;
  dropped := label_;
end;

{ class(ancestor) ... end;  job_sym: the name it gets, 0: none }
function class_type_: byte;
var
  own: psym;
  t, r, y: byte;
  mark_, size: word;
begin
  own := job_sym;
  size := 2;
  next;
  if (own = nil) or (level <> 1) or (far_now <> 0) then begin
    err(224);
    exit(0);
  end;
  t := own^.typ;
  if t = 0 then begin
    t := new_type(K_PTR, 0, 2, 2, 0);
    own^.typ := t;
  end;
  types[t].kind := K_PTR;
  types[t].size := 2;
  types[t].lo_ := 2;
  types[t].hi_ := 0;
  if tok = T_SEMI then begin
    class_waits := 1;
    exit(t);
  end;
  r := new_type(K_RECORD, 0, 2, 1, 0);
  types[r].index := r;
  types[r].hi_ := integer(t);
  types[t].base := r;
  if tok = T_LPAR then begin
    next;
    y := named_type;
    if error <> 0 then exit(0);
    if (is_class(y) = 0) or (y = t) then begin
      err(223);
      exit(0);
    end;
    y := types[y].base;
    if y = 0 then begin
      err(223);
      exit(0);
    end;
    size := types[y].size;
    types[r].base := y;
    types[r].lo_ := types[y].lo_;
    next;
    need(T_RPAR, 5);
  end;
  mark_ := names_top;
  if tok <> T_SEMI then begin
    size := go_class_fields(r, size);
    need(T_END, 14);
  end;
  types[r].size := size;
  class_table(t, mark_);
  Result := t;
end;

procedure method_before_(owner: byte);
var
  f: psym;
begin
  f := nil;
  old_slot := 0;
  owner := types[owner].base;
  if owner <> 0 then f := find_member(owner);
  if f <> nil then begin
    if f^.kind = S_PROC then begin
      old_slot := f^.slot;
      heading_of(@old_heading, f);
    end;
  end;
end;

{ ... and virtual, override, abstract at the end.  slot: 1 for a destructor;  1: it is abstract }
function method_ends_(slot: byte; owner: byte): byte;
var
  now: heading;
  abstract_: byte;
begin
  abstract_ := 0;
  while (word_is >= W_VIRTUAL) and (word_is <= W_ABSTRACT) and (error = 0) do begin
    if types[owner].hi_ = 0 then err(224);
    if word_is = W_ABSTRACT then abstract_ := 1
    else if word_is = W_VIRTUAL then begin
      if slot = 0 then begin
        inc(types[owner].lo_);
        slot := lo_of(owner);
      end;
    end else if slot = 0 then begin
      slot := old_slot;
      if slot = 0 then begin
        err(228);
        exit(0);
      end;
      heading_of(@now, job_sym);
      if alike(@old_heading, @now) = 0 then begin
        err(207);
        exit(0);
      end;
    end;
    next;
    if tok <> T_END then need(T_SEMI, 1);
  end;
  job_sym^.slot := slot;
  Result := abstract_;
end;

{ property name: type read this write that }
procedure property_spec_(owner: byte);
var
  s, f: psym;
  h: heading;
  t, w: byte;
  v1_: integer;
begin
  next;
  need_name;
  if error <> 0 then exit;
  s := add(owner, S_PROP, 0, 0);
  s^.flag := PROP_NO_READ or PROP_NO_WRITE;
  next;
  need(T_COLON, 2);
  t := named_type;
  if error <> 0 then exit;
  s^.typ := t;
  next;
  while (tok = T_ID) and (error = 0) do begin
    w := is_word(@t_write[0]);
    if (w = 0) and (is_word(@t_read[0]) = 0) then begin
      err(1);
      exit;
    end;
    next;
    if tok <> T_ID then begin
      err(41);
      exit;
    end;
    f := find_member(owner);
    if f = nil then begin
      err(41);
      exit;
    end;
    if w <> 0 then v1_ := not PROP_NO_WRITE else v1_ := not PROP_NO_READ;
    s^.flag := s^.flag and lo(v1_);
    if f^.kind = S_PROC then begin
      heading_of(@h, f);
      if w <> 0 then begin
        if (h.n <> 1) or (h.gives <> 0) then begin
          err(216);
          exit;
        end;
        param(@h);
        if p_type <> t then begin
          err(216);
          exit;
        end;
        s^.lev := p_kind;
        s^.slot := f^.slot;
        s^.flag := s^.flag or PROP_SETS;
      end else begin
        if (h.n <> 0) or (h.gives <> t) then begin
          err(216);
          exit;
        end;
        s^.n := f^.slot;
        s^.flag := s^.flag or PROP_GETS;
      end;
    end else if (f^.kind <> S_FIELD) or (f^.typ <> t) then begin
      err(44);
      exit;
    end;
    if w <> 0 then s^.ext := f^.val_
    else s^.val_ := f^.val_;
    next;
  end;
  if tok <> T_END then need(T_SEMI, 1);
end;

{ class.Create(...): a new object;  the dot is in hand }
procedure construct_(t: byte);
var
  f: psym;
  l: opnd;
  k: byte;
begin
  next;
  if tok <> T_ID then begin
    err(41);
    exit;
  end;
  k := types[t].base;
  f := find_member(k);
  k := 0;
  if f <> nil then begin
    if f^.kind = S_PROC then k := f^.flag and F_CREATE;
    if k = 0 then begin
      err(41);
      exit;
    end;
  end else if is_word(@t_create[0]) = 0 then begin
    err(41);
    exit;
  end;
  next;
  ax_const(table_of(t));
  jsr(RT_NEWOBJ);
  set_(O_AX, t, 0);
  if k <> 0 then begin
    push_ax(@l);
    jsr(RT_PUSH2);
    direct := 1;
    call(f);
    b1($68);
    b1($fa);
    set_(O_AX, t, 0);
  end else no_arguments;
end;

{ obj.Free, and obj.Destroy from outside: E is the object }
procedure free_object_;
begin
  address;
  jsr(RT_FREEOBJ);
  set_(O_AX, TY_NONE, 0);
  no_arguments;
end;

function is_free_: byte;
begin
  Result := ord((is_word(@t_free[0]) <> 0) or (is_word(@t_destroy[0]) <> 0));
end;

{ does an object of the class u do where one of t is wanted? }
function class_fits_(t: byte; u: byte): byte;
begin
  t := types[t].base;
  u := types[u].base;
  while u <> 0 do begin
    if u = t then exit(1);
    u := types[u].base;
  end;
  Result := 0;
end;

{ a statement that begins with (object as class) or class(object);  1: it goes on with := }
function object_first_: byte;
begin
  called := 0;
  starts_here := 1;
  factor;
  if called <> 0 then begin
    if found.t <> 0 then err(7);
    exit(0);
  end;
  if found.k = O_AX then err(7);
  if (found.k <> O_ADR) and (found.k <> O_IDX) then err(41);
  Result := 1;
end;

{ the name of a class must come; it is read over }
function class_named: byte;
var
  y: byte;
begin
  y := named_type;
  if error <> 0 then exit(0);
  if is_class(y) = 0 then begin
    err(223);
    exit(0);
  end;
  next;
  Result := y;
end;

{ is AX one of the class y?  A and the flags }
procedure ask(y: byte);
begin
  const_to(RT_R, table_of(y));
  jsr(RT_ISOBJ);
end;

{ E is class, E as class }
procedure class_test_(as_: byte);
var
  l: opnd;
  y: byte;
begin
  if is_class(found.t) = 0 then begin
    err(223);
    exit;
  end;
  load;
  if as_ <> 0 then push_ax(@l);
  next;
  y := class_named;
  if error <> 0 then exit;
  ask(y);
  if as_ = 0 then begin
    set_(O_AX, TY_BOOL, 0);
    exit;
  end;
  b1($a8);
  b2($d0, 5);
  b2($a9, 151);
  jsr(RT_RTERROR);
  b1($68);
  b1($fa);
  set_(O_AX, y, 0);
end;

{ inherited, inherited name(...) }
procedure inherited_;
var
  f: psym;
  r, i, bare, known_, t: byte;
begin
  f := nil;
  t := 0;
  if self_t = 0 then begin
    err(41);
    exit;
  end;
  r := types[self_t].base;
  next;
  bare := ord(tok <> T_ID);
  if bare <> 0 then begin
    tname_len := self_method^.len;
    i := 0;
    while i <> tname_len do begin
      tname[i] := self_method^.name[i];
      inc(i);
    end;
    if self_method^.n <> 0 then begin
      err(4);
      exit;
    end;
  end;
  known_ := ord((is_word(@t_create[0]) <> 0) or (is_word(@t_destroy[0]) <> 0));
  if r <> 0 then f := find_member(r);
  if (f = nil) and (known_ = 0) then begin
    err(41);
    exit;
  end;
  if bare = 0 then next;
  if f <> nil then begin
    if f^.kind <> S_PROC then begin
      err(41);
      exit;
    end;
    t := f^.typ;
    set_(O_LOC, TY_WORD, 0);
    found.lev := self_lev;
    load;
    jsr(RT_PUSH2);
    direct := 1;
    call(f);
  end else no_arguments;
  if t = 0 then set_(O_AX, TY_NONE, 0);
end;

procedure class_begin_;
begin
  tries := 0;
  left_try := 0;
  handling := 0;
  direct := 0;
  self_t := 0;
end;

{ into those two }
procedure what_was_caught;
begin
  dropped := label_;
  set_(O_GLOB, TY_WORD, RT_EXCOBJ);
  load;
  set_(O_AX, TY_WORD, 0);
  store(@caught_object);
  set_(O_GLOB, TY_BYTE, RT_EXCODE);
  load;
  set_(O_AX, TY_BYTE, 0);
  store(@caught_number);
end;

procedure once_more;
begin
  copy_opnd(@found, @caught_object);
  load;
  b3($8d, RT_EXCOBJ);
  b3($8e, RT_EXCOBJ + 1);
  copy_opnd(@found, @caught_number);
  load;
  b3($8d, RT_ERROR_CODE);
  jsr(RT_RAISE);
end;

procedure away_with_it;
begin
  copy_opnd(@found, @caught_object);
  load;
  jsr(RT_FREEOBJ);
end;

procedure some_statements;
begin
  while true do begin
    go_statement();
    if tok <> T_SEMI then break;
    next;
  end;
end;

{ the address that lda # and ldx # at at_ bring is here }
procedure goes_to(at_: word);
begin
  if error <> 0 then exit;
  code_put(at_ + 1, here);
  code_put(at_ + 3, here shr 8);
end;

{ on name: class do ... }
procedure on_classes;
var
  s: psym;
  v: opnd;
  t, k: byte;
  no, ends, names: word;
begin
  ends := 0;
  while (word_is = W_ON) and (error = 0) do begin
    next;
    need_name;
    if error <> 0 then exit;
    names := names_top;
    s := find(0);
    k := 0;
    if s <> nil then k := ord(s^.kind = S_TYPE);
    if k = 0 then begin
      s := add(0, S_DEV, 0, 0);
      next;
      need(T_COLON, 2);
    end;
    t := class_named;
    if error <> 0 then exit;
    if k = 0 then begin
      hidden(@v, t);
      s^.kind := S_VAR;
      s^.typ := t;
      s^.val_ := v.v;
    end;
    need(T_DO, 13);
    copy_opnd(@found, @caught_object);
    load;
    ask(t);
    set_(O_AX, TY_BOOL, 0);
    no := jump_false;
    if k = 0 then begin
      copy_opnd(@found, @caught_object);
      load;
      set_(O_AX, t, 0);
      store(@v);
    end;
    go_statement();
    away_with_it;
    chain(0, @ends);
    chain_here(no);
    names_drop(names, 0);
    if tok = T_SEMI then next;
  end;
  if tok = T_ELSE then begin
    next;
    some_statements;
    away_with_it;
  end else once_more;
  chain_here(ends);
end;

procedure try_block_;
var
  object, number: opnd;
  outer, was: byte;
  at_, over: word;
begin
  outer := left_try;
  was := handling;
  copy_opnd(@object, @caught_object);
  copy_opnd(@number, @caught_number);
  left_try := 0;
  next;
  at_ := here;
  b2($a9, 0);
  b2($a2, 0);
  jsr(RT_TRYIN);
  inc(tries);
  some_statements;
  dec(tries);
  jsr(RT_TRYOUT);
  hidden(@caught_object, TY_WORD);
  hidden(@caught_number, TY_BYTE);
  if word_is = W_EXCEPT then begin
    over := jump(0);
    goes_to(at_);
    what_was_caught;
    handling := 1;
    next;
    if word_is = W_ON then on_classes
    else begin
      some_statements;
      away_with_it;
    end;
    land(over, here);
  end else if word_is = W_FINALLY then begin
    if left_try <> 0 then begin
      err(219);
      exit;
    end;
    set_(O_CONST, TY_WORD, 0);
    store(@caught_object);
    set_(O_CONST, TY_BYTE, 0);
    store(@caught_number);
    over := jump(0);
    goes_to(at_);
    what_was_caught;
    land(over, here);
    handling := 0;
    next;
    some_statements;
    copy_opnd(@found, @caught_object);  { did something go wrong?  Then on with it }
    load;
    b2($86, RT_L);
    b2(5, RT_L);
    b2($85, RT_L);
    copy_opnd(@found, @caught_number);
    load;
    b2(5, RT_L);
    over := jump($f0);
    once_more;
    land(over, here);
  end else begin
    err(222);
    exit;
  end;
  need(T_END, 14);
  left_try := left_try or outer;
  handling := was;
  copy_opnd(@caught_object, @object);
  copy_opnd(@caught_number, @number);
end;

procedure raise_;
begin
  next;
  if (tok = T_SEMI) or (tok = T_END) or (tok = T_ELSE) or (tok = T_UNTIL) then begin
    if handling = 0 then begin
      err(225);
      exit;
    end;
    once_more;
    exit;
  end;
  expr;
  if error <> 0 then exit;
  if is_class(found.t) = 0 then begin
    err(223);
    exit;
  end;
  load;
  b3($8d, RT_EXCOBJ);
  b3($8e, RT_EXCOBJ + 1);
  jsr(RT_RAISE);
end;

{ all of this part goes through one door, which saves room where everything is always there }
function object_job(job: byte; x: byte; y: byte): byte;
begin
  case job of
    0: assembly;
    1: begin
      if x = P_ASSERT then assert_
      else takeover_;
    end;
    2: interrupt_begins_;
    3: free_object_;
    4: inherited_;
    5: class_begin_;
    6: try_block_;
    7: raise_;
    8: exit(class_type_);
    9: exit(is_free_);
    10: property_spec_(x);
    11: construct_(x);
    12: class_test_(x);
    13: method_before_(x);
    14: exit(method_ends_(x, y));
    16: exit(object_first_);
    15: exit(class_fits_(x, y));
  end;
  Result := 0;
end;

begin
  go_object_job := object_job;
end.
