"""Do all of programs/ give what Turbo Pascal 3 gives (the .out files)?   python tests/test_programs.py [NAMES]"""
import glob,os,sys
from pas import ask,run,R
def main(names):
    bad=0; all_=sorted(glob.glob(R+'/programs/*.pas')) if not names else [f'{R}/programs/{n}.pas' for n in names]
    for p in all_:
        if not os.path.exists(p[:-4]+'.out'):          # (a game that needs the K2 itself)
            r=run(open(p).read(),'',1000)[1]; bad+=r.error>0; r.error and print(os.path.basename(p)+': error',r.error,'line',r.line); continue
        k=p[:-4]+'.in'; keys=open(k).read() if os.path.exists(k) else ''; want=open(p[:-4]+'.out').read(); got=ask(open(p).read(),keys)
        if got!=want: bad+=1; print(os.path.basename(p)+':\n   wanted',repr(want[:300]),'\n   got   ',repr(got[:300]))
    print(len(all_),'programs,',bad,'wrong'); return bad>0
if __name__=='__main__': sys.exit(main(sys.argv[1:]))
