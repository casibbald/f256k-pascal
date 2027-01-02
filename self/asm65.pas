unit Asm65;
{ asm.c: assembly within a program, and what an operating system needs: procedures for interrupts, and a machine
  without the K2's kernel. }
{$B-,R-}
interface
uses Kinds, Outside, Scan, Names, Gen, Alone, Expr;

procedure assembly;
procedure interrupt_begins_;
procedure takeover_;
procedure assert_;

implementation

const
  ABS_ = 4;
  ABX = 6;
  ABY = 7;
  ACC = 1;
  ASM_NAMES = 253;
  F_PLACED = 2;
  IAX = 14;
  IMM = 2;
  IMP = 0;
  IND = 13;
  IZP = 11;
  IZX = 9;
  IZY = 10;
  K_RECORD = 8;
  M_ZP_FIRST = 16;
  M_ZP_N = 88;
  MOST_WAIT = 30;
  OPS_N = 83;
  REL = 12;
  RT_HEAP = $52;
  RT_P_EXIT = $c71;
  RT_P_POLL = $d95;
  RT_RTERROR = $2fd;
  RT_SP = $10;
  RT_TICK = $56;
  S_CONST = 1;
  S_VAR = 3;
  S_PROP = 8;
  S_PROC = 9;
  S_LABEL = 11;
  T_ID = 1;
  T_INT = 2;
  T_STR = 4;
  T_PLUS = 5;
  T_MINUS = 6;
  T_LT = 11;
  T_GT = 13;
  T_RPAR = 16;
  T_COMMA = 19;
  T_SEMI = 20;
  T_COLON = 21;
  T_DOT = 23;
  T_AT = 30;
  T_ABSOLUTE = 32;
  T_END = 42;
  TY_REAL = 5;
  TY_STR = 6;
  ZP = 3;
  ZP_ROOM = 256;
  ZPX = 5;
  ZPY = 8;
  masks: array[0..15] of word = ($efc, $ef8, $7a, $19c, $7c, $118, $38, $78, $1c, $18, $6010, $10, $1000, 1, 5, 4);
  op_high: array[0..82] of byte = (0, 1, 2, 4, 4, 4, 5, 5, 5, 5, 6, 6, 6, 6, 9, 9, 9, 9, 9, 9, 9, 9, 12, 12, 12, 17,
      33, 33, 33, 37, 38, 44, 44, 44, 46, 53, 58, 60, 60, 60, 60, 60, 60, 60, 61, 61, 61, 61, 61, 61, 68, 69, 69, 70,
          70, 70, 72, 72, 72, 72, 72, 74, 74, 74, 74, 74, 76, 76, 76, 76, 76, 78, 78, 78, 78, 78, 78, 78, 79, 79, 88,
              92, 92);
  op_low: array[0..82] of byte = (98, 163, 75, 66, 82, 144, 19, 136, 164, 235, 32, 42, 162, 178, 98, 99, 104, 117,
      143, 207, 247, 248, 130, 151, 152, 209, 162, 183, 184, 143, 81, 96, 119, 120, 81, 207, 32, 224, 225, 227, 234,
          239, 247, 248, 96, 97, 99, 111, 119, 120, 143, 203, 209, 104, 107, 114, 34, 130, 131, 136, 143, 96, 111,
              119, 120, 121, 23, 24, 67, 82, 98, 33, 65, 66, 87, 224, 242, 248, 0, 23, 8, 32, 68);
  op_code: array[0..82] of byte = (97, 33, 2, 144, 176, 240, 32, 48, 208, 16, 128, 0, 80, 112, 24, 216, 88, 184, 193,
      2, 224, 192, 194, 202, 136, 65, 226, 232, 200, 64, 32, 161, 162, 160, 66, 234, 1, 72, 139, 11, 75, 8, 218, 90,
          104, 171, 43, 40, 250, 122, 194, 34, 98, 64, 107, 96, 225, 56, 248, 120, 226, 129, 219, 130, 128, 96, 170,
              168, 91, 27, 123, 16, 0, 59, 186, 138, 154, 155, 152, 187, 203, 235, 251);
  op_ways: array[0..82] of byte = (0, 0, 2, 12, 12, 12, 4, 12, 12, 12, 12, 14, 12, 12, 13, 13, 13, 13, 0, 15, 8, 8,
      2, 13, 13, 0, 2, 13, 13, 10, 11, 0, 3, 4, 2, 13, 0, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 15, 2,
          2, 13, 13, 13, 0, 13, 13, 13, 15, 1, 13, 5, 6, 7, 13, 13, 13, 13, 13, 9, 9, 13, 13, 13, 13, 13, 13, 13, 13,
              13, 13);
  adds: array[0..14] of byte = (0, 8, 0, 4, 12, 20, 28, 24, 20, 0, 16, 17, 0, 44, 60);
  other_code: array[0..4] of byte = ($c2, $e2, $20, $60, $60);
  other_way: array[0..4] of byte = (ACC, ACC, IMM, ABS_, ABX);
  other_is: array[0..4] of byte = ($3a, $1a, $89, $9c, $9e);
var
  wait_at: array[0..29] of word;
  wait_how: array[0..29] of byte;
  wait_for: array[0..29] of psym;
  waits: byte;
  av: word;
  a_part: byte;
  a_sym: psym;


{ the word in hand is this one }
function is_name(a: byte; b: byte): byte;
var
  v1_: byte;
begin
  if (tok <> T_ID) or (tname[0] <> a) then exit(0);
  if b <> 0 then v1_ := ord((tname_len = 2) and (tname[1] = b)) else v1_ := ord(tname_len = 1);
  Result := v1_;
end;

{ @name, whose @ is in hand }
function asm_label: psym;
var
  s: psym;
begin
  next;
  if (tname_len > 100) or (tok <> T_ID) and (tok < T_ABSOLUTE) then begin
    err(220);
    exit(nil);
  end;
  s := find(ASM_NAMES);
  if s = nil then s := add(ASM_NAMES, S_LABEL, 0, 0);
  Result := s;
end;

{ a number, a constant, where a variable or a procedure is;  the place of a local one in what its procedure has }
function one: word;
var
  s: psym;
  v: word;
  t: byte;
begin
  v := 0;
  if tok = T_INT then v := tval
  else if (tok = T_STR) and (tstr[0] = 1) then v := tstr[1]
  else if tok = T_AT then begin
    s := asm_label;
    if s = nil then exit(0);
    if s^.flag and F_PLACED <> 0 then v := s^.val_
    else a_sym := s;
  end else if is_name(ord('B'), ord('P')) <> 0 then v := fp_of(level)  { where that is that this procedure has }
  else if tok = T_ID then begin
    s := known;
    if s = nil then exit(0);
    v := s^.val_;
    t := s^.typ;
    if s^.kind = S_CONST then begin
      if (t = TY_REAL) or (t = TY_STR) then err(220);
    end else if ((s^.kind < S_VAR) or (s^.kind > S_PROP)) and (s^.kind <> S_PROC) then err(220);
    if s^.kind = S_PROC then tp_uses(v);
    next;
    while (tok = T_DOT) and (cls(t) = K_RECORD) do begin
      next;
      s := nil;
      if tok = T_ID then s := find(types[t].index);
      if s = nil then begin
        err(41);
        exit(0);
      end;
      inc(v, s^.val_);
      t := s^.typ;
      next;
    end;
    exit(v);
  end else err(220);
  next;
  Result := v;
end;

procedure operand;
var
  op: byte;
  v: word;
begin
  a_part := 0;
  a_sym := nil;
  av := 0;
  if tok = T_LT then a_part := 1
  else if tok = T_GT then a_part := 2;
  if a_part <> 0 then next;
  op := T_PLUS;
  if tok = T_MINUS then begin
    op := T_MINUS;
    next;
  end;
  while true do begin
    v := one;
    if op = T_PLUS then inc(av, v)
    else dec(av, v);
    op := tok;
    if (op <> T_PLUS) and (op <> T_MINUS) or (error <> 0) then break;
    next;
  end;
  if (a_sym <> nil) and (av <> 0) then begin
    err(220);  { (a label that is still to come has nothing added) }
  end;
end;

procedure waits_here(how: byte);
begin
  if waits = MOST_WAIT then begin
    err(99);
    exit;
  end;
  wait_at[waits] := here;
  wait_how[waits] := how;
  wait_for[waits] := a_sym;
  inc(waits);
end;

{ one byte of it }
procedure put_part;
var
  v1_: word;
begin
  if a_sym <> nil then begin
    if a_part = 0 then err(220);
    waits_here(a_part);
  end;
  if a_part = 2 then v1_ := av shr 8 else v1_ := av;
  b1(v1_);
end;

{ the branch whose second byte is at at_ goes to to }
procedure put_far_jump(at_: word; to_: word);
var
  d: word;
begin
  d := to_ - at_ - 1;
  if (d > 127) and (d < 65408) then err(221);
  if error = 0 then code_put(at_, d);
end;

{ is there no operand on this line? }
function nothing_more: byte;
var
  c: byte;
begin
  while (lin[at] = 32) or (lin[at] = 9) do inc(at);
  c := lin[at];
  if (c = 0) or (c = ord(';')) or (c = 123) or (c = ord('/')) then exit(1);
  Result := ord((c = ord('(')) and (lin[at + 1] = ord('*')));
end;

{ reads the operand: how it is addressed }
function way_of(can: word): byte;
var
  k, c, small, v1_, v2_, v3_, v4_, v5_, v6_, v7_, v8_, v9_, v10_: byte;
begin
  if can = 1 then begin  { (others may stand behind it on the line) }
    next;
    exit(IMP);
  end;
  if nothing_more <> 0 then begin
    next;
    if can and (1 shl ACC) <> 0 then v1_ := ACC else v1_ := IMP;
    exit(v1_);
  end;
  c := lin[at];
  if c = ord('#') then begin
    inc(at);
    next;
    operand;
    exit(IMM);
  end;
  if c = ord('(') then begin
    inc(at);
    next;
    operand;
    small := ord((av < 256) or (a_part <> 0));
    if tok = T_COMMA then begin
      next;
      if is_name(ord('X'), 0) = 0 then err(220);
      next;
      need(T_RPAR, 5);
      if can and (1 shl IAX) <> 0 then begin
        v3_ := IAX
      end else begin
        if small <> 0 then v2_ := IZX else v2_ := 255;
        v3_ := v2_
      end;
      exit(v3_);
    end;
    if tok <> T_RPAR then err(5);
    k := nothing_more;
    next;
    if (k = 0) and (tok = T_COMMA) then begin
      next;
      if (is_name(ord('Y'), 0) = 0) or (small = 0) then err(220);
      next;
      exit(IZY);
    end;
    if can and (1 shl IND) <> 0 then begin
      v5_ := IND
    end else begin
      if small <> 0 then v4_ := IZP else v4_ := 255;
      v5_ := v4_
    end;
    exit(v5_);
  end;
  next;
  if (is_name(ord('A'), 0) <> 0) and (can and (1 shl ACC) <> 0) then begin
    next;
    exit(ACC);
  end;
  operand;
  if can and (1 shl REL) <> 0 then exit(REL);
  small := ord((av < 256) and (a_sym = nil) or (a_part <> 0));
  if small <> 0 then v6_ := ZP else v6_ := ABS_;
  k := v6_;
  if tok = T_COMMA then begin
    next;
    if is_name(ord('X'), 0) <> 0 then begin
      v8_ := ZPX
    end else begin
      if is_name(ord('Y'), 0) <> 0 then v7_ := ZPY else v7_ := 255;
      v8_ := v7_
    end;
    k := v8_;
    if k = 255 then begin
      err(220);
      exit(255);
    end;
    next;
    if k = ZPX then begin
      if (small <> 0) and (can and (1 shl ZPX) <> 0) then v9_ := ZPX else v9_ := ABX;
      exit(v9_);
    end;
    if (small <> 0) and (can and (1 shl ZPY) <> 0) then v10_ := ZPY else v10_ := ABY;
    exit(v10_);
  end;
  if (k = ZP) and (can and (1 shl ZP) = 0) then k := ABS_;
  Result := k;
end;

function look_up(n: byte; b: byte): byte;
var
  i: byte;
begin
  i := 0;
  while i <> OPS_N do begin
    if op_high[i] = n then if op_low[i] = b then exit(i);
    inc(i);
  end;
  Result := 255;
end;

function is_allowed(can: word; how: byte): byte;
begin
  while how <> 0 do begin
    can := can shr 1;
    dec(how);
  end;
  Result := lo(can) and 1;
end;

{ the word in hand is one, with its operand;  0: it is none }
function instruction: byte;
var
  can: word;
  i, n, b, g, how: byte;
begin
  if (tname_len <> 3) or (tok <> T_ID) and (tok < T_ABSOLUTE) then exit(0);
  g := tname[1] - ord('A');
  n := tname[0] - ord('A');
  n := lo(n shl 2) or lo(g shr 3);
  b := tname[2] - ord('A');
  b := b or lo(g shl 5);
  i := look_up(n, b);
  if i = 255 then exit(0);
  b := op_code[i];
  g := op_ways[i];
  can := masks[g];
  tok := T_ID;
  how := way_of(can);
  if error <> 0 then exit(1);
  if how = 255 then begin
    err(220);
    exit(1);
  end;
  if is_allowed(can, how) = 0 then begin
    err(220);
    exit(1);
  end;
  n := b + adds[how];
  if (how = IMM) and (b and 3 = 1) then inc(n, 8);
  if (how = ABY) and (b = $a2) then n := $be;
  i := 0;
  while i <> 5 do begin
    if (other_code[i] = b) and (other_way[i] = how) then n := other_is[i];
    inc(i);
  end;
  if (b = $20) and (can = 1 shl ABS_) then n := $20;
  b1(n);
  case how of
    IMP, ACC: ;
    REL: begin
      if a_sym <> nil then begin
        waits_here(3);
        b1(0);
      end else begin
        b1(0);
        put_far_jump(here - 1, av);
      end;
    end;
    ABS_, ABX, ABY, IND, IAX: begin
      if a_part <> 0 then err(220);
      if a_sym <> nil then waits_here(0);
      w2(av);
    end;
    else
      put_part;
  end;
  Result := 1;
end;

procedure assembly;
var
  s: psym;
  mark_, v, v1_: word;
  i, how: byte;
begin
  mark_ := names_top;
  waits := 0;
  dropped := label_;
  next;
  while (tok <> T_END) and (error = 0) do begin
    if tok = T_SEMI then next
    else if tok = T_AT then begin
      s := asm_label;
      if s = nil then break;
      if s^.flag and F_PLACED <> 0 then err(43);
      s^.flag := s^.flag or F_PLACED;
      s^.val_ := here;
      next;
      need(T_COLON, 2);
    end else if (is_name(ord('D'), ord('B')) <> 0) or (is_name(ord('D'), ord('W')) <> 0) then begin
      how := ord(tname[1] = ord('W'));
      repeat
        next;
        operand;
        if how <> 0 then begin
          if a_sym <> nil then waits_here(0);
          w2(av);
        end else put_part;
      until tok <> T_COMMA;
    end else if instruction = 0 then err(220);
  end;
  i := 0;
  while (i <> waits) and (error = 0) do begin
    s := wait_for[i];
    if s^.flag and F_PLACED = 0 then begin
      err(40);
      break;
    end;
    v := s^.val_;
    how := wait_how[i];
    if how = 3 then put_far_jump(wait_at[i], v)
    else if how = 0 then patch(wait_at[i], v)
    else begin
      if how = 2 then v1_ := v shr 8 else v1_ := v;
      code_put(wait_at[i], v1_);
    end;
    inc(i);
  end;
  names_drop(mark_, 0);
  dropped := label_;
  need(T_END, 14);
end;

procedure interrupt_begins_;
var
  room, inner, to_: word;
begin
  if data_room < ZP_ROOM + 256 then begin
    err(98);
    exit;
  end;
  dec(data_top, ZP_ROOM);  { (among the global variables) }
  room := data_top;
  b1($48);
  b2($da, $5a);
  b1($d8);
  b2($a2, M_ZP_N - 1);
  b2($b5, M_ZP_FIRST);
  b3($9d, room);
  b1($ca);
  b2($10, $f8);
  to_ := room + M_ZP_N;
  b2($a9, to_);
  b2($85, RT_SP);
  b2($a9, to_ shr 8);
  b2($85, RT_SP + 1);
  b2($a9, $ff);
  b2($85, RT_HEAP + 1);
  b2($85, RT_TICK);
  b1($20);
  inner := here;
  w2(0);
  b2($a2, M_ZP_N - 1);
  b3($bd, room);
  b2($95, M_ZP_FIRST);
  b1($ca);
  b2($10, $f8);
  b2($7a, $fa);
  b2($68, $40);
  patch(inner, here);
end;

{ takeover(handler): from now on the machine is the
  program's.  No interrupts until it allows them; loops do not ask for RUN/STOP any more; and what would end the program calls handler, which does not come back. }
procedure takeover_;
var
  s: psym;
  v: word;
begin
  lacks;
  if tok <> T_ID then begin
    err(41);
    exit;
  end;
  s := known;
  if s = nil then exit;
  if (s^.kind <> S_PROC) or (s^.n <> 0) or (s^.typ <> 0) or (s^.lev <> 1) or (s^.owner <> 0) or (s^.link
      = 65535) then begin
    err(216);
    exit;
  end;
  v := s^.val_;
  tp_uses(v);
  next;
  b1($78);
  b2($a9, $60);
  b3($8d, RT_P_POLL);
  b2($a9, $20);
  b3($8d, RT_P_EXIT);
  ax_const(v);
  b3($8d, RT_P_EXIT + 1);
  b3($8e, RT_P_EXIT + 2);
  ax_const(65152);
  b3($8d, RT_P_EXIT + 3);
  b3($8e, RT_P_EXIT + 4);
end;

{ assert(condition): if it does not hold, the program stops here }
procedure assert_;
var
  no, yes: word;
begin
  condition;
  if error <> 0 then exit;
  no := jump_false;
  yes := jump(0);
  land(no, here);
  b2($a9, 227);
  jsr(RT_RTERROR);
  land(yes, here);
end;

end.
