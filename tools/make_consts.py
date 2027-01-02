"""Works out the constants of the run-time's reals, src/run/65c02/consts.s:   python tools/make_consts.py   (needs mpmath; the result is in the repository)

The powers of ten are those that Turbo Pascal 3 uses.  A few of its large ones are one off in the last bit; found from what it writes."""
import os,mpmath as mp
mp.mp.prec=300
def enc(v,cut=False):
    v=mp.mpf(v); s=128 if v<0 else 0; v=abs(v)
    if v==0: return [0]*6
    e=int(mp.floor(mp.log(v,2)))+1; m=int(mp.floor(v*mp.mpf(2)**(40-e)+(0 if cut else mp.mpf(1)/2)))
    if m==1<<40: m>>=1; e+=1
    b=list(m.to_bytes(5,'little')); b[4]=b[4]&127|s; return [e+128]+b
def cheb(f,lo,hi,n):                    # a polynomial of degree n near the best one, highest power first
    k=n+1; xs=[(lo+hi)/2+(hi-lo)/2*mp.cos(mp.pi*(2*i+1)/(2*k)) for i in range(k)]
    A=mp.matrix(k,k); b=mp.matrix(k,1)
    for i,x in enumerate(xs):
        b[i]=f(x)
        for j in range(k): A[i,j]=x**(n-j)
    return list(mp.lu_solve(A,b))
off={23:-1,24:1,28:1,29:1,33:-1,34:-1,35:-1,38:-1}
out=['; made by tools/make_consts.py: the powers of ten from 0 to 38, then the constants','tens:']
def put(b,c=''): out.append('        .byte '+','.join('$%02X'%x for x in b)+(' '*4+'; '+c if c else ''))
for n in range(39):
    b=enc(mp.mpf(10)**n,True); m=int.from_bytes(bytes(b[1:5])+bytes([b[5]|128]),'little')+off.get(n,0); q=list(m.to_bytes(5,'little')); q[4]&=127; put([b[0]]+q,'1E%d'%n)
idx=39; names=[]
def con(n,v,cut=False):
    global idx
    names.append('c_%s = %d'%(n,idx)); put(enc(v,cut),n); idx+=1
def table(n,co):
    global idx
    names.append('c_%s = %d'%(n,idx)); names.append('c_%sn = %d'%(n,len(co)-1))
    for c in co: put(enc(c),n); idx+=1
def split(v,bits):                      # a first part with few bits, so that n times it is exact, and the rest
    e=int(mp.floor(mp.log(v,2)))+1; a=mp.floor(v*mp.mpf(2)**(bits-e))*mp.mpf(2)**(e-bits); return a,v-a
con('one',1); con('m1',-1); con('half',.5); con('ten',10); con('log2e',1/mp.log(2)); con('2pi',2/mp.pi); con('r3',mp.sqrt(3)); con('pi6',mp.pi/6); con('pi2',mp.pi/2); con('pi',mp.pi)
a,b=split(mp.log(2),30); con('ln2a',a); con('ln2b',b); a,b=split(mp.pi/2,26); con('pi2a',a); con('pi2b',b)
L=mp.log(2)/2*mp.mpf('1.001'); table('exp',cheb(mp.exp,-L,L,9))
z=((mp.sqrt(2)-1)/(mp.sqrt(2)+1)*mp.mpf('1.01'))**2; table('ln',cheb(lambda w:2*mp.atanh(mp.sqrt(w))/mp.sqrt(w) if w else mp.mpf(2),mp.mpf(0),z,6))
q=(mp.pi/4*mp.mpf('1.001'))**2; table('sin',cheb(lambda w:mp.sin(mp.sqrt(w))/mp.sqrt(w),mp.mpf(0),q,6)); table('cos',cheb(lambda w:mp.cos(mp.sqrt(w)),mp.mpf(0),q,6))
t=mp.mpf('0.2685')**2; table('atn',cheb(lambda w:mp.atan(mp.sqrt(w))/mp.sqrt(w),mp.mpf(0),t,7))
p=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','src','run','65c02','consts.s'); open(p,'w').write('\n'.join(out[:1]+names+out[1:])+'\nfar_end:\n'); print(idx,'constants')
