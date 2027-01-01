"""The shell (shell/psh.pas) beside the one of this computer: what both understand has to come to the same.   python tests/test_shell.py"""
import ctypes,os,random,re,shutil,subprocess,sys,tempfile
import pas
R=pas.R; D=tempfile.mkdtemp(); tight=ctypes.c_uint8.in_dll(pas.L,'tight_wanted')
SAME=['echo hello   there "two  spaces" \'$x "y"\' a\\ b','x=5; echo $x ${x}y "$x" \'$x\' "a $x b"','echo $((1 + 2 * 3)) $(( (1+2)*3 - -4 )) $((17 % 5)) $((7/2)) $((3 < 4))','x=3; x=$((x * x)); echo $x',
 'a="one two"; for w in $a three; do echo "<$w>"; done; for w in "$a"; do echo "<$w>"; done','if [ 3 -lt 5 ]; then echo yes; else echo no; fi','if [ a = b ]; then echo 1; elif [ -z "" ]; then echo 2; else echo 3; fi',
 'i=0; while [ $i -lt 4 ]; do i=$((i+1)); if [ $i = 2 ]; then continue; fi; echo $i; done; echo end $i','until false; do echo once; break; done','for i in 1 2 3; do for j in a b; do if [ $j$i = a2 ]; then break; fi; echo $i$j; done; done',
 'true && echo a || echo b; false && echo c || echo d; ! false && echo e','false; echo $?; true; echo $?','echo one > f; echo two >> f; cat f; cat < f; wc -l < f','echo b > f; echo a >> f; sort f | head -n 1; sort f > g; cat g',
 'echo x > a.txt; echo x > b.txt; echo x > c.pas; echo *.txt; echo ?.pas "*.txt" *.none; for f in *.txt; do echo "- $f"; done','greet() { echo "hello $1, $#"; }; greet you; greet "a b" c','f() { if [ $1 = 0 ]; then return 7; fi; echo $1; f $(($1 - 1)); }; f 3; echo $?',
 'x=$(echo inner); echo "[$x]" "$(echo a; echo b | cat)" | cat','echo "a b c" | while read x y; do echo "$y-$x"; done','{ echo 1; echo 2; } > h; cat h h | wc -l','if true; then echo in; fi | cat','x=1; y=$x$x; echo $y; x=; echo "[$x]"',
 'mkdir -p d 2> /dev/null || mkdir d; cd d; echo q > z; cd ..; ls d; [ -d d ] && echo folder; [ -f d/z ] && echo file; rm -r d; [ -d d ] || echo gone','echo a # not this\n# nor this\necho b','for x in 1 2\ndo\n  echo $x\ndone','if false\nthen\n  echo no\nelse\n  echo yes\nfi',
 "echo one; echo two;echo three","echo 'a\nb' | grep b","echo Hello | grep -i hello && echo found; echo Hello | grep xyz || echo not","cp f k; cat k; mv k m; [ -f k ] || echo moved; cat m; rm m; cat f | tail -n 1","echo 'quote: it'\"'\"'s'","x='a*'; echo \"$x\"","i=3; while [ $i -gt 0 ]; do echo $i; i=$((i-1)); done | sort | head -n 2",
 'case_() { for a in "$@"; do echo $a; done; }; case_ x y','echo a|cat|cat|cat','x=5 ; [ $x -ge 5 ] && [ $x -le 5 ] && echo five','echo "1 > 2"; echo a\\>b','echo $(( 100000 * 3 ))','n=0; for f in *; do n=$((n+1)); done; [ $n -gt 3 ] && echo many']
def run(cmds,more=''):
    tight.value=2
    try: o,r=pas.run(open(R+'/shell/psh.pas').read(),cmds+'\nexit\n',100_000_000_000)
    finally: tight.value=0
    assert not r.error and not r.run_error,(r.error,pas.in_file(),r.mistake_line,r.mistake_in,r.run_error,r.run_line,cmds,o[-200:]); return o.replace('\r','')
def main():
    bad=0; old=pas.FILES; pas.L.pascal_files(D.encode()); [shutil.copy(f'{R}/shell/{f}',D) for f in os.listdir(R+'/shell')]
    def fresh():
        for w in('k','u'):
            shutil.rmtree(f'{D}/{w}',True); os.makedirs(f'{D}/{w}'); open(f'{D}/{w}/f','w').write('first\nlast\n'); open(f'{D}/{w}/g','w').write('g\n')
    def check(what,a,b):
        nonlocal bad
        if a!=b: bad+=1; print('---',what,'\n  ',repr(a)[:400],'\n  ',repr(b)[:400])
    try:
        for c in SAME:
            fresh(); open(D+'/k/s.sh','w').write(c+'\n'); o=run('cd /k\nsh s.sh'); i=o.index('sh s.sh\n')+8; o=o[i:o.rindex('/k $ ')]; c2=c.replace('mkdir -p d 2> /dev/null || ',''); open(D+'/u/s.sh','w').write(c2+'\n'); open(D+'/k/s.sh','w').write(c2+'\n')
            if c2!=c: o=run('cd /k\nsh s.sh'); o=o[o.index('sh s.sh\n')+8:o.rindex('/k $ ')]
            p=subprocess.run(['sh','s.sh'],cwd=D+'/u',capture_output=True,text=True); check(c,o,p.stdout)
        fresh(); o=run('cd k\nif true\nthen echo "typed\nin parts"\nfi\nnothing here\necho $?\necho (\ngreet() { echo hi $1; }\ngreet me\nsh gone.sh\nls > l; cat l\nls\npwd; cd ..; pwd\necho $((1/0))\necho still here')
        for w in('> ','typed\nin parts\n','nothing: nobody knows that','127\n','psh: what is ( here','hi me\n','gone.sh is not there','f\ng\nl\n','/k\n/\n','one cannot divide by 0','still here\n'): check(w,w in o,True)
        shutil.rmtree(D+'/k'); os.makedirs(D+'/k'); open(D+'/k/start.sh','w').write('git init\ngit config user.name "$1"\ngit config user.email k@2\nfor i in 1 2 3; do echo "line $i" >> log.txt; git add log.txt; git commit -m "Line $i" | grep Line; done\ngit log --oneline | wc -l\ngit status\ngit diff > d\n')
        o=run('cd k\nstart Ana\n'); check('a script with git',('] Line 3' in o,'\n3\n' in o,'  start.sh' in o),(True,)*3); g=lambda *a: subprocess.run(['git','-C',D+'/k',*a],capture_output=True,text=True).stdout.strip()
        check('real git',(g('log','--format=%an %s'),g('show','HEAD:log.txt')),('Ana Line 3\nAna Line 2\nAna Line 1','line 1\nline 2\nline 3'))
        rnd=random.Random(3); t=''.join('x'*rnd.choice([3,70,254,255,256,700])+f'{i}\n' for i in range(400))+'no end'; open(D+'/k/big','w').write(t)        # longer than what fits into the memory as a whole
        o=run('cd k\nwc big\ncat big > c\ncp big d\ncat c d | wc -c\n'); check('big',(f'{len(t)} letters' in o,f'400 lines' in o,f'\n{2*len(t)}\n' in o,open(D+'/k/c').read()==t,open(D+'/k/d').read()==t),(True,)*5)
    finally: shutil.rmtree(D); pas.L.pascal_files(old.encode() if isinstance(old,str) else old)
    n=ctypes.c_int.in_dll(pas.L,'spoilt').value; bad+=n>3        # (ls > l: an empty file without a dot in its name)
    if n>3: print('the kernel was asked',n,'times to open what is not there')
    print(f'the shell: {len(SAME)} scripts beside sh, {bad} wrong'); return bad>0
if __name__=='__main__': sys.exit(main())
