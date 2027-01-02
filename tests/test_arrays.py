"""Arrays that can grow, in the large heap (src/run/65c02/heap.s), against Python: of numbers, of records with texts in them, of arrays.   python tests/test_arrays.py [ROUNDS]"""
import os,random,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from rt import Run
VARS=0x3FF7; N=10; D=0x6F00; NEAR=0x6E00; TABLE=0x6D00
class Piece:                                    # what several variables may have
    def __init__(s,v): s.v=v
def main(rounds,large):
    r=Run(); m=r.m; m.mem[0xD6A7]=0x91 if large else 0x11; rnd=random.Random(9+large); at=r.at; bad=0; now=0; most={}
    r.put(VARS,bytes(2*N*3)); free=None
    # kind 0: three bytes, no texts;  1: twelve bytes: a word, then texts at 2, 4 and 8;  2: arrays of kind 1
    size=[3,12,2]; r.put(TABLE,bytes([2, 2,0,2,0,2,0, 8,0,1,0,2,0])); r.put(TABLE+32,bytes([1, 0,0,1,0,2,0])); table=[0,TABLE,TABLE+32]
    v=[[None]*N for _ in range(3)]
    def big(name,ax=0,**zp):
        m.y=at[name]; x=r.call('BIG',ax&65535,**{k:w&65535 for k,w in zp.items()}); most[name]=max(most.get(name,0),r.cycles)
        if x<0: m.mem[9]=11
        return x
    def var(k,i): return VARS+2*N*k+2*i
    def h(k,i): return int.from_bytes(r.get(var(k,i),2),'little')
    word=lambda b: int.from_bytes(b,'little')
    flat=lambda a,n: bytes(m.far[a:a+n])
    def check(what,got,want):
        nonlocal bad
        if got!=want: bad+=1; bad<9 and print(now,what,'got',str(got)[:150],'wanted',str(want)[:150])
    def text(p): return b'' if not p else flat(p*32+8,word(flat(p*32+4,2)))
    def value(k,p):
        if not p: return []
        a=p*32; check('header',(m.far[a+1],word(flat(a+4,2)),word(flat(a+8,2))),(1,8+size[k]*word(flat(a+6,2)),size[k]))
        return [one(k,flat(a+16+i*size[k],size[k])) for i in range(word(flat(a+6,2)))]
    def one(k,b): return b if k==0 else (b[:2],text(word(b[2:4])),text(word(b[4:6])),text(word(b[8:10]))) if k==1 else value(1,word(b))
    def model(k,x): return [] if x is None else [y if k<2 else model(1,y) for y in x.v]
    new=lambda k: bytes(3) if k==0 else (bytes(2),b'',b'',b'') if k==1 else None
    def make(s): r.put(0x7000,bytes([len(s)])+s); return big('H_STR',0x7000)
    def put(k,i,n):                             # something else becomes the thing n
        x=v[k][i]; check('H_IDX',big('H_IDX',n,R=h(k,i),L=size[k],T=D)>=0,True)
        if k==0: b=rnd.randbytes(3); r.put(NEAR,b); big('H_PUT',NEAR,R=D,L=3,T=0); x.v[n]=b
        elif k==1:
            what=rnd.randrange(4); old=x.v[n]
            if what==0: w=rnd.randrange(65536); big('H_VPUT',w,R=D,L=2,T=0); x.v[n]=(w.to_bytes(2,'little'),)+old[1:]; check('H_VAL',big('H_VAL',0,R=D,L=2,T=0),w); check('H_AT',big('H_AT',n,R=h(k,i),L=2) if size[k]==2 else w,w)
            else: s=rnd.randbytes(rnd.randrange(40)); j=(2,4,8)[what-1]; big('H_XSET',make(s),R=D,L=2,T=j); x.v[n]=old[:what]+(s,)+old[what+1:]
        else: j=rnd.randrange(N); big('H_XSET',big('H_DUP',h(1,j)),R=D,L=2,T=0); x.v[n]=v[1][j]
    def live():
        seen={}
        def go(k,x):
            if x is None: return
            if id(x) in seen: return
            seen[id(x)]=x
            if k==2: [go(1,y) for y in x.v]
        for k in range(3): [go(k,x) for x in v[k]]
    big('H_AVAIL'); free=word(bytes(m.mem[0x30:0x34]))
    for now in range(rounds):
        k=rnd.randrange(3); i,j=rnd.randrange(N),rnd.randrange(N); x=v[k][i]; q=rnd.random(); n=len(x.v) if x else 0
        if q<.35:
            c=rnd.choice([0,1,2,3,n+1,n+1,max(0,n-1),rnd.randrange(30),rnd.randrange(300 if large and k<2 else 40)]); big('H_ASET',c,R=var(k,i),L=size[k],T=table[k]); v[k][i]=Piece(((x.v if x else [])+[new(k) for _ in range(c)])[:c]) if c else None
            if c and x and h(k,i): pass
        elif q<.5: big('H_SET',big('H_DUP',h(k,j)),R=var(k,i)); v[k][i]=v[k][j]
        elif q<.8 and n: [put(k,i,rnd.randrange(n)) for _ in range(3)]
        elif q<.85: a,c=rnd.randrange(-2,n+3),rnd.randrange(-1,n+3); big('H_SET',big('H_SLICE',c,R=big('H_DUP',h(k,i)),L=a),R=var(k,j)); w=(x.v if x else [])[max(a,0):][:max(c,0)]; v[k][j]=Piece(list(w)) if w else None
        elif q<.9 and n and k<2:                # out and in again
            p=rnd.randrange(n); big('H_IDX',p,R=h(k,i),L=size[k],T=D); big('H_TAKE',NEAR,R=D,L=size[k],T=0); check('H_TAKE',one(k,r.get(NEAR,size[k])),x.v[p]); check('nothing left',value(k,h(k,i))[p],new(k)); big('H_PUT',NEAR,R=D,L=size[k],T=0)
        elif q<.93: check('no such thing',big('H_IDX',rnd.choice([n,n+1,-1,30000]),R=h(k,i),L=size[k],T=D),-0x90)
        elif q<.965:                            # two together
            f=rnd.randrange(4); y=v[k][j]; g=lambda t,m_: big('H_DUP',h(k,t)) if f&m_ else h(k,t); aa=g(i,1); bb=g(j,2); p=big('H_JOIN',aa,R=bb,L=f); check('H_JOIN',value(k,p),model(k,Piece((x.v if x else [])+(y.v if y else [])))); big('H_DROP',p)
        elif q<.98: a,c=rnd.randrange(-1,n+2),rnd.randrange(-1,n+3); big('H_DELA',c,R=var(k,i),L=a); w=x.v[:a]+x.v[a+c:] if x and 0<=a<n and c>0 else x and x.v; v[k][i]=(x if w==(x and x.v) and (not w or len(w)==n) else Piece(w)) if w else None
        elif q<.99: a=rnd.randrange(-1,n+2); y=v[k][j]; big('H_INSA',a,R=var(k,i),T=big('H_DUP',h(k,j))); a=min(max(a,0),n); w=(x.v if x else [])[:a]+(y.v if y else [])+(x.v if x else [])[a:]; v[k][i]=(x if x and not y else Piece(w)) if w else None
        elif q<.998 and n and k==1: big('H_IDX',n-1,R=h(k,i),L=12,T=D); big('H_STEP',6,R=D,T=D+4); check('H_STEP',text(big('H_VAL',0,R=D+4,L=2,T=2)),x.v[n-1][3])
        for a,b in((k,i),(k,j)): check('the array',value(a,h(a,b)),model(a,v[a][b])); check('H_ALEN',big('H_ALEN',h(a,b),L=0),len(v[a][b].v) if v[a][b] else 0)
        if now%300==299:
            for a in range(3):
                for b in range(N): big('H_SET',0,R=var(a,b)); v[a][b]=None
            big('H_AVAIL'); check('all is free again',word(bytes(m.mem[0x30:0x34])),free)
    print(f'arrays that grow, {"1.5 MB" if large else "64 KB"}: {rounds} rounds, {bad} wrong; at most cycles: '+', '.join(f'{k[2:]} {c}' for k,c in most.items())); return bad>0
if __name__=='__main__': n=int((sys.argv+['3000'])[1]); a=main(n,1); b=main(n,0); sys.exit(a or b)
