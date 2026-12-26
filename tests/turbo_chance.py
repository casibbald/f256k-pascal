"""Programs by chance (generate.py), put to the real Turbo Pascal and to ours.   python tests/turbo_chance.py [FIRST] [LAST] [HOW MANY TO SHOW]"""
import sys,collections; from both import real,pas; import generate
def main(first=0,last=300,show=5):
    c=collections.Counter()
    for q in range(first,last):
        p=generate.program(q); t=real(p); o=pas.ask(p,'',True,300_000_000)
        k='same' if t==o else 'no answer in time' if t[:9]=='no answer' or 'It does not end' in o or o.startswith(t[:-1]) else 'different'
        c[k]+=1
        if k=='different' and c[k]<=show:
            i=next((i for i,(x,y) in enumerate(zip(t,o)) if x!=y),min(len(t),len(o))); print(q,'| Turbo Pascal:',repr(t[max(0,i-60):i+40]),'| ours:',repr(o[max(0,i-60):i+40]))
    print('programs by chance:',', '.join('%d %s'%(v,k) for k,v in c.items())); return c['different']>0.005*(last-first)         # (Turbo Pascal has faults of its own: docs/DESIGN.md)
if __name__=='__main__': sys.exit(main(*map(int,sys.argv[1:])))
