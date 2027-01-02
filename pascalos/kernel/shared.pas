unit Shared;
{ What the door and the rest of the kernel both know.  It lies in the block that every table of memory shows at $E000, each thing at a fixed place:  door.pas and
  kernel.pas are two programs for the compiler, and must mean the same. }
interface
const
  { where the kernel lies.  Programs of today know that the kernel before this one keeps the blocks 6 and 7 and nothing else, so what changes is there.  The code can
    be anywhere among the first 64, and one day in the cartridge.  tools/make_os.py reads these numbers }
  home = 6;                             { its zero page, stack and variables: $0000 }
  code_at = 40;                         { three blocks of code: $2000 }
  library_at = 43;                      { two: the FAT32 library, seen from $8000 on while it works }
  older_at = 45;                        { one: the calls of the kernel before this one, at the same place }
  starter_at = 46;                      { one: what makes a program out of a file, there as well }
  door_waits = 47;                      { the door, until it can go to block 7 }
  images_at = 48;                       { and from here on the programs that came with the kernel }
  most = 16;                            { programs }
  turn = 2;                             { so many pictures long a turn is, at most }
  { state }
  free = 0; ready = 1; asleep = 2; ended = 3;           { ended: but nobody has asked yet how }
  { programs that are always there }
  idle = 0;                             { runs when nobody else can }
  init = 1;                             { starts the others, and adopts those whose parent has ended }
  { calls.  programs/os.pas has the same numbers.  The first three are answered in door.pas }
  c_yield = 0; c_getpid = 1; c_ticks = 2;
  c_exit = 3; c_fork = 4; c_wait = 5; c_exec = 6; c_blocks = 7; c_images = 8; c_getppid = 9;
  c_kill = 10; c_signal = 11; c_alarm = 12; c_front = 13;
  c_pipe = 14; c_read = 15; c_write = 16; c_close = 17; c_dup = 18; c_dup2 = 19; c_select = 20;
  c_open = 21; c_seek = 22; c_entry = 23; c_stat = 24; c_chdir = 25; c_getcwd = 26; c_errno = 27; c_unlink = 28; c_rename = 29; c_mkdir = 30; c_rmdir = 31; c_mode = 32;

  { services }
  v_from = 1; v_to = 2; v_open = 3; v_shut = 4; v_got = 5; v_next = 6; v_go_to = 7; v_free = 8; v_block = 9; v_end = 10; v_wait = 11; v_claim = 12; v_label = 13;
  v_enough = 14; v_fresh = 15; v_make = 16; v_put = 17; v_delete = 18; v_rename = 19; v_folder = 20; v_no_folder = 21;

type
  each = array[0..15] of byte;          { one for each program }

var
  state: each absolute $F800;
  saved: each absolute $F810;           { its stack pointer }
  broken: each absolute $F820;          { 1: the clock broke in;  0: it called;  2: it made one of the calls of the kernel before this one }
  result_a: each absolute $F830;        { what its call gives back }
  result_x: each absolute $F840;
  result_y: each absolute $F850;
  quarters: each absolute $F860;        { the upper two bits of the numbers of its first four blocks, }
  quarters2: each absolute $F870;       { and of the others }
  again: each absolute $F880;           { 1: when it is its turn, the call that it waits for is made once more }
  notice: each absolute $F890;          { 1: a signal is there for it }
  handling: each absolute $F8A0;        { 1: it is in the procedure for one }
  pending: each absolute $F8B0;         { which ones are there, a bit each }
  pid: each absolute $F8C0;             { its number }
  pid2: each absolute $F8D0;
  his: each absolute $F8E0;             { for a program of the kernel before this one: what it has in $0000.  It uses table 3, and changes it as it likes.  0: one of ours }
  maps: array[0..127] of byte absolute $F900;           { eight for each: its blocks, as table 0 gets them }

  current: byte absolute $F980;
  left: byte absolute $F981;            { of its turn }
  mapped: byte absolute $F982;          { whose memory table 0 shows, 255: nobody's any more }
  call_a: byte absolute $F983;          { what the program had in A, X and Y }
  call_x: byte absolute $F984;
  call_y: byte absolute $F985;
  inside: byte absolute $F986;          { 1: the kernel works, and lets interrupts in }
  due: byte absolute $F987;             { 1: meanwhile there was a picture }
  ticks: word absolute $F988;

  { where things are.  door.pas fills in the first ones, kernel.pas the others }
  out_at: word absolute $F990;          { back to who is current }
  choose_at: word absolute $F992;       { who is next: to current }
  returned_at: word absolute $F994;     { where a signal's procedure comes back to }
  work_at: word absolute $F996;         { the kernel's part of a call }
  go_on_at: word absolute $F998;        { until somebody is there who can go on }
  picture_at: word absolute $F99A;      { what is to be done for each picture }
  move_at: word absolute $F99C;         { Core2x: copies, as the next ones say }
  move_from: word absolute $F9A0;       { each place in its bank of 64 KB }
  move_into: word absolute $F9A2;
  move_count: word absolute $F9A4;
  move_from_bank: byte absolute $F9A6;
  move_into_bank: byte absolute $F9A7;
  move_flags: byte absolute $F9A8;
  move_page: byte absolute $F9A9;

  { ---- programs of the kernel before this one: kernel/older.pas ---- }
  older_n: byte absolute $F9AA;         { which program it is.  There is room for one at a time.  255: none }
  older_look: byte absolute $F9AB;      { 0: NextEvent has nothing to say, and nobody need look }
  older_work_at: word absolute $F9AC;   { one of those calls: its number in call_a }
  start_at: word absolute $F9AE;        { starter.pas: the file at path becomes the current program.  asks[0]: where the texts for it stand, a string.  It comes back with
                                          0: it is no program;  1: it has begun;  2: it is one of ours, and lies in fresh }
  older_new: byte absolute $F9C2;       { 1: it has just begun: nothing of the one before counts any more }
  second_at: word absolute $F9C6;       { kernel.pas: the new name, for v_rename }
  copy_at: word absolute $F9C8;         { a whole block, from the window at $8000 to the one at $A000 }
  letters_at: word absolute $F9CA;      { the screen shows letters, in our colors }
  next_at: word absolute $F9C4;         { at the start: starter.pas has begun, older.pas is next }
  start_wanted: byte absolute $F9C3;    { older.pas: when you are back in kernel.pas, start what lies at path }
  service_at: word absolute $F9B0;      { what older.pas needs from kernel.pas, }
  service: byte absolute $F9B2;         { one of these: }
  keys_first: byte absolute $F9B3;      { the keys that wait for it: three bytes each, and whether it was let go }
  keys_wait: byte absolute $F9B4;
  older_files: byte absolute $F9B5;     { the library's numbers of its open files, a bit each }
  path_at: word absolute $F9B6;         { where kernel.pas has these }
  found_at: word absolute $F9B8;
  asks: array[0..3] of word absolute $F9BA;      { what goes there and comes back }
  key_raw: each absolute $F9D0;
  key_letter: each absolute $F9E0;
  key_flags: each absolute $F9F0;       { 128: it has no letter;  1: let go }

  shared: each absolute $FA00;          { so many of its blocks, behind the first, hold only code that it does not change: after fork both have the same ones }
  { from tools/make_os.py: the programs that lie in memory ready to be started }
  images: byte absolute $FA10;
  image_end: byte absolute $FA11;       { the first block behind them }
  at_start: byte absolute $FA12;        { so many of them are started by init }
  image: array[0..15] of record
    name: array[0..7] of char;
    first, codes, all, zero: byte       { its first block;  how many have code;  how many it needs when it runs }
  end absolute $FA14;
  called: array[0..255] of char absolute $FB00;         { sixteen for each program: its name, and a 0 }
  says: array[0..7] of char absolute $FAF0;     { "PascalOS": so that a program can find out }

  control: byte absolute $0000;
implementation
end.
