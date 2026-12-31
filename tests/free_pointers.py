"""Programs by chance that do little but move values between variables, records behind pointers, arrays and parameters, beside Free Pascal: is something taken for known
that has changed?  (src/compiler/gen.c, "What need not be loaded again")   python tests/free_pointers.py FROM TO"""
import os,random,re,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import pas
def program(seed):                      # (our lines end after 255 letters)
    r=random.Random(seed); R=r.choice           # (rec's z is there because Free Pascal copies a small const record)
    def ptr(L): return R(['p','q','l1','l2','zp','vp'] if L else ['p','q','r'])
    def pv(L): return R([ptr(L)]*4+[ptr(L)+'^.n','w^','t[%s]'%idx(L),ptr(L)+'^.n^.n'])
    def idx(L): return R(['1','2','3','ix','ix']+(['lx'] if L else []))
    def num(L,read=False): return R(['i','j','k','ix']+(['m','v','o','y','lx']+(['oa[%s and 1]'%idx(L),'va[%s and 1]'%idx(L),'high(oa)','length(cs)','ord(cs[1])','cr.a','cr.c'] if read else ['va[%s and 1]'%idx(L)]) if L else [])+[pv(L)+'^.a',pv(L)+'^.b',pv(L)+'^.c','a[%s]'%idx(L),'b[%s]'%idx(L),'c','ip^'])
    def value(L,d=0):
        x=r.random()
        if x<.45 or d>1: return num(L,True)
        if x<.6: return str(R([0,1,2,3,255,256,300,-1,-7,1000]))
        return '(%s %s %s)'%(value(L,d+1),R(['+','+','-','-','and','or','xor']),value(L,d+1)) if x<.92 else '(%s * %d)'%(value(L,d+1),R([2,2,3]))
    def whole(L): v=value(L,1); return 'integer'+v if v[0]=='(' else v      # (Free Pascal would work it out with 32 bits)
    def cond(L,d=0):
        x=r.random()
        if x<.4 or d>2: return '(%s %s %s)'%(whole(L),R(['=','<>','<','>','<=','>=']),whole(L))
        if x<.55: return '(%s %s %s)'%(pv(L),R(['=','<>']),R([ptr(L),'nil']))
        if x<.62: return 'f'
        if x<.7: return 'not (%s)'%cond(L,d+1)
        return '(%s %s %s)'%(cond(L,d+1),R(['and','or']),cond(L,d+1))
    def st(L,d=0):
        x=r.random()
        if x<.22: return '%s := %s'%(num(L),value(L))
        if x<.38: return '%s := %s'%(pv(L),pv(L))
        if x<.46: return '%s := %s %s 1'%((n:=num(L)),n,R('+-'))
        if x<.52: return '%s := @%s'%(('w',R(['p','q','r']+(['l1','l2'] if L else []))) if r.random()<.5 else ('ip',R(['i','j','p^.a','q^.b']+(['m','v'] if L else []))))
        if x<.56: return 'f := '+cond(L)
        if x<.62: return R(['inc','dec'])+'(%s)'%num(L)
        if d>2: return 'ix := %d'%r.randint(1,3)
        if x<.78: return 'if %s then begin %s end'%(cond(L),body(L,d+1))+(' else begin %s end'%body(L,d+1) if r.random()<.5 else '')
        if x<.84: return 'for %s := %s do begin %s end'%('hg'[not L]+str(d),R(['1 to 3','2 downto 1','0 to 0','3 to 2','-1 to 1','%s to 2'%idx(L)]),body(L,d+1))
        if x<.9: return 'case %s and 7 of 0: %s; 1, 3: %s; 4..6: %s else %s end'%(value(L),st(L,3),st(L,3),st(L,3),st(L,3))
        if x<.95 and not L: return 'go(%s, %s, %s, %s)'%(R(['i','j','p^.a','a[ix]']),pv(L),R(['p','q','r','t[ix]']),'%s and 255, %s, %s, %s, %s'%(value(L),R(['a','aa']),R(['a','aa']),R(['s8',"'x'","s8 + 'yz'",'copy(s8, 1, 2)','chr(65 + ix and 7)']),pv(L)+'^'))
        return 'ix := %d'%r.randint(1,3)+(('; lx := %d'%r.randint(1,3)) if L else '')
    def body(L,d): return '; '.join(st(L,d) for _ in range(r.randint(1,4)))
    def steps(L,n): return ''.join('  %s;\n%s\n'%(st(L),' look;' if r.random()<.6 else '') for _ in range(n))
    return '''type {I}word8 = string[8]; link = ^rec; rec = record a, b: integer; c: byte; n: link; z: array [1..24] of byte end; plink = ^link; pint = ^integer;
var i, j, k, g0, g1, g2: integer; ix, c: byte; f: boolean;\n  p, q, r, e1, e2: link; w: plink; ip: pint; t: array [byte] of link; a: array [byte] of integer; aa: array [5..7] of integer; s8: word8; b: array [byte] of byte;
procedure look; begin writeln(i, ' ', j, ' ', k, ' ', ix, ' ', c, ' ', ord(f), ' ', e1^.a, ' ', e1^.b, ' ', e1^.c, ' ', e2^.a, ' ', e2^.b, ' ', e2^.c,\n  ' ', ord(p=e1), ord(q=e1), ord(r=e1), ord(e1^.n=e1),\n  ord(e2^.n=e1), ord(t[1]=e1), ord(t[2]=e1), ord(t[3]=e1), ' ', a[1], ' ', a[2], ' ', a[3], ' ', b[1], ' ', b[2], ' ', b[3]) end;
procedure go(var v: integer; zp: link; var vp: link; y: byte; const oa: array of integer; var va: array of integer; const cs: word8; const cr: rec);
var l1, l2: link; m, o, h0, h1, h2: integer; lx: byte;
begin
  l1 := e1; l2 := e2; m := 1; o := 2; lx := 2; h0 := 0; h1 := 0; h2 := 0;
%s  w := @p; ip := @i; writeln(m, ' ', o, ' ', v, ' ', y, ' ', ord(l1=e1), ord(l2=e1), ord(zp=e1))
end;
begin
  s8 := 'hello'; aa[5] := 50; aa[6] := 60; aa[7] := 70;
  new(e1); new(e2); p := e1; q := e2; r := e1; w := @p; ip := @i; i := 1; j := 2; k := 3; ix := 1;\n  c := 9; f := true; g0 := 0; g1 := 0; g2 := 0;
  for g0 := 1 to 3 do begin a[g0] := g0; b[g0] := g0 + 4 end; for g0 := 0 to 255 do t[g0] := e2;
  e1^.a := 1; e1^.b := 2; e1^.c := 3; e1^.n := e2; e2^.a := 4; e2^.b := 5; e2^.c := 6; e2^.n := e1;
%s  go(j, p, q, 7, aa, a, s8, e2^); look; writeln(aa[5], ' ', aa[6], ' ', aa[7])
end.
'''%(steps(True,r.randint(4,14)),steps(False,r.randint(4,16)))
def one(seed):
    s='\n'.join(l if len(l)<250 else re.sub(r'(; |then |do | and | or )',r'\1\n',l) for l in program(seed).split('\n')); d=tempfile.mkdtemp(); p=d+'/a.pas'; b='+-'[seed&1]
    open(p,'w').write('{$R-}{$Q-}{$T-}{$H-}{$B%s}\n'%b+s.replace('{I}','integer = smallint; '))
    r=subprocess.run(['fpc','-Mdelphi','-Sc','-v0e','-o'+d+'/a',p],capture_output=True,text=True)
    if r.returncode: return seed,s,'FPC: '+r.stdout[-300:]
    try: x=subprocess.run([d+'/a'],capture_output=True,timeout=5)
    except subprocess.TimeoutExpired: return seed,s,'never'
    return seed,s,x.stdout.decode('latin1') if not x.returncode else 'stopped'
def main(a,b):
    bad=skip=0
    with ThreadPoolExecutor(8) as ex: got=list(ex.map(one,range(a,b)))
    for seed,s,want in got:
        if want[:3]=='FPC' and skip<3: print(want)
        if want[:3]=='FPC' or want in('never','stopped'): skip+=1; continue
        for opt in ('{$R-}','{$R-}' if seed%3 else ''):
            have=pas.ask('{$B%s}'%'+-'[seed&1]+opt+s.replace('{I}',''),'',True,400_000_000)
            if have.split()!=want.split(): bad+=1; open(f'/tmp/ptr{bad}.pas','w').write(s); print('---',seed,opt,next(((i,x,y) for i,(x,y) in enumerate(zip(want.split('\n'),have.split('\n'))) if x.split()!=y.split()),(want[-200:],have[-200:]))) if bad<9 else 0; break
    print(b-a,'programs with pointers beside Free Pascal:',bad,'different,',skip,'left out'); return bad>0
if __name__=='__main__': sys.exit(main(int(sys.argv[1]),int(sys.argv[2])))
