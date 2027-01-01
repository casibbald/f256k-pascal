{$BARE}
{$CODE $2000,$7FFF} {$DATA $1000,$1FFF} {$STACK $0400,$0FFF}            { in its own memory: the blocks 0 to 3.  From $8000 on there are windows }
{$R-}
program Kernel;
{ PascalOS, step 3: programs start others, end, and take turns;  memory is given out and comes back;  keys, signals, pipes, and the card, to read.  KERNEL.md tells how it works.

  This is what door.pas calls when a program wants something, and once for each picture }
uses Shared, Memory, Programs, Keys, Screen, Card, Files;

procedure does_end(n, how: byte);
var k: byte;
begin
  close_all(n);
  if his[n] <> 0 then begin
    for k := 0 to 7 do if older_files and (1 shl k) <> 0 then shut(k);
    older_files := 0;
    his[n] := 0;
    older_n := 255;
    unclaim;
    letters_again
  end;
  empty(n);
  alarm[n] := 0;
  nap[n] := 0;
  again[n] := 0;
  notice[n] := 0;
  code[n] := how;
  state[n] := ended;
  for k := 2 to most - 1 do if (state[k] <> free) and (parent[k] = n) then begin
    parent[k] := init;
    if state[k] = ended then wake(for_child)
  end;
  k := parent[n];
  if front = n then front := k;
  post(k, s_child);
  wake(for_child)                       { (whoever waits looks whether it was one of his) }
end;
var one, k_, count: byte;               { (variables of its own would cost much more code) }
procedure do_fork;
begin
  reply := nothing;
  one := place;
  if one = 255 then exit;
  count := 0;
  for k_ := 0 to 7 do if blocks[current * 8 + k_] <> 0 then count := k_ + 1;
  if not enough(count) then exit;
  for k_ := 0 to count - 1 do copy_block(blocks[current * 8 + k_], fresh[k_]);
  map(one);
  saved[one] := saved[current];
  broken[one] := 0;
  result_a[one] := 0;
  result_x[one] := 0;
  again[one] := 0;
  alarm[one] := 0;
  nap[one] := 0;
  parent[one] := current;
  signals_from(one, current);
  files_from(one, current);
  folder_from(one, current);
  new_pid(one);
  state[one] := ready;
  reply := pid_of(one)
end;
procedure do_wait;                      { A and X: who has ended, Y: how }
var n: byte; any: boolean;
begin
  any := false;
  for n := 2 to most - 1 do if (state[n] <> free) and (parent[n] = current) then begin
    any := true;
    if state[n] = ended then begin
      reply := pid_of(n);
      result_y[current] := code[n];
      state[n] := free;
      exit
    end
  end;
  if any then wait_here(for_child) else reply := nothing
end;
function named: byte;                   { the image whose name lies where X and Y say;  Y = 0: X is its number;  255: there is none }
var i, k: byte; n: array[0..7] of char absolute $0200; same: boolean;
begin
  if call_y = 0 then begin
    if call_x < images then named := call_x else named := 255;
    exit
  end;
  from_program(current, call_x + call_y shl 8, word(@n), 8);
  for k := 0 to 7 do if n[k] = #0 then for i := k to 7 do n[i] := ' ';
  for i := 0 to images - 1 do begin
    same := true;
    for k := 0 to 7 do if image[i].name[k] <> n[k] then same := false;
    if same then exit(i)
  end;
  named := 255
end;
{ ---- older.pas and starter.pas lie in blocks of their own, and are seen where the library is seen at other times ---- }
var part: byte;                         { the one that works }
procedure part_seen;
begin
  control := $91;
  poke($000C, part);
  control := 1
end;
procedure other(which: byte; at: word);
begin
  part := which;
  part_seen;
  asm
    bra @go
@jump:
    jmp $8000
@go:
    ldy #at
    lda (bp),y
    sta @jump + 1
    iny
    lda (bp),y
    sta @jump + 2
    jsr @jump
  end
end;
var older_real_at: word;                { where it does that;  the door comes here first }
procedure older_call;
begin
  other(older_at, older_real_at);
  if start_wanted = 0 then exit;
  start_wanted := 0;
  other(starter_at, start_at);          { it comes back only if that was no program }
  if asks[0] = 1 then exit;
  if asks[0] = 2 then for part := 0 to 7 do if fresh[part] <> 0 then give_back(fresh[part]);    { (one of ours: not from there) }
  result_a[current] := 0;
  result_x[current] := 1
end;
var                                     { (variables of their own would cost much more code) }
  i: byte;
  answer: word absolute $F9BA;          { asks }
  n: byte absolute $F9BA;
  b: word absolute $F9BC; c: word absolute $F9BE; d: word absolute $F9C0;
procedure serve;                        { what they need from here }
begin
  case service of
    v_from: from_program(current, answer, b, c);
    v_to: to_program(current, answer, b, c);
    v_open: begin answer := opened(n <> 0); if answer < 8 then older_files := older_files or 1 shl n end;
    v_make: begin answer := made(false); if answer < 8 then older_files := older_files or 1 shl n end;
    v_shut: begin shut(n); older_files := older_files and not (1 shl n) end;
    v_got: answer := got(n, b);
    v_next: answer := ord(next_entry(n));
    v_go_to: answer := ord(go_to(n, b, c));
    v_free: c := ord(free_kb(answer, b));
    v_label: answer := word(@card_name);
    v_block: if claimed(lo(b)) then begin into_block(answer, lo(b), c, d); answer := 1 end else answer := 0;
    v_enough:
      if n = 0 then begin for i := 0 to 7 do if fresh[i] <> 0 then give_back(fresh[i]) end
      else begin answer := ord(enough(n)); if answer = 0 then wrong(12) end;
    v_fresh: into_block(answer, fresh[b], c, d);
    v_put: answer := ord(put_(n, b));
    v_delete: answer := ord(deleted);
    v_rename: answer := ord(renamed);
    v_folder: answer := ord(folder_made);
    v_no_folder: answer := ord(folder_gone);
    v_end: does_end(current, n);
    v_wait: begin state[current] := asleep; channel[current] := 255; nap[current] := 2 end;
    v_claim: begin empty(current); no_signals(current); again[current] := 0; if his[current] = 0 then claim; older_n := current; front := current end
  end;
  part_seen
end;
procedure do_exec;                      { comes back only if it was not possible.  Programs in memory go before those on the card }
var which: byte; argument: word; texts: array[0..255] of byte;
begin
  reply := nothing;
  which := named;
  if which = 255 then begin
    if call_y = 0 then exit;
    if not path_from(call_x + call_y shl 8) then exit;
    from_program(current, $0200, word(@texts), 128);
    asks[0] := word(@texts);
    wrong(8);
    other(starter_at, start_at);
    if asks[0] <> 2 then exit
  end else if not enough(image[which].all) then begin wrong(12); exit end;
  from_program(current, $F0, word(@argument), 2);
  from_program(current, $0200, word(@texts), 256);      { what it was given, as texts }
  empty(current);
  no_signals(current);
  start(current, which, argument);
  to_program(current, $0200, word(@texts), 256)
end;
procedure do_kill;                      { X and Y: to whom;  the first argument: which one, 0: is he there? }
var n: byte;
begin
  n := who(args[0]);
  if (n = 255) or (state[n] = ended) then begin reply := nothing; exit end;
  if args[1] <> 0 then post(n, lo(args[1]))
end;

var me: byte;
procedure work;                         { call_a says what the current program wants }
begin
  me := current;
  reply := 0;
  if call_a >= c_kill then from_program(me, call_x + call_y shl 8, word(@args), 8);     { from there on: X and Y say where the rest stands }
  case call_a of
    c_exit: does_end(me, call_x);
    c_fork: do_fork;
    c_wait: do_wait;
    c_exec: do_exec;
    c_blocks: reply := free_n;
    c_images: reply := at_start;
    c_getppid: reply := pid_of(parent[me]);
    c_read: do_read;
    c_write: do_write;
    c_select: do_select;
    c_pipe: do_pipe;
    c_close: do_close(lo(args[0]));
    c_open: do_open;
    c_seek: do_seek;
    c_entry: do_entry;
    c_stat: do_stat;
    c_chdir: do_chdir;
    c_getcwd: do_getcwd;
    c_errno: reply := errno[me];
    c_unlink, c_rename, c_mkdir, c_rmdir: do_change(call_a);
    c_dup: do_dup(lo(args[0]), 255);
    c_dup2: do_dup(lo(args[0]), lo(args[1]));
    c_kill: do_kill;
    c_signal: reply := on_signal(me, lo(args[0]), args[1]);
    c_alarm: begin reply := alarm[me]; alarm[me] := args[0] end;
    c_front: begin me := who(args[0]); if me <> 255 then front := me else reply := nothing; me := current end
    else reply := nothing
  end;
  result_a[me] := lo(reply);
  result_x[me] := hi(reply)
end;
procedure go_on;                        { until somebody is there who can }
var how: byte;
begin
  repeat
    if state[current] <> ready then schedule;
    if notice[current] <> 0 then begin
      how := deliver(current);
      if how <> 0 then does_end(current, 128 + how)
    end else begin
      if again[current] = 0 then exit;
      again[current] := 0;
      call_a := was_a[current];
      call_x := was_x[current];
      call_y := was_y[current];
      work
    end
  until false
end;
procedure picture;                      { one has begun }
var n: byte;
begin
  keys_picture;
  for n := 2 to most - 1 do begin
    if alarm[n] <> 0 then begin dec(alarm[n]); if alarm[n] = 0 then post(n, s_alarm) end;
    if nap[n] > 1 then begin dec(nap[n]); if (nap[n] = 1) and (state[n] = asleep) then state[n] := ready end
  end;
{$IFNDEF AGREED}
  dec(left);
  if (left = 0) or (current = idle) then schedule;
{$ENDIF}
  go_on
end;

procedure first(n: byte);               { at the start there is nobody who could call fork }
begin
  if enough(1) then begin               { its code can stay where it lies: nobody else will run it }
    fresh[1] := image[n].first;
    start(n, 255, 0)
  end;
  no_signals(n);
  if n = init then new_pid(n);          { idle is 0 }
  parent[n] := init
end;
procedure failed(number, place: integer);       { a page that says so is still to come }
begin
  poke($0001, 2);
  poke($C000, ord('!'));
  poke($C001, 48 + number shr 4);
  halt
end;

begin
  older_files := 0;
  for i := 0 to 3 do begin poke($D66C + i, 255); poke($D660 + i, 255) end;
  memory_begins;
  clear;
  keys_begin;
  work_at := word(@work);
  go_on_at := word(@go_on);
  picture_at := word(@picture);
  older_real_at := older_work_at;
  older_work_at := word(@older_call);
  service_at := word(@serve);
  path_at := word(@path);
  found_at := word(@found);
  second_at := word(@second);
  mapped := 255;
  first(idle);
  first(init);
  files_begin;
  cards_begin;
  front := init;
  poke($D650, 11);                      { the timer: from 0 on, upwards, for ever: 25 million a second }
  schedule;
  poke($D66C, 254);                     { only the beginning of a picture }
  asm jmp (out_at) end
end.
