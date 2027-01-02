"""What is typed, as the emulator wants it:   python machines/f256k2/tests/keys.py OUT WORD...      letters; or @N: go on at picture N; UP DOWN ENTER STOP; LOAD: starts the program from BASIC;  TOLD: as Forge would, with one to run"""
import sys
SHIFTED={'*':'8','?':'Slash'}
NAMES={' ':'Space','/':'Slash','-':'Minus','.':'Period',',':'Comma'}
def main(out,words):
    t=400; o=[]
    def press(k,sh=False):
        nonlocal t
        if sh: o.append(f'{t} LeftShift down'); t+=2
        o.append(f'{t} {k} down'); t+=4; o.append(f'{t} {k} up'); t+=3
        if sh: o.append(f'{t} LeftShift up'); t+=2
        t+=2
    for w in words:
        if w in('LOAD','TOLD','MAKER','SHELL'): main_=[*{'LOAD':'/- /p/p.pgz','TOLD':'/- /p/s.pgz','MAKER':'/- /p/c.pgz','SHELL':'/- /p/h.pgz'}[w],'ENTER']
        elif w[:4]=='RUN=': main_=[*('/- '+w[4:]),'ENTER']
        elif w[0]=='@' and len(w)>1: t=int(w[1:]); continue
        elif w in('UP','DOWN','LEFT','RIGHT'): main_=[w]
        elif w in('ENTER','STOP'): main_=[w]
        else: main_=[*w]
        for c in main_:
            if len(c)>1: press({'UP':'Up','DOWN':'Down','LEFT':'Left','RIGHT':'Right','ENTER':'Enter','STOP':'Escape'}[c])
            else: press(SHIFTED.get(c) or NAMES.get(c,c.upper()),c.isupper() or c in SHIFTED)
    open(out,'w').write('\n'.join(o)+'\n')
if __name__=='__main__': main(sys.argv[1],sys.argv[2:])
