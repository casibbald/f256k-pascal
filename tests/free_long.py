"""Programs by chance with whole numbers of four bytes, beside Free Pascal, and with fixed point, beside Python (Free Pascal has none).   python tests/free_long.py FROM TO"""
import os,random,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import pas
def program(seed):
    r=random.Random(seed); R=r.choice
    L=['a','b','c','m[ix]','m[2]','p^.l','p^.n^.l','big','neg','tab[ix]']; C=['d','e','cm[ix]','p^.c']; S=['i','j','ix','w','s','p^.s']
    def const(card): return R(['0','1','2','3','7','10','255','256','65535','65536','100000','2147483647']+([] if card else ['-1','-2','-32768','-32769','-100000','-2147483647'])+(['4294967295','2147483648','$FFFF0000'] if card else ['$12345']))
    # Free Pascal goes on with 64 bits, so each step is cut to 32 here
    def val(card,d=0):
        x=r.random(); cast='cardinal' if card else 'longint'
        if x<.4 or d>2: return R(C if card else L)
        if x<.5: return cast+'(%s)'%(R(['ix','w']) if card else R(S))
        if x<.6: return cast+'(%s)'%const(card)
        if x<.66 and not card: return R(['twice(%s)','longint(abs(%s))','longint(-%s)','longint(not %s)','longint(sqr(%s))'])%val(0,d+1)
        if x<.7: return cast+'(%s)'%R(C+L)
        o=R(['+','-','*','+','-','div','mod','and','or','xor','shl','shr'])
        if o in('div','mod'): return cast+'(%s %s %s)'%(val(card,d+1),o,cast+'(%s or 1)'%val(card,d+1))
        if o in('shl','shr'): return cast+'(%s %s %s)'%(val(1,d+1) if o=='shr' else val(card,d+1),o,R(['1','3','8','(ix and 15)','31']))
        if not card and o in '+-' and r.random()<.35: q=[val(0,d+1),R(['i','j','ix','1','1000','s'])]; r.shuffle(q); return 'longint(%s %s %s)'%(q[0],o,q[1])
        return cast+'(%s %s %s)'%(val(card,d+1),o,val(card,d+1))
    def cond(d=0):
        x=r.random()
        if x<.7 or d>1: k=r.random()<.3; return '(%s %s %s)'%(val(k,1),R(['=','<>','<','>','<=','>=']),val(k,1))
        return '(%s %s %s)'%(cond(d+1),R(['and','or']),cond(d+1))
    def lval(card): return R(['d','e','cm[ix]','p^.c'] if card else ['a','b','c','m[ix]','p^.l','p^.n^.l'])
    def st(d=0):
        x=r.random(); k=r.random()<.3
        if x<.4: return '%s := %s'%(lval(k),val(k))
        if x<.5: return '%s := longint(%s + ix)'%(R(['i','j','s','w','ix','p^.s']),val(0))
        if x<.56: return '%s(%s)'%(R(['inc','dec']),lval(k))
        if x<.62: return '%s(%s, %s)'%(R(['inc','dec']),lval(k),R(['ix','5','100000','ix']))
        if x<.66: return 'change(%s, %s)'%(lval(0),val(0))
        if x<.7: return 'str(%s, t); val(t, %s, i)'%(val(0),lval(0))
        if x<.74: return '%s := trunc(%s / 3)'%(lval(0),val(0))
        if x<.77: return 'write(%s:12, %s, \' \', %s/7:0:2, \' \')'%(val(k),val(k),'longint(%s div 16)'%val(0))
        if d>2: return 'p := p^.n'
        if x<.9: return 'if %s then begin %s; %s end else %s'%(cond(),st(d+1),st(d+1),st(d+1))
        v=['u1','u2','u3'][d]; lo=R([-3,0,65534,-65537,99999,2147483645-3]); return 'for %s := %s do begin %s; %s end'%(v,R(['%d to %d'%(lo,lo+R([-1,0,2,3])),'%d downto %d'%(lo+2,lo)]),st(d+1),st(d+1))
    return '''type %slink = ^rec; rec = record s: smallint; l: longint; c: cardinal; n: link end;
const big = 1234567; neg = -7654321; tab: array [byte] of longint = (1, -100000, 5%s);
var a, b, c, u1, u2, u3: longint; d, e: cardinal; i, j: integer; ix: byte; w: word; s: shortint; t: string[20]; p: link;
m: array [byte] of longint; cm: array [byte] of cardinal;
function twice(x: longint): longint; var y: longint; begin y := x; twice := longint(x + y) end;
procedure change(var x: longint; y: longint); begin x := longint(y - x); y := 0 end;
procedure look; begin writeln(a, ' ', b, ' ', c, ' ', d, ' ', e, ' ', i, ' ', j, ' ', ix, ' ', w, ' ', s, ' ', p^.l, ' ', p^.c, ' ', p^.n^.l, ' ', p^.s, ' ', m[ix], ' ', cm[ix]) end;
begin
  t := '0'; new(p); new(p^.n); p^.n^.n := p; p^.l := 77777; p^.c := 3000000000; p^.s := -300; p^.n^.l := -5; p^.n^.c := 9; p^.n^.s := 12;
  for ix := 0 to 254 do begin m[ix] := longint(ix) * 1000003; cm[ix] := cardinal(ix) * 16777259 end; m[255] := 1; cm[255] := 2; s := -7; w := 60000;
  a := %s; b := %s; c := -1; d := 4000000000; e := 5; i := -20000; j := 300; ix := 3;
%send.
'''%('integer = smallint; ' if 0 else '{I}',', 0'*253,r.randrange(-2**31,2**31),r.randrange(-99999,99999),''.join('  %s;%s\n'%(st(),' look;') for _ in range(r.randint(5,18))))
def one(seed):
    s='\n'.join(l if len(l)<250 else __import__('re').sub(r'(; |then |do | and | or |, 0, 0, 0)',r'\1\n',l) for l in program(seed).split('\n')); d=tempfile.mkdtemp(); p=d+'/a.pas'; open(p,'w').write('{$R-}{$Q-}{$H-}{$T-}{$B+}\n'+s.replace('{I}','integer = smallint; '))
    r=subprocess.run(['fpc','-Mdelphi','-Sc','-v0e','-o'+d+'/a',p],capture_output=True,text=True)
    if r.returncode: return seed,s,'FPC: '+r.stdout[-300:]
    try: x=subprocess.run([d+'/a'],capture_output=True,timeout=5)
    except subprocess.TimeoutExpired: return seed,s,'never'
    return seed,s,x.stdout.decode('latin1') if not x.returncode else 'stopped'
# ---- fixed point: a value is (kind, number), kind 8, 12, or 0 for whole ones
def wrap(v,b): v&=(1<<b)-1; return v-(1<<b) if v>>b-1 else v
def fixed(seed):
    r=random.Random(seed); R=r.choice; V={}; o=[]; want=[]
    def div(a,b): return (abs(a)//abs(b))*(1 if (a<0)==(b<0) else -1)
    def up(x): k,v=x; return v if k==12 else v<<4 if k==8 else v<<12
    def expr(d=0):
        if d>2 or r.random()<.4:
            if r.random()<.75: n=R(list(V)); return n,V[n]
            v=R(['2.5','0.25','1.0','3.75','-1.5']); return '(%s)'%v if v[0]=='-' else v,('lit',float(v))
        (a,x),(b,y)=expr(d+1),expr(d+1); op=R('+-*/' if 1 else '+-')
        if x[0]=='lit' and y[0]=='lit': return a,x
        if x[0]=='lit': x=(8 if y[0]==8 else 12,int(x[1]*(256 if y[0]==8 else 4096))) if y[0] else None
        elif y[0]=='lit': y=(8 if x[0]==8 else 12,int(y[1]*(256 if x[0]==8 else 4096))) if x[0] else None
        if not x or not y or x[0]==0 and y[0]==0: return R([(n,V[n]) for n in V if V[n][0]])
        if op=='/' and y[1]==0: op='+'
        if x[0]==8 and y[0]==8:
            p,q=x[1],y[1]; v=p+q if op=='+' else p-q if op=='-' else p*q>>8 if op=='*' else div(p<<8,q); z=8,wrap(v,16)
            if op=='/' and abs(p<<8)//abs(q)>65535: z=8,wrap(v,16)
        else:
            p,q=up(x),up(y); v=p+q if op=='+' else p-q if op=='-' else (abs(p*q)>>12)*(-1 if (p<0)!=(q<0) else 1) if op=='*' else div(p<<12,q); z=12,v
            if abs(v)>=2**31 or abs(p)>=2**31 or abs(q)>=2**31: return R([(n,V[n]) for n in V if V[n][0]])
        return '(%s %s %s)'%(a,op,b),z
    def show(k,v,d=None):
        q=v if k==12 else v<<4; d=d or (4 if k==12 else 3); n=(abs(q)%4096*10**d+2048)>>12; return ('-' if q<0 else '')+'%d.%s'%(abs(q)//4096+n//10**d,('%0*d'%(d,n%10**d)).rstrip('0') or '0')
    for n in 'qrs': V[n]=(8,r.randrange(-2000,2000))
    for n in 'xy': V[n]=(12,r.randrange(-90000,90000))
    for n in 'ij': V[n]=(0,r.randrange(-60,60))
    o=['  %s := %s;'%(n,v if k==0 else '%.4f'%(v/256) if k==8 else '%.6f'%(v/4096)) for n,(k,v) in V.items()]
    for _ in range(r.randint(4,12)):
        e,z=expr()
        if z[0]=='lit' or not z[0]: continue
        u=r.random()
        if u<.45: n=R('qrsxy'); k=V[n][0]; V[n]=(k,z[1] if k==z[0] else z[1]<<4 if k==12 else wrap(z[1]>>4,16)); o.append('  %s := %s; writeln(%s);'%(n,e,n)); want.append(show(*V[n]))
        elif u<.6: o.append('  writeln(%s);'%e); want.append(show(*z))
        elif u<.7: o.append('  writeln(round(%s), \' \', trunc(%s));'%(e,e)); a=abs(up(z)); g=-1 if up(z)<0 else 1; want.append('%d %d'%(g*((a+2048)>>12),g*(a>>12)))
        elif u<.8: o.append('  real_ := %s; q := real_; writeln(q, \' \', real_ > %s);'%(e,R(list(V))));  n=o[-1].split('> ')[1][:-2]; m=V[n]; old=V['q']; V['q']=(8,wrap(z[1] if z[0]==8 else int(__import__('math').copysign((abs(z[1])+8)>>4,z[1])),16)); fl=lambda t: t[1]/(4096 if t[0]==12 else 256 if t[0]==8 else 1); want.append(show(*V['q'])+' '+str(fl(z)>fl(m if n!='q' else V['q'])).upper()) if abs(fl(z))<127 else (o.pop(),V.update(q=old)); 
        else:
            b,y=expr()
            if y[0]=='lit': continue
            c=R(['<','>','=','<>','<=','>=']); p,q=up(z),up(y); o.append('  writeln(%s %s %s);'%(e,c,b)); want.append(str({'<':p<q,'>':p>q,'=':p==q,'<>':p!=q,'<=':p<=q,'>=':p>=q}[c]).upper())
    loc=r.random()<.5; dec='var q, r, s: Q8.8; x, y: Q12.12; i, j: integer; real_: real;\n'
    return ('procedure go;\n'+dec+'begin\n%s\nend;\nbegin go end.\n' if loc else dec+'begin\n%s\nend.\n')%'\n'.join(o),'\n'.join(want)
def main(a,b):
    bad=skip=0
    if __import__('shutil').which('fpc'):
        with ThreadPoolExecutor(8) as ex: got=list(ex.map(one,range(a,b)))
        for seed,s,want in got:
            if want[:3]=='FPC' and skip<3: print(seed,want)
            if want[:3]=='FPC' or want in('never','stopped'): skip+=1; continue
            have=pas.ask(s.replace('{I}',''),'',True,400_000_000)
            if have.split()!=want.split(): bad+=1; open(f'/tmp/long{bad}.pas','w').write(s); bad<9 and print('---',seed,next(((i,x,y) for i,(x,y) in enumerate(zip(want.split('\n'),have.split('\n'))) if x.split()!=y.split()),(want[-200:],have[-200:])))
        print(b-a,'programs with four bytes beside Free Pascal:',bad,'different,',skip,'left out')
    worse=0
    for seed in range(a,b):
        s,want=fixed(seed); have=pas.ask(s,'',True,400_000_000)
        if have.split()!=want.split(): worse+=1; open(f'/tmp/fix{worse}.pas','w').write(s); worse<6 and print('--- fixed',seed,next(((i,x,y) for i,(x,y) in enumerate(zip(want.split('\n'),have.split('\n'))) if x.split()!=y.split()),(want[-100:],have[-100:])))
    print(b-a,'programs with fixed point:',worse,'wrong'); return bad+worse>0
if __name__=='__main__': sys.exit(main(int(sys.argv[1]),int(sys.argv[2])))
