unit Arrays;
{ arrays.c: things in arrays that can grow.  Such an array lies in the large heap, where no address of ours leads.
  So a thing in it is an operand of its own, O_FAR: four bytes among the variables here, which the run-time fills
    with the piece and how far in it the thing begins.  A number is asked for and stored at once.  Anything longer is
      copied to a place among the variables here when it is needed; and where it is changed, by a procedure with a
        var parameter, inc, read and so on, it is lent: copied here, and back when that is over.  These places are
          used again after the statement: far_serial says how deep in statements we are, and serial for which of them
            a place was taken. }
{$B-,R-}
interface
uses Kinds, Scan, Gen, Tables;

function array_job_at(job: byte; x: byte): byte;

implementation

const
  JOB_FAR_LOAD = 0;
  JOB_FAR_NEAR = 1;
  JOB_FAR_STORE = 2;
  JOB_HAS = 2;
  JOB_BORROW = 3;
  JOB_TABLE = 3;
  JOB_GIVE_BACK = 4;
  JOB_FAR_END = 5;
  JOB_FAR_BEGIN = 6;
  JOB_THING = 7;
  JOB_STEP = 8;
  JOB_FAR_KEEP = 9;
  JOB_OPENED = 10;
  MOST_LENT = 6;
  MOST_SPARE = 24;
  O_GLOB = 1;
  O_LOC = 2;
  O_ADR = 3;
  O_IDX = 4;
  O_AX = 5;
  O_FAR = 13;
  RT_DISPOSE = $b07;
  RT_H_AT = $3e;
  RT_H_BACK = $5a;
  RT_H_GET = $46;
  RT_H_IDX = $3c;
  RT_H_PUT = $48;
  RT_H_REC = $28;
  RT_H_SET = 4;
  RT_H_STEP = $4c;
  RT_H_VAL = $40;
  RT_H_VPUT = $42;
  RT_H_XSET = $44;
  RT_L = $2a;
  RT_R = $28;
  RT_T = $4a;
  TY_NIL = 7;
var
  spare: array[0..23] of one_spare;
  lent: array[0..5] of one_lent;
  opens: array[0..5] of one_opens;
  spare_n: byte;
  lent_n: byte;
  opens_n: byte;
  fast_size: byte;
  fast_at: word;
  fast_from: word;


function has_texts(t: byte): byte;
begin
  Result := ord((t <> 0) and (table_job_at(JOB_HAS, t) <> 0));
end;

function a_place(t: byte; raw: byte): byte;
var
  v: opnd;
  i: byte;
  v1_: word;
begin
  i := 0;
  while i <> spare_n do begin
    if (spare[i].serial = 0) and (spare[i].t = t) and (spare[i].raw = raw) then break;
    inc(i);
  end;
  if i = MOST_SPARE then begin
    err(97);
    exit(0);
  end;
  if i = spare_n then begin
    inc(spare_n);
    spare[i].t := t;
    spare[i].raw := raw;
    if raw <> 0 then begin
      if t <> 0 then v1_ := types[t].size else v1_ := 4;
      spare[i].at := room_for(v1_);
    end else begin
      hidden(@v, t);
      spare[i].at := v.v;
    end;
  end;
  spare[i].serial := far_serial;
  Result := i;
end;

procedure place_i(v: popnd; i: byte);
var
  v1_: byte;
begin
  if level = 1 then v1_ := O_GLOB else v1_ := O_LOC;
  v^.k := v1_;
  v^.t := spare[i].t;
  v^.lev := level;
  v^.tmp := 0;
  v^.v := spare[i].at;
end;

{ the thing: R, T, L.  AX stays }
procedure this_one(i: byte; on_: word; size: word);
var
  v: opnd;
begin
  place_i(@v, i);
  variable_to(RT_R, @v);
  const_to(RT_T, on_);
  const_to(RT_L, size);
end;

{ between the place i and the thing }
procedure copy_here(i: byte; job: byte; from: byte; on_: word);
var
  was: opnd;
begin
  copy_opnd(@was, @found);
  place_i(@found, i);
  address;
  this_one(from, on_, types[spare[i].t].size);
  big(job);
  copy_opnd(@found, @was);
end;

{ E, only to be read, here }
procedure near_;
var
  i: byte;
begin
  i := a_place(found.t, 1);
  copy_here(i, RT_H_GET, found.lev, found.v);
  place_i(@found, i);
end;

function short_(t: byte): byte;
begin
  Result := ord((go_counted(t) <> 0) or (go_plain(t) <> 0));
end;

procedure load_;
var
  t: byte;
  size: word;
begin
  t := found.t;
  size := types[t].size;
  if short_(t) = 0 then begin
    near_;
    exit;
  end;
  if (here = fast_at) and (found.v = 0) and (size = fast_size) and (error = 0) then begin
    here := fast_from;
    big(RT_H_AT);
  end else begin
    this_one(found.lev, found.v, size);
    big(RT_H_VAL);
  end;
  if (types[t].lo_ < 0) and (size = 1) then begin
    b2($c9, $80);
    b2($90, 1);
    b1($ca);
  end;
  set_(O_AX, t, 0);
end;

{ of what is in the place i: 0 there are none, 1 they are let go, 2 one more has them }
procedure its_texts(i: byte; job: byte);
begin
  dropped := table_job_at(JOB_TABLE, spare[i].t);
  place_i(@found, i);
  address;
  const_to(RT_R, table_at);
  b2($a0, job);
  b2($84, RT_L);
  big(RT_H_REC);
end;

{ v becomes a variable here;  only_new: it gets a value first, so what it has now is not needed }
procedure lend(v: popnd; only_new: byte);
var
  i, all: byte;
begin
  all := has_texts(v^.t);
  if lent_n = MOST_LENT then begin
    err(97);
    exit;
  end;
  i := a_place(v^.t, ord(all = 0));
  lent[lent_n].which := v^.lev;
  lent[lent_n].more := v^.v;
  lent[lent_n].to_ := i;
  inc(lent_n);
  if only_new = 0 then begin
    copy_here(i, RT_H_GET, v^.lev, v^.v);
    if all <> 0 then begin
      its_texts(i, 2);  { (now they are in two places, and counted so.  If raise comes in between, that is still
          right) }
    end;
  end;
  place_i(v, i);
end;

{ 1: it is stored;  0: l is a variable here now }
function store_far(l: popnd): byte;
var
  wait: byte;
begin
  if short_(l^.t) <> 0 then begin
    if go_counted(l^.t) <> 0 then begin
      this_one(l^.lev, l^.v, 2);
      big(RT_H_XSET);
      exit(1);
    end;
    load;
    this_one(l^.lev, l^.v, types[l^.t].size);
    big(RT_H_VPUT);
    exit(1);
  end;
  if found.k = O_FAR then near_;
  if found.k = O_IDX then address;
  wait := ord((found.k = O_ADR) or (found.k = O_AX));
  if wait <> 0 then b2($48, $da);
  lend(l, 1);
  if wait <> 0 then b2($fa, $68);
  Result := 0;
end;

{ E: that variable }
procedure one_of(i: byte; n: byte; t: byte);
var
  v1_: byte;
  v2_: word;
begin
  if level = 1 then v1_ := O_GLOB else v1_ := O_LOC;  { (room_for goes down there, and up here) }
  if level = 1 then v2_ := opens[i].at - 2 * n else v2_ := opens[i].at + 2 * n;
  set_(v1_, t, v2_);
  found.lev := level;
end;

procedure closed;
var
  i: byte;
begin
  dec(opens_n);
  i := opens_n;
  if opens[i].var_ <> 0 then begin
    one_of(i, 0, TY_NIL);
    load;
    ax_to(RT_R);
    one_of(i, 1, TY_NIL);
    load;
    big(RT_H_BACK);
  end;
  one_of(i, 2, TY_NIL);
  load;
  ax_to(RT_R);
  one_of(i, 1, TY_NIL);
  load;
  jsr(RT_DISPOSE);
  one_of(i, 0, TY_NIL);
  address;
  ax_to(RT_R);
  ax_const(0);
  big(RT_H_SET);
end;

procedure give_back(from: byte);
var
  i, old, all: byte;
begin
  old := 0;
  while lent_n <> from do begin
    dec(lent_n);
    if lent[lent_n].which = 255 then begin
      closed;
      continue;
    end;
    i := lent[lent_n].to_;
    all := has_texts(spare[i].t);
    if all <> 0 then begin
      old := a_place(spare[i].t, 1);
      copy_here(old, RT_H_GET, lent[lent_n].which, lent[lent_n].more);
    end;
    copy_here(i, RT_H_PUT, lent[lent_n].which, lent[lent_n].more);
    if all <> 0 then begin
      its_texts(old, 1);
      its_texts(i, 0);
    end;
  end;
end;

{ AX: the index, R: the array.  E is that thing }
procedure thing(t: byte);
var
  v: opnd;
  i: byte;
  size: word;
begin
  i := a_place(0, 1);
  size := types[t].size;
  const_to(RT_L, size);
  fast_from := here;
  fast_size := size;
  place_i(@v, i);
  variable_to(RT_T, @v);
  big(RT_H_IDX);
  fast_at := here;
  set_(O_FAR, t, 0);
  found.lev := i;
end;

{ the thing AX bytes behind that one }
function step(from: byte): byte;
var
  v: opnd;
  i: byte;
begin
  i := a_place(0, 1);
  place_i(@v, i);
  variable_to(RT_T, @v);
  place_i(@v, from);
  variable_to(RT_R, @v);
  big(RT_H_STEP);
  Result := i;
end;

function array_job_at(job: byte; x: byte): byte;
label 901;
var
  i: byte;
  v1_: popnd;
begin
  case job of
    JOB_FAR_LOAD: load_;
    JOB_FAR_NEAR: near_;
    JOB_FAR_STORE: exit(store_far(job_l));
    JOB_BORROW: begin
      if x <> 0 then v1_ := @found else v1_ := job_l;
      lend(v1_, 0);
    end;
    JOB_GIVE_BACK: begin
      if x = 255 then exit(lent_n);
      give_back(x);
    end;
    JOB_FAR_END: begin
      give_back(0);
      i := 0;
      while i <> spare_n do begin
        if spare[i].serial > x then spare[i].serial := 0;
        inc(i);
      end;
    end;
    JOB_FAR_BEGIN: begin
      spare_n := 0;
      lent_n := 0;
      opens_n := 0;
      fast_at := 0;
    end;
    JOB_FAR_KEEP: begin
      fast_at := 0;  { it will be asked for more than once }
    end;
    JOB_OPENED: begin
      if lent_n = MOST_LENT then begin
        err(97);
        goto 901;
      end;
      opens[opens_n].var_ := x;
      opens[opens_n].at := job_l^.v;
      inc(opens_n);
      lent[lent_n].which := 255;
      inc(lent_n);
    end;
    JOB_THING: thing(x);
    JOB_STEP: exit(step(x));
  end;
  901: ;
  Result := 0;
end;

begin
  go_array_job_at := array_job_at;
end.
