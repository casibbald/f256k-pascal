"""Git in Pascal (shell/git.pas) beside the real one: both work in turn on the same folder .git.   python tests/test_git.py [ROUNDS]"""
import ctypes,os,random,shutil,subprocess,sys,tempfile
import pas
R=pas.R; D=tempfile.mkdtemp(); W=D+'/r'
P='''program t; uses Folders, Streams, Sha1, Rooms, Objects, Index, Output, Differ, Git; var s, w: string; i: integer; q: boolean;
begin
  chdir('/r');
  repeat
    readln(s);
    if s = '.' then halt;
    args_n := -1; w := ''; q := false; s := s + ' ';
    for i := 1 to length(s) do
      if s[i] = '"' then q := not q
      else if (s[i] = ' ') and not q then begin inc(args_n); args[args_n] := w; w := '' end
      else w := w + s[i];
    writeln;
    git_command
  until false
end.'''
def k2(*cmds):
    """what each command wrote"""
    global cycles
    t=ctypes.c_uint8.in_dll(pas.L,'tight_wanted'); t.value=2; o,r=pas.run(P,'\n'.join(cmds)+'\n.\n',200_000_000_000); t.value=0; cycles=r.cycles
    assert not r.error and not r.run_error,(r.error,pas.in_file(),r.mistake_line,r.mistake_in,r.run_error,r.run_line,cmds,o[-300:])
    o=o.replace('\r',''); a=[]
    for c in cmds: i=o.index(c+'\n')+len(c)+1; o=o[i:]; a.append(o)
    return [x[:len(x)-len(y)-len(c)-1].strip('\n') if c is not None else x[:-2].strip('\n') for x,y,c in zip(a,a[1:]+[''],list(cmds[1:])+[None])]
def g(*a,ok=True):
    p=subprocess.run(['git','-C',W,*a],capture_output=True,text=True,errors='replace')
    if ok and p.returncode: raise AssertionError((a,p.stdout,p.stderr))
    return p.stdout.strip('\n')
def put(n,t): os.makedirs(os.path.dirname(f'{W}/{n}'),exist_ok=True); open(f'{W}/{n}','w',newline='').write(t)
def files(): return {os.path.relpath(f'{d}/{n}',W):open(f'{d}/{n}',errors='replace').read() for d,_,F in os.walk(W) if '/.git' not in d for n in F}
def main(rounds=12):
    bad=0; os.makedirs(W); shutil.copytree(R+'/shell',D,dirs_exist_ok=True); old=pas.FILES; pas.L.pascal_files(D.encode())
    def check(what,a,b):
        nonlocal bad
        if a!=b: bad+=1; print('---',what,'\n ',str(a)[:500],'\n ',str(b)[:500])
    try:
        put('a.txt','one\n'); k2('git init','git config user.name "Ana B"','git config user.email ana@b.c','git config k2.zone -0330','git add .','git commit -m "Begin"')
        check('log',g('log','--format=%an|%ae|%s|%ad|%cd','--date=iso'),'Ana B|ana@b.c|Begin|2027-01-01 12:34:56 -0330|2027-01-01 12:34:56 -0330'); check('clean',g('status','--porcelain'),'')
        check('config',[g('config','user.name'),g('config','k2.zone'),g('symbolic-ref','HEAD')],['Ana B','-0330','refs/heads/main']); rnd=random.Random(5); big=''.join(chr(rnd.randrange(32,127)) if rnd.random()<.98 else '\n' for _ in range(60000)); put('big',big); k2('git add big','git commit -m big'); check('big',g('show','HEAD:big'),big.strip('\n')); os.remove(W+'/big'); k2('git restore big'); check('big back',open(W+'/big').read(),big); g('rm','-q','big'); g('-c','user.name=R','-c','user.email=r@g','commit','-qm','gone'); names=['a.txt','main.pas','src/deep/x.pas','src/y.pas','src.pas','src-2/z','README']; n=1
        for r in range(rounds):                                 # somebody works in the folder, one of the two commits, and the other looks
            for _ in range(rnd.randrange(1,5)):
                f=rnd.choice(names); L=open(f'{W}/{f}').read().split('\n') if os.path.exists(f'{W}/{f}') else []
                if L and rnd.random()<.15: os.remove(f'{W}/{f}'); continue
                for _ in range(rnd.randrange(1,6)):
                    i=rnd.randrange(len(L)+1); L[i:i+rnd.randrange(3)]=[rnd.choice(['begin','end;','','  x := x + 1;',f'line {rnd.randrange(30)}'])+rnd.choice(['','','!']) for _ in range(rnd.randrange(4))]
                if rnd.random()<.3: L=[f'number {k}' for k in range(rnd.randrange(300))]
                put(f,'\n'.join(L))
            before=files()
            d=k2('git diff','git status')[0]                     # what it shows must lead from the old files to the new ones
            if d:
                open(D+'/d','w').write(d+'\n'); t=tempfile.mkdtemp(); subprocess.run(['git','-C',W,'checkout-index','-a','--prefix='+t+'/'],check=True); p=subprocess.run(['git','apply','--unidiff-zero','--whitespace=nowarn',D+'/d'],cwd=t,capture_output=True,text=True)
                now={os.path.relpath(f'{a}/{x}',t):open(f'{a}/{x}').read() for a,_,F in os.walk(t) for x in F}; known=set(g('ls-files').split('\n')); check(f'diff {r}',(p.stderr,{k:v for k,v in before.items() if k in known}),('',now)); shutil.rmtree(t)
            if not files(): put('a.txt','again\n')
            if r%2: g('add','-A'); g('-c','user.name=Real','-c','user.email=r@g','commit','-q','--allow-empty','-m',f'real {r}')
            else:
                o=k2('git add .','git status',f'git commit -m "k2 {r}"')
                if g('status','--porcelain')!='': check(f'left {r}',g('status','--porcelain'),'')
            check(f'fsck {r}',subprocess.run(['git','-C',W,'fsck','--strict'],capture_output=True,text=True).returncode,0)
            o=k2('git status','git log --oneline','git ls-files'); check(f'status {r}',o[0].split('\n')[-1],'Nothing was changed.'); check(f'log {r}',o[1],g('log','--format=%h %s','--abbrev=7')); check(f'ls-files {r}',o[2],g('ls-files'))
        was=files(); head=g('rev-parse','HEAD')
        k2('git switch -c work/new'); put('only/here.txt','x\n'*50); os.remove(W+'/'+sorted(was)[0]); k2('git add .','git commit -m "On the branch"'); there=files()
        check('branches',k2('git branch')[0],'  main\n* work/new'); k2('git switch main'); check('back on main',files(),was); check('clean',g('status','--porcelain'),''); k2('git switch work/new'); check('there again',files(),there)
        k2('git switch main','git switch HEAD~2'); check('two before',(g('rev-parse','HEAD'),g('status','--porcelain')),(g('rev-parse','main~2'),'')); k2('git switch main'); check('main',(files(),g('rev-parse','HEAD')),(was,head))
        f=sorted(was)[0]; put(f,'spoilt'); o=k2('git switch work/new',f'git restore {f}','git show HEAD:'+f); check('refuses','something was changed' in o[0],True); check('restore',files(),was); check('show',o[2].strip('\n'),was[f].strip('\n'))
        g('gc','-q'); o=k2('git log')[0]; check('a pack is told about','Packs are not read yet' in o,True)
        check('wrong ones',[x.split('\n')[-1] for x in k2('git switch nowhere','git frobnicate','git add nothing','git commit -m "x"')],['git: nobody knows nowhere','git: git frobnicate is not known here: git help','git: nothing is not there','git: there is no object '+head[:10]+'.  (Packs are not read yet: git unpack-objects on the other computer)'])
    finally: shutil.rmtree(D); pas.L.pascal_files(old.encode() if isinstance(old,str) else old)
    n=ctypes.c_int.in_dll(pas.L,'spoilt').value; bad+=n>0
    if n: print('the kernel was asked',n,'times to open what is not there')
    print(f'Git beside the real one: {rounds} rounds, {bad} wrong'); return bad>0
if __name__=='__main__': sys.exit(main(*map(int,sys.argv[1:])))
