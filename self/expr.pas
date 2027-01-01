unit Expr;
{ expr.c: expressions.  The left operand waits on the 65C02's stack (whole numbers, addresses) or on the program's
  own (reals, strings, sets) while the right one is worked out.  When the right one turns out to be a constant or a
    simple variable, the waiting is taken back: see pair(). }
{$B-,R-}
interface
uses Kinds, Scan, Names, Gen, Little, Arrays, Large, Words;

const
  pi_bytes: array[0..5] of byte = ($82, $21, $a2, $da, $f, $49);
function find_member(owner: byte): psym;
function in_with: byte;
function known: psym;
function plain(t: byte): byte;
procedure open_high;
procedure call_known(s: psym);
procedure variable(s: psym);
function open_array(t: byte): byte;
function letters(t: byte): byte;
function a_heading(t: byte): byte;
function is_class(t: byte): byte;
function hi_of(t: byte): byte;
function lo_of(t: byte): byte;
function table_of(t: byte): word;
function gives_back(t: byte): byte;
procedure value_for(t: byte);
function set_base: byte;
procedure whole(n: byte);
procedure condition;
function counted(t: byte): byte;
function whole_thing(t: byte): byte;
procedure one_unsigned(l: popnd);
procedure apply(op: byte);
procedure is_true(branch: byte);
procedure by_order(op: byte);
procedure rest_of_text;
procedure real_constant(v: pbyte);
procedure call_or_not;
procedure factor;
procedure first_string;
procedure one_more;
procedure expr;
procedure no_arguments;
procedure leave_tries(n: byte);
procedure target(l: popnd);
function a_variable(n: byte): psym;
procedure again(v: popnd);
procedure keep_address(v: popnd);
procedure numbers(what: byte; n: byte);
procedure expr_begin;
function name_list(owner: byte; kind: byte; first: ppsym): byte;
function place_of(kind: byte; t: byte): word;
function named_type: byte;
function listed(first: byte; i: byte): pbyte;

implementation

const
  F_STATIC = 16;
  HIT_SELF = 255;
  JOB_INDEX = 0;
  JOB_LETTER = 1;
  JOB_FREE_OBJECT = 3;
  JOB_INHERITED = 4;
  JOB_FAR_KEEP = 9;
  JOB_IS_FREE = 9;
  JOB_JOINED = 12;
  JOB_BEHIND = 13;
  K_INT = 1;
  K_CHAR = 2;
  K_BOOL = 3;
  K_ENUM = 4;
  K_STRING = 6;
  K_ARRAY = 7;
  K_RECORD = 8;
  K_SET = 9;
  K_PTR = 10;
  K_ANSI = 12;
  K_DYN = 13;
  K_Q8 = 14;
  K_LONG = 15;
  O_CONST = 0;
  O_GLOB = 1;
  O_LOC = 2;
  O_ADR = 3;
  O_IDX = 4;
  O_AX = 5;
  O_FAC = 6;
  O_STK = 7;
  O_COND = 8;
  O_LIST = 9;
  O_TEXT = 10;
  O_HWY = 12;
  O_FAR = 13;
  P_FUNCTIONS = 64;
  P_RESULT = 113;
  P_AT = 116;
  RT_FAR = $390;
  RT_FLIT = $1c30;
  RT_GCALL = $1103;
  RT_L_NOT = $c2;
  RT_PUSH2 = $8d0;
  RT_R = $28;
  RT_SCAT = $1586;
  RT_SCATC = $14fd;
  RT_SCATT = $1580;
  RT_SCHR = $14f4;
  RT_SETIN = $1809;
  RT_SPUSH = $14d1;
  RT_TRYOUT = $1b09;
  S_CONST = 1;
  S_TYPE = 2;
  S_VAR = 3;
  S_REF = 4;
  S_CVAL = 5;
  S_CREF = 6;
  S_FIELD = 7;
  S_PROP = 8;
  S_PROC = 9;
  S_STD = 10;
  S_WORD = 14;
  T_ID = 1;
  T_INT = 2;
  T_REAL = 3;
  T_STR = 4;
  T_PLUS = 5;
  T_MINUS = 6;
  T_STAR = 7;
  T_SLASH = 8;
  T_EQ = 9;
  T_NE = 10;
  T_LT = 11;
  T_GE = 12;
  T_GT = 13;
  T_LE = 14;
  T_LPAR = 15;
  T_RPAR = 16;
  T_LBRA = 17;
  T_RBRA = 18;
  T_COMMA = 19;
  T_DOT = 23;
  T_CARET = 25;
  T_AT = 30;
  T_AND = 33;
  T_DIV = 38;
  T_IN = 50;
  T_MOD = 53;
  T_NIL = 54;
  T_NOT = 55;
  T_OR = 57;
  T_SHL = 65;
  T_SHR = 66;
  T_STRING = 67;
  T_XOR = 75;
  TY_NONE = 0;
  TY_INT = 1;
  TY_CHAR = 3;
  TY_BOOL = 4;
  TY_REAL = 5;
  TY_STR = 6;
  TY_NIL = 7;
  TY_SET = 8;
  TY_MEM = 10;
  TY_WORD = 11;
  TY_ANSI = 17;
  TY_WIDE = 18;
  TY_UNI = 19;
  W_INHERITED = 20;
  W_IS = 21;
  W_AS = 22;
var
  with_hit: byte;
  result_: sym;
  had_sign: opnd;


function find_member(owner: byte): psym;
var
  s: psym;
begin
  while owner <> 0 do begin
    s := find(owner);
    if s <> nil then exit(s);
    owner := types[owner].base;
  end;
  Result := nil;
end;

function of_self: psym;
var
  s: psym;
begin
  if self_t = 0 then exit(nil);
  s := find_member(self_t);
  if s <> nil then with_hit := HIT_SELF;
  Result := s;
end;

function field_of_with: psym;
var
  s: psym;
  i: byte;
begin
  i := with_n;
  while i <> 0 do begin
    s := find_member(types[withs[lo(i - 1)].t].index);
    if s <> nil then begin
      with_hit := i;
      exit(s);
    end;
    dec(i);
  end;
  with_hit := 0;
  Result := nil;
end;

function in_with: byte;
begin
  Result := ord((field_of_with <> nil) or (of_self <> nil));
end;

function known: psym;
var
  s: psym;
begin
  s := field_of_with;
  if s <> nil then exit(s);
  s := find(0);
  if (self_t <> 0) and ((s = nil) or (s^.lev < self_lev) or (s^.link = 65535)) then begin  { nothing of its own has
      that name: is it the record's? }
    s := of_self;
    if s <> nil then exit(s);
    s := find(0);
  end;
  if s = nil then begin
    err(41);
    exit(nil);
  end;
  if (s^.kind = S_STD) and (s^.val_ = P_RESULT) then begin
    if in_function = nil then begin
      err(41);
      exit(nil);
    end;
    result_.kind := S_VAR;
    result_.typ := in_function^.typ;
    result_.val_ := in_function^.ext;
    result_.lev := in_function^.lev + 1;
    result_.flag := 0;
    exit(@result_);
  end;
  Result := s;
end;

{ does it fit into AX? }
function plain(t: byte): byte;
var
  k: byte;
begin
  k := cls(t);
  Result := ord((k >= K_INT) and (k <= K_ENUM) or (k = K_PTR) or (k = K_Q8));
end;

procedure method(f: psym);
var
  t: byte;
begin
  t := f^.typ;
  if f^.slot = 1 then begin  { destroy, from outside }
    dropped := go_object_job(JOB_FREE_OBJECT, 0, 0);
    exit;
  end;
  address;
  jsr(RT_PUSH2);
  go_call(f);
  if t = 0 then set_(O_AX, TY_NONE, 0);
end;

{ the property f of the record E;  1: by a method, and E is what that gives back, or a TY_NONE }
function property_of(f: psym): byte;
begin
  go_property(f);
  Result := ord(found.k > O_IDX);
end;

{ [..], .name and ^ behind a variable;  fixed: it must not be changed }
procedure parts(fixed: byte; was: byte);
var
  t: ptyp;
  f: psym;
  k: byte;
begin
  while true do begin
    t := @types[found.t];
    k := t^.kind;
    if (tok = T_DOT) and (is_class(found.t) <> 0) then begin
      k := t^.base;
      load;
      set_(O_ADR, k, 0);
      fixed := 0;
      k := K_RECORD;
    end;
    if (tok = T_DOT) and (k = K_RECORD) then begin
      next;
      if tok <> T_ID then begin
        err(41);
        exit;
      end;
      f := find_member(types[found.t].index);
      if f = nil then begin
        if (types[found.t].hi_ = 0) or (go_object_job(JOB_IS_FREE, 0, 0) = 0) then begin
          err(41);
          exit;
        end;
        next;
        dropped := go_object_job(JOB_FREE_OBJECT, 0, 0);
        was := 1;
        continue;
      end;
      k := f^.kind;
      if (k <> S_FIELD) and (found.k = O_FAR) then begin
        err(230);
        exit;
      end;
      if k = S_FIELD then inc(found.v, f^.val_);
      if k = S_FIELD then found.t := f^.typ;
      next;
      was := ord(k <> S_FIELD);
      if k = S_PROC then method(f);
      if k = S_PROP then was := property_of(f);
      if was <> 0 then fixed := 1;
    end else if (tok = T_LBRA) and (k = K_ARRAY) then begin
      while true do begin
        next;
        t := @types[found.t];
        go_index_into(types[t^.index].lo_, types[t^.index].hi_, types[t^.base].size, t^.base);
        if (tok <> T_COMMA) or (cls(found.t) <> K_ARRAY) then break;
      end;
      if (tok = T_COMMA) and (cls(found.t) = K_DYN) then dropped := large_words_at(JOB_INDEX, 0)
      else need(T_RBRA, 9);
    end else if (tok = T_LBRA) and (k = K_STRING) then begin
      next;
      go_index_into(0, t^.hi_, 1, TY_CHAR);
      need(T_RBRA, 9);
    end else if (tok = T_LBRA) and (k = K_ANSI) then begin  { a letter, which may get another value here }
      dropped := large_words_at(JOB_LETTER, fixed);
      was := 1;
      fixed := 1;
    end else if (tok = T_LBRA) and (k = K_DYN) then begin
      dropped := large_words_at(JOB_INDEX, 0);
      was := 0;
    end else if (tok = T_LBRA) and (k = K_PTR) then begin  { p[i]: so many further on }
      go_further();
      fixed := 0;
    end else if (tok = T_CARET) and (k = K_PTR) then begin
      k := t^.base;
      if k = 0 then begin
        err(44);
        exit;
      end;
      load;
      set_(O_ADR, k, 0);
      fixed := 0;
      was := 0;
      next;
    end else break;
    if error <> 0 then exit;
  end;
  read_only := fixed;
  called := was;
end;

procedure open_high;
begin
  set_(O_LOC, TY_INT, open_at);
  found.lev := open_lev;
end;

{ the record that known() found the name in: E;  its address, if E.k is O_ADR.  Must it not be changed? }
function with_base: byte;
var
  i: byte;
begin
  i := with_hit - 1;
  if with_hit = HIT_SELF then begin
    set_(O_LOC, TY_NIL, 0);
    found.lev := self_lev;
    load;
    set_(O_ADR, self_t, 0);
    exit(0);
  end;
  copy_opnd(@found, @withs[i]);
  if found.k = O_ADR then begin  { its address is kept in a hidden variable }
    found.k := found.tmp;
    found.tmp := 0;
    found.t := TY_NIL;
    load;
    set_(O_ADR, withs[i].t, 0);
  end;
  Result := withs_fixed[i];
end;

{ a procedure or a method, whose name is read over }
procedure call_known(s: psym);
begin
  if s^.owner <> 0 then begin
    dropped := with_base;
    method(s);
  end else go_call(s);
end;

procedure variable(s: psym);
var
  fixed, v1_: byte;
begin
  fixed := ord((s^.kind = S_CVAL) or (s^.kind = S_CREF));
  if with_hit <> 0 then begin
    fixed := with_base;
    if s^.kind = S_PROP then begin
      fixed := property_of(s);
      parts(fixed, fixed);
      exit;
    end;
    inc(found.v, s^.val_);
    found.t := s^.typ;
  end else begin
    found.lev := s^.lev;
    if (s^.lev = 1) or (s^.flag and F_STATIC <> 0) then v1_ := O_GLOB else v1_ := O_LOC;
    set_(v1_, s^.typ, s^.val_);
    if (s^.kind = S_REF) or (s^.kind = S_CREF) then begin
      if open_array(s^.typ) <> 0 then begin
        open_lev := found.lev;
        open_at := s^.val_ + 2;
      end;
      found.t := TY_NIL;
      load;
      set_(O_ADR, s^.typ, 0);
    end;
  end;
  parts(fixed, 0);
end;

{ ---- kinds ---- }
function open_array(t: byte): byte;
begin
  Result := ord((cls(t) = K_ARRAY) and (types[t].size = 0) and (t <> TY_MEM));
end;

{ a string, or what can pass for one }
function letters(t: byte): byte;
var
  k: byte;
begin
  k := cls(t);
  if open_array(t) <> 0 then exit(0);
  if (k = K_STRING) or (k = K_CHAR) or (k = K_ANSI) or (t = TY_UNI) then exit(1);
  Result := ord((k = K_ARRAY) and (cls(types[t].base) = K_CHAR));
end;

function a_heading(t: byte): byte;
begin
  Result := ord((cls(t) = K_PTR) and (types[t].lo_ = 1));
end;

function is_class(t: byte): byte;
begin
  Result := ord((cls(t) = K_PTR) and (types[t].lo_ = 2));
end;

function hi_of(t: byte): byte;
var
  v: integer;
begin
  v := types[t].hi_;
  Result := v;
end;

function lo_of(t: byte): byte;
var
  v: integer;
begin
  v := types[t].lo_;
  Result := v;
end;

function table_of(t: byte): word;
var
  v: integer;
begin
  v := types[t].hi_;
  Result := v;
end;

function gives_back(t: byte): byte;
var
  v: integer;
begin
  v := types[t].hi_;
  Result := v;
end;

procedure value_for(t: byte);
begin
  if a_heading(t) <> 0 then begin
    go_a_procedure(t);
    exit;
  end;
  expr;
  go_conform(t);
end;

function set_base: byte;
var
  v1_: byte;
begin
  if found.t = TY_SET then v1_ := found.lev else v1_ := host(types[found.t].base);
  Result := v1_;
end;

{ no whole array or record }
procedure conform_plain;
var
  e: byte;
begin
  e := cls(found.t);
  if (e = K_RECORD) or (e = K_ARRAY) and (letters(found.t) = 0) then err(62);
end;

procedure whole(n: byte);
begin
  expr;
  conform_plain;
  if cls(found.t) = K_LONG then go_convert(TY_INT, 0);
  if cls(found.t) <> K_INT then err(n);
end;

procedure condition;
begin
  expr;
  conform_plain;
  if cls(found.t) <> K_BOOL then err(20);
end;

{ ---- two operands ---- }
function counted(t: byte): byte;
begin
  Result := ord((t = TY_ANSI) or (cls(t) = K_DYN));
end;

{ an array or a record }
function whole_thing(t: byte): byte;
var
  k: byte;
begin
  k := cls(t);
  Result := ord(((k = K_ARRAY) or (k = K_RECORD)) and (letters(t) = 0));
end;

procedure joined(op: byte; l: popnd);
begin
  if (counted(l^.t) <> 0) or (counted(found.t) <> 0) then begin
    job_l := l;
    dropped := large_job_at(JOB_JOINED, op);
  end else if (whole_thing(l^.t) <> 0) or (whole_thing(found.t) <> 0) then go_own_operator(op, l)
  else if (op >= T_EQ) and (op <= T_LE) then go_compare(op, l)
  else go_binary(op, l);
end;

procedure one_unsigned(l: popnd);
begin
  unsigned_ := ord((l^.t = TY_WORD) or (found.t = TY_WORD));
end;

procedure apply(op: byte);
var
  l: opnd;
begin
  if (op = T_PLUS) and (letters(found.t) <> 0) and (counted(found.t) = 0) then begin
    first_string;
    expr;
    if error = 0 then one_more;
    exit;
  end;
  aside(@l);
  expr;
  joined(op, @l);
end;

{ what the comparison is when the two change places }
procedure is_true(branch: byte);
begin
  set_(O_COND, TY_BOOL, branch);
end;

{ A is $FF, 0 or 1 now, as the left one is less, the same or greater }
procedure by_order(op: byte);
var
  v1_: byte;
begin
  case op of
    T_EQ: is_true($f0);
    T_NE: is_true($d0);
    T_LT: is_true($30);
    T_GE: is_true($10);
    else
      b2($c9, 1);
      if op = T_GT then v1_ := $f0 else v1_ := $d0;
      is_true(v1_);
  end;
end;

{ ---- the smallest pieces ---- }
procedure text_or_letter;
begin
  if tstr[0] = 1 then set_(O_CONST, TY_CHAR, tstr[1])
  else set_(O_TEXT, TY_STR, 0);
end;

procedure rest_of_text;
begin
  text_or_letter;
  ready := 1;
  expr;
end;

procedure real_constant(v: pbyte);
var
  i: byte;
begin
  jsr(RT_FLIT);
  i := 0;
  while i <> 6 do begin
    b1(v[i]);
    inc(i);
  end;
  x_at := here;  { (so that it can be taken back: wide.c, literal) }
  x_n := 9;
  set_(O_FAC, TY_REAL, 0);
end;

{ E is a variable.  When there is a function in it, is that called, or itself the value? }
procedure call_or_not;
var
  n, to_: byte;
begin
  if (a_heading(found.t) = 0) or (error <> 0) then exit;
  n := types[found.t].index;
  to_ := gives_back(found.t);
  if (tok <> T_LPAR) and ((n <> 0) or (to_ = 0) or (tok = T_EQ) or (tok = T_NE)) then exit;
  if to_ = 0 then begin
    err(41);
    exit;
  end;
  go_call_value();
end;

procedure factor;
label 902, 901;
var
  s: psym;
  minus, i, k, to_, first, v1_, v2_, v3_, v4_: byte;
  p: pbyte;
begin
  first := starts_here;
  if error <> 0 then exit;
  if ready <> 0 then begin
    ready := 0;
    exit;
  end;
  starts_here := 0;
  deeper(8);
  if error <> 0 then exit;
  case tok of
    T_INT: begin
      if twide <> 0 then begin
        v2_ := TY_WORD
      end else begin
        if tlong <> 0 then v1_ := tlong else v1_ := TY_INT;
        v2_ := v1_
      end;
      set_(O_CONST, v2_, tval);
      found.lev := thigh;
      found.tmp := thigh shr 8;
      next;
    end;
    T_REAL: begin
      real_constant(@treal[0]);
      next;
    end;
    T_CARET: begin
      control_text;
      if mixed <> 0 then begin
        deeper(6);
        go_text_with_values();
        dec(deep, 6);
        goto 901;
      end;
      text_or_letter;
      next;
    end;
    T_STR: begin
      if mixed <> 0 then begin
        deeper(6);
        go_text_with_values();
        dec(deep, 6);
        goto 901;
      end;
      text_or_letter;
      next;
    end;
    T_LPAR: begin
      next;
      expr;
      need(T_RPAR, 5);
    end;
    T_PLUS, T_MINUS: begin
      minus := ord(tok = T_MINUS);
      next;
      if (tok = T_PLUS) or (tok = T_MINUS) or (tok = T_NOT) then begin
        err(41);
        goto 901;
      end;
      factor;
      k := cls(found.t);
      if error <> 0 then goto 901;
      if is_number(found.t) = 0 then begin
        if minus <> 0 then begin
          had_sign.k := O_LIST;
          go_own_operator(T_MINUS, @had_sign);
        end else err(25);
        goto 901;
      end;
      if minus <> 0 then go_negative();
    end;
    T_NOT: begin
      next;
      if tok = T_NOT then begin
        err(41);
        goto 901;
      end;
      factor;
      k := cls(found.t);
      if error <> 0 then goto 901;
      if k = K_BOOL then begin
        if found.k = O_LIST then begin
          found.lev := found.lev xor 1;
          found.tmp := found.tmp xor $20;
          goto 901;
        end;
        if (found.k = O_CONST) or (found.k = O_COND) then begin
          if found.k = O_CONST then v3_ := 1 else v3_ := $20;
          found.v := found.v xor v3_;
          goto 901;
        end;
        load;
        b2($49, 1);
      end else if k = K_INT then begin
        if found.k = O_CONST then begin
          found.v := not found.v;
          goto 901;
        end;
        load;
        b2($49, $ff);
        b1($a8);
        b1($8a);
        b2($49, $ff);
        b1($aa);
        b1($98);
        if found.t <> TY_WORD then found.t := TY_INT;
      end else if k = K_LONG then begin
        load;
        b2($a0, RT_L_NOT);
        jsr(RT_FAR);
      end else err(47);
    end;
    T_AT: begin
      next;
      deeper(4);
      go_function(P_AT);
      dec(deep, 4);
    end;
    T_LBRA: go_set_of();
    T_NIL: begin
      set_(O_CONST, TY_NIL, 0);
      next;
    end;
    T_ID: begin
      s := known;
      if s = nil then goto 901;
      case s^.kind of
        S_CONST: begin
          if s^.typ = TY_REAL then real_constant(behind(s))
          else if s^.typ = TY_STR then begin
            p := behind(s);
            k := p[0];
            i := 0;
            while i <> k do begin
              inc(i);
              tstr[i] := p[i];
            end;
            tstr[0] := k;
            text_or_letter;
          end else begin
            set_(O_CONST, s^.typ, s^.val_);
            found.lev := s^.ext;
            found.tmp := s^.ext shr 8;
          end;
          next;
        end;
        S_VAR, S_REF, S_CVAL, S_CREF, S_FIELD, S_PROP: begin
          next;
          variable(s);
          if (called <> 0) and (found.t = 0) then err(41);
          call_or_not;
        end;
        S_PROC: begin
          if s^.typ = 0 then begin
            err(41);
            goto 902;
          end;
          next;
          call_known(s);
        end;
        S_STD: begin
          if s^.val_ < P_FUNCTIONS then begin
            err(41);
            goto 902;
          end;
          next;
          deeper(4);
          go_function(s^.val_);
          dec(deep, 4);
        end;
        S_WORD: begin
          if word_is <> W_INHERITED then begin
            err(41);
            goto 902;
          end;
          dropped := go_object_job(JOB_INHERITED, 0, 0);
          if found.t = 0 then err(41);
        end;
        S_TYPE: begin
          to_ := s^.typ;  { (s itself is not there for long: names.c, known_ones) }
          k := is_number(to_);
          if (plain(to_) = 0) and (k = 0) then begin
            err(30);
            goto 902;
          end;
          next;
          if (tok = T_DOT) and (is_class(to_) <> 0) then begin
            dropped := go_object_job(11, to_, 0);
            goto 902;
          end;
          need(T_LPAR, 4);
          expr;
          if (is_number(found.t) <> 0) and ((k <> 0) or (cls(found.t) = K_LONG)) then begin
            if k <> 0 then v4_ := to_ else v4_ := TY_INT;
            go_convert(v4_, 1);
          end;
          if (plain(found.t) = 0) and (k = 0) then begin
            err(31);
            goto 902;
          end;
          if found.k <> O_CONST then load;
          found.t := to_;
          need(T_RPAR, 5);
        end;
        else
          err(41);
      end;
      902: ;
    end;
    else
      err(41);
  end;
  901: ;
  if ((tok = T_DOT) or (tok = T_CARET) or (tok = T_LBRA)) and ((cls(found.t) = K_PTR) or
      (whole_thing(found.t) <> 0)) then begin
    parts(0, 0);
    if (called <> 0) and (found.t = 0) and (first = 0) then err(41);
  end;
  dec(deep, 8);
end;

function logical: byte;
begin
  Result := ord((error = 0) and (host(found.t) = TY_BOOL) and (found.k <> O_CONST));
end;

procedure term;
var
  l: opnd;
  op: byte;
begin
  factor;
  while (tok = T_ID) and (word_is = W_AS) and (error = 0) do begin
    dropped := go_object_job(12, 1, 0);
    parts(0, 0);
  end;
  while (tok = T_STAR) or (tok = T_SLASH) or (tok = T_DIV) or (tok = T_MOD) or (tok = T_AND) or (tok = T_SHL) or (tok
      = T_SHR) do begin
    op := tok;
    if (op = T_AND) and (logical <> 0) then begin
      go_one_side(@l, 0);
      next;
      factor;
      go_other_side(@l, 0);
      continue;
    end;
    aside(@l);
    next;
    factor;
    joined(op, @l);
  end;
end;

{ a string for what comes behind it: onto the stack }
procedure first_string;
begin
  if found.k = O_STK then exit;
  if cls(found.t) = K_CHAR then begin
    load;
    jsr(RT_SCHR);
  end else begin
    string_address;
    if found.tmp = 0 then jsr(RT_SPUSH);
  end;
  set_(O_STK, TY_STR, 0);
end;

procedure one_more;
var
  v1_: integer;
begin
  if (counted(found.t) <> 0) or (found.t = TY_WIDE) then begin
    dropped := large_job_at(JOB_BEHIND, 0);
    exit;
  end;
  if letters(found.t) = 0 then begin
    err(44);
    exit;
  end;
  if cls(found.t) = K_CHAR then begin
    load;
    jsr(RT_SCATC);
  end else begin
    string_address;
    if found.tmp <> 0 then v1_ := RT_SCATT else v1_ := RT_SCAT;
    jsr(v1_);
  end;
  set_(O_STK, TY_STR, 0);
end;

procedure simple;
var
  l: opnd;
  op: byte;
begin
  term;
  while (tok = T_PLUS) or (tok = T_MINUS) or (tok = T_OR) or (tok = T_XOR) do begin
    op := tok;
    if (op = T_PLUS) and (letters(found.t) <> 0) and (counted(found.t) = 0) then begin
      first_string;
      next;
      term;
      if error <> 0 then exit;
      one_more;
    end else if (op = T_OR) and (logical <> 0) then begin
      go_one_side(@l, 1);
      next;
      term;
      go_other_side(@l, 1);
    end else begin
      aside(@l);
      next;
      term;
      joined(op, @l);
    end;
  end;
end;

procedure expr;
var
  l: opnd;
  op, base: byte;
begin
  simple;
  op := tok;
  if (op = T_ID) and (word_is = W_IS) and (error = 0) then begin
    dropped := go_object_job(12, 0, 0);
    exit;
  end;
  if (op >= T_EQ) and (op <= T_LE) then begin
    aside(@l);
    next;
    simple;
    joined(op, @l);
  end else if op = T_IN then begin
    if (plain(found.t) = 0) or (cls(found.t) = K_PTR) then begin
      err(31);
      exit;
    end;
    base := host(found.t);
    load;
    push_ax(@l);
    next;
    simple;
    if error <> 0 then exit;
    if cls(found.t) <> K_SET then begin
      err(44);
      exit;
    end;
    op := set_base;
    if (op <> 0) and (op <> base) then begin
      err(44);
      exit;
    end;
    load;
    pull_to(RT_R);
    jsr(RT_SETIN);
    set_(O_AX, TY_BOOL, 0);
  end;
end;

procedure no_arguments;
begin
  if tok <> T_LPAR then exit;
  next;
  need(T_RPAR, 5);
end;

procedure leave_tries(n: byte);
begin
  if n <> 0 then left_try := 1;
  while n <> 0 do begin
    jsr(RT_TRYOUT);
    dec(n);
  end;
end;

{ ---- variables that are given a value ---- }
procedure target(l: popnd);
var
  n: byte;
begin
  copy_opnd(l, @found);
  if found.k = O_IDX then begin
    b1($5a);
    l^.k := O_HWY;
    exit;
  end;
  if found.k = O_ADR then begin
    n := found.v;
    if (plain(found.t) = 0) or (found.v > 254) then begin
      add_ax(found.v);
      n := 0;
    end;
    push_ax(l);
    l^.lev := n;  { how far behind the address on the stack }
  end;
end;

{ reads one: E;  mistake n if it is something else }
function a_variable(n: byte): psym;
var
  s: psym;
begin
  if tok <> T_ID then begin
    err(41);
    exit(nil);
  end;
  s := known;
  if s = nil then exit(nil);
  if (s^.kind < S_VAR) or (s^.kind > S_PROP) then begin
    err(n);
    exit(nil);
  end;
  next;
  variable(s);
  if called <> 0 then err(n);
  Result := s;
end;

{ a variable once more, whose address was put into a hidden one if it had to be computed }
procedure again(v: popnd);
var
  t: byte;
begin
  copy_opnd(@found, v);
  if found.k = O_ADR then begin
    t := found.t;
    found.k := found.tmp;
    found.tmp := 0;
    found.t := TY_NIL;
    load;
    set_(O_ADR, t, 0);
  end;
end;

procedure keep_address(v: popnd);
var
  h: opnd;
  t: byte;
begin
  t := found.t;
  if found.k = O_IDX then address;
  copy_opnd(v, @found);
  if found.k = O_FAR then dropped := array_job_at(JOB_FAR_KEEP, 0);
  if found.k <> O_ADR then exit;
  address;
  hidden(@h, TY_NIL);
  set_(O_AX, TY_NIL, 0);
  store(@h);
  v^.k := O_ADR;
  v^.t := t;
  v^.tmp := h.k;
  v^.lev := h.lev;
  v^.v := h.v;
end;

procedure numbers(what: byte; n: byte);
var
  i: byte;
begin
  i := 0;
  while i <> n do begin
    if i <> 0 then need(T_COMMA, 3);
    whole(23);
    load;
    jsr(RT_PUSH2);
    inc(i);
  end;
  jsr(RT_GCALL);
  b1(what);
  b1(n);
end;

procedure expr_begin;
begin
  dropped := label_;
  x_at := 0;
  narrow := 0;
  ready := 0;
end;

{ ---- pieces of headings, for decl.c and calls.c ---- }
function name_list(owner: byte; kind: byte; first: ppsym): byte;
var
  n: byte;
  s: psym;
begin
  n := 0;
  while true do begin
    need_name;
    if error <> 0 then exit(0);
    s := add(owner, kind, 0, 0);
    if n = 0 then first^ := s;
    inc(n);
    next;
    if tok <> T_COMMA then exit(n);
    next;
  end;
end;

{ how much of the stack a parameter takes }
function place_of(kind: byte; t: byte): word;
var
  v1_: byte;
begin
  if (kind <> S_REF) and (kind <> S_CREF) then exit(types[t].size);
  if open_array(t) <> 0 then v1_ := 4 else v1_ := 2;
  Result := v1_;
end;

{ only its name can stand here, or string;  its word stays in hand }
function named_type: byte;
var
  y: psym;
begin
  if tok = T_STRING then exit(TY_STR);
  if tok <> T_ID then begin
    err(36);
    exit(0);
  end;
  y := find(0);
  if y = nil then begin
    err(36);
    exit(0);
  end;
  if y^.kind <> S_TYPE then begin
    err(36);
    exit(0);
  end;
  Result := y^.typ;
end;

{ where the i-th is in the types }
function listed(first: byte; i: byte): pbyte;
var
  w: pbyte;
begin
  w := pbyte(@types[lo(first + i shr 2)]);
  Result := w + lo(i and 3 shl 1 + 1);
end;

begin
  go_in_with := in_with;
  go_plain := plain;
  go_open_array := open_array;
  go_letters := letters;
  go_a_heading := a_heading;
  go_is_class := is_class;
  go_hi_of := hi_of;
  go_table_of := table_of;
  go_value_for := value_for;
  go_whole := whole;
  go_counted := counted;
  go_whole_thing := whole_thing;
  go_by_order := by_order;
  go_expr := expr;
  go_target := target;
  go_a_variable := a_variable;
  go_again := again;
  go_keep_address := keep_address;
  go_place_of := place_of;
end.
