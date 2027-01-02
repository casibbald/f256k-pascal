"""The large heap and its texts (src/run/65c02/heap.s), against Python: on a K2 with 2 MB, and on one with 512 KB.   python tests/test_heap.py [ROUNDS]"""
import os,random,re,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from rt import Run,R
import machine
VARS=0x3FF7; N=24                              # the variables lie across the border of two blocks
def main(rounds,large):
    r=Run(); m=r.m; m.mem[0xD6A7]=0x91 if large else 0x11; rnd=random.Random(5+large); bad=0; now=0; most={}; at=r.at
    r.put(VARS,bytes(2*N)); v=[b'']*N; share=[None]*N
    lets=lambda n: bytes(rnd.choice(b'abAB c') for _ in range(n)) if rnd.random()<.8 else b'a'*n
    size=lambda: rnd.choice([0,1,2,7,23,24,25,31,32,33,56,57,100,120,121,248,249,254,255,256,257,300,rnd.randrange(3000)] if large or rnd.random()<.9 else [500,1500])
    def big(name,ax=0,**zp): m.y=at[name]; x=r.call('BIG',ax&65535,**{k:w&65535 for k,w in zp.items()}); most[name]=max(most.get(name,0),r.cycles); return x
    def var(i): return VARS+2*i
    def h(i): return int.from_bytes(r.get(var(i),2),'little')
    def flat(a,n): return bytes(m.far[a:a+n])
    def text(p):
        if not p: return b''
        a=p*32; n=int.from_bytes(flat(a+4,2),'little'); return flat(a+8,n)
    def make(s):                                   # a new piece
        if len(s)<256: r.put(0x7000,bytes([len(s)])+s); return big('H_STR',0x7000)
        p=big('H_STR',(r.put(0x7000,b'\xff'+s[:255]),0x7000)[1])
        for i in range(255,len(s),255): t=s[i:i+255]; r.put(0x7000,bytes([len(t)])+t); q=big('H_STR',0x7000); p=big('H_CAT',p,R=q,L=3)
        return p
    def check(what,got,want,*a):
        nonlocal bad
        if got!=want: bad+=1; bad<9 and print(what,a,now,'got',str(got)[:90],'wanted',str(want)[:90])
    def whole():                                   # every piece is in the heap once, free or not, and those that are not are the variables'
        used={}; big('H_AVAIL'); there=int.from_bytes(bytes(m.mem[0x30:0x34]),'little')
        for i in range(N): 
            if h(i): used[h(i)]=used.get(h(i),0)+1
        spans=[]
        for p,c in used.items(): a=p*32; k=m.far[a]; check('how many have it',int.from_bytes(flat(a+2,2),'little'),c,p); spans.append((a,1<<k))
        f=58*8192+10; top=19 if large else 16; free=0
        for k in range(5,20):
            p=int.from_bytes(bytes(m.far[f+2*k:f+2*k+2]),'little'); before=0
            while p: a=p*32; check('a free one',(m.far[a],int.from_bytes(flat(a+6,2),'little')),(k|128,before),p,k); spans.append((a,1<<k)); free+=1<<k; before=p; p=int.from_bytes(flat(a+4,2),'little'); assert len(spans)<9999
        spans.sort(); all_=[(0x80000,0x200000)] if large else [(0x30000,0x40000)]; x=all_[0][0]
        for a,n in spans: check('the next piece',a,x); x=a+n
        check('the end',x,all_[0][1]); check('H_AVAIL',there,free)
        if not used: check('all together again',sorted(set(n for a,n in spans)),[1<<top])
    for n in range(rounds):
        now=n
        i,j,k=(rnd.randrange(N) for _ in range(3)); what=rnd.randrange(15); s=v[i]; p=rnd.choice([0,1,2,len(s),len(s)+1,-3,rnd.randrange(len(s)+1)]); c=rnd.choice([0,1,5,-1,len(s),32767,rnd.randrange(len(s)+1)])
        if what<4: t=lets(size()); big('H_SET',make(t),R=var(i)); v[i]=t
        elif what==4: big('H_SET',big('H_DUP',h(j)),R=var(i)); v[i]=v[j]
        elif what==5 and len(v[j]+v[k])<4000: big('H_SET',big('H_CAT',h(j),R=h(k),L=0),R=var(i)); v[i]=v[j]+v[k]
        elif what==6: 
            t=lets(size()%300); own=make(t); own2=rnd.random()<.5; x=big('H_CAT',own,R=make(v[k]) if own2 else h(k),L=3 if own2 else 1); big('H_SET',x,R=var(i)); v[i]=t+v[k]
        elif what==7:
            a,b=v[j],v[k]; b=a[:rnd.randrange(len(a)+1)]+b[:3] if rnd.random()<.5 else b; q=make(b); w=big('H_CMP',h(j),R=q,L=2); check('H_CMP',w,255 if a<b else a>b,a,b)
        elif what==8:
            b=v[j]; x=b[rnd.randrange(len(b)+1):][:rnd.choice([1,2,5,31,32,33,60,400])] if rnd.random()<.8 else lets(3); q=make(x); check('H_POS',big('H_POS',q,R=h(j),L=0),b.find(x)+1 if x else 0,x,b); big('H_DROP',q)
        elif what==9: q=big('H_COPY',c,R=big('H_DUP',h(i)),L=p); w=s[max(p,1)-1:][:max(c,0)]; check('H_COPY',text(q),w,p,c,len(s)); big('H_DROP',q)
        elif what==10: 
            big('H_DEL',c,R=var(i),L=p)
            if p>0 and c>0: v[i]=s[:p-1]+s[p-1+c:]
        elif what==11 and len(s)<4000: big('H_INS',p,R=var(i),L=big('H_DUP',h(j))); q=min(max(p,1),len(s)+1)-1; v[i]=s[:q]+v[j]+s[q:]
        elif what==14 and len(s)<4000: t=lets(rnd.choice([0,1,20,255])); check('H_APP',big('H_APP',make(t),R=var(i))&255,len(t)==255); v[i]=s+t
        elif what==12:
            if 1<=p<=len(s): check('H_CHAR',big('H_CHAR',p,R=h(i)),s[p-1],p); big('H_SETC',p,R=var(i),L=64+n%50); v[i]=s[:p-1]+bytes([64+n%50])+s[p:]
            else: check('H_CHAR',big('H_CHAR',p,R=h(i)),-0x90,p); m.mem[9]=11
        else:
            if c>=0 and c<5000: big('H_SLEN',c,R=var(i)); w=text(h(i)); check('H_SLEN',(len(w),w[:len(s)]),(c,s[:c])); v[i]=w
        check('H_LEN',big('H_LEN',h(i),L=0),len(v[i])); check(what,text(h(i)),v[i],i)
        if rnd.random()<.1: 
            r.word(0x10,0x5F80); q=big('H_WFIRST',h(i)) if 0 else h(i); got=b''; big('H_WFIRST',q,L=0)
            while True:
                a=big('H_WNEXT'); n_=r.get(a,1)[0]; got+=r.get(a+1,n_)
                if not big('H_WMORE')&255: break
            check('H_WNEXT',got,v[i])
        if n%25==0: whole(); check('the block tables',list(m.mem[8:14]),[0,11,12,13,14,15])
        if sum(map(len,v))>(400000 if large else 9000) or n%400==399:
            for x in range(N): big('H_SET',0,R=var(x)); v[x]=b''
            whole()
    print(f'the large heap, {"1.5 MB" if large else "64 KB"}: {rounds} rounds, {bad} wrong; at most cycles: '+', '.join(f'{k[2:]} {c}' for k,c in most.items())); return bad>0
def names():
    """heap.s may use nothing that lies in another block: that is not there while it runs"""
    lab=lambda f:set(re.findall(r'^([A-Za-z_]\w*):',open(machine.run_file(f)).read(),re.M)); code='\n'.join(l.split(';')[0] for l in open(machine.run_file('heap')).read().split('\n'))
    wrong=set(re.findall(r'(?<![\w@])([A-Za-z_]\w+)',code))&set().union(*map(lab,'real far farfiles consts gfx long'.split()))-lab('heap')-{'stored','touched'}      # (those two it brings in sight itself)
    if wrong: print('heap.s uses',wrong)
    return bool(wrong)
if __name__=='__main__': names() and sys.exit(1); n=int((sys.argv+['600'])[1]); a=main(n,1); b=main(n,0); sys.exit(a or b)
