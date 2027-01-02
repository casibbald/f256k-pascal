"""The scripts in pascalos/examples, and the samples in SHELL.md, on PascalOS, beside the sh of this computer:   python tests/test_examples.py"""
import os,re,shutil,subprocess,sys,tempfile
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path[:0]=[R+'/tools',R+'/tests']
import test_shell_os as T,test_writing
E=R+'/pascalos/examples'
SAME=['sh hello.sh; echo $?; sh hello.sh Ana "Ben and Eva"','sh count.sh 3; sh count.sh | wc -l','sh table.sh; sh table.sh 12 | tail -n 1','sh notes.sh; sh notes.sh add milk and bread; sh notes.sh add "call  Ana"; sh notes.sh add Milk again; sh notes.sh; sh notes.sh find milk; sh notes.sh find tea; sh notes.sh count; sh notes.sh what; echo $?',
 'sh backup.sh; sh backup.sh data; sh backup.sh data; ls backup-1 backup-2 | cat; cat backup-2/one.txt','sh words.sh; sh words.sh text.txt','sh tree.sh data; cd data; sh ../tree.sh','{ echo x; echo 1; echo q; echo no; } | sh menu.sh | cat; echo | sh menu.sh | wc -l','sh together.sh 2> /dev/null',
 '. ./tools.sh; larger 3 8; larger 8 3; if echo y | yes_or_no "Shall I?"; then echo yes; fi; { echo x; echo n; } | yes_or_no "And now?" || echo no']
OURS=[('seq 1 20 | sh guess.sh | tail -n 1',r'.*Yes!  You needed \d+\.\n'),('echo 0 | sh guess.sh',r'I think of a number from 1 to 20\.\nWhich one is it\?  It is larger\.\nWhich one is it\?  It was \d+\.\n'),('seq 1 5 | sh quiz.sh',r'(\d\.  How much is \d x \d\?  (Right!|No, it is \d+\.)\n){5}\n(All five\.  Very good!|\d of 5 were right\.)\n'),
 ('sh clean.sh gone.log',''),('for i in 1 2 3; do random 1; done; [ $(random 6) -le 6 ] && echo ok','1\n1\n1\nok\n')]
def page():
    """the samples of SHELL.md: [(what is typed, what has to come)]"""
    out=[]
    for b in re.findall(r'```console\n(.*?)```',open(R+'/pascalos/SHELL.md').read(),re.S):
        l=b.rstrip('\n').split('\n'); out.append(('\n'.join(x[2:] for x in l if x[:2]=='$ '),''.join(x+'\n' for x in l if x[:2]!='$ ')))
    assert len(out)>5; return out
def main():
    if 'K2EMU' not in os.environ or not test_writing.UNTIL: print('No emulator (K2EMU) with --until: the examples not tried.'); return 0
    import make_os; T.build(); d=tempfile.mkdtemp(); bad=0; pgz=d+'/s.pgz'; make_os.main(['-d','TOLD',pgz,R+'/pascalos/programs/shells.pas'])
    more={'text.txt':'the cat and the dog\nand  the bird\n\na cat\n','data/one.txt':'1\n','data/two.txt':'2\n','data/in it/three.txt':'3\n','data/in it/deep/four.txt':'4\n'}
    scripts={f:open(f'{E}/{f}').read() for f in os.listdir(E) if f.endswith('.sh')}; PAGE=page(); ours=OURS+[(c,re.escape(w)) for c,w in PAGE]; cases=SAME+[c for c,_ in ours]
    try:
        want=[]; files={'/k':None}; go='cd /k\n'
        for i,c in enumerate(cases):
            u=f'{d}/u{i}'; k=f'/k/{i}'; files[k]=None
            for f,t in{**scripts,**more}.items():
                os.makedirs(os.path.dirname(f'{u}/{f}'),exist_ok=True); open(f'{u}/{f}','w').write(t); files[f'{k}/{f}']=t.encode(); p=os.path.dirname(f)
                while p: files.setdefault(f'{k}/{p}',None); p=os.path.dirname(p)
            if i<len(SAME): want.append(subprocess.run(['sh','-c',c],cwd=u,capture_output=True,text=True,env={**os.environ,'LC_ALL':'C'}).stdout)
            files[k+'/.go']=c.encode()+b'\n'; go+=f'echo "=== {i}"; cd {k}; (. ./.go)\n'
        files={p:files[p] for p in sorted(files)}; files['/go']=(go+'echo "=== end"\n').encode(); T.image(d+'/c.img',files)
        for core in('--core2x','--core1x'):
            o=subprocess.run([os.environ['K2EMU'],pgz,core,'--font',os.environ['K2FONT'],'--sd',d+'/c.img','--frames','60000','--ram-frames',f'{56*8192}:{65536}','--until','\n=== end\n'],capture_output=True).stdout
            t=o[-65536:].split(b'\0')[0].decode('latin1'); parts=dict((int(n),x) for n,x in re.findall(r'=== (\d+)\n(.*?)(?==== )',t,re.S))
            for i,c in enumerate(cases):
                h=parts.get(i); ok=h==want[i] if i<len(SAME) else h is not None and re.fullmatch(ours[i-len(SAME)][1],h,re.S)
                if not ok: bad+=1; print('---',core,c,'\n  ',repr(h)[:700],'\n  ',repr(want[i] if i<len(SAME) else ours[i-len(SAME)][1])[:700])
    finally: shutil.rmtree(d)
    print(f'The examples: {len(scripts)} scripts, {len(cases)-len(PAGE)} times tried, and {len(PAGE)} samples of SHELL.md, on both cores: {bad} wrong'); return bad>0
if __name__=='__main__': sys.exit(main())
