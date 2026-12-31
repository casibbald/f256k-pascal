unit Tables;
{ tables.c: where a program has texts of any length (large.c): its variables, the fields of records and classes.
  Every procedure's variables of this kind, and records and arrays with such in them, are noted here, and at its end a table of them is made: what its beginning empties and its end lets go. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Names, Gen;

function table_job_at(job: byte; x: byte): byte;
procedure absolute_(t: byte);

implementation

const
  F_STATIC = 16;
  JOB_NOTE = 0;
  JOB_FIELD = 1;
  JOB_HAS = 2;
  JOB_TABLE = 3;
  JOB_LEAVES = 4;
  JOB_ENDED = 5;
  JOB_GROWS = 7;
  JOB_AT_ONCE = 8;
  K_ARRAY = 7;
  K_RECORD = 8;
  K_FILE = 11;
  K_DYN = 13;
  MOST_TABLES = 6;
  MOST_FIELDS = 32;
  MOST_PLACES = 72;
  O_LOC = 2;
  O_COND = 8;
  O_LIST = 9;
  P_EXIT = 9;
  P_BREAK = 57;
  P_CONTINUE = 58;
  RT_H_DUP = 0;
  RT_H_ENTER = $20;
  RT_H_LEAVE = $22;
  RT_H_CLASS = $26;
  RT_ENTER = $44a;
  S_VAR = 3;
  S_REF = 4;
  S_CREF = 6;
  S_STD = 10;
  SLOT_INTERRUPT = 255;
  T_ID = 1;
  T_INT = 2;
  TY_FIRST = 20;
var
  lg_places: array[0..71] of place;
  fields: array[0..31] of field;
  tables: array[0..5] of one_tables;
  lg_places_n: byte;
  fields_n: byte;
  tables_n: byte;
  table_next: byte;
  count: byte;
  node: word;


procedure begin_;
begin
  large_used := 2;
  lg_places_n := 0;
  fields_n := 0;
  tables_n := 0;
  table_next := 0;
end;

{ are there such texts in a t? }
function has(t: byte): byte;
var
  i: byte;
begin
  while cls(t) = K_ARRAY do t := types[t].base;
  if go_counted(t) <> 0 then exit(1);
  if cls(t) <> K_RECORD then exit(0);
  i := 0;
  while i <> fields_n do begin
    if fields[i].owner = t then exit(1);
    inc(i);
  end;
  Result := 0;
end;

{ ---- tables ---- }
procedure entries(t: byte; at: word; n: word; apart: word);
var
  y: ptyp;
  i, many, size: word;
  e: byte;
begin
  y := @types[t];
  if error <> 0 then exit;
  if go_counted(t) <> 0 then begin
    if count > 100 then begin
      err(98);
      exit;
    end;
    inc(count);
    w2(at);
    w2(n);
    w2(apart);
    exit;
  end;
  if y^.kind = K_ARRAY then begin
    e := y^.base;
    size := types[e].size;
    if size = 0 then exit;
    many := y^.size div size;
    if (n = 1) or (apart = y^.size) then begin
      entries(e, at, many * n, size);
      exit;
    end;
    i := 0;
    while (i <> n) and (error = 0) do begin
      entries(e, at, many, size);
      inc(at, apart);
      inc(i);
    end;
    exit;
  end;
  e := 0;
  while e <> fields_n do begin
    if fields[e].owner = t then entries(fields[e].t, at + fields[e].at, n, apart);
    inc(e);
  end;
end;

function table_begins: word;
begin
  count := 0;
  b1(0);
  Result := here - 1;
end;

procedure table_ends(at: word);
begin
  dropped := label_;
  if error = 0 then code_put(at, count);
end;

{ among the code, so a jump leads over it.  It is used again, if it can be seen }
function table_of_type(t: byte): word;
var
  at, over: word;
  i: byte;
begin
  i := 0;
  while i <> tables_n do begin
    at := tables[i].at;
    if (tables[i].t <> t) or (tables[i].block <> 0) and (tables[i].block <> far_now) then begin
      inc(i);
      continue;
    end;
    if code_get(at) <> tables[i].n then begin
      inc(i);  { (that code may have been taken back) }
      continue;
    end;
    over := code_get(at + 1) or word(code_get(at + 2)) shl 8;
    if over = tables[i].first then exit(at);
    inc(i);
  end;
  over := jump(0);
  at := table_begins;
  entries(t, 0, 1, 0);
  table_ends(at);
  patch(over, here);
  i := table_next;
  inc(table_next);
  if table_next = MOST_TABLES then table_next := 0;
  if tables_n < MOST_TABLES then inc(tables_n);
  tables[i].t := t;
  tables[i].block := far_now;
  tables[i].n := count;
  tables[i].at := at;
  if error = 0 then tables[i].first := code_get(at + 1) or word(code_get(at + 2)) shl 8;
  Result := at;
end;

{ array of e: always the same one, so that types can be compared by their number }
function grows(e: byte): byte;
var
  i: byte;
begin
  if large_used = 0 then begin_;
  if cls(e) = K_FILE then err(68);
  i := TY_FIRST;
  while i <> type_n do begin
    if (types[i].kind = K_DYN) and (types[i].base = e) then exit(i);
    inc(i);
  end;
  Result := new_type(K_DYN, e, 2, 0, 0);
end;

procedure note(v: popnd);
var
  p: pplace;
begin
  if has(v^.t) = 0 then exit;
  if lg_places_n = MOST_PLACES then begin
    err(98);
    exit;
  end;
  p := @lg_places[lg_places_n];
  p^.lev := level;
  p^.t := v^.t;
  p^.at := v^.v;
  inc(lg_places_n);
end;

{ E: what it is, and where }
procedure a_field(owner: byte);
var
  p: pfield;
begin
  if has(found.t) = 0 then exit;
  if fields_n = MOST_FIELDS then begin
    err(98);
    exit;
  end;
  if variant <> 0 then begin
    err(229);
    exit;
  end;
  p := @fields[fields_n];
  p^.lev := level;
  p^.owner := owner;
  p^.t := found.t;
  p^.at := found.v;
  inc(fields_n);
end;

{ ---- where a procedure ends ----  What its beginning has to do is known only now: it jumps here for that, and back }
function of_this: byte;
var
  i: byte;
begin
  i := lg_places_n;
  if i = 0 then exit(0);
  dec(i);
  Result := ord(lg_places[i].lev = level);
end;

{ AX is what a function gives back;  its own variables are let go }
procedure leaves(self_: psym);
var
  v: opnd;
  s: psym;
  i, n, any: byte;
begin
  s := follow(self_);
  n := self_^.n;
  any := of_this;
  node := 0;
  if self_^.typ <> 0 then begin
    if has(self_^.typ) <> 0 then begin
      any := 1;
      if go_counted(self_^.typ) = 0 then begin
        err(48);
        exit;
      end;
      set_(O_LOC, self_^.typ, self_^.ext);
      copy_opnd(@v, @found);
      note(@v);
      big(RT_H_DUP);
    end;
  end;
  i := 0;
  while i <> n do begin
    if (s^.kind <> S_REF) and (s^.kind <> S_CREF) then any := any or has(s^.typ);
    s := follow(s);
    inc(i);
  end;
  if any <> 0 then begin
    if self_^.slot = SLOT_INTERRUPT then err(218);
    node := room_for(7);
    big(RT_H_LEAVE);
  end;
end;

procedure lg_ended(self_: psym; size_at: word);
var
  s: psym;
  at, table, params: word;
  i, n, f: byte;
begin
  s := follow(self_);
  n := self_^.n;
  f := fp_of(level);
  if (node <> 0) and (error = 0) then begin
    table := here;
    b1(f);
    w2(node);
    b1(0);
    at := table_begins;
    i := 0;
    while i <> n do begin
      if (s^.kind <> S_REF) and (s^.kind <> S_CREF) then entries(s^.typ, s^.val_, 1, 0);
      s := follow(s);
      inc(i);
    end;
    if error <> 0 then exit;
    code_put(at - 1, count);
    i := 0;
    while i <> lg_places_n do begin
      if lg_places[i].lev = level then entries(lg_places[i].t, lg_places[i].at, 1, 0);
      inc(i);
    end;
    table_ends(at);
    if error <> 0 then exit;
    code_put(size_at - 6, $4c);
    patch(size_at - 5, here);
    params := code_get(size_at - 2) or word(code_get(size_at - 1)) shl 8;
    jsr(RT_ENTER);
    b1(f);
    w2(params);
    w2(local_n - params);
    ax_const(table);
    big(RT_H_ENTER);
    b3($4c, size_at + 2);
  end;
  while of_this <> 0 do dec(lg_places_n);
  while fields_n <> 0 do begin
    i := fields_n - 1;
    if fields[i].lev < level then break;
    fields_n := i;
  end;
  tables_n := 0;
  table_next := 0;
end;

procedure program_ends;
var
  table, at, list: word;
  i, k, c: byte;
begin
  list := 0;
  if error <> 0 then exit;
  table := here;
  b1(0);
  w2(0);
  b1(0);
  at := table_begins;
  i := 0;
  while i <> lg_places_n do begin
    entries(lg_places[i].t, lg_places[i].at, 1, 0);
    inc(i);
  end;
  table_ends(at);
  i := 0;  { classes: each once }
  while i <> fields_n do begin
    c := go_hi_of(fields[i].owner);
    if c = 0 then begin
      inc(i);
      continue;
    end;
    k := 0;
    while k <> i do begin
      if fields[k].owner = fields[i].owner then break;
      inc(k);
    end;
    if k <> i then begin
      inc(i);
      continue;
    end;
    at := here;
    w2(list);
    w2(go_table_of(c));
    list := at;
    at := table_begins;
    entries(fields[i].owner, 0, 1, 0);
    table_ends(at);
    inc(i);
  end;
  at := here;
  ax_const(table);
  big(RT_H_ENTER);
  if list <> 0 then begin
    ax_const(list);
    big(RT_H_CLASS);
  end;
  b3($4c, code_main);
  code_main := at;
end;

{ stmt.c: "if c then", and then only exit, break or continue: the condition jumps there itself.  1: that was so, and
  is done }
function last_of(list: word): word;
var
  to_: word;
begin
  while true do begin
    to_ := code_get(list) or word(code_get(list + 1)) shl 8;
    if to_ = 0 then exit(list);
    list := to_;
  end;
end;

function at_once: byte;
var
  i, which, v2_: byte;
  a: word;
  list, v1_: pword;
begin
  i := at;
  list := @exits;
  if (error <> 0) or (tok <> T_ID) or (tsym = nil) or (tsym^.kind <> S_STD) or (found.k <> O_COND) and (found.k
      <> O_LIST) then exit(0);
  which := tsym^.val_;
  if which = P_EXIT then begin
    while lin[i] = 32 do inc(i);
    if (lin[i] = ord('(')) or (tries <> 0) then exit(0);
  end else if (which = P_BREAK) or (which = P_CONTINUE) then begin
    if (loops = 0) or (tries <> loop_tries) then exit(0);
    if which = P_BREAK then v1_ := @breaks else v1_ := @continues;
    list := v1_;
  end else exit(0);
  if found.k = O_COND then v2_ := lo(found.v) else v2_ := found.tmp;
  a := jump(v2_);
  patch(a, list^);
  list^ := a;
  if found.k = O_LIST then begin
    if found.lev <> 0 then begin  { "or": those before jump there too }
      patch(last_of(found.v), list^);
      list^ := found.v;
    end else chain_here(found.v);
  end;
  dropped := label_;
  next;
  Result := 1;
end;

function table_job_at(job: byte; x: byte): byte;
var
  v1_: popnd;
begin
  if job = JOB_AT_ONCE then exit(at_once);
  if large_used = 1 then begin_;
  case job of
    JOB_NOTE: begin
      if x <> 0 then v1_ := job_l else v1_ := @found;  { (oscar64 leaves out job_l = &E) }
      note(v1_);
    end;
    JOB_FIELD: a_field(x);
    JOB_HAS: exit(has(x));
    JOB_TABLE: table_at := table_of_type(x);
    JOB_GROWS: exit(grows(x));
    JOB_LEAVES: leaves(job_sym);
    JOB_ENDED: lg_ended(job_sym, found.v);
    else
      program_ends;
  end;
  Result := 0;
end;

{ var ... absolute: what is behind it.  (Here because there is room.)  job_sym: the variable, t: its type }
procedure absolute_(t: byte);
var
  s, o: psym;
begin
  s := job_sym;
  next;
  if tok = T_INT then begin
    s^.typ := t;
    s^.val_ := tval;
    s^.flag := F_STATIC;
    next;
    exit;
  end;
  if tok <> T_ID then begin
    err(75);
    exit;
  end;
  o := find(0);
  if o = nil then begin
    err(41);
    exit;
  end;
  if (o^.kind <> S_VAR) and (o^.kind <> S_REF) then begin
    err(75);
    exit;
  end;
  s^.typ := t;
  s^.kind := o^.kind;
  s^.val_ := o^.val_;
  s^.flag := o^.flag;
  if o^.lev = 1 then s^.flag := F_STATIC
  else if o^.lev <> level then err(75);
  next;
end;

begin
  go_table_job_at := table_job_at;
end.
