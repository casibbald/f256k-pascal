"""PascalOS's shell (pascalos/bin/sh.pas) and its commands beside the ones of this computer: what both understand has to come to the same.   python tests/test_shell_os.py [-v]"""
import os,re,shutil,subprocess,sys,tempfile
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path[:0]=[R+'/tools',R+'/tests']
import test_files,test_shell,test_writing
BIN=sorted(f[:-4] for f in os.listdir(R+'/pascalos/bin') if f.endswith('.pas') and f[:-4] not in('tool','language'))
SAME=[c for c in test_shell.SAME if '100000' not in c]+['(echo one; cat zz > b; echo two) > zz; cat b zz','(cd /; pwd); [ "$(pwd)" = / ] || echo still','x=1; (x=2; echo $x); echo $x','echo a; (echo b; echo c) | sort -r; echo d','{ echo x; echo y; } | while read l; do echo "<$l>"; done','echo one two | (read a b; echo $b $a)',
 'false | true; echo $?; true | false; echo $?','cat nothere 2> /dev/null || echo no','ls nothere > /dev/null 2>&1; [ $? = 0 ] || echo no','echo err 2> /dev/null >&2; echo ok','{ echo out; echo err >&2; } 2> e > o; cat o; cat e','exec 2> /dev/null; echo fine',
 'sleep 1 & wait; echo waited','x=$(false); echo $?; x=$(exit 5); echo $?','(exit 3); echo $?','f() { echo in; return 4; }; f | cat; f > o; echo $?; cat o','export Y=7; sh -c \'echo $Y\'; Z=8; sh -c \'echo "[$Z]"\'','echo \'echo "$1-$2-$#"\' > s1; sh s1 a "b c" d','echo \'x=9\' > s2; . ./s2; echo $x',
 'for i in 1 2 3; do echo $i; done > o; wc -l < o; for i in 3 1 2; do echo $i; done | sort > p; cat p','i=0; while read l; do i=$((i+1)); done < f; echo $i','printf() { echo "$@"; }; printf a  "b  c"','seq_() { i=$1; while [ $i -le $2 ]; do echo $i; i=$((i+1)); done; }; seq_ 1 30 | tail -n 3; seq_ 1 30 | head -n 2; seq_ 1 12 | sort -n -r | head -n 3',
 'mkdir -p a/b/c; echo 1 > a/b/c/x; cp -r a d; cat d/b/c/x; rm -r a; ls -d 2> /dev/null > /dev/null; echo d/b/*; [ -d a ] || echo gone; mv d/b/c/x y; cat y; rmdir d/b/c d/b d; [ -e d ] || echo empty','echo b > m1; echo a > m2; mv m1 m2; cat m2; [ -f m1 ] || echo moved','echo 1 > z1; cp z1 z2; echo 2 >> z2; cat z1 z2; rm z1 z2; rm -f z1; echo $?',
 'echo a > u; echo a >> u; echo b >> u; echo a >> u; uniq u; sort -u u; grep -c a u; grep -n b u; grep -v a u; grep "^b$" u','echo one | tee t1 t2 | cat; cat t1 t2; echo two | tee -a t1 > /dev/null; cat t1','ls f g | cat; echo *','echo a b c | wc -w; echo abc | wc -c','grep q f; echo $?; grep last f g; grep -l last f g',
 'if grep -i FIRST f > /dev/null; then echo has; fi','true & true; echo $?','x="a b"; for i in $x "$x"; do echo "$i"; done; set_=3; echo ${set_}x','while true; do echo in; break; done; until [ -z "" ]; do echo no; done; echo out','[ ! -f nope ] && echo right; [ 2 -ne 3 ] && [ 3 -ge 3 ] && echo right2; [ "a b" != "a  b" ] && echo right3; [ -s f ] && echo full',
 'nosuchcommand 2> /dev/null; echo $?','echo "\\$x \\"q\\" \\\\"','echo a | grep b | wc -l','cd /; cd nowhere 2> /dev/null || echo no','echo $((-5 / 2)) $((-5 % 3)) $((2 - -2)) $(( 3 > 2 )) $((1 == 1)) $((2 != 2))','x=5; x=$((x+1)); y=$((x*(x-1))); echo $x $y','shift_() { shift; echo "$1 $#"; }; shift_ a b c',
 'echo $(echo $(echo deep))','x=`echo no` 2> /dev/null; echo done' if 0 else 'echo done','if true; then if false; then echo a; else if true; then echo b; fi; fi; fi; for a in 1 2; do for b in x y; do if [ $a = 2 ]; then while true; do echo $a$b; break; done; fi; done; done',
 'echo x | { read a; echo "$a$a"; } | tail -n 1; echo 1 | cat | cat | cat | cat','kill -9 1234 2> /dev/null; echo $?','echo "h() { echo h\\$1; }" > lib; . ./lib; h 1; h 2 | cat; [ -e f ] && [ -e . ] && ! [ -e no ] && [ -d . ] && ! [ -d f ] && ! [ -f . ] && echo right','mv f f 2> /dev/null; echo $?; mv f ./f 2> /dev/null; cat f; cp f f 2> /dev/null; echo $?; cat f; mv g f; cat f; [ -e g ] || echo gone; rm -f; echo $?; [ a -lt 5 ] 2> /dev/null; echo $?','n=out; echo 1 > $n; echo 2 >> $n; cat < "$n"','f() {\n  echo "f $1"\n}\nf 1\ng() { echo g; }\ng\nf 2; g','f() { for i in 1 2; do echo $i; done; }; f\nf | cat; f > o; cat o','sleep 30 & k=$!; kill $k; wait $k; echo $?']
def image(path,more): test_files.image(path,{'/bin':None,**{'/bin/'+b:programs[b] for b in BIN},'/etc':None,'/tmp':None,**more},40,2)
programs={}
def build():
    from make_program import program
    for b in BIN: programs[b]=program(f'{R}/pascalos/bin/{b}.pas')
SHIFT={'|':'Backslash','>':'Period','<':'Comma','(':'9',')':'0','$':'4','*':'8','?':'Slash','"':'Apostrophe','&':'7','_':'Minus','!':'1',':':'Semicolon','+':'Equal'}
PLAIN={' ':'Space','/':'Slash','-':'Minus','.':'Period',',':'Comma',';':'Semicolon','=':'Equal',"'":'Apostrophe','[':'LeftBracket',']':'RightBracket'}
def typed(words):
    """numbers: so many pictures to wait;  ~Enter, ~Ctrl+D: that key;  else what to type"""
    o=[]; t=500
    for w in words:
        if isinstance(w,int): t+=w; continue
        for k in [w[1:]] if w[0]=='~' else w:
            also=None
            if '+' in k and len(k)>1: also,k='LeftCtrl',k[5:]
            elif len(k)==1: also='LeftShift' if k in SHIFT or k.isupper() else None; k=SHIFT.get(k) or PLAIN.get(k) or k.upper()
            if also: o.append(f'{t} {also} down'); t+=2
            o+=[f'{t} {k} down',f'{t+3} {k} up']; t+=5
            if also: o.append(f'{t} {also} up'); t+=2
            t+=1
    return '\n'.join(o)+'\n',t
def by_hand(d):
    """somebody types, and init starts what it shall"""
    import make_os; bad=0; make_os.main([d+'/p.pgz',R+'/pascalos/programs/login.pas']); R_='~Enter'
    k,t=typed(['cd Doc','~Tab',40,R_,60,'ls | wc -l',R_,200,'echo abd','~Left',5,'c',R_,80,'sleep 100',R_,60,'~Escape',60,'echo $?',R_,60,'~Up',10,'~Up',10,'~Up',10,R_,100,'cat > note',R_,100,'hello','~Backspace','p',R_,'~Ctrl+D',60,'cat note; cat /tmp/once.log',R_,200,'units stop clock; units',R_,300,'exit',R_,200,'pwd',R_,80])
    open(d+'/k','w').write(k); image(d+'/c.img',{'/Documents':None,'/Documents/a':b'a\n','/Documents/b':b'b\n','/etc/rc':b'echo "rc is $(echo done)"\n','/tmp/old':b'x','/etc/units':None,'/etc/units/shell':b'run /bin/sh\nkeys\nagain always\n','/etc/units/clock':b'run sh -c "while true; do sleep 1; done"\n','/etc/units/once':b'run echo it ran\nafter bad\n','/etc/units/bad':b'run false\nagain failure\n'})
    for core in('--core2x','--core1x'):
        o=subprocess.run([os.environ['K2EMU'],d+'/p.pgz',core,'--font',os.environ['K2FONT'],'--sd',d+'/c.img','--keys',d+'/k','--frames',str(t+60),'--text','--png',d+'/x.png'],capture_output=True,text=True).stdout; o=re.sub(r' *\n *','\n',o)
        for w in('rc is done\n/ $ cd Documents/\n/Documents $ ls | wc -l\n2\n','$ echo abcd\nabcd\n','$ echo $?\n130\n/Documents $ echo abcd\nabcd\n','hellp\n/Documents $ cat note; cat /tmp/once.log\nhellp\n','clock         is stopped\n','shell         runs','$ exit\n/ $ pwd\n/\n'):
            if w not in o: bad+=1; print('--- by hand',core,repr(w),'is not in\n'+o)
    return bad
def main():
    if 'K2EMU' not in os.environ or not test_writing.UNTIL: print('No emulator (K2EMU) with --until: the shell of PascalOS not tried.'); return 0
    import make_os; build(); d=tempfile.mkdtemp(); bad=0; pgz=d+'/s.pgz'; make_os.main(['-d','TOLD',pgz,R+'/pascalos/programs/shells.pas'])
    try:
        want=[]; files={'/k':None}; all_='cd /k\n'
        for i,c in enumerate(SAME):
            u=d+'/u'; shutil.rmtree(u,True); os.mkdir(u); open(u+'/f','w').write('first\nlast\n'); open(u+'/g','w').write('g\n'); open(u+'/s.sh','w').write(c+'\n')
            want.append(subprocess.run(['dash' if shutil.which('dash') else 'sh','s.sh'],cwd=u,capture_output=True,text=True,env={**os.environ,'LC_ALL':'C'}).stdout)
            k=f'/k/{i}'; files.update({k:None,k+'/f':b'first\nlast\n',k+'/g':b'g\n',k+'/s.sh':c.encode()+b'\n'}); all_+=f'echo "=== {i}"; cd /k/{i}; sh s.sh\n'
        files['/go']=(all_+'echo "=== end"\n').encode(); image(d+'/c.img',files)
        for core in('--core2x','--core1x'):
            o=subprocess.run([os.environ['K2EMU'],pgz,core,'--font',os.environ['K2FONT'],'--sd',d+'/c.img','--sd-out',d+'/o.img','--frames','60000','--ram-frames',f'{56*8192}:{65536}','--until','\n=== end\n'],capture_output=True).stdout
            t=o[-65536:].split(b'\0')[0].decode('latin1'); parts=dict((int(n),x) for n,x in re.findall(r'=== (\d+)\n(.*?)(?==== )',t,re.S)); os.path.exists(d+'/o.img') and os.remove(d+'/o.img')
            for i,(c,w) in enumerate(zip(SAME,want)):
                h=parts.get(i)
                if h!=w: bad+=1; bad<40 and print('---',core,c,'\n  ',repr(h)[:300],'\n  ',repr(w)[:300])
            if '=== end' not in t: bad+=1; print('--- it did not come to its end:',repr(t[-300:]))
        bad+=by_hand(d)
    finally: shutil.rmtree(d)
    print(f"PascalOS's shell: {len(BIN)} programs, {len(SAME)} scripts beside sh, and one who types, on both cores: {bad} different"); return bad>0
if __name__=='__main__': sys.exit(main())
