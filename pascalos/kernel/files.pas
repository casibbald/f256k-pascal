unit Files;
{ What a program reads from and writes to: numbers from 0 to 15, as in BSD.  Pipes, the keys, the screen, and files and folders on the card }
{$R-}
interface
uses Shared, Memory, Programs, Keys, Screen, Card;
procedure files_begin;                  { init has the keys as 0, the screen as 1 and 2 }
procedure files_from(n, from: byte);    { fork: the same ones, and they are open once more }
procedure close_all(n: byte);
procedure do_pipe;                      { A: read from here, X: write to here }
procedure do_read;                      { args: number, where to, how many }
procedure do_write;
procedure do_close(number: byte);
procedure do_dup(number, as_: byte);    { as_: 255: the first one that is not used }
procedure do_open;                      { args: where the name stands, and how: 0, to read }
procedure do_seek;                      { args: number, two for how far, and from where: 0 the beginning, 1 here, 2 the end.  They get the new place }
procedure do_entry;                     { args: number of a folder, where to.  1: there was one more }
procedure do_stat;                      { args: name, where to }
procedure do_chdir;
procedure do_getcwd;
procedure do_change(what: byte);        { unlink, rename, mkdir, rmdir.  args: name, and the new one }
procedure do_mode;                      { args: 1: the keys come in whole lines, 2: a cursor is seen, 255: as it is;  0 or the first and last row for text;  a number: 128 in the answer: it leads
                                          to the keys or the screen }
procedure do_select;                    { args: a bit for each number that one wants to read from, and so many pictures at most, $FFFF: for ever }

implementation
const
  room = 4096;                          { of a pipe, as in BSD }
  k_null = 0; k_pipe = 1; k_key = 2; k_screen = 3; k_file = 4; k_folder = 5;        { of the last two, pipe is the library's number }
type
  many = array[0..31] of byte;
var
  numbers: array[0..255] of byte;       { sixteen for each program: which of those below, and one more.  0: none }
  kind, used, pipe, writes: many;       { an open one: what it is, for how many numbers, which pipe, and whether it is the end that is written to }
  pipe_block: array[0..15] of byte;     { its buffer.  0: there is no such pipe }
  ends: array[0..15] of byte;           { so many open ones write to it, }
  readers: array[0..15] of byte;        { and read from it }
  first, filled: array[0..15] of word;
  size_low, size_high: array[0..31] of word;            { of a file }
  mode: byte;
  typed: array[0..127] of byte;         { a line, until it is complete and then until it was read: }
  typed_n, typed_at: byte;
  complete: boolean;

var open_i: byte;
function open_one(what, which, w: byte): byte;          { 255: too many }
begin
  for open_i := 0 to 31 do if used[open_i] = 0 then begin
    used[open_i] := 1;
    kind[open_i] := what;
    pipe[open_i] := which;
    writes[open_i] := w;
    exit(open_i)
  end;
  open_one := 255
end;
var let, f_i, f_k, f_n: byte;            { of their own they would cost much more code }
procedure let_go(i: byte);              { one number less leads to it }
begin
  dec(used[i]);
  if used[i] <> 0 then exit;
  if kind[i] >= k_file then shut(pipe[i]);
  if kind[i] <> k_pipe then exit;
  let := pipe[i];
  if writes[i] <> 0 then dec(ends[let]) else dec(readers[let]);
  if ends[let] + readers[let] = 0 then begin give_back(pipe_block[let]); pipe_block[let] := 0 end
  else wake(let)                          { who waits for the other end learns that there is none }
end;
function number(i: byte): byte;         { the first one of the current program that is not used gets it, 255: none }
begin
  for f_n := 0 to 15 do if numbers[current * 16 + f_n] = 0 then begin
    numbers[current * 16 + f_n] := i + 1;
    exit(f_n)
  end;
  number := 255
end;
function meant(n: word): byte;          { 255: it is not open }
begin
  if n > 15 then exit(255);
  meant := numbers[current * 16 + n] - 1
end;

procedure files_begin;
begin
  numbers[init * 16] := open_one(k_key, 0, 0) + 1;
  numbers[init * 16 + 1] := open_one(k_screen, 0, 1) + 1;
  numbers[init * 16 + 2] := numbers[init * 16 + 1];
  inc(used[numbers[init * 16 + 1] - 1])
end;
procedure files_from(n, from: byte);
begin
  for f_i := 0 to 15 do begin
    f_k := numbers[from * 16 + f_i];
    numbers[n * 16 + f_i] := f_k;
    if f_k <> 0 then inc(used[f_k - 1])
  end
end;
procedure close_all(n: byte);
begin
  for f_i := n * 16 to n * 16 + 15 do if numbers[f_i] <> 0 then begin
    let_go(numbers[f_i] - 1);
    numbers[f_i] := 0
  end
end;
var clos_i: byte;
procedure do_close(number: byte);
begin
  clos_i := meant(number);
  if clos_i = 255 then begin reply := nothing; exit end;
  numbers[current * 16 + number] := 0;
  let_go(clos_i)
end;
var do__i, do__n: byte;
procedure do_dup(number, as_: byte);
begin
  reply := nothing;
  do__i := meant(number);
  if do__i = 255 then exit;
  if as_ = 255 then begin
    for do__n := 15 downto 0 do if numbers[current * 16 + do__n] = 0 then as_ := do__n
  end else if as_ = number then begin reply := number; exit end;
  if as_ > 15 then exit;
  if numbers[current * 16 + as_] <> 0 then do_close(as_);
  numbers[current * 16 + as_] := do__i + 1;
  inc(used[do__i]);
  reply := as_
end;
var                                     { of those calls that do not call each other.  (Variables of their own would cost much more code) }
  i, p, r, w, a, b, f: byte; n, k, at: word; letters: array[0..31] of byte;
  folder: boolean;
  low, high, from, from2, there: word;
procedure do_pipe;
begin
  reply := nothing;
  p := 0;
  while (p <> 16) and (pipe_block[p] <> 0) do inc(p);
  if p = 16 then exit;
  r := open_one(k_pipe, p, 0);
  if r = 255 then exit;
  w := open_one(k_pipe, p, 1);
  if w = 255 then begin used[r] := 0; exit end;
  a := number(r);
  b := number(w);
  if b <> 255 then pipe_block[p] := taken(true);        { (a low one, as the processor copies faster there: nothing crosses 64 KB) }
  if pipe_block[p] = 0 then begin
    if a <> 255 then numbers[current * 16 + a] := 0;
    if b <> 255 then numbers[current * 16 + b] := 0;
    used[r] := 0;
    used[w] := 0;
    exit
  end;
  ends[p] := 1;
  readers[p] := 1;
  first[p] := 0;
  filled[p] := 0;
  reply := a + b shl 8
end;

function least(a, b: word): word;
begin if a < b then least := a else least := b end;
procedure do_read;
begin
  i := meant(args[0]);
  if (i = 255) or (i < 32) and (writes[i] <> 0) then begin reply := nothing; exit end;
  n := args[2];
  if kind[i] = k_null then exit;
  if kind[i] = k_key then begin         { as many as there are }
    if mode and 2 <> 0 then cursor(5);
    if mode and 1 <> 0 then begin       { a line, which can be corrected until RETURN }
      while (keys_n <> 0) and not complete do begin
        p := next_key;
        if p = 13 then p := 10;
        complete := (p = 10) or (p = 4);                { CONTROL D: that is all }
        if (p = 8) or (p = 127) then begin
          if typed_n <> 0 then begin dec(typed_n); put_letter(8); put_letter(32); put_letter(8) end
        end else if (p = 10) or (p > 31) and (typed_n < 127) then begin typed[typed_n] := p; inc(typed_n); put_letter(p) end
      end;
      if not complete then begin wait_here(for_key); exit end;
      n := least(n, typed_n - typed_at);
      to_program(current, args[1], word(@typed) + typed_at, n);
      reply := n;
      typed_at := typed_at + n;
      if typed_at = typed_n then begin complete := false; typed_n := 0; typed_at := 0 end;
      exit
    end;
    if keys_n = 0 then begin wait_here(for_key); exit end;
    n := least(least(n, 16), keys_n);
    for k := 1 to n do letters[k - 1] := next_key;
    to_program(current, args[1], word(@letters), n);
    reply := n;
    exit
  end;
  if kind[i] = k_folder then begin wrong(e_is_folder); exit end;
  if kind[i] = k_file then begin
    while n <> 0 do begin
      k := got(pipe[i], n);
      if k = nothing then exit;
      if k = 0 then exit;
      to_program(current, args[1], word(@buffer), k);
      args[1] := args[1] + k;
      reply := reply + k;
      n := n - k
    end;
    exit
  end;
  p := pipe[i];
  if filled[p] = 0 then begin
    if ends[p] <> 0 then wait_here(p);  { else: 0, for nothing will come any more }
    exit
  end;
  n := least(n, filled[p]);
  reply := n;
  while n <> 0 do begin
    k := least(n, room - first[p]);
    exchange(current, args[1], pipe_block[p], first[p], k, true);
    args[1] := args[1] + k;
    first[p] := (first[p] + k) and (room - 1);
    filled[p] := filled[p] - k;
    n := n - k
  end;
  wake(p)
end;
procedure do_write;
begin
  i := meant(args[0]);
  if i < 32 then if writes[i] = 0 then i := 255;
  if i = 255 then begin reply := nothing; exit end;
  n := args[2];
  reply := n;
  if kind[i] = k_null then exit;
  if kind[i] = k_screen then begin
    while n <> 0 do begin
      k := least(n, 32);
      from_program(current, args[1], word(@letters), k);
      for p := 0 to k - 1 do put_letter(letters[p]);
      args[1] := args[1] + k;
      n := n - k
    end;
    exit
  end;
  p := pipe[i];
  if kind[i] = k_file then begin
    while n <> 0 do begin
      k := least(n, 512);
      from_program(current, args[1], word(@buffer), k);
      if not put_(p, k) then exit;      { the card is full, or does not take it }
      args[1] := args[1] + k;
      n := n - k
    end;
    exit
  end;
  if readers[p] = 0 then begin post(current, s_pipe); reply := nothing; exit end;
  { what fits into a pipe at all gets there in one piece.  Of more only a part, and the program asks again for the rest }
  if n > room then begin
    if filled[p] = room then begin wait_here(p); exit end;
    n := room - filled[p]
  end else if n > room - filled[p] then begin wait_here(p); exit end;
  reply := n;
  while n <> 0 do begin
    at := (first[p] + filled[p]) and (room - 1);
    k := least(n, room - at);
    exchange(current, args[1], pipe_block[p], at, k, false);
    args[1] := args[1] + k;
    filled[p] := filled[p] + k;
    n := n - k
  end;
  wake(p)
end;
procedure do_open;
const dev: array[0..4] of char = ('/', 'd', 'e', 'v', '/');
begin
  if not path_from(args[0]) then exit;
  p := 0;
  while (p < 5) and (path[p] = dev[p]) do inc(p);
  if p = 5 then begin                   { null, or tty: the keys and the screen }
    if path[5] = 't' then p := k_key + ord(args[1] <> 0) else p := k_null;
    reply := number(open_one(p, 0, ord(args[1] <> 0)));
    exit
  end;
  folder := false;
  if args[1] <> 0 then f := made(args[1] = 2)           { 1: a new one;  2: to be written on }
  else begin
    if not look then exit;
    folder := found.attributes and 16 <> 0;
    f := opened(folder)
  end;
  if f = 255 then exit;
  i := open_one(k_file + ord(folder), f, ord(args[1] <> 0));
  if i = 255 then begin shut(f); wrong(e_full); exit end;
  size_low[i] := found.size;
  size_high[i] := found.size2;
  n := number(i);
  if n = 255 then begin let_go(i); wrong(e_many); exit end;
  reply := n
end;
procedure do_seek;
begin
  i := meant(args[0]);
  if i = 255 then begin wrong(e_number); exit end;
  if (kind[i] <> k_file) or (writes[i] <> 0) then begin wrong(29); exit end;
  from := 0;
  from2 := 0;
  if args[3] = 1 then if not where_(pipe[i], from, from2) then exit;
  if args[3] = 2 then begin from := size_low[i]; from2 := size_high[i] end;
  low := args[1] + from;
  high := args[2] + from2;
  if low < from then high := high + 1;
  if not go_to(pipe[i], low, high) then exit;
  args[1] := low;
  args[2] := high;
  to_program(current, call_x + call_y shl 8 + 2, word(@args[1]), 4)
end;
procedure do_entry;
begin
  i := meant(args[0]);
  if i = 255 then begin wrong(e_number); exit end;
  if kind[i] <> k_folder then begin wrong(e_not_folder); exit end;
  if not next_entry(pipe[i]) then exit;
  to_program(current, args[1], word(@found), sizeof(found));
  reply := 1
end;
procedure do_stat;
begin
  if not path_from(args[0]) then exit;
  if not look then exit;
  to_program(current, args[1], word(@found), sizeof(found))
end;
procedure do_chdir;
begin
  if not path_from(args[0]) then exit;
  if not look then exit;
  if found.attributes and 16 = 0 then begin wrong(e_not_folder); exit end;
  go_folder
end;
procedure do_getcwd;
begin
  text_folder(path);
  to_program(current, args[0], word(@path), 128)
end;
procedure do_change(what: byte);
var ok: boolean;
begin
  if what = c_rename then begin
    if not path_from(args[1]) then exit;
    second := path
  end;
  if not path_from(args[0]) then exit;
  case what of
    c_unlink: ok := deleted;
    c_rename: ok := renamed;
    c_mkdir: ok := folder_made;
    c_rmdir: ok := folder_gone
  end
end;
procedure do_mode;
begin
  i := meant(args[2]);
  reply := mode;
  if i < 32 then if kind[i] in [k_key, k_screen] then reply := mode or 128;
  if lo(args[0]) = 255 then exit;
  mode := lo(args[0]);
  typed_n := 0;
  typed_at := 0;
  complete := false;
  if args[1] <> 0 then area(lo(args[1]), hi(args[1]));
  cursor(0)
end;
procedure do_select;
begin
  there := 0;
  for n := 0 to 15 do if args[0] and (1 shl n) <> 0 then begin
    i := meant(n);
    if i <> 255 then begin
      if kind[i] >= k_file then there := there or 1 shl n
      else if kind[i] = k_key then begin if keys_n <> 0 then there := there or 1 shl n end
      else if kind[i] = k_pipe then
        if (filled[pipe[i]] <> 0) or (ends[pipe[i]] = 0) then there := there or 1 shl n
    end
  end;
  reply := there;
  if (there <> 0) or (args[1] = 0) then begin nap[current] := 0; exit end;
  if nap[current] = 1 then begin nap[current] := 0; exit end;           { the time is over }
  if (nap[current] = 0) and (args[1] <> $FFFF) then nap[current] := args[1] + 1;
  wait_here(for_any)
end;
end.
