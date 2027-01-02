"""The compiler from C to its own Pascal:   python tools/c2pas.py OUT_FOLDER       (needs pycparser)

src/compiler/ is written so plainly that every line has its like in Pascal: one assignment at a time, no structures passed whole, no function pointers.  Each file
becomes a unit.  What is different there:
- Units cannot need each other in a circle.  Who calls something from a unit that comes later does it through a variable "go_..." in the unit Kinds, which that unit fills.
- "a ? b : c" becomes an if before the statement, with a variable of its own.
- A pointer into the store of names or the table of words is a number, for those lie in other blocks: far_get and far_put in outside.pas."""
import os,re,subprocess,sys,tempfile
sys.path.insert(1,os.path.dirname(os.path.abspath(__file__))); import machine
from pycparser import c_parser,c_ast as A
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); SRC=R+'/src/compiler/'
ORDER='scan names gen alone little rare tables arrays large words expr value terms logic typed wide whole headings calls own asm class func std stmt begin defines unit decl'.split()
OUTSIDE='src_line src_include src_unit src_return src_back code_put code_get text_to_real store_in src_begin words_in words_out far_get far_put piece_get note_get note_put'.split()
BY_HAND={'words_in','words_out','store_in'}
FAR={('names','store_find'):{'w','p'},('headings','heading_of'):{'w'},('headings','param'):{'f'},('little','from_beginning'):{'w','p','end'},('begin','store_begin'):{'w'},('unit','to_store'):{'w','out'}}
WORDS=set('''and array begin case const div do downto else end file for forward function goto if in inline label mod nil not of or packed procedure program record repeat set shl shr string then to type until var while
with xor external overlay absolute unit uses interface implementation initialization asm interrupt constructor destructor operator class virtual override abstract property private protected public inherited is as try except
finally raise on finalization integer byte word char boolean text pointer longint real lo hi ord inc dec exit break continue result write writeln read readln length copy pos insert delete str val self new dispose sizeof high low
mem swap chr odd succ pred abs sqr int frac exp ln sin cos round trunc move fillchar release mark halt addr ptr seek close reset rewrite assign random delay sound plot draw push pop concat true false kbd con input output peek poke'''.split())
RENAME={'E':'found','type':'typ','text':'text_word','word':'word_is','op':'op'}
class Bad(Exception): pass

# ---- reading ----
def prepared(d):
    """the headers and files with "#define NAME number" as enum, so that the names are still there afterwards"""
    for p in [SRC+f for f in os.listdir(SRC)]+[machine.HOME+'/machine.h']:
        f=os.path.basename(p)
        if f[-2:] not in('.c','.h'): continue
        o=[]
        for l in open(p):
            m=re.match(r'#define ([A-Z]\w*)\s+(\(?-?[\w+ ]*\d[\w+ ]*\)?)\s*(/\*.*)?$',l)
            if m and not re.match(r'\w+_H$',m[1]): l='enum { %s = %s };\n'%(m[1],m[2])
            o.append(l)
        open(d+'/'+f,'w').write(''.join(o))
    open(d+'/run.h','w').write(''.join('enum { %s = %s };\n'%m for m in re.findall(r'#define (RT_\w+) (0x\w+)',open(R+'/build/run.h').read())))
    open(d+'/stdint.h','w').write('typedef unsigned char uint8_t; typedef unsigned short uint16_t; typedef short int16_t;\n'); open(d+'/words.h','w').write('0\n')
def parse(d,f):
    p=subprocess.run(['cc','-E','-nostdinc','-DFAR_WORDS','-I'+d,d+'/'+f+'.c'],capture_output=True,text=True)
    if p.returncode: sys.exit(p.stderr)
    return c_parser.CParser().parse(p.stdout,f)

# ---- types: 'u8' 'u16' 'i16' 'int' 'bool' 'void', ('ptr',t), ('arr',t,n), ('rec',name) ----
BASIC={'u8':'u8','u16':'u16','i16':'i16','char':'u8','int':'int','void':'void','uint8_t':'u8','uint16_t':'u16','int16_t':'i16'}
def is_ptr(t): return isinstance(t,tuple) and t[0] in('ptr','arr','far')
class World:
    def __init__(s): s.consts={}; s.structs={}; s.globals={}; s.funcs={}; s.where={}; s.static=set(); s.inits={}
W=World()
def number(n):
    """a constant's value, or None"""
    if isinstance(n,A.Constant):
        if n.type=='char': return ord(eval('b'+n.value))
        if n.type=='int': return int(n.value.rstrip('uUlL'),0)
        return None
    if isinstance(n,A.ID): return W.consts.get(n.name)
    if isinstance(n,A.UnaryOp):
        if n.op=='sizeof': return None
        v=number(n.expr); return None if v is None else {'-':lambda:-v,'~':lambda:~v,'!':lambda:int(not v),'+':lambda:v}.get(n.op,lambda:None)()
    if isinstance(n,A.BinaryOp):
        a,b=number(n.left),number(n.right)
        if a is None or b is None: return None
        return {'+':a+b,'-':a-b,'*':a*b,'/':a//b if b else 0,'<<':a<<b if 0<=b<32 else 0,'>>':a>>b if 0<=b<32 else 0,'|':a|b,'&':a&b,'^':a^b}.get(n.op)
    if isinstance(n,A.Cast):
        v=number(n.expr); t=ctype(n.to_type.type)
        if v is None or is_ptr(t): return None
        return v&255 if t=='u8' else v&65535 if t=='u16' else (v+32768)%65536-32768 if t=='i16' else v
    return None
def ctype(n):
    if isinstance(n,A.TypeDecl): return ctype(n.type)
    if isinstance(n,A.IdentifierType): return BASIC[[x for x in n.names if x not in('unsigned','const','static')][-1]]
    if isinstance(n,A.Struct): return ('rec',n.name)
    if isinstance(n,A.PtrDecl): return ('ptr',ctype(n.type))
    if isinstance(n,A.ArrayDecl): return ('arr',ctype(n.type),number(n.dim) if n.dim else None)
    raise Bad(type(n).__name__)
def struct(n):
    if n.decls and n.name not in W.structs: W.structs[n.name]=[(d.name,ctype(d.type)) for d in n.decls]
def globals_of(ast,f,d):
    for n in ast.ext:
        if isinstance(n,A.Decl):
            t=n.type; q=t
            while hasattr(q,'type') and not isinstance(q,A.IdentifierType): q=q.type
            if isinstance(q,A.Struct) and q.decls:
                q.name=q.name or 'one_'+n.name; struct(q)
            if isinstance(t,A.Enum) or isinstance(t,A.TypeDecl) and isinstance(t.type,A.Enum):
                v=0
                for e in (t.values if isinstance(t,A.Enum) else t.type.values).enumerators:
                    if e.value: v=number(e.value)
                    W.consts.setdefault(e.name,v); v+=1
                continue
            if isinstance(t,A.Struct): struct(t); continue
            if isinstance(t,A.TypeDecl) and isinstance(t.type,A.Struct): struct(t.type)
            if isinstance(t,A.FuncDecl): continue
            q=ctype(t); old=W.globals.get(n.name)
            if not old or q[0]=='arr' and old[2] is None or 'extern' not in n.storage: W.globals[n.name]=q if not(old and q[0]=='arr' and q[2] is None) else old
            if 'extern' not in n.storage and f in str(n.coord.file):
                W.where[n.name]=f
                if 'static' in n.storage: W.static.add(n.name)
                if n.init: W.inits[n.name]=n.init
        elif isinstance(n,A.FuncDef):
            W.funcs[n.decl.name]=signature(n.decl.type); W.where[n.decl.name]=f
            if 'static' in n.decl.storage: W.static.add(n.decl.name)
        elif isinstance(n,A.Typedef): pass
    for n in ast.ext:
        if isinstance(n,A.Decl) and isinstance(n.type,A.FuncDecl): W.funcs.setdefault(n.name,signature(n.type))
def signature(t):
    ps=[]
    for p in (t.args.params if t.args else []):
        if isinstance(p,A.Typename) or not p.name: q=ctype(p.type); 
        else: q=ctype(p.type)
        if q!='void': ps.append((getattr(p,'name',None),q))
    return ctype(t.type),ps

# ---- names ----
def name(x):
    if x in RENAME: return RENAME[x]
    return x+'_' if x.lower() in WORDS else x
def ptype(t):
    if t=='u8' or t=='bool': return 'byte'
    if t=='u16': return 'word'
    if t in('i16','int'): return 'integer'
    if t[0]=='far': return 'word'
    if t[0]=='ptr':
        u=t[1]
        if u in('u8','void'): return 'pbyte'
        if u=='u16': return 'pword'
        if u[0]=='rec': return 'p'+name(u[1])
        if u[0]=='ptr': return 'p'+ptype(u)
        raise Bad(str(t))
    if t[0]=='arr': return f'array[0..{t[2]-1}] of {ptype(t[1])}'
    return name(t[1])
def plain_type(t):              # for a hook's type
    return {'byte':'b','word':'w','integer':'i'}.get(ptype(t),ptype(t)[1:])

# ---- expressions ----
P={'*':5,'/':5,'%':5,'&':5,'<<':5,'>>':5,'+':4,'-':4,'|':4,'^':4,'==':3,'!=':3,'<':3,'>':3,'<=':3,'>=':3}
OP={'*':'*','/':'div','%':'mod','&':'and','<<':'shl','>>':'shr','+':'+','-':'-','|':'or','^':'xor','==':'=','!=':'<>','<':'<','>':'>','<=':'<=','>=':'>='}
TURN={'==':'!=','!=':'==','<':'>=','>=':'<','>':'<=','<=':'>'}
def num(v,like=''):
    if v<0: return str(v)
    if v>32767: return str(v)
    return '$%x'%v if like[:2].lower()=='0x' and v>9 else str(v)
class Fn:
    """one function"""
    def __init__(s,unit,n):
        s.unit=unit; s.n=n; s.name=n.decl.name; s.ret,s.params=signature(n.decl.type); s.vars={}; s.names={}; s.order=[]; s.pre=[]; s.temps=0; s.labels=[]; s.far=FAR.get((unit.f,s.name),set()); s.loops=[]; s.out=[]; s.used=set()
        for p,t in s.params: s.declare(p,t,1)
    def declare(s,x,t,param=0):
        if x in s.far: t=('far','u8')
        if x in s.vars:
            if s.vars[x]!=t: raise Bad(f'{s.name}: {x} twice')
            return
        s.vars[x]=t; s.names[x]=name(x)
        if not param: s.order.append(x)
    def temp(s,t):
        s.temps+=1; x=f'v{s.temps}_'; s.vars[x]=t; s.names[x]=x; s.order.append(x); return x
    def ref(s,x):
        if x in s.names: return s.names[x]
        s.used.add(x)
        if x in W.consts: s.unit.consts.add(x)
        elif x in W.globals: s.unit.vars.add(x)
        return name(x)
    # -> text, how strongly it binds (6: a name, a call), type
    def ex(s,n):
        v=number(n)
        if v is not None and not isinstance(n,A.ID):
            if isinstance(n,A.Constant):
                if n.type=='char':
                    c=chr(v); return (f"ord('{c}')" if 32<v<127 and c not in"'{}" else str(v)),6,'int'
                return num(v,n.value),6 if v>=0 else 4,'u16' if v>32767 else 'int'
            t=ctype(n.to_type.type) if isinstance(n,A.Cast) else 'int'
            ids=[]; 
            def look(m):
                if isinstance(m,A.ID): ids.append(m.name)
                for _,c in m.children(): look(c)
            look(n)
            if not ids: return num(v),6 if v>=0 else 4,t
            if isinstance(n,A.Cast):
                if t=='u8' and not 0<=number(n.expr)<256: return f'lo({s.ex(n.expr)[0]})',6,t
                return s.ex(n.expr)[0],s.ex(n.expr)[1],t
        if isinstance(n,A.ID):
            if n.name in s.vars: return s.names[n.name],6,s.vars[n.name]
            if n.name in W.consts:
                v=W.consts[n.name]; return s.ref(n.name),6,'u16' if v>32767 else 'int'
            if n.name in W.globals: return s.ref(n.name),6,W.globals[n.name]
            raise Bad('? '+n.name)
        if isinstance(n,A.Constant) and n.type=='string': return s.unit.text(eval('b'+n.value)),6,('arr','u8',9)
        return getattr(s,'ex_'+type(n).__name__)(n)
    def val(s,n,p=0):
        """as a value: a condition is 0 or 1, an array its address"""
        t,q,ty=s.ex(n)
        if ty=='bool': t,q,ty=f'ord({t})',6,'u8'
        if isinstance(ty,tuple) and ty[0]=='arr': t,q,ty=f'@{t}[0]',6,('ptr',ty[1])
        return (f'({t})' if q<p else t),ty
    def cond(s,n,no=0,p=0):
        """as a condition;  no: the opposite"""
        if isinstance(n,A.UnaryOp) and n.op=='!': return s.cond(n.expr,not no,p)
        if isinstance(n,A.BinaryOp) and n.op in TURN:
            m=A.BinaryOp(TURN[n.op] if no else n.op,n.left,n.right); t,q,_=s.ex(m)
        elif isinstance(n,A.BinaryOp) and n.op in('&&','||'):
            both=(n.op=='&&')!=bool(no); a=s.cond(n.left,no,4 if not both else 5); had=s.pre; s.pre=[]; b=s.cond(n.right,no,4 if not both else 5); mine=s.pre; s.pre=had
            if mine:                    # something must be worked out before the right side, but only if it comes to that
                x=s.temp('u8'); s.pre+=[f'{x} := ord({a.strip()});',f'if {x} '+('<> 0' if both else '= 0')+' then begin']+['  '+l for l in mine]+[f'  {x} := ord({b})','end;']; t,q=f'{x} <> 0',3
            else: t,q=f'{a} {"and" if both else "or"} {b}',5 if both else 4
            return f'({t})' if q<max(p,1) and p or q<p else t
        else:
            t,q,ty=s.ex(n)
            if ty=='bool':
                if no: t,q=f'not ({t})' if q<6 else f'not {t}',6
            elif isinstance(n,A.TernaryOp): t,q=f'{t} '+('=' if no else '<>')+' 0',3
            else:
                if is_ptr(ty) and ty[0]!='far': t=f'{t} '+('=' if no else '<>')+' nil'
                else: t=(f'({t})' if q<4 else t)+(' = 0' if no else ' <> 0')
                q=3
        return f'({t})' if q<p else t
    def ex_UnaryOp(s,n):
        if n.op=='!': return s.cond(n.expr,1),3,'bool'
        if n.op=='-': t,ty=s.val(n.expr,5); return '-'+t,4,'int'
        if n.op=='~': t,ty=s.val(n.expr,6); return 'not '+t,6,ty if ty=='u16' else 'int'
        if n.op=='*':
            t,ty=s.val(n.expr,6); return t+'^',6,ty[1]
        if n.op=='&':
            t,q,ty=s.ex(n.expr); return '@'+t,6,('ptr',ty)
        if n.op=='sizeof':
            t,q,ty=s.ex(n.expr); return f'sizeof({t})',6,'int'
        raise Bad(n.op)
    def ex_ArrayRef(s,n):
        i,_=s.val(n.subscript); t,q,ty=s.ex(n.name)
        if ty[0]=='far': return f'far_get({t}'+('' if i=='0' else f' + {i}' if not re.search(r'\b(or|xor)\b|[-+<>=]',i) else f' + ({i})')+')',6,'u8'
        if q<6: t=f'({t})'
        return f'{t}[{i}]',6,ty[1]
    def ex_StructRef(s,n):
        t,q,ty=s.ex(n.name)
        if q<6: t=f'({t})'
        if n.type=='->': t+='^'; ty=ty[1]
        f=dict(W.structs[ty[1]])[n.field.name]; return f'{t}.{name(n.field.name)}',6,f
    def ex_FuncCall(s,n):
        f=n.name.name; ret,ps=W.funcs[f]; a=[]
        for (pn,pt),x in zip(ps,n.args.exprs if n.args else []): a.append(s.arg(x,pt))
        s.used.add(f); t=s.unit.call(f)
        return t+(f'({", ".join(a)})' if a else '()' if t[:3]=='go_' else ''),6,ret
    def arg(s,x,pt):
        """where a value of the type pt is wanted, so what is above a byte may stay"""
        if is_ptr(pt) and number(x)==0: return 'nil' if pt[0]!='far' else '0'
        while isinstance(x,A.Cast) and pt in('u8','u16') and ctype(x.to_type.type) in(('u8',) if pt=='u8' else ('u16',)) and number(x) is None: x=x.expr
        t,ty=s.val(x)
        if is_ptr(pt) and is_ptr(ty) and pt[0]!='far' and ptype(pt)!=ptype(('ptr',ty[1])): t=f'{ptype(pt)}({t})'
        return t
    def ex_Cast(s,n):
        to=ctype(n.to_type.type)
        if to==('ptr','void'): return s.ex(n.expr)
        t,ty=s.val(n.expr)
        if is_ptr(to):
            if is_ptr(ty) and ptype(ty)==ptype(to): return s.ex(n.expr)
            return f'{ptype(to)}({t})',6,to
        if to=='u8': return (t,6,'u8') if ty=='u8' and re.fullmatch(r'[\w.^\[\]]+(\(.*\))?',t) else (f'lo({t})',6,'u8')
        if to=='u16': return (t,6,'u16') if ty=='u16' and re.fullmatch(r'[\w.^\[\]]+(\(.*\))?',t) else (f'word({t})',6,'u16')
        return f'integer({t})',6,'i16'
    def ex_TernaryOp(s,n):
        ty=None; c=s.cond(n.cond); had=s.pre; out=[]
        for x in(n.iftrue,n.iffalse):
            s.pre=[]; t,q=s.val(x); out.append((s.pre,t)); ty=q if ty in(None,'int') else ty if q in('int',ty) else 'u16' if 'u16' in(q,ty) else 'int' if not is_ptr(q) else q
        s.pre=had
        if ty=='int' and all(0<=(number(x) if number(x) is not None else 999)<256 for x in(n.iftrue,n.iffalse)): ty='u8'
        x=s.temp('i16' if ty=='int' else ty)
        if not out[0][0] and not out[1][0]: s.pre+=[f'if {c} then {x} := {out[0][1]} else {x} := {out[1][1]};']
        else:
            s.pre+=[f'if {c} then begin']+['  '+l for l in out[0][0]]+[f'  {x} := {out[0][1]}','end else begin']+['  '+l for l in out[1][0]]+[f'  {x} := {out[1][1]}','end;']
        return x,6,'i16' if ty=='int' else ty
    def ex_ExprList(s,n):
        for x in n.exprs[:-1]: s.pre+=s.stmt(x)
        return s.ex(n.exprs[-1])
    def ex_BinaryOp(s,n):
        o=n.op
        if o in('&&','||'): return s.cond(n),(5 if o=='&&' else 4),'bool'
        p=P[o]
        if o in TURN:
            for a,b in((n.left,n.right),(n.right,n.left)):
                if number(b)==0 and o in('==','!=') and not isinstance(b,A.ID):
                    t,q,ty=s.ex(a)
                    if ty=='bool': return s.cond(a,o=='=='),3,'bool'
                    if is_ptr(ty) and ty[0]!='far': return f'{t} {OP[o]} nil',3,'bool'
        l,a=s.val(n.left,p); r,b=s.val(n.right,p+1)
        if o in TURN: return f'{l} {OP[o]} {r}',3,'bool'
        if is_ptr(a):
            if is_ptr(b): return f'{l} - {r}',4,'int'
            return f'{l} {OP[o]} {r}',4,a
        return f'{l} {OP[o]} {r}',p,'u16' if 'u16' in(a,b) and o not in('<<','>>') or a=='u16' else 'int'
    # ---- statements: lists of lines, each a whole statement with its ";" at the end ----
    def take(s,lines): o=s.pre+lines; s.pre=[]; return o
    def store(s,l,r_text):
        if l[2] is None: return f'{l[0]} := {r_text};'
    def stmt(s,n,tail=0):
        if n is None: return []
        try: o=getattr(s,'st_'+type(n).__name__)(n,tail)
        except Bad as e:
            if ':' not in str(e): raise Bad(f'{s.unit.f}.c:{n.coord and n.coord.line}: {e}')
            raise
        c=n.coord
        if c and o and not isinstance(n,(A.Compound,A.Label)):
            before,behind=s.unit.remarks(c.line)
            if behind and not s.said(c.line): o=[o[0]+'  '+behind]+o[1:]
            if before: o=before+o
        return o
    def said(s,l):
        if l in s.unit.told: return 1
        s.unit.told.add(l); return 0
    def st_Compound(s,n,tail=0):
        o=[]; b=n.block_items or []
        for i,x in enumerate(b): o+=s.stmt(x,tail and i==len(b)-1)
        return o
    def st_EmptyStatement(s,n,tail): return []
    def st_Decl(s,n,tail):
        t=ctype(n.type)
        if isinstance(n.init,A.InitList) or 'static' in (n.storage or []): s.unit.local_table(n,t); W.globals[n.name]=('arr',t[1],len(n.init.exprs)); return []
        if isinstance(n.init,A.Constant) and n.init.type=='string': s.unit.table(n.name,'u8',[str(x) for x in eval('b'+n.init.value)]); W.globals[n.name]=('arr','u8',len(eval('b'+n.init.value))); return []
        s.declare(n.name,t)
        if n.init is None: return []
        return s.assign(A.ID(n.name),n.init)
    def st_DeclList(s,n,tail): return [l for d in n.decls for l in s.st_Decl(d,0)]
    def assign(s,l,r):
        if isinstance(l,A.ArrayRef):
            t,q,ty=s.ex(l.name)
            if ty[0]=='far':
                i,_=s.val(l.subscript); v=s.arg(r,'u8'); return s.take([f'far_put({t} + {i}, {v});'])
        t,q,ty=s.ex(l); v=s.arg(r,ty); return s.take([f'{t} := {v};'])
    def st_Assignment(s,n,tail):
        if n.op=='=': return s.assign(n.lvalue,n.rvalue)
        t,q,ty=s.ex(n.lvalue); o=n.op[:-1]
        if o in '+-': v,_=s.val(n.rvalue); return s.take([f'{"inc" if o=="+" else "dec"}({t}, {v});'])
        v,_=s.val(n.rvalue,P[o]+1); return s.take([f'{t} := {t} {OP[o]} {v};'])
    def st_UnaryOp(s,n,tail):
        t,q,ty=s.ex(n.expr); return s.take([f'{"inc" if n.op=="p++" else "dec"}({t});'])
    def st_FuncCall(s,n,tail):
        t,q,ty=s.ex(n)
        if ty=='void': return s.take([t+';'])
        x='dropped' if not is_ptr(ty) else 'dropped_'+ptype(ty); s.unit.vars.add(x); return s.take([f'{x} := {t};'])
    def st_ExprList(s,n,tail):
        o=[]
        for x in n.exprs: o+=s.stmt(x)
        return o
    def st_Cast(s,n,tail): return s.stmt(n.expr)
    def st_Return(s,n,tail):
        if n.expr is None: return [] if tail else ['exit;']
        v=s.arg(n.expr,s.ret); return s.take([f'Result := {v};'] if tail else [f'exit({v});'])
    def block(s,o,word,ind=''):
        """after "then", "else", "do": one statement, or begin ... end"""
        if len(o)==1 and not o[0].startswith('{') and '  {' not in o[0]: return [word+' '+o[0]]
        if not o: return [word+';']
        return [word+' begin']+['  '+l for l in o]+['end;']
    def st_If(s,n,tail):
        c=s.cond(n.cond); pre=s.pre; s.pre=[]; a=s.stmt(n.iftrue,tail); b=s.stmt(n.iffalse,tail) if n.iffalse else []
        o=s.block(a,f'if {c} then')
        if b:
            if len(a)<2 and (not a or a[0].startswith('if ') or ' then ' in a[0]): o=[f'if {c} then begin']+['  '+l for l in a]+['end;']
            if o[-1].endswith(';'): o[-1]=o[-1][:-1]
            if o[-1]=='end':
                e=s.block(b,'end else') if not(isinstance(n.iffalse,A.If) and b[0].startswith('if ')) else ['end else '+b[0]]+b[1:]; o=o[:-1]+e
            else:
                e=s.block(b,'else') if not(isinstance(n.iffalse,A.If) and b[0].startswith('if ')) else ['else '+b[0]]+b[1:]; o+=e
        return pre+o
    def loop(s,cond,body,step=None,do=0):
        s.loops.append(step); had=s.pre; s.pre=[]
        c=s.cond(cond,do) if cond is not None and number(cond) is None else None; pre=s.pre; s.pre=[]; b=s.stmt(body)
        s.loops.pop()
        if step is not None and not(b and re.match(r'(exit|goto|break)\b',b[-1])): b+=s.stmt(step)
        s.pre=had
        if do: return ['repeat']+['  '+l for l in b+pre]+[f'until {c};']
        if pre: return ['while true do begin']+['  '+l for l in pre]+['  '+s.unless(c)]+['  '+l for l in b]+['end;']
        o=s.block(b,f'while {c or "true"} do'); return o
    def unless(s,c): return f'if not ({c}) then break;'
    def st_While(s,n,tail): return s.loop(n.cond,n.stmt)
    def st_DoWhile(s,n,tail): return s.loop(n.cond,n.stmt,None,1)
    def st_For(s,n,tail): return s.stmt(n.init)+s.loop(n.cond,n.stmt,n.next)
    def st_Break(s,n,tail):
        if s.loops and s.loops[-1]=='case': s.case_end[-1][1]=1; return [f'goto {s.case_end[-1][0]};']
        return ['break;']
    def st_Continue(s,n,tail):
        k=[x for x in s.loops if x!='case']; return (s.stmt(k[-1]) if k and k[-1] is not None else [])+['continue;']
    def st_Goto(s,n,tail): return [f'goto {s.label(n.name)};']
    def label(s,x):
        if x not in s.labels: s.labels.append(x)
        return s.labels.index(x)+1
    def st_Label(s,n,tail): k=s.label(n.name); o=s.stmt(n.stmt) or [';']; return [f'{k}:']+o
    cases=0
    def ends(s,items):
        """does nothing go on behind these?"""
        if not items: return 0
        x=items[-1]
        if isinstance(x,(A.Break,A.Return,A.Goto,A.Continue)): return 1
        if isinstance(x,A.Compound): return s.ends(x.block_items)
        if isinstance(x,A.If): return bool(x.iffalse) and s.ends([x.iftrue]) and s.ends([x.iffalse])
        return 0
    def fixed(s,x):
        """where only a constant can stand: a letter as its number"""
        if isinstance(x,A.Constant) and x.type=='char': v=number(x); return f'{v} '+('(* %s *)'%chr(v) if chr(v) in '{}' else '{ %s }'%chr(v))
        return s.val(x)[0]
    def st_Switch(s,n,tail):
        v,_=s.val(n.cond); pre=s.pre; s.pre=[]; g=[]
        if not hasattr(s,'case_end'): s.case_end=[]
        for c in n.stmt.block_items:
            here=[c.expr] if isinstance(c,A.Case) else [None]; b=list(c.stmts or [])
            while len(b)==1 and isinstance(b[0],(A.Case,A.Default)): here.append(b[0].expr if isinstance(b[0],A.Case) else None); b=list(b[0].stmts or [])
            if g and not g[-1][1]: g[-1]=(g[-1][0]+here,b)
            else: g.append((here,b))
        s.loops.append('case'); s.cases+=1; s.case_end.append([900+s.cases,0]); o=[f'case {v} of']; other=[]
        for i,(h,b) in enumerate(g):
            b=list(b); j=i
            while not s.ends(b) and j+1<len(g): j+=1; b+=g[j][1]
            if b and isinstance(b[-1],A.Break): b=b[:-1]
            told=set(s.unit.told); code=[l for x in b for l in s.stmt(x)]
            if j>i: s.unit.told=told
            if None in h: other=code; h=[x for x in h if x is not None]
            if h:
                w=', '.join(s.fixed(x) for x in h)+':'
                o+=['  '+l for l in s.block(code,w)] if code else ['  '+w+' ;']
        if other: o+=['  else']+['    '+l for l in other]
        o+=['end;']; s.loops.pop()
        if s.case_end[-1][1]: k=s.case_end[-1][0]; s.nums=getattr(s,'nums',[])+[k]; o+=[f'{k}: ;']
        s.case_end.pop()
        return pre+o
    def heading(s,forward=0):
        ps=[]
        for p,t in s.params: ps.append((s.names[p],ptype(t)))
        a='; '.join(f'{x}: {t}' for x,t in ps); f=s.ret!='void'
        return ('function ' if f else 'procedure ')+name(s.name)+(f'({a})' if a else '')+(': '+ptype(s.ret) if f else '')+';'
    def whole(s):
        body=s.stmt(s.n.body,1)
        low={}
        for x in s.names:                       # Pascal takes a and A for the same
            clash=[g for g in s.used if name(g).lower()==s.names[x].lower()]
            if clash: raise Bad(f'{s.unit.f}.c: {s.name}: the variable {x} and {clash[0]}')
        o=s.unit.above(s.n.decl.coord.line)+[s.heading()]
        k=[str(i+1) for i in range(len(s.labels))]+[str(x) for x in getattr(s,'nums',[])]
        if k: o+=['label '+', '.join(k)+';']
        if s.order:
            o+=['var']; g={}
            for x in s.order: g.setdefault(ptype(s.vars[x]),[]).append(s.names[x])
            o+=[f'  {", ".join(v)}: {t};' for t,v in g.items()]
        b=['  '+l for l in body]
        return o+['begin']+b+['end;','']

# ---- one file ----
class Unit:
    def __init__(s,f,ast):
        s.f=f; s.ast=ast; s.consts=set(); s.vars=set(); s.told=set(); s.uses=set(); s.tables=[]; s.lines=open(SRC+f+'.c').read().split('\n'); s.hooks=set(); s.begin=[]
    def remark(s,t): t=t.strip(); return '{ '+t+' }' if '}' not in t and '{' not in t else '(* '+t.replace('*)','* )')+' *)'
    def remarks(s,l):
        """what stands behind the line l, and alone before it"""
        t=s.lines[l-1]; m=re.search(r'/\*(.*?)\*/\s*$',t); behind=s.remark(m[1]) if m and t[:m.start()].strip() else ''
        before=[]; k=l-2
        if k>=0 and re.fullmatch(r'\s*/\*.*\*/\s*',s.lines[k]) and s.lines[k][:1]=='\t' and k not in s.told: s.told.add(k); before=[s.remark(re.sub(r'^\s*/\*|\*/\s*$','',s.lines[k]))]
        return before,behind
    def above(s,l):
        k=l-2; o=[]
        if k<0 or not s.lines[k].rstrip().endswith('*/'): 
            m=re.search(r'/\*(.*?)\*/\s*$',s.lines[l-1]); return [s.remark(m[1])] if m else []
        while k>=0:
            o.insert(0,s.lines[k])
            if '/*' in s.lines[k]: break
            k-=1
        if o[0][:2]!='/*' or k in s.told: return []
        s.told.add(k); t=' '.join(re.sub(r'^\s*(/\*|\*/|\*)','',x).replace('*/','').strip() for x in o); return wrap(s.remark(t),'  ')
    def call(s,f):
        w=W.where.get(f)
        if f in OUTSIDE: s.uses.add('Outside'); return f
        if w is None: raise Bad('nobody has '+f)
        if w!=s.f:
            if ORDER.index(w)>ORDER.index(s.f): HOOKS.add(f); return 'go_'+f
            s.uses.add(w)
        return name(f)
    def table(s,x,t,items): s.tables+=[(x,t,items)]
    def text(s,b):
        x='t_'+b.decode().strip('.').lower()
        if x not in [t[0] for t in s.tables]: s.table(x,'u8',[str(c) for c in b]+['0'])
        return x
    def local_table(s,n,t): fn=Fn.__new__(Fn); fn.unit=s; fn.vars={}; fn.names={}; fn.used=set(); s.table(n.name,t[1],[fn.fixed(x) for x in n.init.exprs])
    def make(s):
        fns=[]; own=[]
        for n in s.ast.ext:
            if isinstance(n,A.FuncDef) and s.f+'.c' in str(n.coord.file) and n.decl.name not in BY_HAND: fns.append(Fn(s,n))
        for x,i in W.inits.items():
            if W.where[x]==s.f and isinstance(i,A.InitList) and x!='words':
                e=i.exprs
                if isinstance(e[0],A.Constant) and e[0].type=='string':
                    s.begin+=[f'  {name(x)}[{k}] := @{s.text(eval("b"+y.value))}[0];' for k,y in enumerate(e)]; W.globals[x]=('arr',W.globals[x][1],len(e)); continue
                fn=Fn.__new__(Fn); fn.unit=s; fn.vars={}; fn.names={}; fn.used=set(); s.table(x,W.globals[x][1],[fn.fixed(y) for y in e]); W.globals[x]=('arr',W.globals[x][1],len(e))
        body=[]; seen=[]; order=[f.name for f in fns]; fwd=[]
        for f in fns:
            t=f.whole(); 
            for u in sorted(f.used):
                if u in order and order.index(u)>order.index(f.name) and u in W.static and u not in fwd: fwd.append(u)
            body.append(t)
        by={f.name:f for f in fns}; pub=[f for f in fns if f.name not in W.static]
        private=[x for x in W.globals if x in W.static and W.where.get(x)==s.f and x not in [t[0] for t in s.tables]]
        shared=[x for x in s.vars if W.where.get(x)==s.f]
        s.result=(s,fns,pub,body,[by[x] for x in fwd],private)
        return s.result
def wrap(l,ind='    '):
    """no line longer than 120, broken behind a comma or a sign outside of quotes"""
    o=[]; 
    while len(l)>120:
        b=[m.end() for m in re.finditer(r"(?:,| and| or| \+|:=| then| else|(?<=[\w.,:;]))(?= )",l) if len(l)-len(l.lstrip())+8<m.end()<118 and l[:m.end()].count("'")%2==0]
        if not b: break
        o.append(l[:b[-1]]); lead=l[:len(l)-len(l.lstrip())]; l=lead+ind+l[b[-1]:].lstrip()
    return o+[l]
HOOKS=set()
def tidy(lines):
    o=[]
    for l in lines: o+=wrap(l)
    return o
def main(out):
    d=tempfile.mkdtemp(); prepared(d); asts={}
    for f in ORDER: asts[f]=parse(d,f); globals_of(asts[f],f,d)
    W.globals.update({'dropped':'u8'}); W.where['dropped']=W.where['text_high']='kinds'
    units=[Unit(f,asts[f]) for f in ORDER]; made=[]
    bad=0
    for u in units:
        try: made.append(u.make())
        except Bad as e: print(e); bad+=1
    if bad: sys.exit(f'{bad} files not done')
    os.makedirs(out,exist_ok=True); L=[]
    # Kinds: the types and all variables that more than one knows
    L+=['unit Kinds;','{ made by tools/c2pas.py: the types, the variables that several units know, and the ways to units that come later }','interface','type','  pbyte = ^byte;','  pword = ^word;']
    for n in W.structs: L.append(f'  p{name(n)} = ^{name(n)};')
    L.append('  ppsym = ^psym;')
    order=sorted(W.structs,key=lambda n:sum(isinstance(t,tuple) and t[0]=='rec' for _,t in W.structs[n]))
    for n in order: L+=[f'  {name(n)} = record']+[f'    {name(f)}: {ptype(t) if not(isinstance(t,tuple) and t[0]=="arr") else ptype(t)};' for f,t in W.structs[n]]+['  end;']
    kinds={}
    for f in sorted(HOOKS):
        r,ps=W.funcs[f]; k='f'+(plain_type(r) if r!='void' else '')+'_'+'_'.join(plain_type(t) for _,t in ps); kinds.setdefault(k,(r,ps)); 
    for k,(r,ps) in kinds.items():
        a='; '.join(f'{chr(97+i)}: {ptype(t)}' for i,(_,t) in enumerate(ps)); L.append(f'  {k} = '+('procedure' if r=='void' else 'function')+(f'({a})' if a else '')+(f': {ptype(r)}' if r!='void' else '')+';')
    L+=['const   { of the run-time: outside.pas needs them }']+[f'  RT_{x} = {num(W.consts["RT_"+x],"0x")};' for x in 'CODE STRBUF FARS P_FOPEN P_FREAD P_FWRITE P_FCLOSE P_FDELETE STREAM FOLDER G_BLOCK L_BLOCK H_BLOCK FAR_END GFX_END LONG_END HEAP_END LOW_END BOOT'.split()]
    L.append('var'); tables={t[0] for u in units for t in u.tables}
    for x,t in W.globals.items():
        if x in W.static or x in tables or x in('words','words_size') or x.startswith('RT_'): continue
        if W.where.get(x) is None: print('nobody has the variable',x); continue
        L.append(f'  {name(x)}: {ptype(t)};')
    L+=['  dropped_psym: psym;','  dropped_pbyte: pbyte;']
    for f in sorted(HOOKS):
        r,ps=W.funcs[f]; k='f'+(plain_type(r) if r!='void' else '')+'_'+'_'.join(plain_type(t) for _,t in ps); L.append(f'  go_{f}: {k};')
    L+=['','implementation','','end.']; open(out+'/kinds.pas','w').write('\n'.join(tidy(L))+'\n'); total=len(L)
    for u,fns,pub,body,fwd,private in made:
        t=u.f.capitalize(); head=[]
        for l in u.lines:
            head.append(l)
            if '*/' in l: break
        h=u.remark(' '.join(re.sub(r'^\s*(/\*|\*/|\*)','',x).replace('*/','').strip() for x in head)); uses=['Kinds']+sorted({x.capitalize() if x!='Outside' else x for x in u.uses},key=lambda x:(['Outside']+[o.capitalize() for o in ORDER]).index(x))
        L=[f'unit {unit_name(t)};']+wrap(h,'  ')+['{$B-,R-}','interface','uses '+', '.join(unit_name(x) for x in uses)+';','']
        exp={x for x in (v[0] for v in u.tables) if x not in W.static and any(x in o.vars for o in units if o is not u)}
        cs=u.consts; 
        def tab(v): x,ty,it=v; return [f'  {name(x)}: array[0..{len(it)-1}] of {ptype(ty)} = ({", ".join(it)});']
        def con(cs): return [f'  {name(c)} = {num(W.consts[c],"0x" if c[:3]=="RT_" else "")};' for c in sorted(cs,key=lambda c:(c.split("_")[0],0 if c[:3]=="RT_" else W.consts[c],c))]
        if exp: L+=['const']+[l for v in u.tables if v[0] in exp for l in tab(v)]
        L+=[l for f in pub for l in f.unit.above(0)+[f.heading()]]
        L+=['','implementation','']
        if cs: L+=['const']+con(cs)
        rest=[v for v in u.tables if v[0] not in exp]
        if rest: L+=([] if cs else ['const'])+[l for v in rest for l in tab(v)]
        if private: L+=['var']+[f'  {name(x)}: {ptype(W.globals[x])};' for x in private]
        L+=['']+[f.heading()[:-1]+'; forward;' for f in fwd]+['']
        for b in body: L+=b
        mine=[f.name for f in pub if f.name in HOOKS]
        if mine or u.begin: L+=['begin']+[f'  go_{x} := {name(x)};' for x in mine]+u.begin
        L+=['end.']; total+=len(L); open(f'{out}/{unit_name(t).lower()}.pas','w').write('\n'.join(tidy(L))+'\n')
    print(f'{len(made)+1} units, {total} lines; {len(HOOKS)} ways to a later one')
def unit_name(t): return {'Asm':'Asm65','Begin':'Begins','Unit':'Units','Class':'Classes','Kinds':'Kinds','Wide':'Wide','Value':'Values','Words':'Words'}.get(t,t)
if __name__=='__main__': main(sys.argv[1])
