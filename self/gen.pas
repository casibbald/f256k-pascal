unit Gen;
{ gen.c: machine code. }
{$B-,R-}
interface
uses Kinds, Outside, Scan;

function label_: word;
procedure b1(a: byte);
procedure b2(a: byte; b: byte);
procedure w2(w: word);
procedure b3(op: byte; w: word);
procedure jsr(to_: word);
procedure big(what: byte);
procedure patch(at: word; to_: word);
function jump(when: byte): word;
procedure chain(list: pword);
procedure chain_here(list: word);
procedure chain_to(list: word; to_: word);
procedure x_tail(from: word);
procedure x_zero;
procedure low_only;
function x_is_zero: byte;
function x_was_zero: byte;
function still_had: byte;
procedure have_it;
procedure jump_back(to_: word);
function cls(t: byte): byte;
function is_number(t: byte): byte;
function fp_of(lev: byte): byte;
procedure set_(k: byte; t: byte; v: word);
procedure copy_opnd(to_: popnd; from: popnd);
procedure add_ax(v: word);
procedure one_more_or_less(v: word; size: byte; down: byte);
procedure ax_const(v: word);
procedure ax_to(zp: byte);
procedure const_to(zp: byte; v: word);
procedure address;
procedure truth;
procedure load;
procedure string_address;
procedure drop(tmp: byte);
procedure push_ax(l: popnd);
procedure pull_to(zp: byte);
procedure pair(l: popnd; zp: byte);
procedure variable_to(zp: byte; l: popnd);
procedure store(l: popnd);
function jump_false: word;
function room_for(size: word): word;
procedure hidden(v: popnd; t: byte);

implementation

const
  JOB_FAR_LOAD = 0;
  JOB_NOTE = 0;
  JOB_FAR_NEAR = 1;
  JOB_SHORTER = 14;
  JOB_STORE = 15;
  K_INT = 1;
  K_CHAR = 2;
  K_REAL = 5;
  K_STRING = 6;
  K_ARRAY = 7;
  K_RECORD = 8;
  K_SET = 9;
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
  O_HW = 11;
  O_HWY = 12;
  O_FAR = 13;
  RT_SP = $10;
  RT_DISP = $12;
  RT_P1 = $22;
  RT_P2 = $24;
  RT_R = $28;
  RT_L = $2a;
  RT_LH = $30;
  RT_BIG = $3bb;
  RT_LLD = $7a1;
  RT_LST = $7b0;
  RT_I2L = $7f1;
  RT_U2L = $7f4;
  RT_COPY = $978;
  RT_SCHR = $1483;
  RT_SARR = $149f;
  RT_LITERAL = $14db;
  RT_SASG = $1547;
  RT_SETLOAD = $1751;
  RT_SETSTORE = $1773;
  RT_FLD = $1bb8;
  RT_FST = $1bee;
  TY_STR = 6;
var
  had: opnd;
  in_p1: opnd;
  had_at: word;
  had_from: word;
  step_at: word;
  step_down: byte;
  through: byte;


function label_: word;
begin
  had_at := 0;
  step_at := 0;
  z_at := 0;
  in_p1.k := 0;
  Result := here;
end;

procedure b1(a: byte);
begin
  if error = 0 then code_put(here, a);
  if here < x_at then begin
    x_at := 0;  { (something was taken back) }
  end;
  if here < had_at then had_at := 0;
  if here < step_at then step_at := 0;
  inc(here);
  if far_now <> 0 then begin
    if here < 49152 then exit;
    far_over := 1;
  end else if here < data_top then exit;
  err(98);
end;

procedure b2(a: byte; b: byte);
begin
  b1(a);
  b1(b);
end;

procedure w2(w: word);
begin
  b1(w);
  b1(w shr 8);
end;

procedure b3(op: byte; w: word);
begin
  b1(op);
  w2(w);
end;

{ (a run-time error is always in a call) }
procedure jsr(to_: word);
begin
  if (here = stop_at) and (far_now = stop_block) then err(255);
  in_p1.k := 0;
  b3($20, to_);
end;

procedure big(what: byte);
begin
  b2($a0, what);
  jsr(RT_BIG);
end;

procedure patch(at: word; to_: word);
begin
  if error <> 0 then exit;
  if to_ = here then dropped := label_;
  code_put(at, to_);
  code_put(at + 1, to_ shr 8);
end;

function jump(when: byte): word;
var
  k: byte;
begin
  k := ord((when <> 0) and (had_at = here));
  if when <> 0 then b2(when xor $20, 3);
  b3($4c, 0);
  if k <> 0 then had_at := here;
  Result := here - 2;
end;

procedure chain(list: pword);
begin
  b3($4c, list^);
  list^ := here - 2;
end;

procedure chain_here(list: word);
begin
  chain_to(list, here);
end;

procedure chain_to(list: word; to_: word);
var
  n: word;
begin
  while (list <> 0) and (error = 0) do begin
    n := code_get(list) or word(code_get(list + 1)) shl 8;
    patch(list, to_);
    list := n;
  end;
end;

procedure x_tail(from: word);
begin
  x_at := here;
  x_n := here - from;
end;

procedure x_zero;
begin
  b2($a2, 0);
  x_at := here;
  x_n := 2;
end;

procedure low_only;
begin
  if (here <> x_at) or (error <> 0) then exit;
  if (had_at = here) and (x_n = 2) and (had.tmp = 1) then dec(had_at, 2);
  dec(here, x_n);
  x_at := 0;
end;

function x_is_zero: byte;
begin
  Result := ord((here = x_at) and (x_n = 2) and (error = 0) and (code_get(here - 1) = 0));
end;

function x_was_zero: byte;
var
  y: byte;
begin
  y := x_is_zero;
  if y <> 0 then low_only;
  Result := y;
end;

function still_had: byte;
begin
  Result := ord(here = had_at);
end;

procedure have_it;
begin
  had_at := here;
end;

procedure jump_back(to_: word);
var
  far_: word;
begin
  far_ := here - to_;
  if far_ < 126 then b2($80, $fe - lo(far_))
  else b3($4c, to_);
end;

function cls(t: byte): byte;
begin
  Result := types[t].kind;
end;

function is_number(t: byte): byte;
var
  k: byte;
begin
  k := types[t].kind;
  Result := ord((k = K_INT) or (k = K_REAL) or (k >= K_Q8));
end;

function fp_of(lev: byte): byte;
begin
  Result := RT_DISP + 2 * (lev - 1);
end;

procedure set_(k: byte; t: byte; v: word);
begin
  found.k := k;
  found.t := t;
  found.v := v;
  found.tmp := 0;
end;

procedure copy_opnd(to_: popnd; from: popnd);
begin
  to_^.k := from^.k;
  to_^.t := from^.t;
  to_^.lev := from^.lev;
  to_^.tmp := from^.tmp;
  to_^.v := from^.v;
end;

procedure sum_ax(v: word);
var
  from: word;
  zero: byte;
begin
  if v = 0 then exit;
  if v > 65280 then begin
    b1($38);
    b2($e9, -v);
    from := here;
    b2($b0, 1);
    b1($ca);
    x_tail(from);
    exit;
  end;
  if v < 256 then begin
    zero := x_was_zero;
    b1($18);
    b2($69, v);
    from := here;
    if zero <> 0 then b2($a2, 0);
    b2($90, 1);
    b1($e8);
    x_tail(from);
  end else begin
    b1($18);
    b2($69, v);
    from := here;
    b1($a8);
    b1($8a);
    b2($69, v shr 8);
    b1($aa);
    b1($98);
    x_tail(from);
  end;
end;

procedure add_ax(v: word);
var
  one: byte;
begin
  one := ord((here = had_at) and (had.k = O_GLOB) and (word(v + 1) < 3));
  sum_ax(v);
  if (one <> 0) and (v <> 0) then begin
    step_at := here;
    step_down := ord(v <> 1);
  end;
end;

procedure one_more_or_less(v: word; size: byte; down: byte);
var
  v1_: byte;
begin
  dropped := label_;
  if size = 1 then begin
    if down <> 0 then v1_ := $ce else v1_ := $ee;
    b3(v1_, v);
  end else if down <> 0 then begin
    b3($ad, v);
    b2($d0, 3);
    b3($ce, v + 1);
    b3($ce, v);
  end else begin
    b3($ee, v);
    b2($d0, 3);
    b3($ee, v + 1);
  end;
end;

procedure ax_const(v: word);
begin
  b2($a9, v);
  b2($a2, v shr 8);
  x_at := here;
  x_n := 2;
end;

procedure ax_to(zp: byte);
begin
  b2($85, zp);
  b2($86, zp + 1);
end;

procedure const_to(zp: byte; v: word);
var
  hi_, op: byte;
begin
  hi_ := v shr 8;
  op := $84;
  if lo(v) <> 0 then b2($a0, v)
  else op := $64;
  b2(op, zp);
  if hi_ <> lo(v) then begin
    op := $64;
    if hi_ <> 0 then begin
      b2($a0, hi_);
      op := $84;
    end;
  end;
  b2(op, zp + 1);
end;

procedure address;
var
  f: byte;
begin
  if found.k = O_FAR then dropped := go_array_job_at(JOB_FAR_NEAR, 0);
  case found.k of
    O_GLOB: ax_const(found.v);
    O_LOC: begin
      f := fp_of(found.lev);
      b2($a5, f);
      b2($a6, f + 1);
      add_ax(found.v);
    end;
    O_ADR: add_ax(found.v);
    O_IDX: begin
      b1($98);
      b1($18);
      if found.lev <> 0 then begin
        f := fp_of(found.lev);
        b2($65, f);
        b2($a6, f + 1);
      end else begin
        b2($69, found.v);
        b2($a2, found.v shr 8);
      end;
      b2($90, 1);
      b1($e8);
    end;
  end;
  found.k := O_ADR;
  found.v := 0;
end;

{ lda, or sta: through the pointer zp }
procedure indirect(op: byte; zp: byte; v: word);
begin
  if v = 0 then b2(op or $12, zp)
  else begin
    b2($a0, v);
    b2(op or $11, zp);
  end;
end;

procedure truth;
var
  list: word;
  when: byte;
begin
  list := 0;
  when := found.v;
  if found.k = O_LIST then begin
    list := found.v;
    when := found.tmp;
    found.tmp := 0;
  end else if found.k <> O_COND then exit;
  b2(when, 4);
  if found.lev = 0 then chain_here(list);
  b2($a9, 0);
  b2($80, 2);
  if found.lev <> 0 then chain_here(list);
  b2($a9, 1);
  x_zero;
  found.k := O_AX;
end;

{ AX to P1; if it is a variable's value, perhaps P1 is that already }
procedure to_p1;
begin
  if (here = had_at) and (had.tmp = 2) then begin
    if (in_p1.k = had.k) and (in_p1.v = had.v) and (in_p1.lev = had.lev) then begin
      here := had_from;
      exit;
    end;
    copy_opnd(@in_p1, @had);
  end else in_p1.k := 0;
  ax_to(RT_P1);
end;

{ its high half to X }
procedure byte_loaded;
var
  from: word;
begin
  from := here;
  b2($a2, 0);
  if types[found.t].lo_ < 0 then begin
    b2($c9, $80);
    b2($90, 1);
    b1($ca);
  end else z_at := from;
  x_tail(from);
end;

procedure load;
label 1;
var
  k, zp, keep: byte;
  size, v, from: word;
  v1_: integer;
begin
  k := cls(found.t);
  keep := 0;
  size := types[found.t].size;
  if found.k = O_FAR then dropped := go_array_job_at(JOB_FAR_LOAD, 0);
  if (found.k = O_TEXT) or (k = K_STRING) then begin
    string_address;
    exit;
  end;
  if (found.k = O_COND) or (found.k = O_LIST) then begin
    truth;
    exit;
  end;
  if found.k >= O_AX then exit;
  if (k = K_REAL) or (k >= K_LONG) then begin
    if found.k = O_CONST then begin
      ax_const(found.v);
      v := found.lev or word(found.tmp) shl 8;
      if v = 0 then jsr(RT_U2L)
      else if (v = 65535) and (found.v and 32768 <> 0) then jsr(RT_I2L)
      else begin
        ax_to(RT_LH);
        ax_const(v);
        ax_to(RT_LH + 2);
      end;
      found.tmp := 0;
    end else begin
      address;
      if k = K_REAL then v1_ := RT_FLD else v1_ := RT_LLD;
      jsr(v1_);
    end;
    found.k := O_FAC;
    exit;
  end;
  if k = K_SET then begin
    address;
    b2($a0, size);
    b2($84, RT_L);
    b2($a0, word(types[found.t].lo_) shr 3);
    b2($84, RT_L + 1);
    jsr(RT_SETLOAD);
    found.k := O_STK;
    exit;
  end;
  if (k = K_ARRAY) or (k = K_RECORD) then begin
    address;
    exit;
  end;
  v := found.v;
  from := here;
  if ((found.k = O_GLOB) and (v < 49152) or (found.k = O_LOC)) and ((size <> 1) or (types[found.t].lo_ >= 0)) then
      begin  { (what is above that may be a chip, and change) }
    if (here = had_at) and (found.k = had.k) and (v = had.v) and ((found.k = O_GLOB) or (found.lev = had.lev)) and
        ((had.tmp = size) or (size = 2) and (had.tmp = 3)) then begin
      if (size = 1) and (x_at <> here) then x_zero;
      if had.tmp = 3 then begin
        b1($88);
        b2($b1, fp_of(found.lev));
        had.tmp := 2;
      end;
      goto 1;
    end;
    keep := 1;
    copy_opnd(@had, @found);
    had.tmp := size;
  end;
  if found.k = O_IDX then begin
    if found.lev <> 0 then begin
      zp := fp_of(found.lev);
      if size = 2 then begin
        b1($c8);
        b2($b1, zp);
        b1($aa);
        b1($88);
      end;
      b2($b1, zp);
    end else begin
      if size = 2 then b3($be, v + 1);
      b3($b9, v);
    end;
    if size = 1 then byte_loaded;
  end else if found.k = O_CONST then ax_const(v)
  else if found.k = O_GLOB then begin
    b3($ad, v);
    if size = 2 then begin
      b3($ae, v + 1);
      x_at := here;
      x_n := 3;
    end else byte_loaded;
  end else begin
    if v > 254 then begin
      address;
      v := 0;
    end;
    if found.k = O_LOC then zp := fp_of(found.lev)
    else begin
      zp := RT_P1;
      to_p1;
    end;
    if size = 2 then begin
      b2($a0, v + 1);
      b2($b1, zp);
      b1($aa);
      if v <> 0 then begin
        b1($88);
        b2($b1, zp);
      end else b2($b2, zp);
    end else begin
      indirect($a0, zp, v);
      byte_loaded;
    end;
  end;
  if keep <> 0 then begin
    1:
    had_at := here;
    had_from := from;
  end;
  found.k := O_AX;
end;

{ AX: the string on top }
procedure stack_top;
begin
  b2($a5, RT_SP);
  b2($a6, RT_SP + 1);
  b1($ca);
end;

procedure string_address;
var
  k, i, n: byte;
begin
  k := cls(found.t);
  if go_counted(found.t) <> 0 then dropped := go_large_job_at(JOB_SHORTER, 0)
  else if found.k = O_TEXT then begin
    jsr(RT_LITERAL);
    n := tstr[0];
    b1(n);
    i := 0;
    while i <> n do begin
      inc(i);
      b1(tstr[i]);
    end;
    set_(O_ADR, TY_STR, 0);
  end else if k = K_CHAR then begin
    load;
    jsr(RT_SCHR);
    stack_top;
    set_(O_ADR, TY_STR, 0);
    found.tmp := 1;
  end else if k = K_ARRAY then begin  { of letters }
    address;
    b2($a0, types[found.t].size);
    jsr(RT_SARR);
    stack_top;
    set_(O_ADR, TY_STR, 0);
    found.tmp := 1;
  end else if found.k = O_STK then begin
    stack_top;
    found.k := O_ADR;
    found.v := 0;
    found.tmp := 1;
  end else address;
end;

procedure drop(tmp: byte);
begin
  if tmp <> 0 then b2($c6, RT_SP + 1);
end;

procedure push_ax(l: popnd);
begin
  b1($da);
  b1($48);
  l^.k := O_HW;
  l^.v := here;
  l^.lev := 0;
end;

procedure pull_to(zp: byte);
begin
  b1($7a);
  b2($84, zp);
  b1($7a);
  b2($84, zp + 1);
end;

procedure pair(l: popnd; zp: byte);
begin
  if (l^.v = here) and (error = 0) and ((found.k = O_CONST) or (found.k = O_GLOB) or (found.k = O_LOC)) and
      (go_plain(found.t) <> 0) then begin
    dec(here, 2);  { nothing happened meanwhile: it need not go over the stack }
    if narrow <> 0 then begin
      low_only;
      b2($85, zp);
    end else ax_to(zp);
    load;
    exit;
  end;
  load;
  if narrow <> 0 then low_only;
  pull_to(zp);
end;

procedure variable_to(zp: byte; l: popnd);
var
  f: byte;
begin
  if l^.k = O_GLOB then const_to(zp, l^.v)
  else if l^.k = O_LOC then begin
    f := fp_of(l^.lev);
    b1($a8);
    b1($18);
    b2($a5, f);
    b2($69, l^.v);
    b2($85, zp);
    b2($a5, f + 1);
    b2($69, l^.v shr 8);
    b2($85, zp + 1);
    b1($98);
  end else pull_to(zp);
end;

procedure now_had(l: popnd; how: byte);
begin
  if (how = 1) and (types[l^.t].lo_ < 0) then exit;
  copy_opnd(@had, l);
  had.tmp := how;
  had_at := here;
  had_from := here;
end;

procedure store_(l: popnd);
var
  t: ptyp;
  k, zp, c, v1_, v3_: byte;
  v, n: word;
  v2_: integer;
begin
  t := @types[l^.t];
  k := t^.kind;
  v := l^.v;
  v1_ := ord((large_used <> 0));
  if v1_ <> 0 then begin
    job_l := l;
    v1_ := ord((go_large_job_at(JOB_STORE, 0) <> 0))
  end;
  if v1_ <> 0 then exit;
  if k = K_STRING then begin
    string_address;
    drop(found.tmp);
    variable_to(RT_R, l);
    b2($a0, t^.hi_);
    b2($84, RT_L);
    jsr(RT_SASG);
    exit;
  end;
  if k = K_SET then begin
    load;
    variable_to(RT_R, l);
    b2($a0, t^.size);
    b2($84, RT_L);
    b2($a0, word(t^.lo_) shr 3);
    b2($84, RT_L + 1);
    jsr(RT_SETSTORE);
    exit;
  end;
  if (k = K_ARRAY) or (k = K_RECORD) then begin
    load;
    variable_to(RT_R, l);
    const_to(RT_L, t^.size);
    jsr(RT_COPY);
    exit;
  end;
  if (k = K_REAL) or (k >= K_LONG) then begin
    load;
    if l^.k = O_HW then begin
      b1($68);
      b1($fa);
    end else begin
      copy_opnd(@found, l);
      address;
    end;
    if k = K_REAL then v2_ := RT_FST else v2_ := RT_LST;
    jsr(v2_);
    exit;
  end;
  through := ord((l^.k = O_HW) and (l^.v = here) and (error = 0) and ((found.k = O_CONST) or (found.k = O_GLOB) or
      (found.k = O_LOC) and (found.v < 255)));
  c := ord((t^.size = 2) and (found.k = O_CONST));  { the high half of a constant need not go through X }
  n := found.v;
  if (l^.k = O_GLOB) and (found.k = O_AX) and (here = step_at) and (error = 0) and (had.k = O_GLOB) and (had.v
      = v) and (had.tmp = t^.size) then begin
    here := had_from;  { i := i + 1 }
    one_more_or_less(v, had.tmp, step_down);
    exit;
  end;
  if l^.k = O_HWY then begin
    load;
    if t^.size = 1 then low_only;
    b1($7a);
    if l^.lev <> 0 then begin
      zp := fp_of(l^.lev);
      b2($91, zp);
      if t^.size = 2 then begin
        b1($c8);
        b1($8a);
        b2($91, zp);
      end;
    end else begin
      b3($99, v);
      if t^.size = 2 then begin
        b1($8a);
        b3($99, v + 1);
      end;
    end;
    exit;
  end;
  if l^.k = O_HW then begin
    v := l^.lev;
    if through <> 0 then begin
      dec(here, 2);
      to_p1;
      zp := RT_P1;
      load;
    end else begin
      pair(l, RT_P2);
      zp := RT_P2;
    end;
    if (t^.size = 1) or (c <> 0) then low_only;
  end else begin
    if (l^.k = O_GLOB) and (c <> 0) and (n = 0) then begin
      b3($9c, v);
      b3($9c, v + 1);
      exit;
    end;
    load;
    if (t^.size = 1) or (c <> 0) then low_only;
    if l^.k = O_GLOB then begin
      b3($8d, v);
      if c <> 0 then begin
        if lo(n) <> lo(n shr 8) then b2($a9, n shr 8);
        b3($8d, v + 1);
      end else begin
        if t^.size = 2 then b3($8e, v + 1);
        now_had(l, t^.size);
      end;
      exit;
    end;
    zp := fp_of(l^.lev);
    if v > 254 then begin
      variable_to(RT_P2, l);
      zp := RT_P2;
      v := 0;
    end;
  end;
  indirect($80, zp, v);
  if t^.size = 2 then begin
    if v <> 0 then b1($c8)
    else b2($a0, 1);
    if c = 0 then b1($8a)
    else if lo(n) <> lo(n shr 8) then b2($a9, n shr 8);
    b2($91, zp);
  end;
  if (l^.k = O_LOC) and (zp <> RT_P2) and (c = 0) then begin
    if t^.size = 2 then v3_ := 3 else v3_ := 1;
    now_had(l, v3_);
  end;
end;

procedure store(l: popnd);
begin
  store_(l);
  if (l^.k = O_HW) and (through = 0) or (l^.k = O_HWY) or (l^.k = in_p1.k) and (word(l^.v + 1 - in_p1.v) < 3) then
      in_p1.k := 0;
end;

function jump_false: word;
var
  at: word;
begin
  if found.k = O_COND then exit(jump(lo(found.v) xor $20));
  if found.k = O_LIST then begin
    at := jump(found.tmp xor $20);
    if found.lev <> 0 then chain_here(found.v)
    else patch(at, found.v);
    exit(at);
  end;
  load;
  low_only;
  b1($4a);
  Result := jump($90);
end;

function room_for(size: word): word;
var
  at: word;
begin
  if level = 1 then begin
    if data_top - here < size then begin
      err(98);
      exit(data_top);
    end;
    dec(data_top, size);
    exit(data_top);
  end;
  at := local_n;
  inc(local_n, size);
  if (local_n > 30000) or (size > 30000) then err(98);
  Result := at;
end;

procedure hidden(v: popnd; t: byte);
var
  v1_: byte;
begin
  if level = 1 then v1_ := O_GLOB else v1_ := O_LOC;
  v^.k := v1_;
  v^.t := t;
  v^.lev := level;
  v^.tmp := 0;
  v^.v := room_for(types[t].size);
  if large_used <> 0 then begin
    job_l := v;
    dropped := go_table_job_at(JOB_NOTE, 1);
  end;
end;

end.
