"""Do all of programs/ still do in the real Turbo Pascal what their .out files say?   python tools/check.py TURBO_FOLDER [--write]"""
import glob,os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from turbo import ask
here=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','programs'); bad=0; all_=sorted(glob.glob(here+'/*.pas'))
for p in all_:
    got=ask(sys.argv[1],open(p).read()); o=p[:-4]+'.out'
    if '--write' in sys.argv: open(o,'w').write(got)
    elif got!=open(o).read(): bad+=1; print(os.path.basename(p),'now says',repr(got))
print(len(all_),'programs,',bad,'different'); sys.exit(bad>0)
