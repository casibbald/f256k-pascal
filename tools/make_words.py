"""The words that the compiler knows from the beginning, from the list of the built-in ones in names.h:   python tools/make_words.py NAMES.h PAS.h OUT.h

First a letter that says what it is, then a number, then the name:  K a word of Pascal, T a type, P a built-in procedure or function, D a device,
B true and false, I maxint, V a variable of the K2's own memory,
C a small number: the colours."""
import re,sys
def numbers(text,first,last):
    b=re.search(r'\n\t'+first+r'\b.*?'+last,text,re.S)[0]; n=0; at={}
    for x in re.sub(r'/\*.*?\*/','',b,flags=re.S).split(','):
        k,_,v=x.strip().partition('='); k=k.strip(); n=at[v.strip()] if v else n; at.setdefault(k,n); n+=1
    return at
names,pas,out=sys.argv[1:]; P=numbers(open(names).read(),'P_WRITE','P_NOTYET'); T=numbers(open(pas).read(),'T_EOF','T_XOR'); o=[]
ALIAS=dict(GRAPHCOLORMODE='GRAPHMODE',HIRES='GRAPHMODE',HIGHVIDEO='NORMVIDEO')
COLOURS='BLACK BLUE GREEN CYAN RED MAGENTA BROWN LIGHTGRAY DARKGRAY LIGHTBLUE LIGHTGREEN LIGHTCYAN LIGHTRED LIGHTMAGENTA YELLOW WHITE'.split()
NOTYET='EXECUTE CHAIN BDOS BIOS BIOSHL BDOSHL CRTINIT CRTEXIT OVRDRIVE'.split()
for k,v in T.items():
    if v>=T['T_ABSOLUTE']: o.append(('K',v,k[2:]))
o+=[('T',i,n) for n,i in dict(INTEGER=1,BYTE=2,CHAR=3,BOOLEAN=4,REAL=5,POINTER=7,TEXT=9,WORD=11).items()]
o+=[('P',v+1,k[2:]) for k,v in P.items() if k not in('P_FUNCTIONS','P_NOTYET','P_AT')]+[('P',P['P_NOTYET']+1,n) for n in NOTYET]+[('P',P['P_'+b]+1,a) for a,b in ALIAS.items()]+[('C',i,n) for i,n in enumerate(COLOURS)]
o+=[('D',1,'KBD')]+[('D',2,n) for n in 'CON TRM INPUT OUTPUT LST AUX USR'.split()]+[('B',1,'TRUE'),('B',0,'FALSE'),('I',1,'MAXINT'),('V',1,'MEM')]
assert max(v for _,v,_ in o)<256
open(out,'w').write('/* made by tools/make_words.py */\n'+'\n'.join('"%s\\%o" "%s\\0"'%x for x in o)+'\n'); print(out+':',len(o),'words,',sum(len(n)+3 for _,_,n in o)+1,'bytes')
