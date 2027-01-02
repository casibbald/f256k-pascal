unit Decl;
{ decl.c: constants, types, variables, procedures, and the program as a whole. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Names, Gen, Alone, Little, Tables, Expr, Values, Terms, Logic, Typed, Calls, Own, Classes,
    Stmt, Begins, Units;

function class_fields(owner: byte; at: word): word;
procedure declare_here;
procedure declarations(self_: psym);
function compile(first: word; stop: word): byte;
function compile_all(first: word; stop: word; block_: byte; mode: byte): byte;

implementation

const
  F_FORWARD = 1;
  F_PLACED = 2;
  F_OPEN = 4;
  F_JUMP = 8;
  F_CREATE = 16;
  F_STATIC = 16;
  F_FAR = 32;
  FAR_TOP = 38;
  FILE_SIZE = 68;
  JOB_NOTE = 0;
  JOB_FIELD = 1;
  JOB_HAS = 2;
  JOB_INTERRUPT_BEGINS = 2;
  JOB_LEAVES = 4;
  JOB_ENDED = 5;
  JOB_PROGRAM_ENDS = 6;
  JOB_GROWS = 7;
  JOB_CLASS_TYPE = 8;
  JOB_ENTERS = 9;
  JOB_LEFT = 10;
  K_NONE = 0;
  K_INT = 1;
  K_ENUM = 4;
  K_STRING = 6;
  K_ARRAY = 7;
  K_RECORD = 8;
  K_SET = 9;
  K_PTR = 10;
  K_FILE = 11;
  K_LONG = 15;
  M_FAR_LAST = 64;
  M_FAR_AT = 40960;
  M_TOP_FAR = 40960;
  M_FAR_END = 49152;
  M_TOP = 49152;
  O_GLOB = 1;
  O_LOC = 2;
  O_TEXT = 10;
  RT_FARCALL = $3e9;
  RT_HALT = $2f5;
  RT_RTERROR = $2fd;
  S_CONST = 1;
  S_TYPE = 2;
  S_VAR = 3;
  S_REF = 4;
  S_CVAL = 5;
  S_FIELD = 7;
  S_PROC = 9;
  S_STD = 10;
  S_LABEL = 11;
  S_DEV = 12;
  S_WORD = 14;
  SLOT_INTERRUPT = 255;
  T_ID = 1;
  T_INT = 2;
  T_REAL = 3;
  T_STR = 4;
  T_PLUS = 5;
  T_MINUS = 6;
  T_EQ = 9;
  T_LPAR = 15;
  T_RPAR = 16;
  T_LBRA = 17;
  T_RBRA = 18;
  T_COMMA = 19;
  T_SEMI = 20;
  T_COLON = 21;
  T_ASSIGN = 22;
  T_DOT = 23;
  T_RANGE = 24;
  T_CARET = 25;
  T_ABSOLUTE = 32;
  T_ARRAY = 34;
  T_BEGIN = 35;
  T_CASE = 36;
  T_CONST = 37;
  T_END = 42;
  T_EXTERNAL = 43;
  T_FILE = 44;
  T_FORWARD = 46;
  T_FUNCTION = 47;
  T_LABEL = 52;
  T_OF = 56;
  T_OVERLAY = 58;
  T_PACKED = 59;
  T_PROCEDURE = 60;
  T_PROGRAM = 61;
  T_RECORD = 62;
  T_SET = 64;
  T_STRING = 67;
  T_TYPE = 70;
  T_VAR = 72;
  TIGHT_AGAIN = 99;
  TY_INT = 1;
  TY_CHAR = 3;
  TY_REAL = 5;
  TY_STR = 6;
  TY_SET = 8;
  TY_WORD = 11;
  TY_LONG = 13;
  W_UNIT = 1;
  W_USES = 2;
  W_ASM = 7;
  W_INTERRUPT = 8;
  W_CONSTRUCTOR = 9;
  W_DESTRUCTOR = 10;
  W_OPERATOR = 11;
  W_CLASS = 12;
  W_PROPERTY = 16;
  W_PRIVATE = 17;
  W_PUBLIC = 19;
  letters_: array[0..5] of byte = (70 { F }, 65 { A }, 73 { I }, 76 { L }, 69 { E }, 68 { D });
var
  pending: byte;
  naming: psym;
  far_block: byte;
  far_at: word;
  tp_cur: word;

procedure method_heading(owner: byte); forward;
function type_spec: byte; forward;
procedure block(self_: psym); forward;

{ large.c: something that may have ansistrings in it }
procedure tell(job: byte; x: byte; t: byte; at: word);
begin
  if large_used = 0 then exit;
  set_(O_GLOB, t, at);
  dropped := table_job_at(job, x);
end;

function ordinal(t: byte): byte;
begin
  Result := ord((cls(t) >= K_INT) and (cls(t) <= K_ENUM));
end;

{ names that share a type: how many; the first in *first }
function more: byte;
begin
  if (error <> 0) or (word_is <> 0) and (word_is < W_ASM) or (word_is >= W_CONSTRUCTOR) and (word_is
      <= W_OPERATOR) then exit(0);
  if (unit_sym <> nil) and (tok = T_END) then exit(0);
  Result := ord((tok <> T_BEGIN) and (tok <> T_LABEL) and (tok <> T_CONST) and (tok <> T_TYPE) and (tok <> T_VAR) and
      (tok <> T_PROCEDURE) and (tok <> T_FUNCTION) and (tok <> T_OVERLAY));
end;

{ the size so far; also what a variant has in its brackets }
function class_fields(owner: byte; at: word): word;
var
  s: psym;
  n, t: byte;
  most, part: word;
begin
  while (tok <> T_CASE) and (tok <> T_END) and (tok <> T_RPAR) and (error = 0) do begin
    if (word_is >= W_PRIVATE) and (word_is <= W_PUBLIC) then begin  { (nobody looks whether it is kept) }
      next;
      if tok = T_COLON then next;
      continue;
    end;
    if (tok = T_PROCEDURE) or (tok = T_FUNCTION) or (word_is = W_CONSTRUCTOR) or (word_is = W_DESTRUCTOR) then begin
      types[owner].size := at;  { (one may have the whole record as a parameter) }
      method_heading(owner);
      if types[owner].hi_ <> 0 then begin
        continue;  { (in a class more fields may follow) }
      end;
      if (tok <> T_PROCEDURE) and (tok <> T_FUNCTION) and (word_is <> W_PROPERTY) and ((word_is < W_PRIVATE) or
          (word_is > W_PUBLIC)) then exit(at);
      continue;
    end;
    if word_is = W_PROPERTY then begin
      dropped := object_job(10, owner, 0);
      continue;
    end;
    n := name_list(owner, S_FIELD, @s);
    need(T_COLON, 2);
    t := type_spec;
    if t = owner then err(36);
    if error <> 0 then exit(at);
    while n <> 0 do begin
      s^.typ := t;
      s^.val_ := at;
      tell(JOB_FIELD, owner, t, at);
      inc(at, types[t].size);
      s := follow(s);
      dec(n);
    end;
    if tok <> T_SEMI then exit(at);
    next;
  end;
  if tok <> T_CASE then exit(at);
  next;
  need_name;
  if error <> 0 then exit(at);
  s := find(0);
  if (s <> nil) and (s^.kind = S_TYPE) then begin
    t := s^.typ;
    next;
  end else begin
    s := add(owner, S_FIELD, 0, at);
    next;
    need(T_COLON, 2);
    t := type_spec;
    s^.typ := t;
    inc(at, types[t].size);
  end;
  if ordinal(t) = 0 then begin
    err(30);
    exit(at);
  end;
  need(T_OF, 15);
  most := at;
  while (tok <> T_END) and (tok <> T_RPAR) and (error = 0) do begin
    while true do begin
      if host(constant) <> host(t) then err(44);
      next;
      if tok = T_RANGE then begin
        next;
        dropped := constant;
        next;
      end;
      if tok <> T_COMMA then break;
      next;
    end;
    need(T_COLON, 2);
    need(T_LPAR, 4);
    inc(variant);
    part := class_fields(owner, at);
    dec(variant);
    if part > most then most := part;
    need(T_RPAR, 5);
    if tok <> T_SEMI then break;
    next;
  end;
  Result := most;
end;

{ behind "[", or the comma in it }
function array_of: byte;
var
  i, t, e: byte;
  n, each: word;
begin
  next;
  if (tok <> T_ID) and (tok <> T_INT) and (tok <> T_STR) and (tok <> T_MINUS) and (tok <> T_PLUS) and (tok
      <> T_LPAR) then begin
    err(30);
    exit(0);
  end;
  i := type_spec;
  if error <> 0 then exit(0);
  if ordinal(i) = 0 then begin
    err(30);
    exit(0);
  end;
  if i = TY_WORD then begin
    err(98);
    exit(0);
  end;
  t := new_type(K_ARRAY, 0, 0, 0, 0);
  if tok = T_COMMA then e := array_of
  else begin
    need(T_RBRA, 9);
    need(T_OF, 15);
    e := type_spec;
  end;
  if error <> 0 then exit(t);
  n := types[i].hi_ - types[i].lo_ + 1;
  each := types[e].size;
  if each <> 0 then if (n = 0) or (n > word(40000 div each)) then err(98);
  types[t].base := e;
  types[t].index := i;
  types[t].size := n * each;
  Result := t;
end;

function type_spec: byte;
var
  s, own: psym;
  t, k, v1_, v2_: byte;
  lo_: integer;
begin
  s := nil;
  own := naming;
  naming := nil;
  if error <> 0 then exit(0);
  if tok = T_PACKED then next;
  case tok of
    T_ID: begin
      s := find(0);
      if s = nil then begin
        err(36);
        exit(0);
      end;
      if s^.kind = S_TYPE then begin
        next;
        exit(s^.typ);
      end;
      if (s^.kind = S_WORD) and (word_is = W_CLASS) then begin
        job_sym := own;
        lacks;
        exit(object_job(JOB_CLASS_TYPE, 0, 0));
      end;
    end;
    T_LPAR: exit(enumeration);
    T_CARET: begin
      next;
      t := new_type(K_PTR, 0, 2, 0, 0);
      need_name;
      if error <> 0 then exit(t);
      s := find(0);
      if s = nil then begin  { it comes later in the same list }
        k := new_type(K_NONE, 0, 0, 0, 0);
        s := add(0, S_TYPE, k, 0);
        s^.flag := F_FORWARD;
        inc(pending);
      end else if (s^.kind = S_TYPE) and (s^.typ = 0) then begin  { a pointer in it to its own kind }
        s^.typ := new_type(K_NONE, 0, 0, 0, 0);
        s^.flag := F_FORWARD;
        inc(pending);
      end;
      if s^.kind <> S_TYPE then begin
        err(36);
        exit(t);
      end;
      types[t].base := s^.typ;
      next;
      exit(t);
    end;
    T_STRING: begin
      next;
      if tok <> T_LBRA then begin
        exit(TY_STR);  { as long as one can be }
      end;
      next;
      if constant <> TY_INT then err(22);
      if (tval < 1) or (tval > 255) then err(49);
      lo_ := tval;
      next;
      need(T_RBRA, 9);
      exit(new_type(K_STRING, TY_CHAR, lo_ + 1, 0, lo_));
    end;
    T_PROCEDURE, T_FUNCTION: exit(heading_spec);
    T_ARRAY: begin
      next;
      if tok = T_OF then begin  { one that can grow }
        next;
        k := type_spec;
        if error <> 0 then v1_ := 0 else v1_ := table_job_at(JOB_GROWS, k);
        exit(v1_);
      end;
      if tok <> T_LBRA then begin
        err(8);
        exit(0);
      end;
      exit(array_of);
    end;
    T_RECORD: begin
      next;
      if (own <> nil) and (own^.typ <> 0) then begin  { pointers to it exist already }
        t := own^.typ;
        types[t].kind := K_RECORD;
      end else begin
        t := new_type(K_RECORD, 0, 0, 0, 0);
        if own <> nil then begin
          own^.typ := t;  { its methods and pointers may name it }
        end;
      end;
      types[t].index := t;
      types[t].size := class_fields(t, 0);
      need(T_END, 14);
      exit(t);
    end;
    T_SET: begin
      next;
      need(T_OF, 15);
      k := type_spec;
      if error <> 0 then exit(0);
      if ordinal(k) = 0 then begin
        err(30);
        exit(0);
      end;
      if (types[k].lo_ < 0) or (types[k].hi_ > 255) or (k = TY_WORD) then err(70);
      t := new_type(K_SET, k, 0, types[k].lo_, types[k].hi_);
      types[t].size := types[k].hi_ shr 3 - types[k].lo_ shr 3 + 1;
      exit(t);
    end;
    T_FILE: begin
      next;
      k := 0;
      lo_ := 128;  { without a type: the blocks of CP/M }
      if tok = T_OF then begin
        next;
        k := type_spec;
        if error <> 0 then exit(0);
        if (cls(k) = K_FILE) or (large_used <> 0) and (table_job_at(JOB_HAS, k) <> 0) then begin
          err(68);
          exit(0);
        end;
        lo_ := integer(types[k].size);
      end;
      exit(new_type(K_FILE, k, FILE_SIZE, lo_, 0));
    end;
  end;
  if (tok <> T_INT) and (tok <> T_REAL) and (tok <> T_STR) and (tok <> T_MINUS) and (tok <> T_PLUS) and (tok
      <> T_ID) and (tok <> T_CARET) then begin
    { a part of the whole numbers, or of something else that can be counted }
    err(36);
    exit(0);
  end;
  if (tok = T_ID) and (s^.kind <> S_CONST) then begin
    err(36);
    exit(0);
  end;
  t := constant;
  lo_ := tval;
  if error <> 0 then exit(0);
  if (ordinal(t) = 0) and (cls(t) <> K_LONG) then begin
    err(51);
    exit(0);
  end;
  next;
  need(T_RANGE, 11);
  k := constant;
  if error <> 0 then exit(0);
  if ((cls(t) = K_LONG) or (cls(k) = K_LONG)) and (is_number(t) <> 0) and (is_number(k) <> 0) then begin  { (such a
      one is not a part, but all of them) }
    next;
    exit(TY_LONG);
  end;
  if host(k) <> host(t) then begin
    err(44);
    exit(0);
  end;
  if (t = TY_WORD) or (k = TY_WORD) then begin
    err(56);
    exit(0);
  end;
  if tval < lo_ then begin
    err(52);
    exit(0);
  end;
  if (cls(t) = K_INT) and ((lo_ < 0) or (tval > 255)) then v2_ := 2 else v2_ := 1;
  k := new_type(cls(t), host(t), v2_, lo_, tval);
  next;
  Result := k;
end;

function far_further: byte;
var
  v1_: byte;
begin
  if far_more = 0 then exit(0);
  repeat
    inc(far_more);
  until (far_more <> 46) and (far_more <> 51) and (far_more <> 54) and (far_more <> 55) and (far_more <> 58);
  if far_more < M_FAR_LAST then v1_ := far_more else v1_ := 0;
  Result := v1_;
end;

function far_next: byte;
begin
  if (far_mode and 8 = 0) and (pictures = 0) and (far_pic <> 16) then begin
    inc(far_pic);
    exit(15 + far_pic);
  end;
  if far_low < lo(text_high + 3) then exit(far_further);
  if far_low < lo(text_high + 3) then begin
    exit(0);  { (some room for the texts of units that are still to come) }
  end;
  dec(far_low);
  Result := far_low;
end;

{ what stands for a procedure whose body comes later, or lies elsewhere }
procedure stub(self_: psym);
begin
  if self_^.lev = 1 then tp_here;
  self_^.val_ := here;
  self_^.flag := self_^.flag or (F_PLACED or F_JUMP);
  if (far_mode <> 0) and (unit_now <> 0) and (self_^.lev = 1) then begin
    self_^.flag := self_^.flag or F_FAR;
    jsr(RT_FARCALL);
    b1(0);
    w2(0);
  end else b3($4c, 0);
end;

procedure stub_or_not(self_: psym);
var
  wanted: byte;
begin
  if (tight <> 0) and (self_^.lev = 1) then begin
    wanted := tp_new;
    self_^.ext := tp_last;
    if (wanted = 0) and (self_^.slot = 0) then begin
      self_^.val_ := here;
      self_^.flag := self_^.flag or F_PLACED;
      exit;
    end;
  end;
  stub(self_);
end;

{ 0: there is no block left, so it stays here }
function go_far(self_: psym): byte;
var
  room, wanted: word;
  i: byte;
begin
  room := M_FAR_END - far_at;
  wanted := 512 shl (far_mode and 7);
  if tight <> 0 then begin
    wanted := far_size(tp_cur);
    if wanted = 0 then wanted := 1024;
  end;
  if (far_block = 0) or (room < wanted) then begin
    i := far_next;
    if i = 0 then exit(0);
    far_block := i;
    far_at := M_FAR_AT;
  end;
  if self_^.flag and F_JUMP = 0 then stub(self_);
  code_put(self_^.val_ + 3, far_block);
  near_here := here;
  here := far_at;
  far_fresh := ord(far_at = M_FAR_AT);
  tight_over := 0;
  far_now := far_block;
  Result := 1;
end;

procedure go_near;
var
  v1_: word;
begin
  if tight <> 0 then begin
    if tight_over <> 0 then v1_ := M_FAR_END - M_FAR_AT else v1_ := word(here - far_at);
    far_was(tp_cur, v1_);
  end;
  far_at := here;
  here := near_here;
  far_now := 0;
end;

{ ---- constants, plain ones and those with a type ---- }
procedure constants;
var
  s, o: psym;
  at: word;
  block_, t, i, n: byte;
  p: pbyte;
begin
  next;
  repeat
    need_name;
    if error <> 0 then exit;
    s := add(0, S_CONST, TY_INT, 0);
    next;
    if tok = T_ASSIGN then err(36);
    if tok = T_COLON then begin
      next;
      t := type_spec;
      need(T_EQ, 6);
      if error <> 0 then exit;
      s^.kind := S_VAR;
      s^.typ := t;
      at := here;
      block_ := far_now;
      if block_ <> 0 then begin  { its value stays in sight: other procedures may get its address }
        here := near_here;
        far_now := 0;
      end;
      s^.val_ := here;
      s^.flag := F_STATIC;
      typed(t);
      if block_ <> 0 then begin
        near_here := here;
        here := at;
        far_now := block_;
      end;
    end else begin
      need(T_EQ, 2);
      if tok = T_ID then begin  { (only here a name that is no constant is a missing semicolon) }
        o := find(0);
        if o = nil then begin
          err(1);
          exit;
        end;
        if (o^.kind <> S_CONST) and (o^.kind <> S_STD) then begin
          err(1);
          exit;
        end;
      end else if (tok <> T_INT) and (tok <> T_REAL) and (tok <> T_STR) and (tok <> T_MINUS) and (tok <> T_PLUS) and
          (tok <> T_CARET) then begin
        err(1);
        exit;
      end;
      t := constant;
      if error <> 0 then exit;
      s^.typ := t;
      s^.val_ := tval;
      s^.ext := thigh;
      p := behind(s);
      if t = TY_REAL then begin
        i := 0;
        while i <> 6 do begin
          p[i] := treal[i];
          inc(i);
        end;
        reserve(6);
      end else if t = TY_STR then begin
        n := tstr[0];
        p[0] := n;
        i := 0;
        while i <> n do begin
          inc(i);
          p[i] := tstr[i];
        end;
        reserve(n);
        reserve(1);
      end;
      next;
    end;
    need(T_SEMI, 1);
  until more = 0;
end;

procedure type_list;
var
  s: psym;
  a, b: ptyp;
  t: byte;
begin
  next;
  repeat
    need_name;
    if error <> 0 then exit;
    s := find(0);
    if (s = nil) or (s^.lev <> level) or (s^.flag and F_FORWARD = 0) or (s^.kind <> S_TYPE) then s := add(0, S_TYPE,
        0, 0);
    next;
    need(T_EQ, 6);
    naming := s;
    t := type_spec;
    if error <> 0 then exit;
    if class_waits <> 0 then begin
      class_waits := 0;
      if s^.flag and F_FORWARD = 0 then inc(pending);
      s^.flag := F_FORWARD;
    end else if s^.flag and F_FORWARD <> 0 then begin  { pointers to it exist already }
      a := @types[s^.typ];
      b := @types[t];
      a^.kind := b^.kind;
      a^.base := b^.base;
      a^.index := b^.index;
      a^.size := b^.size;
      a^.lo_ := b^.lo_;
      a^.hi_ := b^.hi_;
      s^.flag := 0;
      dec(pending);
    end else s^.typ := t;
    need(T_SEMI, 1);
  until more = 0;
  if pending <> 0 then err(42);
end;

procedure value_begins(here_: byte);
begin
  if here_ <> 0 then exit;
  if first_value <> 0 then patch(last_value, here)
  else first_value := here;
end;

procedure value_ends(here_: byte);
begin
  if here_ = 0 then last_value := jump_long(0);
end;

{ what a variable is that is made for E; 0: that cannot be }
function type_of_value: byte;
var
  k: byte;
begin
  k := cls(found.t);
  if (found.k = O_TEXT) or (k = K_STRING) then exit(TY_STR);
  if (k >= K_INT) and (k <= K_ENUM) then exit(whole_type(found.t));
  if (found.t = TY_SET) or (k = K_FILE) or (k = K_NONE) then exit(0);
  Result := found.t;
end;

{ = or := is in hand;  t: of which type, 0: that has to be found }
procedure value(s: psym; t: byte; here_: byte);
var
  v: opnd;
  over, at, v1_: word;
  k: byte;
begin
  k := cls(t);
  next;
  if k = K_FILE then begin
    err(61);
    exit;
  end;
  if (tok = T_LPAR) and ((k = K_ARRAY) or (k = K_RECORD)) then begin  { its bytes, and then they are copied }
    if here_ <> 0 then v1_ := jump(0) else v1_ := 0;
    over := v1_;
    at := here;
    typed(t);
    if error <> 0 then exit;
    if here_ <> 0 then land(over, here);
    value_begins(here_);
    set_(O_GLOB, t, at);
  end else begin
    value_begins(here_);
    s^.kind := S_DEV;  { (it cannot be used in its own value) }
    if t <> 0 then value_for(t)
    else begin
      expr;
      if error <> 0 then exit;
      t := type_of_value;
      if t = 0 then begin
        err(61);
        exit;
      end;
      conform(t);
    end;
    if error <> 0 then exit;
  end;
  hidden(@v, t);
  s^.kind := S_VAR;
  s^.typ := t;
  s^.val_ := v.v;
  store(@v);
  value_ends(here_);
end;

{ some names, and what they are;  here_: among the statements }
procedure group_of(here_: byte);
var
  s: psym;
  n, t: byte;
begin
  n := name_list(0, S_VAR, @s);
  if (tok = T_ASSIGN) and (error = 0) then begin
    if n <> 1 then begin
      err(61);
      exit;
    end;
    value(s, 0, here_);
    exit;
  end;
  need(T_COLON, 2);
  t := type_spec;
  if error <> 0 then exit;
  if (tok = T_EQ) or (tok = T_ASSIGN) then begin
    if n <> 1 then begin
      err(61);
      exit;
    end;
    value(s, t, here_);
    exit;
  end;
  if tok = T_ABSOLUTE then begin  { in the place of another one }
    if n <> 1 then begin
      err(75);
      exit;
    end;
    job_sym := s;
    absolute_(t);
    exit;
  end;
  while n <> 0 do begin
    s^.typ := t;
    s^.val_ := room_for(types[t].size);
    tell(JOB_NOTE, 0, t, s^.val_);
    s := follow(s);
    dec(n);
  end;
end;

{ (oscar64: a continue in a do ... while goes back to the do, and does not ask whether to go on) }
procedure variables;
begin
  next;
  repeat
    group_of(0);
    need(T_SEMI, 1);
  until more = 0;
end;

procedure declare_here;
begin
  next;
  group_of(1);
end;

{ behind the name }
procedure rest_of_heading(self_: psym; is_function: byte);
var
  t, k: byte;
begin
  parameters(self_);
  if is_function = 0 then exit;
  need(T_COLON, 2);
  if error <> 0 then exit;
  t := named_type;
  if error <> 0 then exit;
  k := cls(t);
  if k = K_FILE then begin
    err(48);
    exit;
  end;
  self_^.typ := t;
  next;
end;

{ in a record: its body comes later }
procedure method_heading(owner: byte);
var
  self_: psym;
  mark_: word;
  is_function, create, slot, abstract_: byte;
begin
  is_function := ord(tok = T_FUNCTION);
  create := ord(word_is = W_CONSTRUCTOR);
  slot := ord(word_is = W_DESTRUCTOR);
  next;
  need_name;
  if error <> 0 then exit;
  dropped := object_job(13, owner, 0);
  self_ := add(owner, S_PROC, 0, 0);
  if ((slot <> 0) or (create <> 0)) and (types[owner].hi_ = 0) then err(224);
  next;
  mark_ := names_top;
  inc(level);
  params_size := 2;
  rest_of_heading(self_, is_function);
  dec(level);
  if tok <> T_END then need(T_SEMI, 1);
  job_sym := self_;
  abstract_ := object_job(14, slot, owner);
  if error <> 0 then exit;
  names_drop(mark_, self_^.n);
  if abstract_ <> 0 then begin  { whoever calls that is told so }
    self_^.val_ := here;
    self_^.flag := self_^.flag or F_PLACED;
    b2($a9, 150);
    jsr(RT_RTERROR);
    exit;
  end;
  stub_or_not(self_);
  self_^.flag := self_^.flag or F_FORWARD;
  if create <> 0 then self_^.flag := self_^.flag or F_CREATE;
  inc(open_forwards);
end;

{ the name in hand: failed }
function is_failed: byte;
var
  i: byte;
begin
  if tname_len <> 6 then exit(0);
  i := 0;
  while i <> 6 do begin
    if tname[i] <> letters_[i] then exit(0);
    inc(i);
  end;
  Result := 1;
end;

procedure procedure_(outer: psym; is_function: byte);
var
  self_, p, q, outer_function, outer_method: psym;
  start, mark_, outer_locals, outer_exits, outer_first, outer_last: word;
  vector, fails, types_before, n, outer_labels, outer_forwards, keep, k, owner, outer_self, outer_lev: byte;
begin
  vector := 0;
  outer_locals := local_n;
  outer_exits := exits;
  outer_first := first_value;
  outer_last := last_value;
  outer_function := in_function;
  outer_labels := open_labels;
  outer_forwards := open_forwards;
  owner := 0;
  outer_self := self_t;
  outer_lev := self_lev;
  outer_method := self_method;
  if outer <> nil then if outer^.flag and F_PLACED = 0 then stub(outer);  { its own body comes later: until then a
      jump stands for it }
  next;
  fails := ord((bare <> 0) and (level = 1) and (is_failed <> 0));
  own_heading := ord(is_function = 2);
  if own_heading <> 0 then begin
    if own_begins <> 0 then self_ := job_sym
    else self_ := nil;
  end else begin
    need_name;
    if error <> 0 then exit;
    self_ := find(0);
  end;
  if error <> 0 then exit;
  keep := 0;
  params_size := 0;
  if (self_ <> nil) and (self_^.kind = S_TYPE) and (lin[at] = ord('.')) then begin  { TVec2.Add }
    self_t := self_^.typ;
    if is_class(self_t) <> 0 then self_t := types[self_t].base;
    next;
    next;
    if (tok <> T_ID) or (cls(self_t) <> K_RECORD) then begin
      err(217);
      exit;
    end;
    owner := types[self_t].index;
    self_ := find(owner);
    self_method := self_;
    if (self_ = nil) or (self_^.flag and F_FORWARD = 0) or (self_^.unit_ <> unit_now) or (self_^.lev <> level) then
        begin
      err(217);
      exit;
    end;
    self_lev := level + 1;
    params_size := 2;
  end;
  if self_ <> nil then if (self_^.kind = S_PROC) and (self_^.unit_ = unit_now) and (self_^.lev = level) and
      (self_^.flag and F_FORWARD <> 0) then keep := 1;
  if keep <> 0 then begin  { the heading was there already }
    next;
    self_^.flag := self_^.flag xor F_FORWARD;
    dec(open_forwards);
    dec(outer_forwards);
    inc(level);
    mark_ := names_top;
    p := follow(self_);
    if (tok = T_LPAR) or (tok = T_COLON) then begin  { and here it is again: the same, but for the names }
      n := self_^.n;
      self_^.n := 0;
      parameters(self_);
      if error <> 0 then exit;
      if self_^.n <> n then begin
        err(207);
        exit;
      end;
      q := names_at(mark_);
      while n <> 0 do begin
        if (p^.kind <> q^.kind) or (p^.typ <> q^.typ) then begin
          err(207);
          exit;
        end;
        p := follow(p);
        q := follow(q);
        dec(n);
      end;
      k := 0;
      if tok = T_COLON then begin
        next;
        k := named_type;
        next;
      end;
      if error <> 0 then exit;
      if k <> self_^.typ then begin
        err(207);
        exit;
      end;
      n := 0;
    end else begin
      n := self_^.n;
      names_again(p, n);
    end;
    n := 0;
  end else begin
    self_ := add(0, S_PROC, 0, 0);
    next;
    mark_ := names_top;
    inc(level);
    if level > 8 then err(99);
    rest_of_heading(self_, is_function);
    n := self_^.n;
    if own_heading <> 0 then begin
      job_sym := self_;
      own_named;
    end;
  end;
  own_heading := 0;
  need(T_SEMI, 1);
  if error <> 0 then exit;
  if word_is = W_INTERRUPT then begin  { called by the machine }
    if (self_^.n <> 0) or (self_^.typ <> 0) or (level <> 2) then begin
      err(216);
      exit;
    end;
    self_^.slot := SLOT_INTERRUPT;
    next;
    if (bare <> 0) and (tok = T_INT) then begin  { interrupt $FFFE: and there its address goes }
      vector := lo(lo(tval) - $f8) shr 1;
      if (word(tval) < 65530) or (lo(tval) and 1 <> 0) or (vector > 3) then begin
        err(233);
        exit;
      end;
      next;
    end;
    need(T_SEMI, 1);
  end;
  types_before := type_n;
  if (tok = T_FORWARD) or (in_interface <> 0) then begin
    if tok = T_FORWARD then begin
      next;
      need(T_SEMI, 1);
    end;
    stub_or_not(self_);
    self_^.flag := self_^.flag or F_FORWARD;
    inc(open_forwards);
    inc(outer_forwards);
  end else if (tok = T_EXTERNAL) or (tok = T_OVERLAY) then err(200)
  else begin
    start := here;
    if (tight <> 0) and (level = 2) then begin
      if self_^.flag and (F_JUMP or F_PLACED) <> 0 then begin
        tp_cur := self_^.ext;
        k := tp_is_used(tp_cur);
      end else begin
        k := tp_new;
        tp_cur := tp_last;
      end;
      if fails <> 0 then begin  { (the pieces in front of the program call it) }
        if (self_^.n <> 2) or (self_^.typ <> 0) then begin
          err(216);
          exit;
        end;
        k := 1;
      end;
      if (k = 0) and (self_^.slot = 0) then tp_away := 1;
    end;
    local_n := params_size + 2;
    if self_^.typ <> 0 then begin
      self_^.ext := local_n;
      inc(local_n, types[self_^.typ].size);
    end;
    exits := 0;
    open_labels := 0;
    open_forwards := 0;
    first_value := 0;
    if self_^.typ <> 0 then in_function := self_;
    if owner <> 0 then begin
      tname[0] := ord('S');
      tname[1] := ord('E');
      tname[2] := ord('L');
      tname[3] := ord('F');
      tname_len := 4;
      k := hi_of(self_t);
      if k <> 0 then dropped_psym := add(0, S_CVAL, k, 0)
      else dropped_psym := add(0, S_REF, self_t, 0);
    end;
    deeper(5);
    k := ord((far_mode <> 0) and (unit_now <> 0) and (level = 2) and (self_^.slot <> SLOT_INTERRUPT));
    if tp_away <> 0 then k := 0;
    if (k <> 0) and (far_mode and 16 = 0) and (word(data_top - here) > 16384) then k := 0;
    if k <> 0 then k := go_far(self_);
    block(self_);
    if k <> 0 then go_near();
    if fails <> 0 then bare_failed := self_^.val_;
    if vector <> 0 then begin
      bare_vector[vector - 1] := self_^.val_;
      bare_vectors := 1;
    end;
    if (level = 2) and (tp_away <> 0) then begin
      tp_away := 0;
      if error = 0 then here := start;
      dropped := label_;
    end;
    dec(deep, 5);
    need(T_SEMI, 1);
  end;
  if error <> 0 then exit;
  names_drop(mark_, n);
  type_n := types_before;
  dec(level);
  local_n := outer_locals;
  exits := outer_exits;
  first_value := outer_first;
  last_value := outer_last;
  in_function := outer_function;
  self_t := outer_self;
  self_lev := outer_lev;
  self_method := outer_method;
  open_labels := outer_labels;
  open_forwards := outer_forwards;
end;

procedure declarations(self_: psym);
begin
  while true do begin
    if error <> 0 then exit;
    case tok of
      T_LABEL: begin
        repeat
          next;
          if tok = T_INT then number_name
          else need_name;
          if error <> 0 then exit;
          dropped_psym := add(0, S_LABEL, 0, 0);
          next;
        until tok <> T_COMMA;
        need(T_SEMI, 1);
        continue;
      end;
      T_CONST: begin
        constants;
        continue;
      end;
      T_TYPE: begin
        type_list;
        continue;
      end;
      T_VAR: begin
        variables;
        continue;
      end;
      T_PROCEDURE: begin
        procedure_(self_, 0);
        continue;
      end;
      T_FUNCTION: begin
        procedure_(self_, 1);
        continue;
      end;
      T_OVERLAY: begin
        err(200);
        exit;
      end;
      T_ID: begin
        if word_is = W_OPERATOR then begin
          procedure_(self_, 2);
          continue;
        end;
        if (word_is = W_CONSTRUCTOR) or (word_is = W_DESTRUCTOR) then begin
          procedure_(self_, 0);
          continue;
        end;
      end;
    end;
    exit;
  end;
end;

procedure block(self_: psym);
var
  params: word;
  k: byte;
begin
  params := params_size;
  calls_begin;
  declarations(self_);
  if error <> 0 then exit;
  calls_begin;
  if tok <> T_BEGIN then begin
    err(12);
    exit;
  end;
  if open_forwards <> 0 then begin
    err(73);
    exit;
  end;
  if self_ <> nil then begin
    if (self_^.flag and F_FAR <> 0) and (far_now <> 0) then patch(self_^.val_ + 4, here)
    else if self_^.flag and F_FAR <> 0 then begin  { there was still room for it here }
      code_put(self_^.val_, $4c);
      patch(self_^.val_ + 1, here);
    end else if self_^.flag and F_JUMP <> 0 then patch(self_^.val_ + 1, here)
    else begin
      self_^.val_ := here;
      if level = 2 then tp_here;
    end;
    self_^.flag := self_^.flag or (F_PLACED or F_OPEN);
    if self_^.slot = SLOT_INTERRUPT then dropped := object_job(JOB_INTERRUPT_BEGINS, 0, 0);
    found.v := params;
    job_sym := self_;
    dropped := table_job_at(JOB_ENTERS, 0);
    tight_procedure;
  end else code_main := here;
  if first_value <> 0 then begin
    b3($4c, first_value);
    patch(last_value, here);
  end;
  compound;
  if open_labels <> 0 then begin
    err(40);
    exit;
  end;
  chain_here(exits);
  if self_ = nil then begin
    b3($4c, rt(RT_HALT));
    if large_used <> 0 then dropped := table_job_at(JOB_PROGRAM_ENDS, 0);
    exit;
  end;
  calls_begin;
  k := 0;
  self_^.flag := self_^.flag and lo(not F_OPEN);
  if self_^.typ <> 0 then begin
    k := cls(self_^.typ);
    set_(O_LOC, self_^.typ, self_^.ext);
    found.lev := level;
    if (k = K_ARRAY) or (k = K_RECORD) or (k = K_SET) then address
    else if k <> K_STRING then load;
  end;
  job_sym := self_;
  if large_used <> 0 then dropped := table_job_at(JOB_LEAVES, 0);
  dropped := table_job_at(JOB_LEFT, k);
  job_sym := self_;
  if large_used <> 0 then dropped := table_job_at(JOB_ENDED, 0);
end;

function compile(first: word; stop: word): byte;
var
  v1_: word;
begin
  here := first;
  if far_mode <> 0 then v1_ := M_TOP_FAR else v1_ := M_TOP;
  data_top := v1_;
  far_now := 0;
  far_low := FAR_TOP;
  far_pic := 0;
  far_over := 0;
  far_block := 0;
  if far_more <> 0 then far_more := 39;
  if tight <> 0 then tight_begins;
  pictures := 0;
  stop_at := stop;
  names_begin;
  level := 1;
  pending := 0;
  naming := nil;
  class_waits := 0;
  open_forwards := 0;
  params_size := 0;
  first_value := 0;
  code_main := 0;
  statements_begin;
  expr_begin;
  scan_begin;
  bare_begin;
  next;
  bare_pieces;
  if error <> 0 then exit(error);
  if word_is = W_UNIT then begin
    unit_alone;
    if error <> 0 then exit(error);
    code_main := here;
    if first_value <> 0 then begin
      b3($4c, first_value);
      patch(last_value, here);
    end;
    b3($4c, RT_HALT);
    exit(error);
  end;
  if tok = T_PROGRAM then begin
    next;
    need_name;
    next;
    if tok = T_LPAR then begin
      repeat
        next;
        if tok <> T_ID then err(41);
        next;
      until tok <> T_COMMA;
      need(T_RPAR, 5);
    end;
    need(T_SEMI, 1);
  end;
  if word_is = W_USES then uses_;
  block(nil);
  if (error = 0) and (tok <> T_DOT) then err(10);
  bare_ends;
  Result := error;
end;

{ The same with tight code: again and again, until nothing changes any more }
function compile_tight(first: word): byte;
var
  e, n: byte;
begin
  n := 0;
  far_mode := 0;
  tight := 0;
  while true do begin
    inc(n);
    if n = 60 then exit(98);
    if (far_over = 0) or (tight = 0) then begin
      inc(tight);  { (what did not fit gets more room, and the rest is as it was) }
    end;
    if (tight = 1) and (far_over = 0) then far_sizes_begin;
    src_begin;
    e := compile(first, 0);
    if bare <> 0 then begin
      if e <> 0 then exit(e);
      if bare_done <> 0 then exit(0);
      continue;
    end;
    if (e = 0) and (far_over = 0) and (far_mode = 0) and (unit_n <> 0) and (word(data_top - here) <= 1024) then e := 98;
    if (e = 0) and (far_over = 0) and (far_mode <> 0) and (far_mode and 16 = 0) and (word(data_top
        - here) < 12288) then begin
      e := 98;  { rather more room for the stack }
    end;
    if e <> 0 then begin
      if (e <> 98) or (unit_n = 0) then exit(e);
      if (pictures <> 0) and (far_pic <> 0) and (far_mode and 8 = 0) then far_mode := far_mode or 8
      else if far_mode = 0 then far_mode := 1
      else if far_mode and 16 = 0 then far_mode := far_mode or 16
      else exit(e);
      tight := 0;
      far_over := 0;
    end else if (far_over = 0) and (tight > 2) and (tight_failed = 0) and ((tight_changed = 0) or (tight_wanted
        = 2)) then exit(0);
  end;
end;

function compile_all(first: word; stop: word; block_: byte; mode: byte): byte;
var
  e: byte;
begin
  tight := 0;
  if mode = 255 then bare := 0;
  if (tight_wanted <> 0) or (bare <> 0) then begin
    if mode = 255 then exit(compile_tight(first));
    tight := TIGHT_AGAIN;
  end;
  far_mode := mode;
  stop_block := block_;
  if mode <> 255 then begin
    src_begin;
    exit(compile(first, stop));
  end;
  far_mode := 0;
  while true do begin
    src_begin;
    e := compile(first, stop);
    if (bare <> 0) and ((e = 0) or (e = 98)) then exit(compile_tight(first));
    if (unit_n = 0) or (e <> 0) and (e <> 98) then exit(e);
    if e = 0 then begin
      if (far_mode <> 0) or (word(data_top - here) > 1024) then exit(0);
      far_mode := 1;  { nothing would be left for the program to work with }
    end else if (pictures <> 0) and (far_pic <> 0) then far_mode := far_mode or 8
    else if far_mode = 0 then far_mode := 1
    else if (far_over <> 0) and (far_mode and 7 <> 4) then inc(far_mode)
    else if far_mode and 16 = 0 then far_mode := far_mode or 16
    else exit(e);
  end;
end;

begin
  go_class_fields := class_fields;
  go_declare_here := declare_here;
  go_declarations := declarations;
end.
