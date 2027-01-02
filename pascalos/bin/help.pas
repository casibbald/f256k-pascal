{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Help;
{ help: what there is }
uses Os, Tool;
begin
  line('Files      ls [-l -a]  cat  more  cp [-r]  mv  rm [-r]  mkdir [-p]  rmdir  touch');
  line('Places     cd  pwd');
  line('Texts      echo  head  tail  wc  grep [-i -v -n -l -c]  sort [-r -n -u]');
  line('           uniq  tee  seq  random');
  line('Programs   ps  kill [-9] number  wait  sleep  name &  units');
  line('Else       date  uname  clear  help  exit');
  line('');
  line('Ways       a | b    a > file   a >> file   a < file   a 2> file   2>&1');
  line('Together   a; b     a && b     a || b      ! a     ( a; b )    {{ a; b; }');
  line('Values     x=5      $x   ${{x}   $1 $# $* $@ $?    export x');
  line('           $( command )   $(( x * 2 ))');
  line('Names      *.pas    src/?.txt    "as it is $x"   ''really as it is''');
  line('Language   if a; then b; elif c; then d; else e; fi');
  line('           [ -f name ]   [ $x = y ]   [ $n -lt 5 ]');
  line('           while a; do b; done    until    for x in *.pas; do b; done');
  line('           break  continue    name() {{ a; b; }   return  shift');
  line('           read x    . file    sh file    exec');
  line('Keys       up, down: earlier lines     TAB: the rest of a name');
  line('           RUN/STOP ends a program     CONTROL D: no more comes');
  line('           ALT with  -  /  =  ''  gives  |  \  ~  `');
  finish(0)
end.
