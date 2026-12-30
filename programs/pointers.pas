program Pointers;
// Numbers up to 65535, addresses, and stepping from one thing to the next.
type
  place = record name: string[5]; x, y: integer end;
  pplace = ^place;
  pword = ^word;
  pbyte = ^byte;
  pchar1 = ^char;
const
  big = 50000;
var
  w, v: word;
  p, q: pword;
  b: pbyte;
  c: pchar1;
  any: pointer;
  a: array [1..5] of word = (10, 20, 30, 40, 60000);
  places: array [1..3] of place = ((name: 'home'; x: 1; y: 2), (name: 'tree'; x: 3; y: 4), (name: 'pond'; x: 5; y: 6));
  here: pplace;
  s: string = 'Hello';
  r: real;
  n, code: integer;

function sum(first: pword; many: integer): word;
begin
  Result := 0;
  while many > 0 do begin
    Result += first^;
    inc(first);
    dec(many)
  end
end;

begin
  w := 65535; v := 40000;
  writeln(w, ' ', v:8, ' ', word(w - v), ' ', w div 7, ' ', w mod 1000, ' ', big, ' ', v > 30000, ' ', w > v, ' ', v < 5);
  r := v; writeln(r:0:1, ' ', v / 3:0:3, ' ', 1.5 * v:0:1);
  str(v, s); writeln(s, length(s)); s := '54321'; val(s, w, code); writeln(w, ' ', code);
  val('65536', w, code); writeln(code); val('32768', n, code); writeln(code);
  n := 0; for w := 65530 to 65535 do inc(n); writeln(n);
  n := 0; for w := 40003 downto 39999 do n := n + integer(w - 39999); writeln(n);
  case v of 1..39999: writeln('small'); 40000..50000: writeln('middle') else writeln('large') end;
  p := @a; writeln(p^, ' ', p[1], ' ', (p + 2)^, ' ', p[4]);
  q := @a[5]; writeln(q - p, ' ', q > p, ' ', q = p + 4, ' ', (q - 1)^);
  inc(p); inc(p, 2); writeln(p^); dec(p); writeln(p^); p[0] := 33; p[1] += 5; writeln(a[3], ' ', a[4]);
  writeln(sum(@a[1], 4));
  here := @places; inc(here); writeln(here^.name, here^.x, here[1].name, here[1].y); here := here - 1; writeln(here^.name);
  any := @w; w := 258; b := any; writeln(b^, ' ', b[1]); any := nil; writeln(any = nil);
  s := 'Hello'; c := @s; n := ord(c^); inc(c); write(n); while n > 0 do begin write(c^); inc(c); dec(n) end; writeln;
  for var ch in s do write(ch, '.'); writeln;
  v := 0; for w in a do begin if w = 33 then continue; if w > 100 then break; v += w end; writeln(v);
  for var spot in places do write(spot.name, ' '); writeln;
  s := ''; for var ch in s do write('never'); writeln('done')
end.
