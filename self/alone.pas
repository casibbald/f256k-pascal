unit Alone;
(* alone.c: programs without the run-time: {$BARE}.  What other programs call in the run-time lies in front of such a
  program, in pieces, and only those that are called.  Which these are is known when it has been compiled once, so it
    is done several times, as for tight code (gen.c), which it is as well.  tools/make_bare.py makes the pieces and
      says how they lie there. *)
{$B-,R-}
interface
uses Kinds, Outside, Scan;

procedure lacks;
function rt(to_: word): word;
procedure rt_not(to_: word);
procedure bare_word(which: byte; from: word; to_: word);
procedure bare_begin;
procedure bare_pieces;
function bare_halt: word;
procedure bare_ends;
function bare_done: byte;
function bare_room: word;

implementation

const
  AT_NAMES = 2;
  BEGINS = 0;
  HIGHEST = 65529;
  M_CODE = 8192;
  M_BARE_LAST = 40959;
  M_BARE_DATA = 40960;
  M_BARE_STACK = 45056;
  M_BARE_BEHIND = 49152;
  NOTHING = 1;
  RT_ADDHW = $7af;
  RT_CODE = $2000;
  RT_COPY = $9ed;
  RT_COUNT = $95a;
  RT_DEC1 = $98e;
  RT_DEC2 = $978;
  RT_DIV = $67e;
  RT_ENTER = $41f;
  RT_ENTER0 = $48a;
  RT_ENTER2 = $48c;
  RT_ENTERB = $462;
  RT_ENTERW = $475;
  RT_ENTERZ = $45d;
  RT_ERR90 = $2fb;
  RT_FILLCHAR = $994;
  RT_FORDOWN = $8f8;
  RT_FORUP = $8e7;
  RT_HALT = $2f5;
  RT_I2L = $866;
  RT_I2LPUSH = $84a;
  RT_INC1 = $988;
  RT_INC2 = $968;
  RT_INDEX = $6f2;
  RT_INDEXB = $704;
  RT_LCHR = $156c;
  RT_LEAVE = $56e;
  RT_LEAVE2 = $542;
  RT_LEAVEP = $55c;
  RT_LEAVESTR = $5df;
  RT_LITERAL = $1550;
  RT_LLD = $816;
  RT_LOCADR = $939;
  RT_LPUSH = $834;
  RT_LST = $825;
  RT_MOD = $68c;
  RT_MOVE = $a12;
  RT_MUL = $5eb;
  RT_NEGATE = $69a;
  RT_OPENIX = $76f;
  RT_PUSH1 = $8cb;
  RT_PUSH2 = $8d4;
  RT_PUSHVAL = $9bd;
  RT_PUT1 = $94a;
  RT_PUT2 = $944;
  RT_PUTR = $94f;
  RT_RANGE = $7cf;
  RT_RTERROR = $2fd;
  RT_SARR = $1514;
  RT_SASG = $15bc;
  RT_SCAT = $158a;
  RT_SCATC = $1501;
  RT_SCATT = $1584;
  RT_SCHR = $14f8;
  RT_SCHR1 = $15d5;
  RT_SCMP = $15ee;
  RT_SCOPY = $1628;
  RT_SDELETE = $1667;
  RT_SETADD = $1793;
  RT_SETDIF = $185c;
  RT_SETEQ = $186b;
  RT_SETGE = $1896;
  RT_SETIN = $180d;
  RT_SETINT = $184f;
  RT_SETLE = $187f;
  RT_SETLOAD = $17c6;
  RT_SETNEW = $1768;
  RT_SETPAR = $18a9;
  RT_SETRANGE = $17aa;
  RT_SETSTORE = $17e8;
  RT_SETUNI = $1842;
  RT_SHL = $6a8;
  RT_SHR = $6d3;
  RT_SINSERT = $16a2;
  RT_SLEN = $15e5;
  RT_SPAR = $152a;
  RT_SPOS = $1726;
  RT_SPUSH = $14d5;
  RT_SWAPR = $8c0;
  RT_U2L = $869;
  RT_U2LPUSH = $84d;
  RT_UDIV = $650;
  RT_UFORDOWN = $926;
  RT_UFORUP = $915;
  RT_UMOD = $65a;
  RT_UPPER = $14c5;
  helpers: array[0..83] of word = (RT_PUSH1, RT_PUSH2, RT_PUSHVAL, RT_COPY, RT_MOVE, RT_FILLCHAR, RT_NEGATE, RT_MUL,
      RT_DIV, RT_MOD, RT_UDIV, RT_UMOD, RT_SHL, RT_SHR, RT_INDEX, RT_INDEXB, RT_OPENIX, RT_ADDHW, RT_RANGE, RT_SWAPR,
          RT_FORUP, RT_FORDOWN, RT_UFORUP, RT_UFORDOWN, RT_LOCADR, RT_PUT1, RT_PUT2, RT_PUTR, RT_COUNT, RT_INC1,
              RT_INC2, RT_DEC1, RT_DEC2, RT_ENTER, RT_ENTER0, RT_ENTER2, RT_ENTERB, RT_ENTERW, RT_ENTERZ, RT_LEAVE,
                  RT_LEAVE2, RT_LEAVEP, RT_LEAVESTR, RT_RTERROR, RT_ERR90, RT_HALT, RT_LLD, RT_LST, RT_LPUSH,
                      RT_I2LPUSH, RT_U2LPUSH, RT_I2L, RT_U2L, RT_SPUSH, RT_SCHR, RT_SCAT, RT_SCATT, RT_SASG, RT_SCMP,
                          RT_SLEN, RT_SCOPY, RT_SPOS, RT_SDELETE, RT_SINSERT, RT_SCHR1, RT_LITERAL, RT_SARR,
                              RT_SCATC, RT_SPAR, RT_LCHR, RT_UPPER, RT_SETNEW, RT_SETADD, RT_SETRANGE, RT_SETLOAD,
                                  RT_SETSTORE, RT_SETIN, RT_SETUNI, RT_SETDIF, RT_SETINT, RT_SETEQ, RT_SETLE,
                                      RT_SETGE, RT_SETPAR);
var
  bare_may: byte;
  bare_first: word;
  bare_last: word;
  bare_data: word;
  bare_top: word;
  bare_stack: word;
  bare_behind: word;
  bare_user: word;
  bare_changed: byte;
  bare_lacks: byte;
  pieces_n: byte;
  names_n: byte;
  there: array[0..99] of byte;
  calls_n: array[0..99] of byte;
  piece_at: array[0..99] of word;


function word_from(at: word): word;
begin
  Result := piece_get(at) or word(piece_get(at + 1)) shl 8;
end;

function piece(p: byte): word;
begin
  Result := word_from(AT_NAMES + 3 * names_n + 2 * p);
end;

{ this needs the run-time.  Whether it is used at all is known only later }
procedure lacks;
begin
  if (bare = 0) or (tp_away <> 0) then exit;
  bare_lacks := 1;
  if tight > 5 then err(231);
end;

function rt_name(to_: word): byte;
var
  i: byte;
begin
  i := 0;
  while i <> names_n do begin
    if helpers[i] = to_ then exit(i);
    inc(i);
  end;
  Result := 255;
end;

{ something in the run-time: where that is in this program }
function rt(to_: word): word;
var
  n, p: byte;
  e: word;
begin
  if (bare = 0) or (to_ >= M_CODE) then exit(to_);
  n := rt_name(to_);
  if n = 255 then begin
    lacks;
    exit(M_CODE);
  end;
  e := AT_NAMES + 3 * n;
  p := piece_get(e);
  if (tp_away = 0) and (calls_n[p] <> 255) then inc(calls_n[p]);
  Result := piece_at[p] + word_from(e + 1);
end;

{ that call was taken back }
procedure rt_not(to_: word);
var
  p: byte;
begin
  if (bare = 0) or (tp_away <> 0) then exit;
  p := piece_get(AT_NAMES + 3 * rt_name(to_));
  if calls_n[p] <> 255 then dec(calls_n[p]);
end;

(* {$BARE}, {$CODE from,to} and so on: it is the which-th *)
procedure bare_word(which: byte; from: word; to_: word);
begin
  if bare_may = 0 then begin
    err(232);
    exit;
  end;
  if (which <> 0) and (from >= to_) then begin
    err(232);
    exit;
  end;
  bare := 1;
  if which = 1 then begin
    if (from < M_CODE) or (to_ > HIGHEST) then begin
      err(232);
      exit;
    end;
    bare_first := from;
    bare_last := to_;
  end;
  if which = 2 then begin
    bare_data := from;
    bare_top := to_ + 1;
  end;
  if which = 3 then begin
    bare_stack := from;
    bare_behind := to_ + 1;
  end;
end;

{ before the first word is read }
procedure bare_begin;
begin
  bare := 0;
  bare_may := 1;
  bare_first := M_CODE;
  bare_last := M_BARE_LAST;
  bare_data := M_BARE_DATA;
  bare_top := M_BARE_STACK;
  bare_stack := M_BARE_STACK;
  bare_behind := M_BARE_BEHIND;
  code_shift := 0;
  bare_failed := 0;
  bare_vectors := 0;
  bare_vector[0] := 0;
  bare_vector[1] := 0;
  bare_vector[2] := 0;
  bare_changed := 0;
  bare_lacks := 0;
end;

function over(from: word; behind: word; from2: word; behind2: word): byte;
begin
  Result := ord((from < behind2) and (from2 < behind));
end;

{ and behind it: room for those that are needed, as far as is known }
procedure bare_pieces;
var
  i: byte;
begin
  bare_may := 0;
  if (bare = 0) or (error <> 0) then exit;
  if (over(bare_first, bare_last + 1, bare_data, bare_top) <> 0) or (over(bare_first, bare_last + 1, bare_stack,
      bare_behind) <> 0) or (over(bare_data, bare_top, bare_stack, bare_behind) <> 0) or (word(bare_behind
          - bare_stack) < 1024) then begin
    err(232);
    exit;
  end;
  names_n := piece_get(0);
  pieces_n := piece_get(1);
  if tight > 3 then begin
    bare_base := bare_first;
    bare_limit := bare_last;
  end else begin
    bare_base := M_CODE;
    bare_limit := 49151;
  end;
  code_shift := bare_base - RT_CODE;
  here := bare_base;
  data_top := bare_top;
  i := 0;
  while i <> pieces_n do begin
    if tight < 2 then there[i] := 0;
    if i <= NOTHING then there[i] := 1;
    calls_n[i] := 0;
    piece_at[i] := here;
    if there[i] <> 0 then inc(here, word_from(piece(i)));
    inc(i);
  end;
  bare_user := here;
end;

{ where it ends up, 0: it never does }
function bare_halt: word;
var
  p: byte;
  v1_: word;
begin
  p := piece_get(AT_NAMES + 3 * rt_name(RT_HALT));
  if there[p] <> 0 then v1_ := piece_at[p] else v1_ := 0;
  Result := v1_;
end;

function filled_in(p: byte; to_: word): word;
var
  v1_: word;
begin
  if p <> 255 then exit(piece_at[p] + to_);
  case lo(to_) of
    0: exit(code_main);
    1: exit(data_top);
    2: exit(bare_top);
    3: exit(bare_stack);
    4: exit(bare_behind);
    5: begin
      if bare_failed <> 0 then v1_ := bare_failed else v1_ := rt(RT_HALT);
      exit(v1_);
    end;
    6: exit(bare_user);
  end;
  Result := here;
end;

{ now it is known which ones are needed; and those that are there are written }
procedure bare_ends;
var
  i, n, more_, p: byte;
  at_, to_, long_, k: word;
begin
  more_ := 1;
  if (bare = 0) or (error <> 0) then exit;
  calls_n[BEGINS] := 1;
  calls_n[NOTHING] := 1;
  while more_ <> 0 do begin  { and those that these need }
    more_ := 0;
    i := 0;
    while i <> pieces_n do begin
      if calls_n[i] <> 0 then begin
        at_ := piece(i) + 2;
        n := piece_get(at_);
        inc(at_);
        while n <> 0 do begin
          p := piece_get(at_ + 2);
          if (p <> 255) and (calls_n[p] = 0) then begin
            calls_n[p] := 1;
            more_ := 1;
          end;
          inc(at_, 5);
          dec(n);
        end;
      end;
      inc(i);
    end;
  end;
  i := 0;
  while i <> pieces_n do begin
    if there[i] <> 0 then begin
      at_ := piece(i);
      long_ := word_from(at_);
      n := piece_get(at_ + 2);
      inc(at_, 3);
      to_ := at_ + 5 * n;
      k := 0;
      while k <> long_ do begin
        code_put(piece_at[i] + k, piece_get(to_ + k));
        inc(k);
      end;
      while n <> 0 do begin
        to_ := filled_in(piece_get(at_ + 2), word_from(at_ + 3));
        k := piece_at[i] + word_from(at_);
        code_put(k, to_);
        code_put(k + 1, to_ shr 8);
        inc(at_, 5);
        dec(n);
      end;
    end;
    p := ord(calls_n[i] <> 0);
    if p <> there[i] then begin
      if (p <> 0) or (tight < 5) then begin  { (later it only gets more, so this ends) }
        there[i] := p;
        bare_changed := 1;
      end;
    end;
    inc(i);
  end;
  if bare_vectors = 0 then begin
    code_put(piece_at[BEGINS], $ea);  { (the sei is for who has the machine: others would stop the clock of the
        system they run in) }
  end;
  i := 0;
  while i <> 3 do begin
    if bare_vector[i] = 0 then bare_vector[i] := piece_at[NOTHING];
    inc(i);
  end;
  if bare_vector[1] = piece_at[NOTHING] then bare_vector[1] := bare_base;
end;

function bare_done: byte;
begin
  Result := ord((tight > 6) and (tight_failed = 0) and (bare_changed = 0) and (bare_lacks = 0));
end;

function bare_room: word;
begin
  Result := data_top - bare_data;
end;

begin
  go_rt := rt;
  go_bare_room := bare_room;
end.
