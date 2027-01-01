unit Shared;
{ What the door and the rest of the kernel both know.  It lies in the block that every table of memory shows at $E000, each thing at a fixed place:  door.pas and
  kernel.pas are two programs for the compiler, and must mean the same. }
interface
const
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
  c_open = 21; c_seek = 22; c_entry = 23; c_stat = 24; c_chdir = 25; c_getcwd = 26; c_errno = 27;

type
  each = array[0..15] of byte;          { one for each program }

var
  state: each absolute $F800;
  saved: each absolute $F810;           { its stack pointer }
  broken: each absolute $F820;          { 1: the clock broke in;  0: it called }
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

  { from tools/make_os.py: the programs that lie in memory ready to be started }
  images: byte absolute $FF10;
  image_end: byte absolute $FF11;       { the first block behind them }
  at_start: byte absolute $FF12;        { so many of them are started by init }
  image: array[0..15] of record
    name: array[0..7] of char;
    first, codes, all, zero: byte       { its first block;  how many have code;  how many it needs when it runs }
  end absolute $FF14;

  control: byte absolute $0000;
implementation
end.
