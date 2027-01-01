unit Std;
{ std.c: the built-in procedures. }
{$B-,R-}
interface
uses Kinds, Scan, Names, Gen, Alone, Little, Arrays, Large, Words, Expr, Logic, Wide, Classes;

procedure text_with_values;
procedure standard(which: byte);

implementation

const
  D_KBD = 0;
  D_CON = 1;
  JOB_TAKEOVER = 1;
  JOB_BORROW = 3;
  JOB_DELETE = 3;
  JOB_INSERT = 4;
  JOB_SETLENGTH = 5;
  JOB_KEEP_IT = 6;
  JOB_INSERT_THING = 7;
  JOB_PUSH = 8;
  JOB_WAITS = 11;
  JOB_TEXT_MADE = 17;
  JOB_READ = 18;
  JOB_READ_ON = 19;
  JOB_WRITE = 20;
  JOB_WRITE_ON = 21;
  JOB_OWNED = 22;
  JOB_RECORD = 27;
  K_INT = 1;
  K_CHAR = 2;
  K_ENUM = 4;
  K_REAL = 5;
  K_STRING = 6;
  K_ARRAY = 7;
  K_RECORD = 8;
  K_SET = 9;
  K_PTR = 10;
  K_FILE = 11;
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
  O_STK = 7;
  O_TEXT = 10;
  O_FAR = 13;
  P_WRITE = 0;
  P_WRITELN = 1;
  P_READ = 2;
  P_READLN = 3;
  P_STR = 4;
  P_VAL = 5;
  P_DELETE = 6;
  P_INSERT = 7;
  P_HALT = 8;
  P_EXIT = 9;
  P_NEW = 10;
  P_DISPOSE = 11;
  P_MARK = 12;
  P_RELEASE = 13;
  P_FILLCHAR = 14;
  P_MOVE = 15;
  P_RANDOMIZE = 16;
  P_DELAY = 17;
  P_CLRSCR = 18;
  P_GOTOXY = 19;
  P_CLREOL = 20;
  P_LOWVIDEO = 21;
  P_NORMVIDEO = 22;
  P_ASSIGN = 23;
  P_RESET = 24;
  P_REWRITE = 25;
  P_APPEND = 26;
  P_CLOSE = 27;
  P_FLUSH = 28;
  P_RENAME = 30;
  P_SEEK = 31;
  P_BLOCKREAD = 32;
  P_BLOCKWRITE = 33;
  P_GETMEM = 34;
  P_FREEMEM = 35;
  P_INSLINE = 36;
  P_DELLINE = 37;
  P_GRAPHMODE = 38;
  P_HIDESPRITE = 47;
  P_WINDOW = 53;
  P_LOADSPRITES = 54;
  P_INC = 55;
  P_DEC = 56;
  P_POKE = 59;
  P_POKEW = 60;
  P_TAKEOVER = 61;
  P_SETLENGTH = 62;
  P_PUSH = 63;
  P_ASSERT = 64;
  P_FUNCTIONS = 65;
  P_NOTYET = 118;
  RT_DISPOSE = $b07;
  RT_FASSIGN = $ebb;
  RT_FBLREAD = $1094;
  RT_FBLWRITE = $1098;
  RT_FCLOSE = $f2f;
  RT_FEND = $fc9;
  RT_FERASE = $f3c;
  RT_FFLUSH = $f34;
  RT_FILLCHAR = $994;
  RT_FNL = $fd9;
  RT_FOPEN = $ee1;
  RT_FPUSH = $1c0a;
  RT_FRDLN = $10d8;
  RT_FREAD = $fe5;
  RT_FRENAME = $f47;
  RT_FSEEK = $fb3;
  RT_FWRITE = $102d;
  RT_GCALL = $1107;
  RT_HALT = $2f5;
  RT_INF = $68;
  RT_IOCHECK = $e36;
  RT_L = $2a;
  RT_LBIN = $876;
  RT_MARK = $b2d;
  RT_MOVE = $a12;
  RT_NEW = $a77;
  RT_NL = $1189;
  RT_OUTSTR = $58;
  RT_P2 = $24;
  RT_PUSH2 = $8d4;
  RT_P_CLREOL = $d81;
  RT_P_CLRSCR = $d7c;
  RT_P_DELAY = $e0c;
  RT_P_DELLINE = $d90;
  RT_P_GOTOXY = $d86;
  RT_P_INSLINE = $d8b;
  RT_R = $28;
  RT_RANDOMIZE = $bb5;
  RT_RDBYTE = $133d;
  RT_RDCHR = $1277;
  RT_RDINT = $135a;
  RT_RDKEY = $1271;
  RT_RDLINE = $124e;
  RT_RDREAL = $137e;
  RT_RDSTR = $12ab;
  RT_RDWORD = $1356;
  RT_RELEASE = $b32;
  RT_SASG = $15bc;
  RT_SCAT = $158a;
  RT_SDELETE = $1667;
  RT_SINSERT = $16a2;
  RT_STRBEGIN = $123b;
  RT_STRBUF = $18d9;
  RT_STREND = $1245;
  RT_T = $4a;
  RT_VALINT = $13bc;
  RT_VALREAL = $13d2;
  RT_VALWORD = $13b8;
  RT_WBOOL = $119d;
  RT_WBOOLW = $11a2;
  RT_WCHR = $113e;
  RT_WCHRW = $1193;
  RT_WINT = $1208;
  RT_WINTW = $120f;
  RT_WLIT = $11c2;
  RT_WREAL = $1218;
  RT_WSTR = $11dd;
  RT_WSTRW = $11e4;
  RT_WUINT = $11fd;
  RT_WUINTW = $1204;
  S_VAR = 3;
  S_PROP = 8;
  S_DEV = 12;
  T_ID = 1;
  T_STR = 4;
  T_PLUS = 5;
  T_MINUS = 6;
  T_LPAR = 15;
  T_RPAR = 16;
  T_COMMA = 19;
  T_COLON = 21;
  T_ASSIGN = 22;
  TY_INT = 1;
  TY_BYTE = 2;
  TY_CHAR = 3;
  TY_STR = 6;
  TY_WORD = 11;
  TY_SHORT = 12;
  TY_ANSI = 17;
  TY_WIDE = 18;
  TY_UNI = 19;
  own_what: array[0..15] of byte = ($80, $82, $84, $86, $88, $8a, $8c, $90, $94, $96, $98, $9a, $a0, 70, 72, 74);
  own_n: array[0..15] of byte = (0, 0, 0, 3, 5, 4, 5, 4, 4, 1, 1, 0, 0, 1, 1, 4);
var
  ff: opnd;
  ff_base: byte;
  ff_record: word;
  to_file: byte;

procedure file_end; forward;
procedure letters_out; forward;

{ a variable that gets another value }
procedure changed(n: byte);
begin
  dropped_psym := a_variable(n);
  if read_only <> 0 then err(213);
  if (found.k = O_FAR) and (error = 0) then dropped := array_job_at(JOB_BORROW, 1);
end;

{ a string variable }
procedure a_string;
begin
  changed(41);
  if error <> 0 then exit;
  if (cls(found.t) <> K_STRING) and (found.t <> TY_ANSI) and (found.t <> TY_UNI) then err(34);
end;

{ a variable whose address is wanted, and what lies behind it }
procedure one_here;
begin
  dropped_psym := a_variable(41);
  if found.k = O_FAR then err(230);
end;

procedure comma;
begin
  need(T_COMMA, 3);
end;

procedure close_;
begin
  need(T_RPAR, 5);
end;

{ Does the statement begin with a file variable?  Then it is read over, and the comma behind it.  Any other variable
  is read too: 2 }
function first_file: byte;
var
  s: psym;
  t: ptyp;
begin
  if tok <> T_ID then exit(0);
  s := known;
  if s = nil then exit(0);
  if (s^.kind < S_VAR) or (s^.kind > S_PROP) then exit(0);
  next;
  variable(s);
  if error <> 0 then exit(0);
  t := @types[found.t];
  if t^.kind <> K_FILE then exit(2);
  ff_base := t^.base;
  ff_record := t^.lo_;
  keep_address(@ff);
  Result := 1;
end;

{ its address to AX }
procedure file_ax;
begin
  again(@ff);
  address;
end;

{ its address to zp; AX stays }
procedure file_to(zp: byte);
begin
  if ff.k = O_ADR then begin
    if ff.tmp = O_GLOB then begin
      b3($ac, ff.v);
      b2($84, zp);
      b3($ac, ff.v + 1);
      b2($84, zp + 1);
    end else begin
      b1($48);
      b1($da);
      file_ax;
      ax_to(zp);
      b1($fa);
      b1($68);
    end;
  end else variable_to(zp, @ff);
end;

(* did it go well?  {$I-}: the program asks itself *)
procedure io_check;
begin
  if opt_io <> 0 then jsr(RT_IOCHECK);
end;

{ a file must come }
function is_file: byte;
begin
  if first_file = 1 then exit(1);
  err(202);
  Result := 0;
end;

{ a variable to read from the file, or write to it, as it is }
procedure whole_record(write_: byte);
var
  v1_: integer;
begin
  if write_ <> 0 then dropped_psym := a_variable(41)
  else changed(41);
  if error <> 0 then exit;
  if (found.t <> ff_base) and ((plain(found.t) = 0) or (host(found.t) <> host(ff_base)) or (types[found.t].size
      <> types[ff_base].size)) then begin
    err(44);
    exit;
  end;
  address;
  ax_to(RT_L);
  file_to(RT_R);
  ax_const(ff_record);
  if write_ <> 0 then v1_ := RT_FWRITE else v1_ := RT_FREAD;
  jsr(v1_);
end;

procedure out(routine: word);
begin
  if (to_text <> 0) or (to_file <> 0) then jsr(RT_STRBEGIN);
  jsr(routine);
end;

{ a text of any length, 255 letters at a time }
procedure all_of_it;
var
  l: opnd;
  top: word;
begin
  job_l := @l;
  dropped := large_job_at(JOB_WRITE, 0);
  top := l.v;
  out(RT_WSTR);
  job_l := @l;
  dropped := large_job_at(JOB_WRITE_ON, 0);
  file_end;
  b3($4c, top);
  land(l.v, here);
end;

procedure item;
var
  l: opnd;
  k, tmp, wide, word_is: byte;
  v1_, v2_, v3_, v4_, v5_, v6_: integer;
begin
  if (tok = T_STR) and (to_text = 0) and (ready = 0) and (mixed = 0) then begin  { the most common: its letters
      behind the call }
    next;
    if ((tok = T_COMMA) or (tok = T_RPAR)) and (tstr[0] <> 1) then begin
      letters_out;
      exit;
    end;
    rest_of_text;
  end else expr;
  if error <> 0 then exit;
  if (found.t = TY_UNI) or (found.t = TY_WIDE) then dropped := large_job_at(JOB_OWNED, TY_ANSI);
  k := cls(found.t);
  if (k = K_RECORD) or (k = K_ARRAY) and (cls(types[found.t].base) <> K_CHAR) then begin
    err(62);
    exit;
  end;
  if (to_text = 1) and (is_number(found.t) = 0) then begin
    err(26);
    exit;
  end;
  if (k = K_ENUM) or (k = K_SET) or (k = K_PTR) or (k = K_DYN) then begin
    err(66);
    exit;
  end;
  wide := ord(tok = T_COLON);
  if k = K_ANSI then begin
    if wide = 0 then begin
      all_of_it;
      exit;
    end;
    k := K_STRING;
  end;
  if tok = T_ASSIGN then begin
    err(41);  { (":=" is read as a width and "=") }
    exit;
  end;
  if (k = K_STRING) or (k = K_ARRAY) then begin
    string_address;
    tmp := found.tmp;
    if wide = 0 then begin
      drop(tmp);
      out(RT_WSTR);
      exit;
    end;
    push_ax(@l);
    next;
    whole(23);
    pair(@l, RT_R);
    drop(tmp);
    out(RT_WSTRW);
    exit;
  end;
  word_is := ord(found.t = TY_WORD);
  load;
  if k >= K_Q8 then begin
    k := write_wide;
    if error <> 0 then exit;
    b2($a0, k);
    out(RT_LBIN);
    exit;
  end;
  if k = K_REAL then begin
    jsr(RT_FPUSH);
    if wide = 0 then begin
      const_to(RT_L, 18);
      ax_const(65535);
      out(RT_WREAL);
      exit;
    end;
    next;
    whole(23);
    load;
    if tok = T_COLON then begin
      push_ax(@l);
      next;
      whole(23);
      pair(@l, RT_L);
    end else begin
      ax_to(RT_L);
      ax_const(65535);
    end;
    out(RT_WREAL);
    exit;
  end;
  if wide = 0 then begin
    if word_is <> 0 then begin
      v3_ := RT_WUINT
    end else begin
      if k = K_INT then begin
        v2_ := RT_WINT
      end else begin
        if k = K_CHAR then v1_ := RT_WCHR else v1_ := RT_WBOOL;
        v2_ := v1_
      end;
      v3_ := v2_
    end;
    out(v3_);
    exit;
  end;
  push_ax(@l);
  next;
  whole(23);
  pair(@l, RT_R);
  if word_is <> 0 then begin
    v6_ := RT_WUINTW
  end else begin
    if k = K_INT then begin
      v5_ := RT_WINTW
    end else begin
      if k = K_CHAR then v4_ := RT_WCHRW else v4_ := RT_WBOOLW;
      v5_ := v4_
    end;
    v6_ := v5_
  end;
  out(v6_);
end;

(* 'Hello {name}' as a string on the stack: one piece behind the other *)
procedure text_with_values;
var
  str_, file_: byte;
begin
  str_ := to_text;
  file_ := to_file;
  set_(O_TEXT, TY_STR, 0);
  first_string;
  while (mixed <> 0) and (error = 0) do begin
    mixed := 0;
    next;
    expr;
    if (letters(found.t) <> 0) and (tok <> T_COLON) then begin
      if found.t = TY_ANSI then string_address;
      one_more;
    end else if error = 0 then begin
      ready := 1;
      to_text := 2;
      item;
      b2($64, RT_OUTSTR);
      ax_const(RT_STRBUF);
      jsr(RT_SCAT);
    end;
    text_on;
    if (tstr[0] <> 0) and (error = 0) then begin
      set_(O_TEXT, TY_STR, 0);
      one_more;
    end;
  end;
  to_text := str_;
  to_file := file_;
  set_(O_STK, TY_STR, 0);
  next;
end;

{ the word in hand is a device: read over it.  Its number + 1, or 0 }
function device: byte;
var
  s: psym;
  n: byte;
begin
  if tok <> T_ID then exit(0);
  s := tsym;
  if s = nil then exit(0);
  if s^.kind <> S_DEV then exit(0);
  n := s^.val_ + 1;
  next;
  if tok = T_COMMA then next
  else if tok <> T_RPAR then err(3);
  Result := n;
end;

procedure read_items(end_: byte);
label 1;
var
  l: opnd;
  k, dev, d, got, any, v1_, v2_: byte;
  v3_, v4_, v5_, v6_: integer;
begin
  dev := D_CON + 1;  { 1: from a file;  2: the first variable is read already }
  got := 0;
  any := 0;
  if tok = T_LPAR then begin
    next;
    d := device;
    if d <> 0 then dev := d
    else got := first_file;
    if got = 1 then begin
      any := ord(tok = T_COMMA);
      if any <> 0 then next;
      if (ff_record <> 0) and ((end_ <> 0) or (ff_base = 0)) then begin
        if ff_base <> 0 then v1_ := 64 else v1_ := 65;
        err(v1_);
        exit;
      end;
      if ff_record <> 0 then begin
        while any <> 0 do begin
          whole_record(0);
          any := ord(tok = T_COMMA);
          if any <> 0 then next;
        end;
        close_;
        io_check;
        exit;
      end;
      if any = 0 then close_;
    end else begin
      any := ord((d = 0) or (tok <> T_RPAR));
      if any = 0 then next;
    end;
  end;
  if (dev = D_CON + 1) and (got <> 1) then begin
    if got <> 0 then v2_ := found.k else v2_ := O_CONST;
    k := v2_;
    if k = O_IDX then b1($5a);
    if k = O_ADR then begin
      b1($da);
      b1($48);
    end;
    jsr(RT_RDLINE);
    if end_ <> 0 then jsr(RT_NL);
    if k = O_IDX then b1($7a);
    if k = O_ADR then begin
      b1($68);
      b1($fa);
    end;
  end;
  while any <> 0 do begin
    if got <> 2 then changed(41)
    else begin
      got := 0;
      if read_only <> 0 then err(213);
    end;
    if error <> 0 then exit;
    k := cls(found.t);
    if dev = D_KBD + 1 then begin
      if k <> K_CHAR then begin
        err(200);
        exit;
      end;
      target(@l);
      jsr(RT_RDKEY);
      set_(O_AX, TY_CHAR, 0);
      store(@l);
    end else begin
      if k = K_ANSI then begin
        job_l := @l;
        dropped := large_words_at(JOB_READ, 0);
        l.v := label_;
        if got <> 0 then file_to(RT_INF);
        job_l := @l;
        dropped := large_words_at(JOB_READ_ON, 0);
      end else if k = K_STRING then begin
        address;
        b2($a0, types[found.t].hi_);
        b2($84, RT_L);
        if got <> 0 then file_to(RT_INF);
        jsr(RT_RDSTR);
      end else begin
        if (k >= K_Q8) or (found.t = TY_SHORT) then begin
          keep_address(@l);
          if got <> 0 then file_to(RT_INF);
          read_wide(@l);
          goto 1;
        end;
        d := ord(types[found.t].size = 1);
        if (k <> K_INT) and (k <> K_CHAR) and (k <> K_REAL) then begin
          err(66);
          exit;
        end;
        if found.t = TY_WORD then d := 2;
        address;
        if got <> 0 then file_to(RT_INF);
        if d = 2 then begin
          v6_ := RT_RDWORD
        end else begin
          if k = K_REAL then begin
            v5_ := RT_RDREAL
          end else begin
            if k = K_CHAR then begin
              v4_ := RT_RDCHR
            end else begin
              if d <> 0 then v3_ := RT_RDBYTE else v3_ := RT_RDINT;
              v4_ := v3_
            end;
            v5_ := v4_
          end;
          v6_ := v5_
        end;
        jsr(v6_);
      end;
    end;
    1:
    if tok <> T_COMMA then begin
      close_;
      break;
    end;
    next;
  end;
  if (got <> 0) and (end_ <> 0) then begin
    file_to(RT_INF);
    jsr(RT_FRDLN);
  end;
  if dev = D_CON + 1 then io_check;
end;

procedure file_end;
begin
  if (to_file <> 0) and (error = 0) then begin
    file_ax;
    jsr(RT_FEND);
  end;
end;

{ tstr's letters, behind the call }
procedure letters_out;
var
  i, n: byte;
begin
  n := tstr[0];
  out(RT_WLIT);
  b1(n);
  i := 0;
  while i <> n do begin
    inc(i);
    b1(tstr[i]);
  end;
end;

{ a text with values: one after the other, so that no string is made of them }
procedure pieces;
begin
  while true do begin
    if tstr[0] <> 0 then begin
      letters_out;
      file_end;
    end;
    if mixed = 0 then break;
    mixed := 0;
    next;
    item;
    file_end;
    text_on;
    if error <> 0 then exit;
  end;
  next;
end;

procedure write_items(end_: byte);
var
  k, got, v1_: byte;
begin
  k := device;
  got := 0;
  if k = 0 then got := first_file;
  to_file := ord(got = 1);
  if to_file <> 0 then begin
    if (ff_record <> 0) and ((end_ <> 0) or (ff_base = 0)) then begin
      if ff_base <> 0 then v1_ := 64 else v1_ := 65;
      err(v1_);
      exit;
    end;
    if tok = T_COMMA then next
    else k := 1;
  end;
  ready := 0;
  if got = 2 then begin
    call_or_not;
    ready := 1;
  end;
  if (k = 0) or (tok <> T_RPAR) then begin
    while true do begin
      if (to_file <> 0) and (ff_record <> 0) then whole_record(1)
      else if (mixed <> 0) and (ready = 0) and (text_alone <> 0) then pieces
      else begin
        item;
        file_end;
      end;
      if (tok <> T_COMMA) or (error <> 0) then break;
      next;
    end;
  end;
  close_;
  if to_file <> 0 then begin
    if end_ <> 0 then begin
      file_ax;
      jsr(RT_FNL);
    end;
    io_check;
  end else if end_ <> 0 then jsr(RT_NL);
  to_file := 0;
end;

{ ---- what one does with files ---- }
procedure with_file(which: byte);
var
  l: opnd;
  tmp, k: byte;
  v1_, v2_, v3_, v4_: integer;
begin
  tmp := 0;
  if is_file = 0 then exit;
  case which of
    P_ASSIGN, P_RENAME: begin
      comma;
      expr;
      if error <> 0 then exit;
      if letters(found.t) = 0 then begin
        err(33);
        exit;
      end;
      string_address;
      tmp := found.tmp;
      file_to(RT_R);
      if which = P_ASSIGN then v1_ := RT_FASSIGN else v1_ := RT_FRENAME;
      jsr(v1_);
      drop(tmp);
    end;
    P_RESET, P_REWRITE, P_APPEND: begin
      if (which = P_APPEND) and (ff_record <> 0) then begin
        err(202);
        exit;
      end;
      file_ax;
      jsr(RT_FOPEN);
      b1(which - P_RESET);
      w2(ff_record);
    end;
    P_SEEK: begin
      if ff_record = 0 then begin
        err(64);
        exit;
      end;
      comma;
      whole(23);
      load;
      file_to(RT_R);
      jsr(RT_FSEEK);
    end;
    P_BLOCKREAD, P_BLOCKWRITE: begin
      if (ff_record = 0) or (ff_base <> 0) then begin
        err(37);
        exit;
      end;
      comma;
      one_here;
      if error <> 0 then exit;
      address;
      push_ax(@l);
      comma;
      whole(23);
      load;
      pull_to(RT_L);
      file_to(RT_R);
      if which = P_BLOCKREAD then v2_ := RT_FBLREAD else v2_ := RT_FBLWRITE;
      jsr(v2_);
      if tok = T_COMMA then begin  { how many there were }
        next;
        push_ax(@l);
        changed(24);
        if error <> 0 then exit;
        if (cls(found.t) <> K_INT) or (types[found.t].size <> 2) then begin
          err(24);
          exit;
        end;
        address;
        ax_to(RT_P2);
        b1($68);
        b2($92, RT_P2);
        b1($68);
        b2($a0, 1);
        b2($91, RT_P2);
      end;
    end;
    else
      file_ax;
      k := which;
      if k = P_CLOSE then begin
        v4_ := RT_FCLOSE
      end else begin
        if k = P_FLUSH then v3_ := RT_FFLUSH else v3_ := RT_FERASE;
        v4_ := v3_
      end;
      jsr(v4_);
  end;
  io_check;
end;

{ ---- the built-in procedures ---- }
procedure standard(which: byte);
label 902;
var
  l, l2: opnd;
  k, tmp, v1_, v3_, v6_: byte;
  size, step, v2_: word;
  v4_, v5_, v7_: integer;
begin
  tmp := 0;
  if (which >= P_GRAPHMODE) and (which <= P_HIDESPRITE) or (which = P_LOADSPRITES) then begin
    pictures := 1;
    if far_pic <> 0 then begin
      err(98);  { their blocks are full of code: compile_all() tries again }
      exit;
    end;
  end;
  case which of
    P_WRITE, P_WRITELN: begin
      if tok = T_LPAR then begin
        next;
        write_items(ord(which = P_WRITELN));
      end else if which = P_WRITELN then jsr(RT_NL);
      exit;
    end;
    P_READ: begin
      read_items(0);
      exit;
    end;
    P_READLN: begin
      read_items(1);
      exit;
    end;
    P_HALT: begin
      b3($4c, rt(RT_HALT));
      exit;
    end;
    P_EXIT: begin
      if tok = T_LPAR then begin  { with what the function gives back }
        if in_function = nil then begin
          err(204);
          exit;
        end;
        if in_function^.lev + 1 <> level then begin
          err(204);
          exit;
        end;
        next;
        set_(O_LOC, in_function^.typ, in_function^.ext);
        found.lev := level;
        target(@l);
        value_for(l.t);
        if error <> 0 then exit;
        store(@l);
        need(T_RPAR, 5);
      end;
      leave_tries(tries);
      chain(0, @exits);
      exit;
    end;
    P_INC, P_DEC: begin
      need(T_LPAR, 4);
      changed(41);
      if error <> 0 then exit;
      k := found.t;
      step := 1;
      if cls(k) >= K_Q8 then begin
        inc_wide(ord(which = P_DEC));
        need(T_RPAR, 5);
        exit;
      end;
      if cls(k) = K_PTR then step := types[types[k].base].size
      else if (cls(k) < K_INT) or (cls(k) > K_ENUM) then begin
        err(30);
        exit;
      end;
      if (tok <> T_COMMA) and (found.k = O_GLOB) and (opt_range = 0) and (step = 1) then begin
        size := types[k].size;
        one_more_or_less(found.v, size, ord(which = P_DEC));
        need(T_RPAR, 5);
        exit;
      end;
      keep_address(@l2);
      again(@l2);
      target(@l);
      again(@l2);
      load;
      if (cls(k) <> K_PTR) and (k <> TY_WORD) then found.t := TY_INT;
      if tok = T_COMMA then begin
        next;
        if which = P_INC then v1_ := T_PLUS else v1_ := T_MINUS;
        apply(v1_);
        if cls(found.t) = K_LONG then convert(TY_INT, 0);
        if (cls(found.t) <> K_INT) and (cls(found.t) <> K_PTR) then begin
          err(23);
          exit;
        end;
      end else begin
        if which = P_INC then v2_ := step else v2_ := 0 - step;
        add_ax(v2_);
      end;
      if cls(k) <> K_INT then found.t := k;
      conform(k);
      if error <> 0 then exit;
      store(@l);
      need(T_RPAR, 5);
      exit;
    end;
    P_RANDOMIZE: begin
      jsr(RT_RANDOMIZE);
      exit;
    end;
    P_CLRSCR: begin
      jsr(RT_P_CLRSCR);
      exit;
    end;
    P_CLREOL: begin
      jsr(RT_P_CLREOL);
      exit;
    end;
    P_INSLINE: begin
      jsr(RT_P_INSLINE);
      exit;
    end;
    P_DELLINE: begin
      jsr(RT_P_DELLINE);
      exit;
    end;
    P_LOWVIDEO, P_NORMVIDEO: begin
      if which = P_LOWVIDEO then v3_ := 7 else v3_ := 15;
      ax_const(v3_);
      jsr(RT_PUSH2);
      jsr(RT_GCALL);
      b1(70);
      b1(1);
      exit;
    end;
    P_NOTYET: begin
      err(200);
      exit;
    end;
    P_SETLENGTH: begin
      need(T_LPAR, 4);
      dropped := large_words_at(JOB_SETLENGTH, 0);
      exit;
    end;
    P_PUSH: begin
      need(T_LPAR, 4);
      dropped := large_words_at(JOB_PUSH, 0);
      exit;
    end;
    P_ASSERT, P_TAKEOVER: begin
      need(T_LPAR, 4);
      dropped := object_job(JOB_TAKEOVER, which, 0);
      close_;
      exit;
    end;
  end;
  if which >= P_FUNCTIONS then begin
    err(41);
    exit;
  end;
  if (which >= P_GRAPHMODE) and (which <= P_WINDOW) then begin
    k := own_n[lo(which - P_GRAPHMODE)];
    if k <> 0 then need(T_LPAR, 4);
    numbers(own_what[lo(which - P_GRAPHMODE)], k);
    if k <> 0 then close_;
    exit;
  end;
  need(T_LPAR, 4);
  if error <> 0 then exit;
  if (which >= P_ASSIGN) and (which <= P_BLOCKWRITE) then begin
    with_file(which);
    close_;
    exit;
  end;
  case which of
    P_STR: begin
      to_text := 1;
      item;
      to_text := 0;
      comma;
      a_string;
      if error <> 0 then exit;
      if counted(found.t) <> 0 then begin
        dropped := large_job_at(JOB_TEXT_MADE, 0);
        goto 902;
      end;
      k := types[found.t].hi_;
      address;
      ax_to(RT_R);
      b2($a9, k);
      b2($85, RT_L);
      jsr(RT_STREND);
    end;
    P_VAL: begin
      expr;
      if error <> 0 then exit;
      if letters(found.t) = 0 then begin
        err(33);
        exit;
      end;
      string_address;
      tmp := found.tmp;
      push_ax(@l);
      comma;
      changed(27);
      if error <> 0 then exit;
      k := cls(found.t);
      if k = K_LONG then begin
        val_wide(tmp);
        comma;
        changed(24);
        if error <> 0 then exit;
        if (cls(found.t) <> K_INT) or (types[found.t].size <> 2) then begin
          err(24);
          exit;
        end;
        target(@l);
        b3($ad, RT_STRBUF);
        b2($a2, 0);
        set_(O_AX, TY_INT, 0);
        store(@l);
        goto 902;
      end;
      if (k <> K_INT) and (k <> K_REAL) then begin
        err(27);
        exit;
      end;
      k := types[found.t].size;
      if k = 1 then begin
        err(27);
        exit;
      end;
      if found.t = TY_WORD then k := 3;
      address;
      push_ax(@l);
      comma;
      changed(24);
      if error <> 0 then exit;
      if (cls(found.t) <> K_INT) or (types[found.t].size <> 2) then begin
        err(24);
        exit;
      end;
      address;
      pull_to(RT_L);
      pull_to(RT_R);
      drop(tmp);
      if k = 3 then begin
        v5_ := RT_VALWORD
      end else begin
        if k = 2 then v4_ := RT_VALINT else v4_ := RT_VALREAL;
        v5_ := v4_
      end;
      jsr(v5_);
    end;
    P_DELETE: begin
      changed(41);
      if counted(found.t) <> 0 then begin
        dropped := large_words_at(JOB_DELETE, 0);
        goto 902;
      end;
      if cls(found.t) <> K_STRING then err(34);
      address;
      push_ax(@l);
      comma;
      whole(23);
      load;
      push_ax(@l2);
      comma;
      whole(23);
      pair(@l2, RT_R);
      pull_to(RT_L);
      jsr(RT_SDELETE);
    end;
    P_INSERT: begin
      expr;
      if error <> 0 then exit;
      if (found.t = TY_ANSI) or (found.t = TY_UNI) then begin
        job_l := @l;
        dropped := large_job_at(JOB_WAITS, 0);
      end else if (large_used <> 0) and (letters(found.t) = 0) then begin
        job_l := @l;
        dropped := large_words_at(JOB_KEEP_IT, 0);
      end else begin
        if (cls(found.t) <> K_STRING) and (cls(found.t) <> K_CHAR) then begin
          err(33);
          exit;
        end;
        string_address;
        tmp := found.tmp;
        push_ax(@l);
        l.t := TY_STR;
        l.tmp := tmp;
      end;
      comma;
      changed(41);
      if error <> 0 then exit;
      if cls(found.t) = K_DYN then begin
        job_l := @l;
        dropped := large_words_at(JOB_INSERT_THING, 0);
        goto 902;
      end;
      if letters(l.t) = 0 then begin
        err(33);
        exit;
      end;
      if (found.t <> TY_ANSI) and (cls(found.t) <> K_STRING) then begin
        err(34);
        exit;
      end;
      if found.t = TY_ANSI then begin
        job_l := @l;
        dropped := large_words_at(JOB_INSERT, 0);
        goto 902;
      end;
      if counted(l.t) <> 0 then err(34);
      k := types[found.t].hi_;
      address;
      push_ax(@l2);
      comma;
      whole(23);
      pair(@l2, RT_R);
      pull_to(RT_L);
      b2($a0, k);
      b2($84, RT_T);
      jsr(RT_SINSERT);
      drop(tmp);
    end;
    P_POKE, P_POKEW: begin
      whole(23);
      load;
      push_ax(@l);
      if which = P_POKE then v6_ := TY_BYTE else v6_ := TY_WORD;
      l.t := v6_;
      comma;
      if which = P_POKE then expr
      else whole(23);
      if (cls(found.t) <> K_INT) and (cls(found.t) <> K_CHAR) then err(31);
      if error <> 0 then exit;
      store(@l);
    end;
    P_NEW, P_MARK: begin
      changed(28);
      if error <> 0 then exit;
      if cls(found.t) <> K_PTR then begin
        err(28);
        exit;
      end;
      target(@l);
      if which = P_NEW then begin
        ax_const(types[types[l.t].base].size);
        jsr(RT_NEW);
        if large_used <> 0 then dropped := large_job_at(JOB_RECORD, types[l.t].base);
      end else jsr(RT_MARK);
      set_(O_AX, l.t, 0);
      store(@l);
    end;
    P_GETMEM: begin
      changed(28);
      if error <> 0 then exit;
      if cls(found.t) <> K_PTR then begin
        err(28);
        exit;
      end;
      target(@l);
      comma;
      whole(23);
      load;
      jsr(RT_NEW);
      set_(O_AX, l.t, 0);
      store(@l);
    end;
    P_FREEMEM: begin
      expr;
      if error <> 0 then exit;
      if cls(found.t) <> K_PTR then begin
        err(28);
        exit;
      end;
      load;
      push_ax(@l);
      comma;
      whole(23);
      load;
      ax_to(RT_R);
      b1($68);
      b1($fa);
      jsr(RT_DISPOSE);
    end;
    P_DISPOSE, P_RELEASE: begin
      expr;
      if error <> 0 then exit;
      if cls(found.t) <> K_PTR then begin
        err(28);
        exit;
      end;
      size := types[types[found.t].base].size;
      load;
      if which = P_DISPOSE then begin
        if large_used <> 0 then dropped := large_job_at(JOB_RECORD + 1, types[found.t].base);
        const_to(RT_R, size);
        jsr(RT_DISPOSE);
      end else jsr(RT_RELEASE);
    end;
    P_FILLCHAR, P_MOVE: begin
      one_here;
      if error <> 0 then exit;
      address;
      push_ax(@l);
      comma;
      if which = P_MOVE then begin
        one_here;
        if error <> 0 then exit;
        address;
      end else begin
        whole(23);
        load;
      end;
      push_ax(@l2);
      comma;
      if which = P_MOVE then whole(23)
      else begin
        expr;
        if (cls(found.t) <> K_INT) and (cls(found.t) <> K_CHAR) then err(31);
      end;
      pair(@l2, RT_L);
      pull_to(RT_R);
      if which = P_MOVE then v7_ := RT_MOVE else v7_ := RT_FILLCHAR;
      jsr(v7_);
    end;
    P_LOADSPRITES: begin
      expr;
      if error <> 0 then exit;
      if letters(found.t) = 0 then begin
        err(33);
        exit;
      end;
      string_address;
      drop(found.tmp);
      const_to(RT_R, RT_STRBUF);
      b2($a0, 64);
      b2($84, RT_L);
      jsr(RT_SASG);
      numbers($92, 0);
      io_check;
    end;
    P_DELAY: begin
      whole(23);
      load;
      jsr(RT_P_DELAY);
    end;
    P_GOTOXY: begin
      whole(23);
      load;
      push_ax(@l);
      comma;
      whole(23);
      pair(@l, RT_R);
      jsr(RT_P_GOTOXY);
    end;
  end;
  902: ;
  close_;
end;

begin
  go_text_with_values := text_with_values;
end.
