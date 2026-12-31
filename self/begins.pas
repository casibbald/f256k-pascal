unit Begins;
{ begin.c: what there is before the first word is read: the types, no names, an empty store. }
{$B-,R-}
interface
uses Kinds, Outside, Names;

procedure names_begin;
procedure store_begin;

implementation

const
  FILE_SIZE = 68;
  K_NONE = 0;
  K_INT = 1;
  K_CHAR = 2;
  K_BOOL = 3;
  K_REAL = 5;
  K_STRING = 6;
  K_ARRAY = 7;
  K_SET = 9;
  K_PTR = 10;
  K_FILE = 11;
  K_ANSI = 12;
  K_DYN = 13;
  K_Q8 = 14;
  K_LONG = 15;
  K_Q12 = 16;
  MOST_UNITS = 32;
  POOL_BYTES = 8192;
  STORE_FREE = 32;
  STORE_FIRST = 34;
  TY_INT = 1;
  TY_BYTE = 2;
  TY_CHAR = 3;
  TY_BOOL = 4;
  TY_REAL = 5;
  TY_LONG = 13;
  TY_CARD = 14;
  TY_Q8 = 15;
  TY_Q12 = 16;
  TY_ANSI = 17;
  TY_WIDE = 18;


procedure names_begin;
var
  i, n: byte;
begin
  pool_n := 2;
  names_first := 2;
  own_heading := 0;
  pool_top := POOL_BYTES;
  known_n := 0;
  only_unit := 255;
  unit_now := 0;
  unit_n := 0;
  unit_depth := 1;
  in_interface := 0;
  unit_sym := nil;
  i := 0;
  while i <> MOST_UNITS do begin
    sees[i] := 0;
    inc(i);
  end;
  i := 0;
  while i <> 32 do begin
    rows[i] := 0;
    inc(i);
  end;
  level := 0;
  type_n := 0;
  dropped := new_type(K_NONE, 0, 0, 0, 0);
  dropped := new_type(K_INT, TY_INT, 2, -32768, 32767);
  dropped := new_type(K_INT, TY_INT, 1, 0, 255);
  dropped := new_type(K_CHAR, TY_CHAR, 1, 0, 255);
  dropped := new_type(K_BOOL, TY_BOOL, 1, 0, 1);
  dropped := new_type(K_REAL, TY_REAL, 6, 0, 0);
  dropped := new_type(K_STRING, TY_CHAR, 256, 0, 255);
  dropped := new_type(K_PTR, 0, 2, 0, 0);
  dropped := new_type(K_SET, 0, 32, 0, 255);
  dropped := new_type(K_FILE, 0, FILE_SIZE, 0, 0);
  n := new_type(K_ARRAY, TY_BYTE, 0, 0, 0);  { mem: all there is, from 0 to 65535 }
  types[n].index := TY_INT;
  dropped := new_type(K_INT, TY_INT, 2, 0, -1);  { word: from 0 to 65535 }
  dropped := new_type(K_INT, TY_INT, 1, -128, 127);
  dropped := new_type(K_LONG, TY_LONG, 4, 0, 0);
  dropped := new_type(K_LONG, TY_CARD, 4, 0, 0);
  dropped := new_type(K_Q8, TY_Q8, 2, 0, 0);
  dropped := new_type(K_Q12, TY_Q12, 4, 0, 0);
  dropped := new_type(K_ANSI, TY_ANSI, 2, 0, 0);
  dropped := new_type(K_INT, TY_INT, 2, -32768, 32767);  { widechar }
  dropped := new_type(K_DYN, TY_WIDE, 2, 0, 0);  { unicodestring }
  large_used := 0;
  far_serial := 1;
  variant := 0;
end;

{ ---- the store ---- }
procedure store_begin;
var
  r, i: byte;
  w: word;
begin
  r := 0;
  while r <> 32 do begin
    w := store_in(r);
    i := 0;
    while i <> STORE_FREE do begin
      far_put(w + i, 0);
      inc(i);
    end;
    far_put(w + STORE_FREE, STORE_FIRST);
    far_put(w + STORE_FREE + 1, 0);
    inc(r, 16);
  end;
  words_out;
end;

end.
