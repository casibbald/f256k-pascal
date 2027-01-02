"""The run-time's whole numbers of four bytes and those with a fixed point (src/run/65c02/long.s), against Python.   python tests/test_long.py [ROUNDS]"""
import os,random,struct,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from rt import Run
M=1<<32
def main(n=300):
    r=Run(); rnd=random.Random(3); bad=0; most={}
    def s32(v): v%=M; return v-M if v>=M//2 else v
    def s16(v): v%=65536; return v-65536 if v>=32768 else v
    def put(v): r.m.mem[0x30:0x34]=list((v%M).to_bytes(4,'little'))
    def lh(): return int.from_bytes(bytes(r.m.mem[0x30:0x34]),'little')
    def pick(): return rnd.choice([0,1,2,3,10,255,256,32767,32768,65535,65536,M//2-1,M//2,M-1,M-2,M-10,rnd.randrange(M),rnd.randrange(M),rnd.randrange(70000),M-rnd.randrange(70000),rnd.randrange(1<<24),1<<rnd.randrange(32)])
    def y(name): r.m.y=r.at[name]
    def check(what,got,want,*a):
        nonlocal bad
        most[what]=max(most.get(what,0),r.cycles)
        if got!=want: bad+=1; bad<12 and print(what,a,'got',got,'wanted',want)
    def two(name,a,b,x=0): r.push(0x10,(a%M).to_bytes(4,'little')) if 0 else r.push((a%M).to_bytes(4,'little')); put(b); y(name); return r.call('LBIN',x<<8)
    div=lambda a,b:(abs(a)//abs(b))*(1 if (a<0)==(b<0) else -1)
    for i in range(n):
        a,b=pick(),pick(); sa,sb=s32(a),s32(b)
        for name,w in (('L_ADD',a+b),('L_SUB',a-b),('L_MUL',a*b),('L_AND',a&b),('L_OR',a|b),('L_XOR',a^b)): two(name,a,b); check(name,lh(),w%M,a,b)
        if b: 
            for name,w in (('L_DIV',div(sa,sb)),('L_MOD',sa-sb*div(sa,sb)),('L_UDIV',a//b),('L_UMOD',a%b)): two(name,a,b); check(name,lh(),w%M,a,b)
        k=rnd.randrange(36); two('L_SHL',a,k); check('L_SHL',lh(),(a<<k)%M if k<32 else 0,a,k); two('L_SHR',a,k); check('L_SHR',lh(),a>>k if k<32 else 0,a,k)
        c=lambda p,q:255 if p<q else p>q
        check('L_CMP',two('L_CMP',a,b)&255,c(sa,sb),a,b); check('L_UCMP',two('L_CMP',a,b,1)&255,c(a,b),a,b); check('L_CMP',two('L_CMP',a,a)&255,0,a)
        for name,w in (('L_NEG',-a),('L_NOT',~a),('L_ABS',abs(sa)),('L_INC',a+1),('L_DEC',a-1)): put(a); y(name); r.call('FAR'); check(name,lh(),w%M,a)
        # fixed point
        qa,qb=s32(a)>>rnd.randrange(12),s32(b)>>rnd.randrange(16)
        if abs(qa*qb)>>12<M//2: two('L_QMUL',qa,qb); check('L_QMUL',lh(),((abs(qa*qb)>>12)*(-1 if (qa<0)!=(qb<0) else 1))%M,qa,qb)
        if qb and (abs(qa)<<12)//abs(qb)<M//2: two('L_QDIV',qa,qb); check('L_QDIV',lh(),div(qa<<12,qb)%M,qa,qb)
        w16=rnd.choice([0,1,-1,256,-256,100,32767,-32768,rnd.randrange(-32768,32768),rnd.randrange(-700,700)]); v16=rnd.choice([1,-1,256,-256,128,640,-32768,rnd.randrange(-32768,32768) or 5,rnd.randrange(1,900)])
        two('L_QADD',w16,qb,1); check('L_QADD',lh(),((w16<<12)+qb)%M,w16,qb); two('L_QSUB',w16,qb,2); check('L_QSUB',lh(),((w16<<4)-qb)%M,w16,qb)
        check('L_QCMP',two('L_QCMP',w16,qb,2)&255,c(w16<<4,qb),w16,qb)
        check('QMUL',r.call('QMUL',w16&65535,R=v16&65535) if 0 else (r.word(0x28,v16&65535),r.call('QMUL',w16&65535))[1],(w16*v16>>8)%65536,w16,v16)
        r.word(0x28,v16&65535); check('QDIV',r.call('QDIV',w16&65535),div(w16<<8,v16)%65536,w16,v16)
        y('L_Q8TOQ'); r.call('FAR',w16&65535); check('L_Q8TOQ',lh(),(w16<<4)%M,w16)
        put(qa); y('L_QTOQ8'); check('L_QTOQ8',r.call('FAR'),(qa>>4)%65536,qa); put(w16); y('L_ITOQ'); r.call('FAR'); check('L_ITOQ',lh(),(w16<<12)%M,w16)
        sg=-1 if qa<0 else 1; put(qa); y('L_QTRUNC'); r.call('FAR'); check('L_QTRUNC',lh(),sg*(abs(qa)>>12)%M,qa); put(qa); y('L_QROUND'); r.call('FAR'); check('L_QROUND',lh(),sg*((abs(qa)+2048)>>12)%M,qa)
        # reals and back
        put(a); y('L_2F'); r.call('FAR'); y('L_F2L'); r.call('FAR'); check('L_2F',lh(),a,a); put(a); y('L_U2F'); r.call('FAR'); y('L_F2L'); r.call('FAR'); check('L_U2F',lh(),a,a)
        put(qa); y('L_Q2F'); r.call('FAR'); y('L_F2Q'); r.call('FAR'); check('L_Q2F',lh(),qa%M,qa)
        y('L_Q82F'); r.call('FAR',w16&65535); y('L_F2Q8'); check('L_Q82F',r.call('FAR'),w16&65535,w16)
        # written and read
        for x,v in ((0,sa),(1,a)):
            r.push(a.to_bytes(4,'little')); r.word(0x28,rnd.choice([0,0,5,14])); wide=r.m.mem[0x28]; y('L_WLONG' if not x else 'L_WULONG'); r.call('LBIN'); check('L_WLONG',r.out.decode(),str(v).rjust(wide),v)
        t=rnd.choice([str(sa),str(a),'$%X'%a,'$%x'%a,'-','',str(a)+'x','4294967296','-12 ','99999999999']); r.put(r.at['STRBUF'],bytes([len(t)])+t.encode()); y('L_PARSE'); g=r.call('FAR')&255
        try: w=int(t[1:],16) if t[:1]=='$' else int(t) if t not in('','-') else 0
        except ValueError: w=None
        if t[-1:]==' ' or w is not None and w>=M: w=None
        check('L_PARSE',(g==0,lh() if g==0 else 0),(w is not None,w%M if w is not None else 0),t)
        for d in(3,4):
            q=rnd.choice([qa,qb,w16<<4,rnd.randrange(-9000,9000)]); q=0 if abs(q)>M//2-9000 else q; r.push((q%M).to_bytes(4,'little')); r.word(0x28,0); y('L_WQ'); r.call('LBIN',d<<8); n_=(abs(q)%4096*10**d+2048)>>12; w=abs(q)//4096+n_//10**d; f=('%0*d'%(d,n_%10**d)).rstrip('0') or '0'; check('L_WQ',r.out.decode(),('-' if q<0 else '')+f'{w}.{f}',q,d)
        d=rnd.randrange(7); d4=min(d,4); r.push((q%M).to_bytes(4,'little')); r.word(0x28,12); y('L_WQ'); r.call('LBIN',d+128<<8); n_=(abs(q)%4096*10**d4+2048)>>12; w=abs(q)//4096+n_//10**d4; check('L_WQ',r.out.decode(),(('-' if q<0 else '')+str(w)+(('.%0*d'%(d4,n_%10**d4)+'0'*(d-d4)) if d else '')).rjust(12),q,d,'exact')
        v=r.word(0x28,a&65535); r.call('WUINTW',0); check('WUINT',r.out.decode(),str(a&65535),a); r.word(0x28,a&65535); r.call('WINTW',7); check('WINT',r.out.decode(),str(s16(a)).rjust(7),a)
    r.push(bytes(4)); put(0); y('L_DIV'); check('by zero',r.call('LBIN'),-2)
    print('whole numbers of four bytes, and fixed point:',n,'rounds,',bad,'wrong;',', '.join(f'{k[2:] if k[:2]=="L_" else k} {v}' for k,v in most.items())); return bad>0
if __name__=='__main__': sys.exit(main(*map(int,sys.argv[1:])))
