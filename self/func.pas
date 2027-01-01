unit Func;
{ func.c: the built-in functions. }
{$B-,R-}
interface
uses Kinds, Scan, Names, Gen, Alone, Little, Large, Words, Expr, Logic, Wide, Whole;

procedure function_(which: byte);
procedure compare(op: byte; l: popnd);

implementation

const
  JOB_FUNCTION = 2;
  JOB_POP = 9;
  JOB_AVAIL = 24;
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
  K_DYN = 13;
  K_Q8 = 14;
  K_LONG = 15;
  O_CONST = 0;
  O_GLOB = 1;
  O_LOC = 2;
  O_ADR = 3;
  O_AX = 5;
  O_FAC = 6;
  O_STK = 7;
  O_TEXT = 10;
  O_FAR = 13;
  P_ABS = 65;
  P_ARCTAN = 66;
  P_CHR = 67;
  P_CONCAT = 68;
  P_COPY = 69;
  P_COS = 70;
  P_EOF = 71;
  P_EOLN = 72;
  P_EXP = 73;
  P_FRAC = 74;
  P_HI = 75;
  P_INT = 76;
  P_KEYPRESSED = 77;
  P_LENGTH = 78;
  P_LN = 79;
  P_LO = 80;
  P_MEMAVAIL = 81;
  P_ODD = 82;
  P_ORD = 83;
  P_POS = 84;
  P_PRED = 85;
  P_RANDOM = 86;
  P_ROUND = 87;
  P_SIN = 88;
  P_SIZEOF = 89;
  P_SQR = 90;
  P_SQRT = 91;
  P_SUCC = 92;
  P_SWAP = 93;
  P_TRUNC = 94;
  P_UPCASE = 95;
  P_PI = 96;
  P_FILEPOS = 97;
  P_FILESIZE = 98;
  P_IORESULT = 99;
  P_MAXAVAIL = 100;
  P_PTR = 101;
  P_ADDR = 102;
  P_GETDOTCOLOR = 103;
  P_JOYSTICK = 104;
  P_KEYDOWN = 105;
  P_WHEREX = 106;
  P_WHEREY = 107;
  P_LOW = 108;
  P_HIGH = 109;
  P_PEEK = 110;
  P_PEEKW = 111;
  P_EXITCODE = 112;
  P_ERRORADDR = 113;
  P_BIGAVAIL = 115;
  P_POP = 116;
  P_AT = 117;
  P_NOTYET = 118;
  RT_ARCTAN = $1fe9;
  RT_COS = $1fe5;
  RT_EOF = $125c;
  RT_EOLN = $1253;
  RT_ERROR_AT = $28a;
  RT_EXCODE = $1ab0;
  RT_EXP = $1fd9;
  RT_FABS = $1ce4;
  RT_FEOF = $f93;
  RT_FEOLN = $f9b;
  RT_FFILEPOS = $fa3;
  RT_FFILESIZE = $fab;
  RT_FRAC = $1faf;
  RT_FRANDOM = $1fbe;
  RT_GCALL = $1107;
  RT_INT = $1f7b;
  RT_IORESULT = $e2d;
  RT_K_COLUMN = $bfe;
  RT_K_ROW = $bff;
  RT_L = $2a;
  RT_LCHR = $156c;
  RT_LN = $1fdd;
  RT_MEMAVAIL = $b3b;
  RT_MUL = $5eb;
  RT_NEGATE = $69a;
  RT_PUSH2 = $8d4;
  RT_P_KEYHIT = $da8;
  RT_R = $28;
  RT_RANDOM = $b93;
  RT_ROUND = $1f2c;
  RT_SCMP = $15ee;
  RT_SCOPY = $1628;
  RT_SETEQ = $186b;
  RT_SETGE = $1896;
  RT_SETLE = $187f;
  RT_SIN = $1fe1;
  RT_SLEN = $15e5;
  RT_SPOS = $1726;
  RT_SQR = $1fb8;
  RT_SQRT = $1fd5;
  RT_TRUNC = $1f45;
  RT_UPPER = $14c5;
  S_TYPE = 2;
  S_VAR = 3;
  S_PROP = 8;
  S_PROC = 9;
  S_DEV = 12;
  T_ID = 1;
  T_PLUS = 5;
  T_EQ = 9;
  T_NE = 10;
  T_GE = 12;
  T_LE = 14;
  T_LPAR = 15;
  T_RPAR = 16;
  T_COMMA = 19;
  TY_INT = 1;
  TY_BYTE = 2;
  TY_CHAR = 3;
  TY_BOOL = 4;
  TY_REAL = 5;
  TY_STR = 6;
  TY_NIL = 7;
  TY_WORD = 11;
  TY_WIDE = 18;
  TY_UNI = 19;
  real_functions: array[0..7] of word = (RT_ARCTAN, RT_COS, RT_EXP, RT_FRAC, RT_INT, RT_LN, RT_SIN, RT_SQRT);
  real_which: array[0..7] of byte = (P_ARCTAN, P_COS, P_EXP, P_FRAC, P_INT, P_LN, P_SIN, P_SQRT);


procedure function_(which: byte);
label 902;
var
  l: opnd;
  s: psym;
  k, i, v6_, v10_, v11_: byte;
  at, v12_, v13_: word;
  v1_, v2_, v3_, v4_, v5_, v7_, v8_, v9_: integer;
begin
  case which of  { those that may stand alone }
    P_PI: begin
      real_constant(@pi_bytes[0]);
      exit;
    end;
    P_KEYPRESSED: begin
      jsr(RT_P_KEYHIT);
      set_(O_AX, TY_BOOL, 0);
      exit;
    end;
    P_MEMAVAIL, P_MAXAVAIL: begin
      jsr(RT_MEMAVAIL);
      set_(O_AX, TY_INT, 0);
      exit;
    end;
    P_EOF, P_EOLN, P_FILEPOS, P_FILESIZE: begin
      i := 0;  { 1: of a file }
      if tok = T_LPAR then begin
        next;
        if tok <> T_ID then begin
          err(41);
          exit;
        end;
        s := known;
        if s = nil then exit;
        i := ord(s^.kind <> S_DEV);
        if i <> 0 then begin
          dropped_psym := a_variable(202);
          if error <> 0 then exit;
          if cls(found.t) <> K_FILE then begin
            err(202);
            exit;
          end;
          if (which = P_EOLN) and (types[found.t].lo_ <> 0) then begin
            err(202);
            exit;
          end;
          if (which >= P_FILEPOS) and (types[found.t].lo_ = 0) then begin
            err(64);
            exit;
          end;
          address;
        end else next;
        need(T_RPAR, 5);
      end;
      if which >= P_FILEPOS then begin
        if i = 0 then begin
          err(202);
          exit;
        end;
        if which = P_FILEPOS then v1_ := RT_FFILEPOS else v1_ := RT_FFILESIZE;
        jsr(v1_);
        set_(O_AX, TY_INT, 0);
        exit;
      end;
      if which = P_EOF then begin
        if i <> 0 then v2_ := RT_FEOF else v2_ := RT_EOF;
        v4_ := v2_
      end else begin
        if i <> 0 then v3_ := RT_FEOLN else v3_ := RT_EOLN;
        v4_ := v3_
      end;
      jsr(v4_);
      set_(O_AX, TY_BOOL, 0);
      exit;
    end;
    P_GETDOTCOLOR, P_JOYSTICK: begin
      need(T_LPAR, 4);
      if which = P_JOYSTICK then numbers($9c, 1)
      else numbers($8e, 2);
      need(T_RPAR, 5);
      set_(O_AX, TY_INT, 0);
      exit;
    end;
    P_KEYDOWN: begin
      need(T_LPAR, 4);
      expr;
      conform(TY_CHAR);
      if error <> 0 then exit;
      load;
      jsr(RT_PUSH2);
      jsr(RT_GCALL);
      b1($9e);
      b1(1);
      need(T_RPAR, 5);
      set_(O_AX, TY_BOOL, 0);
      exit;
    end;
    P_WHEREX, P_WHEREY: begin
      lacks;
      if which = P_WHEREX then v5_ := RT_K_COLUMN else v5_ := RT_K_ROW;
      b3($ad, v5_);
      b1($1a);
      b2($a2, 0);
      set_(O_AX, TY_INT, 0);
      exit;
    end;
    P_EXITCODE: begin
      lacks;
      set_(O_GLOB, TY_BYTE, RT_EXCODE);
      exit;
    end;
    P_ERRORADDR: begin
      lacks;
      set_(O_GLOB, TY_WORD, RT_ERROR_AT);
      exit;
    end;
    P_IORESULT: begin
      jsr(RT_IORESULT);
      set_(O_AX, TY_INT, 0);
      exit;
    end;
    P_RANDOM: begin
      if tok <> T_LPAR then begin
        jsr(RT_FRANDOM);
        set_(O_FAC, TY_REAL, 0);
        exit;
      end;
    end;
    P_POP: begin
      dropped := large_words_at(JOB_POP, 0);
      exit;
    end;
    P_BIGAVAIL: begin
      dropped := large_job_at(JOB_AVAIL, 0);
      exit;
    end;
    P_NOTYET: begin
      err(200);
      exit;
    end;
  end;
  if which <> P_AT then need(T_LPAR, 4);
  if which = P_SIZEOF then begin
    at := here;
    if tok <> T_ID then begin
      err(41);
      exit;
    end;
    s := known;
    if s = nil then exit;
    if s^.kind = S_TYPE then begin
      next;
      k := s^.typ;
    end else if (s^.kind >= S_VAR) and (s^.kind <= S_PROP) then begin
      next;
      variable(s);
      k := found.t;
    end else begin
      err(41);
      exit;
    end;
    if error = 0 then here := at;
    if open_array(k) <> 0 then err(62);
    set_(O_CONST, TY_INT, types[k].size);
    need(T_RPAR, 5);
    exit;
  end;
  if (which = P_ADDR) or (which = P_AT) then begin
    if tok <> T_ID then begin
      err(41);
      exit;
    end;
    s := known;
    if s = nil then exit;
    if (s^.kind = S_PROC) and (s^.owner = 0) then begin  { (one that is only announced has a jump there) }
      next;
      set_(O_CONST, TY_INT, s^.val_);
      tp_uses(found.v);
    end else begin
      dropped_psym := a_variable(41);
      if found.k = O_FAR then err(230);
      if error <> 0 then exit;
      address;
      set_(O_AX, TY_INT, 0);
    end;
    if which = P_AT then begin
      found.t := TY_NIL;
      exit;
    end;
    need(T_RPAR, 5);
    exit;
  end;
  if (which = P_LOW) or (which = P_HIGH) then begin  { of a type, or of a variable's }
    at := here;
    if tok <> T_ID then begin
      err(41);
      exit;
    end;
    s := known;
    if s = nil then exit;
    if s^.kind = S_TYPE then begin
      next;
      k := s^.typ;
    end else begin
      dropped_psym := a_variable(41);
      k := found.t;
      if (cls(k) = K_DYN) and (which = P_HIGH) and (error = 0) then begin
        dropped := large_words_at(JOB_FUNCTION, which);
        need(T_RPAR, 5);
        exit;
      end;
    end;
    if error <> 0 then exit;
    here := at;
    if open_array(k) <> 0 then begin
      if which = P_LOW then set_(O_CONST, TY_INT, 0)
      else open_high;
      need(T_RPAR, 5);
      exit;
    end;
    if cls(k) = K_DYN then begin
      set_(O_CONST, TY_INT, ord(k = TY_UNI));
      need(T_RPAR, 5);
      exit;
    end;
    if cls(k) = K_LONG then begin
      limit(k, ord(which = P_HIGH));
      need(T_RPAR, 5);
      exit;
    end;
    if cls(k) = K_ARRAY then k := types[k].index
    else if (cls(k) <> K_STRING) and ((cls(k) < K_INT) or (cls(k) > K_ENUM)) then begin
      err(30);
      exit;
    end;
    if cls(k) = K_STRING then v6_ := TY_INT else v6_ := whole_type(k);
    if which = P_LOW then v7_ := types[k].lo_ else v7_ := types[k].hi_;
    set_(O_CONST, v6_, v7_);
    need(T_RPAR, 5);
    exit;
  end;
  at := here;
  expr;
  if error <> 0 then exit;
  if (large_used <> 0) and (large_words_at(JOB_FUNCTION, which) <> 0) then begin
    need(T_RPAR, 5);
    exit;
  end;
  k := cls(found.t);
  i := 0;
  while i <> 8 do begin
    if real_which[i] = which then begin
      if is_number(found.t) = 0 then begin
        err(26);
        exit;
      end;
      convert(TY_REAL, 0);
      load;
      jsr(real_functions[i]);
      need(T_RPAR, 5);
      exit;
    end;
    inc(i);
  end;
  if k >= K_Q8 then begin
    if of_wide(which) <> 0 then begin
      need(T_RPAR, 5);
      exit;
    end;
    k := cls(found.t);
  end;
  case which of
    P_PTR: begin
      if k <> K_INT then begin
        err(23);
        exit;
      end;
      if found.k <> O_CONST then load;
      found.t := TY_NIL;
    end;
    P_ABS, P_SQR: begin
      if is_number(found.t) = 0 then begin
        err(26);
        exit;
      end;
      load;
      if k = K_REAL then begin
        if which = P_ABS then v8_ := RT_FABS else v8_ := RT_SQR;
        jsr(v8_);
        goto 902;
      end;
      found.t := whole_type(found.t);
      if which = P_ABS then begin
        if found.t = TY_WORD then goto 902;
        b2($e0, $80);
        b2($90, 3);
        jsr(RT_NEGATE);
      end else begin
        ax_to(RT_R);
        jsr(RT_MUL);
      end;
    end;
    P_ROUND, P_TRUNC: begin
      if is_number(found.t) = 0 then begin
        err(26);
        exit;
      end;
      convert(TY_REAL, 0);
      load;
      if which = P_ROUND then v9_ := RT_ROUND else v9_ := RT_TRUNC;
      jsr(v9_);
      set_(O_AX, TY_INT, 0);
      found.tmp := 7;  { (a longint may still want more of it: wide.c, convert) }
    end;
    P_PEEK, P_PEEKW: begin
      if k <> K_INT then begin
        err(23);
        exit;
      end;
      load;
      if which = P_PEEK then v10_ := TY_BYTE else v10_ := TY_WORD;
      set_(O_ADR, v10_, 0);
    end;
    P_CHR: begin
      if k <> K_INT then begin
        err(23);
        exit;
      end;
      if found.k = O_CONST then found.v := found.v and 255
      else begin
        load;
        b2($a2, 0);
      end;
      found.t := TY_CHAR;
    end;
    P_ORD, P_ODD, P_HI, P_LO, P_SWAP, P_RANDOM: begin
      if which = P_ORD then begin
        if plain(found.t) = 0 then begin
          err(31);
          exit;
        end;
        if found.k <> O_CONST then load;
        if found.t = TY_WIDE then v11_ := TY_WORD else v11_ := TY_INT;
        found.t := v11_;
        goto 902;
      end;
      if k <> K_INT then begin
        err(23);
        exit;
      end;
      load;
      found.t := TY_INT;
      if which = P_ODD then begin
        b2($29, 1);
        b2($a2, 0);
        found.t := TY_BOOL;
      end else if which = P_HI then begin
        b1($8a);
        b2($a2, 0);
      end else if which = P_LO then b2($a2, 0)
      else if which = P_SWAP then begin
        b2($85, RT_L);
        b1($8a);
        b2($a6, RT_L);
      end else jsr(RT_RANDOM);
    end;
    P_PRED, P_SUCC: begin
      if (plain(found.t) = 0) or (k = K_PTR) then begin
        err(31);
        exit;
      end;
      if found.k = O_CONST then begin
        if which = P_SUCC then v12_ := found.v + 1 else v12_ := found.v - 1;
        found.v := v12_;
      end else begin
        load;
        if which = P_SUCC then v13_ := 1 else v13_ := 65535;
        add_ax(v13_);
      end;
      if k = K_INT then found.t := whole_type(found.t);
    end;
    P_UPCASE: begin
      if letters(found.t) = 0 then begin
        err(44);
        exit;
      end;
      conform(TY_CHAR);
      load;
      jsr(RT_UPPER);
    end;
    P_LENGTH: begin
      if (k = K_ARRAY) and (letters(found.t) = 0) then begin
        here := at;
        if open_array(found.t) <> 0 then begin
          open_high;
          load;
          add_ax(1);
          goto 902;
        end;
        i := types[found.t].index;
        set_(O_CONST, TY_INT, types[i].hi_ - types[i].lo_ + 1);
        goto 902;
      end;
      if letters(found.t) = 0 then begin
        err(33);
        exit;
      end;
      string_address;
      drop(found.tmp);
      jsr(RT_SLEN);
      set_(O_AX, TY_INT, 0);
    end;
    P_CONCAT: begin
      if (letters(found.t) = 0) and (cls(found.t) <> K_DYN) then begin
        err(33);
        exit;
      end;
      if counted(found.t) = 0 then first_string;
      while tok = T_COMMA do begin
        next;
        apply(T_PLUS);
      end;
    end;
    P_COPY: begin
      if letters(found.t) = 0 then begin
        err(33);
        exit;
      end;
      first_string;
      need(T_COMMA, 3);
      whole(23);
      load;
      push_ax(@l);
      need(T_COMMA, 3);
      whole(23);
      pair(@l, RT_R);
      jsr(RT_SCOPY);
      set_(O_STK, TY_STR, 0);
    end;
    P_POS: begin
      if letters(found.t) = 0 then begin
        err(33);
        exit;
      end;
      string_address;
      i := found.tmp;
      push_ax(@l);
      need(T_COMMA, 3);
      expr;
      if letters(found.t) = 0 then begin
        err(33);
        exit;
      end;
      string_address;
      pull_to(RT_R);
      drop(found.tmp);
      drop(i);
      jsr(RT_SPOS);
      set_(O_AX, TY_INT, 0);
    end;
    else
      err(41);
  end;
  902: ;
  need(T_RPAR, 5);
end;

{ ---- comparisons: l op E ---- }
procedure compare(op: byte; l: popnd);
var
  a, b, base: byte;
begin
  if (l^.t = TY_WIDE) and (found.t = TY_CHAR) then conform(TY_WIDE);
  a := cls(l^.t);
  b := cls(found.t);
  if error <> 0 then exit;
  if (is_number(l^.t) <> 0) and (is_number(found.t) <> 0) then begin
    if (a = K_INT) and (b = K_INT) then begin
      compare_whole(op, l);
      exit;
    end;
    wide(op, l);
    exit;
  end;
  if (letters(l^.t) <> 0) and (letters(found.t) <> 0) and ((a <> K_CHAR) or (b <> K_CHAR)) then begin
    base := ord((a <> K_CHAR) and (l^.v = here) and ((found.k = O_GLOB) or (found.k = O_LOC) or (found.k
        = O_TEXT)) and (error = 0));
    if base <> 0 then begin  { nothing happened meanwhile (as in pair) }
      dec(here, 2);
      ax_to(RT_R);
    end;
    string_address;
    if a = K_CHAR then begin
      if l^.k = O_CONST then b2($a0, l^.v)
      else begin
        pull_to(RT_R);
        b2($a4, RT_R);
      end;
      jsr(RT_LCHR);
    end else begin
      if base = 0 then pull_to(RT_R);
      drop(l^.tmp);
    end;
    drop(found.tmp);
    jsr(RT_SCMP);
    by_order(op);
    exit;
  end;
  if (a = K_SET) and (b = K_SET) then begin
    base := set_base;
    if (base <> 0) and (l^.lev <> 0) and (base <> l^.lev) then begin
      err(44);
      exit;
    end;
    load;
    case op of
      T_EQ: jsr(RT_SETEQ);
      T_NE: begin
        jsr(RT_SETEQ);
        b2($49, 1);
      end;
      T_LE: jsr(RT_SETLE);
      T_GE: jsr(RT_SETGE);
      else
        err(47);
    end;
    set_(O_AX, TY_BOOL, 0);
    exit;
  end;
  if (cls(found.t) = K_ARRAY) or (cls(found.t) = K_RECORD) then begin
    err(62);
    exit;
  end;
  if (a = K_PTR) and (b = K_PTR) then begin
    if pointers_fit(l^.t) = 0 then begin
      base := found.t;
      found.t := l^.t;
      if pointers_fit(base) = 0 then begin
        err(44);
        exit;
      end;
      found.t := base;
    end;
  end else if (a <> b) or (host(l^.t) <> host(found.t)) then begin
    err(44);
    exit;
  end;
  compare_whole(op, l);
end;

begin
  go_function := function_;
  go_compare := compare;
end.
