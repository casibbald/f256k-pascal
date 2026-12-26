"""Makes programs by chance, valid ones, which print what they have worked out.   python tests/generate.py SEED"""
import random,sys
class Gen:
    def __init__(s,seed): s.r=random.Random(seed); s.out=[]; s.depth=0; s.procs=[]; s.n=0; s.q=0         # q: inside a string expression, where a function that uses strings confuses Turbo Pascal
    def p(s,x): return s.r.random()<x
    def c(s,*a): return s.r.choice(a)
    GLOBAL=dict(i=['i1','i2','i3','i4'],b=['b1','b2'],c=['c1','c2'],f=['f1','f2'],r=['r1','r2','r3'],s=['s1','s2'],u=['u1'],e=['e1','e2'],z=['z1','z2'],y=['y1'])
    def var(s,t):
        v=list(s.scope.get(t,[]))+(['a1[%s]'%s.idx(),'a1[%d]'%s.r.randrange(1,9),'m1[%s,%s]'%(s.idx(3),s.idx(3)),'w1.x','w1.y','q1[%s].x'%s.idx(3)] if t=='i' else ['g1[%s]'%s.idx()] if t=='b' else ['w1.n'] if t=='s' else ['h1[%s]'%s.idx(3),'w1.t'] if t=='r' else ['k1[c1]'] if t=='b' else [])
        return s.r.choice(v)
    def idx(s,m=7):
        s.n+=1; x=s.r.choice(s.scope['i']+s.scope['b']) if s.n>1 or s.p(.8) else s.i(2); s.n-=1; return f'({x} and {m})+1' if m==7 else f'({x} and 1)+1' if s.p(.5) else str(s.r.randrange(1,4))
    def i(s,d=0):
        d+=1
        if d>4 or s.p(.3): return s.r.choice([str(s.c(0,1,2,3,5,7,10,100,255,256,1000,32767,s.r.randrange(32768))),s.var('i'),s.var('i'),s.var('b')]) if s.p(.9) else '$%X'%s.r.randrange(65536)
        k=s.r.randrange(26)
        if k<9: return '(%s %s %s)'%(s.i(d),s.c('+','-','*','+','-'),s.i(d))
        if k==9: return '(%s div (%s or 1))'%(s.i(d),s.i(d))
        if k==10: return '((%s and 32767) mod ((%s and %d) or 1))'%(s.i(d),s.i(d),s.c(15,255,32767))       # (below zero its mod is not to be trusted)
        if k==11: return '(%s %s %s)'%(s.i(d),s.c('and','or','xor'),s.i(d))
        if k==12: return '(%s %s %d)'%(s.i(d),s.c('shl','shr'),s.r.randrange(0,17))
        if k==13: return '%s(%s)'%(s.c('abs','sqr','hi','lo','swap','succ','pred'),s.i(d))
        if k==14: return 'ord(%s)'%s.c(s.ch(d),s.f(d),s.var('e'))
        if k==15: return 'length(%s)'%s.s(d)
        if k==16: return 'pos(%s,%s)'%(s.c("'l'","'ab'",'c1','c2+copy(%s,2,2)'%s.s(d)),s.s(d))   # (never '': then Turbo Pascal looks at what lies there by chance)
        if k==17: return '(-(%s))'%s.i(d) if s.p(.6) else '(not (%s))'%s.i(d)
        if k==18: return '%s(%s/1000)'%(s.c('trunc','round'),s.i(d))
        if k in(19,20): 
            f=[p for p in s.procs if p[2]=='i']
            if f and not s.q: return s.callx(s.r.choice(f),d)
        return ' '.join([s.i(d),s.c('+','-'),s.i(d)]) if d==1 else s.i(d)
    def f(s,d=0):
        d+=1
        if d>4 or s.p(.15): return s.c('true','false',s.var('f'))
        k=s.r.randrange(12)
        if k<4: return '(%s %s %s)'%(s.i(d),s.c('=','<>','<','>','<=','>='),s.i(d))
        if k==4: return '(%s %s %s)'%(s.x(d),s.c('=','<>','<','>','<=','>='),s.c(s.x(d),s.i(d)))
        if k==5: return '(%s %s %s)'%(s.s(d),s.c('=','<>','<','>','<=','>='),s.s(d))
        if k==6: return '(%s %s %s)'%(s.ch(d),s.c('=','<>','<','>','<=','>='),s.ch(d))
        if k==7: return '(%s %s %s)'%(s.f(d),s.c('and','or','xor'),s.f(d))
        if k==8: return 'not (%s)'%s.f(d) if s.p(.5) else 'odd(%s)'%s.i(d)
        if k==9: return '(%s in %s)'%(s.ch(d),s.z(d))
        if k==10: return '(%s %s %s)'%(s.z(d),s.c('=','<>','<=','>='),s.z(d))
        return '(%s %s %s)'%(s.var('e'),s.c('=','<','>='),s.c('red','green','blue',s.var('e')))
    def ch(s,d=0):
        d+=1; k=s.r.randrange(6)
        if d>4 or k<2: return s.c("'a'","'Z'","'0'","' '",s.var('c'),s.var('c'))
        if k==2: return 'chr((%s and 63)+33)'%s.i(d)
        if k==3: return 'upcase(%s)'%s.ch(d)
        if k==4: return '%s(%s)'%(s.c('succ','pred'),s.c("'b'","'k'",'c1'))
        return s.var('c')
    def s(s,d=0):
        s.q+=1; t=s.string(d); s.q-=1; return t
    def string(s,d):
        d+=1; k=s.r.randrange(9)
        if d>4 or k<2: return s.c("'abc'","'x'","''","'Hello'","'aa'",s.var('s'),s.var('s'))
        if k<4: return '(%s+%s)'%(s.s(d),s.c(s.s(d),s.ch(d)))
        if k==4: return 'copy(%s,%d,%d)'%(s.s(d),s.r.randrange(1,6),s.r.randrange(0,6))
        if k==5: return 'concat(%s,%s)'%(s.s(d),s.s(d))
        if k==6: 
            f=[p for p in s.procs if p[2]=='s']
            if f and s.q==1 and d==1: return s.callx(s.r.choice(f),d)
        return s.var('s')
    def x(s,d=0):
        d+=1; k=s.r.randrange(11)
        if d>4 or k<2: return s.c('0.5','3.0','1.25E2','0.001','12345.678','2.5',s.var('r'),s.var('r'))
        if k<5: return '(%s %s %s)'%(s.x(d),s.c('+','-','*'),s.c(s.x(d),s.i(d)))
        if k==5: return '(%s/%s)'%(s.c(s.x(d),s.i(d)),s.c('3','7.5','1.1'))
        if k==6: return '%s(%s)'%(s.c('int','frac','abs'),s.x(d))
        if k==7: return 'sqrt(abs(%s))'%s.x(d)
        if k==8: return '(-(%s))'%s.x(d)
        return s.var('r')
    def z(s,d=0):
        d+=1; k=s.r.randrange(5)
        if d>3 or k<2: return s.c("['a'..'f']","[]","['x','Z','0'..'5']",'z1','z2')
        if k==2: return '[%s,%s]'%(s.ch(d),s.ch(d))
        return '(%s%s%s)'%(s.z(d),s.c('+','-','*'),s.z(d))
    def arg(s,q,d):
        v,t=q; return s.varx(t) if v else dict(i=s.i,b=s.i,c=s.ch,f=s.f,r=s.x,s=s.s,e=lambda d:s.c('red','blue','e1'))[t](d)
    def varx(s,t): return s.r.choice(dict(i=['i1','i2','a1[3]','w1.x','m1[2,1]'],b=['b1','g1[2]'],c=['c1','c2'],f=['f1','f2'],r=['r1','r2','h1[2]'],s=['s1','s2'],e=['e1','e2'])[t])
    def callx(s,p,d): return p[0]+('('+','.join(s.arg(q,d+1) for q in p[1])+')' if p[1] else '')
    def assign(s):
        t=s.r.choice('iiiiiibbccffrrsssez' if s.p(.95) else 'yv')
        if t=='y': return 'a2 := a1' if s.p(.5) else 'w2 := w1'
        if t=='v': return 'a1 := a2' if s.p(.5) else 'w1 := w2'
        return '%s := %s'%(s.var(t) if t!='z' else s.c('z1','z2'),dict(i=s.i,b=s.i,c=s.ch,f=s.f,r=s.c(s.x,s.x,s.i),s=s.c(s.s,s.s,s.ch),e=lambda d=0:s.c('red','green','blue','e1','e2'),z=s.z)[t]())
    def show(s):
        t=s.r.choice('iiiifffccrrssb'); x=dict(i=s.i,b=lambda:s.var('b'),c=s.ch,f=s.f,r=s.x,s=s.s)[t]()
        if s.p(.3): x+=':%d'%s.r.randrange(1,15)
        if t=='r' and ':' in x[-3:] and s.p(.6): x+=':%d'%s.r.randrange(0,8)
        return x
    def st(s,ind):
        s.depth+=1; k=s.r.randrange(24); pad='  '*ind
        try:
            if s.depth>5 or k<9: return [pad+s.assign()]
            if k<12: return [pad+'writeln(%s)'%(", ' ', ".join(s.show() for _ in range(s.r.randrange(1,4))))]
            if k<14:
                o=[pad+'if %s then'%s.f()]+s.block(ind+1)
                if s.p(.5): o+=[pad+'else']+s.block(ind+1)
                return o
            if k<17 and s.free:
                v=s.free.pop(); t='integer'; lo=s.r.randrange(-3,5); a,b=str(lo),str(lo+s.r.randrange(-1,6)); w='to'
                if s.p(.3): a,b,w=b,a,'downto'
                if s.p(.2): b='(%s and 7)'%s.i(2) if w=='to' else b
                if s.p(.2): a='(%s and 7)'%s.i(2)
                o=[pad+f'for {v} := {a} {w} {b} do']+s.block(ind+1); s.free.append(v); return o
            if k==17 and s.free:
                v=s.free.pop(); o=[pad+f'{v} := {s.r.randrange(1,7)};']
                o+=[pad+f'while ({v} > 0) and {s.f()} do',pad+'begin',pad+f'  {v} := {v} - 1;']+s.block(ind+1)+[pad+'end'] if s.p(.5) else [pad+'repeat',pad+f'  {v} := {v} - 1;']+s.block(ind+1)+[pad+f'until ({v} <= 0) or {s.f()}']
                s.free.append(v); return o
            if k==18:
                o=[pad+'case %s of'%s.c('(%s and 7)'%s.i(2),s.var('b'))]+[x for l in('0','1,3','4..6') for x in [pad+'  '+l+':']+s.block(ind+2)+['  '*ind+'  ;']]
                if s.p(.6): o+=[pad+'else']+s.block(ind+1)
                return o+[pad+'end']
            if k==19:
                w=s.c('w1','q1[%s]'%s.idx(3)); return [pad+f'with {w} do x := x + {s.i(2)}' if w!='w1' else pad+f'with w1 do begin x := y + {s.i(2)}; y := x; t := {s.x(2)} end']
            if k==20: return [pad+s.c('delete(s1,%d,%d)'%(s.r.randrange(1,5),s.r.randrange(0,5)),'insert(%s,s1,%d)'%(s.s(2),s.r.randrange(1,6)),'str(%s:%d,s2)'%(s.i(1),s.r.randrange(1,9)),'str(%s:%d:%d,s2)'%(s.x(1),s.r.randrange(1,9),s.r.randrange(0,5)),'val(s1,i1,i2)','val(s2,r1,i3)')]
            f=[p for p in s.procs if not p[2]]
            if f: return [pad+s.callx(s.r.choice(f),1)]
            return [pad+s.assign()]
        finally: s.depth-=1
    def block(s,ind):
        n=s.r.randrange(1,4); pad='  '*(ind-1); b=[]
        for i in range(n):
            x=s.st(ind); b+=x[:-1]+[x[-1]+(';' if i<n-1 else '')]
        return [pad+'begin']+b+[pad+'end']
    def cut(s,l):                       # Turbo Pascal takes 127 letters a line
        o=[]
        while len(l)>110:
            k=max(l.rfind(' ',20,105),l.rfind(',',20,105)+1)
            q=l[:k].count("'")%2
            while q and k>21: k=max(l.rfind(' ',20,k-1),l.rfind(',',20,k-1)+1); q=l[:k].count("'")%2
            if k<=20: return None
            o.append(l[:k]); l='    '+l[k:]
        return o+[l]
    def proc(s,n):
        kind=s.c('','','i','s'); T=dict(i='integer',b='byte',c='char',f='boolean',r='real',s='str8',e='colour'); ps=[(s.p(.35),s.r.choice('iiibcfrse')) for _ in range(s.r.randrange(0,4))]
        name='%s%d'%('f' if kind else 'p',n)+'x'; h=('function ' if kind else 'procedure ')+name
        if ps: h+='('+'; '.join(('var ' if v else '')+f'v{i}: {T[t]}' for i,(v,t) in enumerate(ps))+')'
        if kind: h+=': '+T[kind]
        old=s.scope; s.scope={k:list(v) for k,v in old.items()}
        for i,(v,t) in enumerate(ps): s.scope[t]+=[f'v{i}']*2
        s.scope['i']+=['l1','l2']; s.scope['s']+=['l3']; free=s.free; s.free=['l4','l5']; loc=s.p(.3)
        o=[h+';','var','  l1, l2, l4, l5: integer;','  l3: str8;']+(['  l6: array[0..%d] of integer;'%s.c(3,150),'  l7: integer;'] if loc else [])
        if loc: s.scope['i']+=['l7','l6[1]','l6[l4 and 3]']
        o+=['begin','  l1 := %d; l2 := i1; l3 := %s; l4 := 0; l5 := 0;'%(s.r.randrange(100),s.c("'loc'",'s1'))]
        if loc: o+=['  for l7 := 0 to 3 do l6[l7] := l7 * l1;']
        o+=[';'.join([x]) for x in s.block(1)[1:-1]]
        if kind: o[-1]+=';'; o+=['  %s := %s'%(name,s.i(1) if kind=='i' else s.s(1))]
        s.scope=old; s.free=free; s.procs.append((name,ps,kind)); return o+['end;','']
    def program(s):
        s.scope={k:list(v) for k,v in s.GLOBAL.items()}; s.free=['n1','n2','n3']
        o=['{$A-}','program Chance;','type','  str8 = string[%d];'%s.c(8,20,40),'  colour = (red, green, blue);','  rec = record x, y: integer; n: str8; t: real end;','  row = array[1..8] of integer;','var',
           '  i1, i2, i3, i4, n1, n2, n3: integer;','  b1, b2: byte;','  c1, c2: char;','  f1, f2: boolean;','  r1, r2, r3: real;','  s1, s2: str8;','  u1: string[3];','  e1, e2: colour;','  z1, z2: set of char;',
           '  a1, a2: row;','  y1: row;','  g1: array[1..8] of byte;','  m1: array[1..3, 1..3] of integer;','  h1: array[1..3] of real;','  w1, w2: rec;','  q1: array[1..3] of rec;','']
        for n in range(s.r.randrange(0,4)): o+=s.proc(n)
        o+=['begin','  fillchar(i1, 14, 0); b1 := 7; b2 := 250; c1 := \'a\'; c2 := \'Q\'; f1 := true; f2 := false;','  r1 := 1.5; r2 := -20; r3 := 0.1; s1 := \'one\'; s2 := \'two2\'; u1 := \'\'; e1 := red; e2 := blue;','  z1 := []; z2 := [\'a\'..\'e\'];',
            '  for i1 := 1 to 8 do begin a1[i1] := i1 * 3; a2[i1] := -i1; y1[i1] := 0; g1[i1] := i1 end;','  for i1 := 1 to 3 do begin for i2 := 1 to 3 do m1[i1, i2] := i1 * i2; h1[i1] := i1 / 3;','    q1[i1].x := i1; q1[i1].y := 0; q1[i1].n := \'\'; q1[i1].t := 0 end;',
            '  w1.x := 5; w1.y := 6; w1.n := \'rec\'; w1.t := 2.5; w2 := w1;','  i1 := %d; i2 := %d; i3 := %d; i4 := %d;'%tuple(s.r.randrange(-300,3000) for _ in range(4)),'  n1 := 0; n2 := 0; n3 := 0;']
        for _ in range(s.r.randrange(4,10)): x=s.st(1); o+=x[:-1]+[x[-1]+';']
        o+=['  writeln(i1, \' \', i2, \' \', i3, \' \', i4, \' \', n1, \' \', n2, \' \', n3, \' \', b1, \' \', b2);','  writeln(c1, c2, f1, f2, r1, r2, r3, \'[\', s1, \']\', s2, \'[\', ord(e1), ord(e2));',
            '  for i1 := 1 to 8 do write(a1[i1], \' \', a2[i1], \' \', g1[i1], \' \');','  writeln(w1.x, \' \', w1.y, w1.n, w1.t, w2.x, \' \', w2.n);','  for i1 := 1 to 3 do writeln(h1[i1], m1[i1, 1], \' \', m1[i1, 3], \' \', q1[i1].x);',
            "  for c1 := '0' to 'z' do if c1 in z1 then write(c1);",'  writeln','end.']
        r=[]
        for l in o:
            q=s.cut(l)
            if q is None: return None
            r+=q
        return '\n'.join(r)+'\n'
def program(seed):
    k=0
    while True:
        p=Gen(seed*1000+k).program(); k+=1
        if p and len(p)<14000: return p
if __name__=='__main__': print(program(int(sys.argv[1])))
