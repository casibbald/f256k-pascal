"""PascalOS on a whole K2 in an emulator, each step as far as it goes, on both cores:   python tests/test_os.py      (needs what machines/f256k2/tests/k2.sh needs)"""
import os,re,subprocess,sys
sys.path.insert(1,os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","tools")); import machine
from test_card import screen
def numbers(name,at):
    """the lines of the screen: [(name, [numbers])], and the first 78 letters of each"""
    s=[l for l in screen(at,[f'RUN=/p/{name}.pgz']) if l.strip()]; return [(l.split('  ')[0].strip(),[int(x) for x in re.findall(r'\d{5}',l)]) for l in s],s
def typed(name,mode):
    """a file started without the card and the old kernel, with the keys of machines/f256k2/tests/typing.keys;  MAME's K2 has the grid of the mechanical keyboard"""
    o=subprocess.run([os.environ['K2EMU'],f'build/os/{name}.pgz',*mode.split(),'--font',os.environ['K2FONT'],'--keys','machines/f256k2/tests/typing.keys','--frames','760','--png','build/shots/typing.png','--text'],capture_output=True,text=True,cwd=os.path.dirname(os.path.abspath(__file__))+'/..').stdout
    return [l.strip() for l in o.split('\n')[1:] if l.strip()]
def main():
    if 'K2EMU' not in os.environ: print('No emulator (K2EMU): not tried.'); return 0
    bad=0; told=[]
    def ok(what,x,*a):
        nonlocal bad
        if not x: bad+=1; print('---',what,*a)
    for core in('--core1x','--core2x'):
        os.environ['K2CORE']=core; c=core[2:]
        (a,_),(b,_)=[numbers('step0',f) for f in(900,1100)]; a,b=[[n for _,n in x if n] for x in(a,b)]; ok(c+' step 0: an interrupt for each picture, and something beside it',len(a)==len(b)==2 and b[0][0]-a[0][0]==200 and b[1]!=a[1],a,b)
        s=' '.join(numbers('taken',1000)[1]); ok(c+' takeover','and here it ends' in s and 'never' not in s,s)
        (a,_),(b,t)=[numbers('step1',f) for f in(1000,1200)]; a,b=[[n for _,n in x if n] for x in(a,b)]       # watch, polite, greedy, sums, sums in the upper memory
        ok(c+' step 1: five programs by the clock',len(a)==len(b)==5 and 185<b[0][0]-a[0][0]<215 and all(y[0]>x[0] for x,y in zip(a,b)) and a[3][1]==a[4][1]==b[3][1]==b[4][1]==0 and abs(b[3][0]-b[4][0])<5 and ': yes' in ' '.join(t),'\n'.join(t))
        a,t=numbers('agreed',1000); a=[n for _,n in a if n]; ok(c+' step 1: by agreement',len(a)==3 and min(a[1][0],a[2][0])>1000 and abs(a[1][0]-a[2][0])<2,t)
        a,t=numbers('stuck',1000); a=[n for _,n in a if n]; ok(c+' step 1: by agreement, and one does not',len(a)==3 and a[1][0]<2 and a[2][0]>1000,t)
        b,t=numbers('spoil',1800); b=[n for _,n in b if n]; ok(c+' step 1: what the clock spoils is noticed',sum(n[1] for n in b if len(n)>1)>0,t)
        s=numbers('step2',2600)[1]; s=[l.rstrip() for l in s]; ok(c+' step 2: programs start others and end',sum(l.endswith('right') for l in s)==9 and not any('WRONG' in l for l in s) and s[-1].strip()=='done','\n'.join(s))
        s=numbers('talk',1700)[1]; ok(c+' step 2: pipes, signals, select',sum('right' in l for l in s)==11 and not any('WRONG' in l for l in s) and s[-1].strip().endswith('by the kernel itself'),'\n'.join(s))
        t=[n[0] for _,n in numbers('calls',1000)[0] if n]; x=[v/251.75 for v in[numbers('turns',1000)[0][0][1][0]]+t[:2]]; told.append(f'{c}: a change {x[0]:.1f} us, a quick call {x[1]:.1f} us, one inside the kernel {x[2]:.1f} us')
        if c=='core2x': ok('the goals: a change 50 us, a call 20 us',x[0]<=50 and x[1]<=20.5,x)
    for name,mode in(('typing','--core1x'),('typing','--core2x'),('typing','--compat mame'),('grid','--compat mame')):
        s=typed(name,mode); x=' | '.join(s); ok(f'keys: {name} {mode}',re.search(r'endless +\d+ +it was ended by signal +00002 \|.*caught +00003 +it was ended by signal +00009 \|.*\| hiK@ \| <16><6><14><2>x{8,12}bc$',x),x)
    print('PascalOS:',bad,'wrong;','; '.join(told)); return bad>0
if __name__=='__main__': sys.exit(main())
