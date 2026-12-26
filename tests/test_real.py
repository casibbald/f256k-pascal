"""The run-time's reals beside the model of Turbo Pascal's.   python tests/test_real.py [ROUNDS]"""
import random,sys,math
from rt import Run; import model as M; from fractions import Fraction as F
def main(n):
    r=Run(); rnd=random.Random(3); bad={}; cyc={}
    def rr(lo=1,hi=256): return bytes([rnd.randrange(lo,hi)])+(rnd.randbytes(5) if rnd.random()<.7 else bytes(4)+rnd.randbytes(1))
    def note(op,ok,*a):
        c=cyc.setdefault(op,[0,0]); c[0]+=r.cycles; c[1]+=1
        if not ok: bad[op]=bad.get(op,0)+1; bad[op]<4 and print(op,*a)
    def val(): r.call('FST',0x5000); return r.get(0x5000,6)
    def load(b): r.put(0x5100,b); r.call('FLD',0x5100)
    for i in range(n):
        for op,f in(('FADD',M.add),('FSUB',M.sub),('FMUL',M.mul),('FDIV',M.div)):
            a=rr(); b=rr() if op in('FMUL','FDIV') else rr(max(1,a[0]-42),min(256,a[0]+43))
            if rnd.random()<.02: a=bytes(6)
            if rnd.random()<.02: b=bytes(6) if op!='FDIV' else b
            load(b); r.push(a); e=r.call(op); c=r.cycles; g=val() if e>=0 else e; r.cycles=c; w=f(a,b); w=-1 if w is None else w; note(op,g==w,a.hex(),b.hex(),g if isinstance(g,int) else g.hex(),w if isinstance(w,int) else w.hex())
        a=rr(90,166); load(a); e=r.call('INT'); c=r.cycles; g=val(); r.cycles=c; v=M.dec(a); note('INT',g==M.enc(F(int(v))),a.hex(),g.hex())
        a=rr(90,146); load(a); e=r.call('TRUNC'); v=int(M.dec(a)); w=-0x92 if abs(v)>32767 else v&65535; note('TRUNC',e==w,a.hex(),e,w)
        a=rr(1,256); a=a[:5]+bytes([a[5]&127]); load(a); r.call('SQRT'); c=r.cycles; g=val(); r.cycles=c; v=M.dec(a); q=M.dec(g); u=q*(1+F(2,2**40)) ; e=g[0]; m=F(2)**(e-168); note('SQRT',q*q<=v<(q+m)**2,a.hex(),g.hex())
        a=rr(1,140); b=rr(1,140) if rnd.random()<.8 else a; load(b); r.push(a); e=r.call('FCMP')&255; w=0 if M.dec(a)==M.dec(b) else 1 if M.dec(a)>M.dec(b) else 255; note('FCMP',e==w,a.hex(),b.hex(),e,w)
        a=rr(1,256) if rnd.random()<.5 else rr(110,150); w=rnd.randrange(0,30); d=rnd.choice([-1,rnd.randrange(0,26)]); r.push(a); r.call('WREAL',d&65535,L=w); g=r.out.decode(); q=M.write(a,w,d); note('WREAL',g==q,a.hex(),w,d,g,q)
        v=rnd.randrange(-32768,32768); r.call('I2F',v&65535); note('I2F',M.dec(val())==v,v)
        k=rnd.randrange(1,15); t=''.join(rnd.choice('0123456789') for _ in range(k)); p=rnd.randrange(0,k+1); t=rnd.choice(['','-'])+t[:p]+('.' if rnd.random()<.7 else '')+t[p:]
        if rnd.random()<.4: t+=rnd.choice('eE')+rnd.choice(['','+','-'])+str(rnd.randrange(0,20))
        w=M.read(t); r.put(0x5200,bytes([len(t)])+t.encode()); r.put(0x5300,b'\1\1'); e=r.call('VALREAL',0x5300,R=0x5200,L=0x5310); note('VALREAL',e<0 or(r.get(0x5310,6)==w and r.get(0x5300,2)==b'\0\0'),t,w.hex(),r.get(0x5310,6).hex(),r.get(0x5300,2))
        import mpmath as mp
        mp.mp.prec=120
        for op,f,lo,hi,s in(('EXP',mp.exp,100,134,1),('LN',mp.log,1,256,0),('SIN',mp.sin,100,132,1),('COS',mp.cos,100,132,1),('ARCTAN',mp.atan,90,170,1)):
            a=rr(lo,hi); a=a if s else a[:5]+bytes([a[5]&127]); load(a); e=r.call(op); 
            if e<0: continue
            c=r.cycles; g=val(); r.cycles=c; v=M.dec(a); x=mp.mpf(v.numerator)/v.denominator; w=f(x); q=M.dec(g); q=mp.mpf(q.numerator)/q.denominator; u=float(abs((q-w)/w)*2**40) if w else 0
            z=worst.setdefault(op,[0,'',0]); z[2]+=u; lim=8 if op not in('SIN','COS') else 1e9
            if u>z[0]: z[0]=u; z[1]=a.hex()
            note(op,u<lim,a.hex(),g.hex(),float(q),float(w),u)
    print('reals:',n,'rounds; wrong:',bad or 'none'); print('  cycles:',', '.join('%s %d'%(k.lower(),c[0]//c[1]) for k,c in cyc.items())); print('  largest error in units of 2^-40, and the usual one:',', '.join('%s %.1f %.2f'%(k.lower(),v[0],v[2]/n) for k,v in worst.items())); return bool(bad)
worst={}
if __name__=='__main__': sys.exit(main(int(sys.argv[1]) if len(sys.argv)>1 else 400))
