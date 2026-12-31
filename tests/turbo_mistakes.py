"""The programs of programs/, each with one word spoilt: the same mistake, in the same line, as the real Turbo Pascal?
python tests/turbo_mistakes.py [HOW MANY] [SEED] [HOW MANY TO SHOW OF EACH KIND]"""
import random,re,glob,sys,collections,os
TOK=re.compile(r"\{[^}]*\}|'(?:[^'\n]|'')*'|[A-Za-z_]\w*|\d+\.\d+(?:[eE][-+]?\d+)?|\d+|:=|<=|>=|<>|\.\.|\s+|.",re.S)
NEW=[';',',','(',')','[',']','begin','end','5','1.5',"'x'","'abc'",'if','then','else','do','of','to','var','x','=',':=',':','.','..','+','-','*','/','div','not','integer','real','nil','^','case','type','procedure','true']
def spoil(rnd,s):
    t=TOK.findall(s); ix=[i for i,x in enumerate(t) if not x.isspace() and x[0]!='{']; i=rnd.choice(ix); j=rnd.choice(ix); k=rnd.randrange(5)
    if k==0: t[i]=''
    elif k==1: t[i]+=' '+t[i]
    elif k==2: t[i],t[j]=t[j],t[i]
    elif k==3: t[i]=t[j]
    else: t[i]=rnd.choice(NEW)
    return ''.join(t)
def main(n=500,seed=1,show=1):
    from both import real,pas,R
    NEW_={'menu','numbers','open_arrays','shortcut','use_units','counter','log','pointers','scanner','comforts','own_names','find','wrong_break','wrong_exit','wrong_quotes','range_inc'}      # not Turbo Pascal's
    P=[(os.path.basename(p)[:-4],open(p).read(),open(p[:-4]+'.in').read() if os.path.exists(p[:-4]+'.in') else '') for p in sorted(glob.glob(R+'/programs/*.pas')) if 'graphmode' not in open(p).read() and os.path.basename(p)[:-4] not in NEW_]
    same=0; kinds=collections.defaultdict(list); rnd=random.Random(seed)
    for q in range(n):
        name,s,keys=rnd.choice(P); m=spoil(rnd,s); a=real(m,keys,120_000_000); b=pas.ask(m,keys,True,60_000_000)
        if a==b: same+=1
        else: kinds[(a.strip() if a[:5]=='Error' else 'runs').split(',')[0],(b.strip() if b[:5]=='Error' else 'runs').split(',')[0]].append((name,[l for l,k in zip(m.split('\n'),s.split('\n')) if l!=k][:1],a[-50:],b[-50:]))
    if show:
        for k,v in sorted(kinds.items(),key=lambda x:-len(x[1])): print(k,len(v),*v[:show],sep='\n   ')
    print(f'spoilt programs: {same} of {n} the same'); return same<.95*n
if __name__=='__main__': sys.exit(main(*map(int,sys.argv[1:])))
