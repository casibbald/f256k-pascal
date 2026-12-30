"""Dots, lines, boxes and circles: does the picture have just the right dots?  And files with many records, read and written in any order.
python tests/test_gfx.py [ROUNDS]"""
import ctypes,random,sys
import pas
pas.L.pascal_memory.restype=ctypes.POINTER(ctypes.c_uint8)
def picture(lines):
    s='program P; begin graphmode; '+'; '.join(lines)+' end.'; o,r=pas.run(s); assert not r.error and not r.run_error,(s,r.error,r.run_error); m=pas.L.pascal_memory(); return bytes(m[16*8192:16*8192+76800])
def dots(b,c): return {(i%320,i//320) for i,x in enumerate(b) if x==c}
def inside(d): return {(x,y) for x,y in d if 0<=x<320 and 0<=y<240}
def line(x,y,u,v):
    a,b=abs(u-x),abs(v-y); sx=1 if u>=x else -1; sy=1 if v>=y else -1; n,k=max(a,b),min(a,b); e=n//2; d={(x,y)}
    if n>=1024: return {(x,y)}
    for _ in range(n):
        e-=k; both=e<0
        if both: e+=n
        if a>=b or both: x+=sx
        if a<b or both: y+=sy
        d.add((x,y))
    return d
def circle(x,y,r):
    p,q,e,d=0,r,r//2,set()
    while True:
        for a,b in((p,q),(q,p)): d|={(x+i*a,y+j*b) for i in(1,-1) for j in(1,-1)}
        if p>=q: return d
        p+=1; e-=p
        if e<0: q-=1; e+=q
def shapes(n,rnd):
    bad=0
    for i in range(n):
        far=rnd.random()<.4; X=lambda: rnd.randrange(-150,470) if far else rnd.randrange(320); Y=lambda: rnd.randrange(-150,390) if far else rnd.randrange(240); k=rnd.choice(['draw','fillbox','circle','plot'])
        if rnd.random()<.05: far=True; X=Y=lambda: rnd.randrange(-32768,32768)
        x,y,u,v=X(),Y(),X(),Y(); r=rnd.randrange(0,120)
        if k=='draw': w=line(x,y,u,v); c=f'draw({x},{y},{u},{v},200)'
        elif k=='fillbox': x,u=sorted((x,u)); y,v=sorted((y,v)); w={(a,b) for a in range(max(x,0),min(u,319)+1) for b in range(max(y,0),min(v,239)+1)}; c=f'fillbox({x},{y},{u},{v},200)' if rnd.random()<.5 else f'fillbox({u},{v},{x},{y},200)'
        elif k=='circle': w=circle(x,y,r); c=f'circle({x},{y},{r},200)'
        else: w={(x,y)}; c=f'plot({x},{y},200)'
        c=c.replace('-32768','-32767-1'); b=picture([c]); g=dots(b,200)
        if g!=inside(w) or set(b)-{0,200}: bad+=1; print(c,'too many',sorted(g-inside(w))[:5],'missing',sorted(inside(w)-g)[:5])
        if bad>5: break
    return bad
def files(n,rnd):
    """a file of records beside a list"""
    bad=0
    for i in range(n):
        size=rnd.choice([1,3,7,100,250,600]); most=min(3000,40000//size); have=[]; at=0; o=[]; want=[]
        s=f'type r=record a: byte; b: array [1..{size}] of byte end; var f: file of r; x: r; i: integer; begin assign(f,\'t.dat\'); rewrite(f); '
        k=rnd.randrange(1,most); o.append(f'for i := 1 to {k} do begin x.a := i; x.b[{size}] := i shr 8; write(f, x) end'); have=[(j&255,j>>8) for j in range(1,k+1)]; at=k
        for j in range(40):
            q=rnd.random()
            if q<.4: at=rnd.randrange(len(have)+1); o.append(f'seek(f, {at})')
            elif q<.7 and at<len(have): o.append('read(f, x); writeln(x.a, \' \', x.b[%d])'%size); want.append('%d %d'%have[at]); at+=1
            elif q<.9:
                a,b=rnd.randrange(256),rnd.randrange(256); o.append(f'x.a := {a}; x.b[{size}] := {b}; write(f, x)'); have[at:at+1]=[(a,b)]; at+=1
            elif q<.95: o.append('writeln(filepos(f), \' \', filesize(f), \' \', ord(eof(f)))'); want.append(f'{at} {len(have)} {int(at==len(have))}')
            else: o.append('close(f); reset(f)'); at=0
        t,r=pas.run('program F; '+s+';\n'.join(o)+'; close(f) end.')
        if r.error or r.run_error or t.replace('\r','').split('\n')[:-1]!=want: bad+=1; print('files: size',size,r.error,r.run_error,[(a,b) for a,b in zip(t.replace('\r','').split('\n'),want) if a!=b][:3])
    return bad
def main(n=300):
    rnd=random.Random(7); a=shapes(n,rnd); b=files(max(1,n//10),rnd); print(f'pictures: {n} shapes, {a} wrong; files: {max(1,n//10)} programs, {b} wrong'); return a+b>0
if __name__=='__main__': sys.exit(main(*map(int,sys.argv[1:])))
