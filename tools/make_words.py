"""The words that the compiler knows from the beginning, from the list of the built-in ones in names.h:   python tools/make_words.py NAMES.h PAS.h OUT.h

K a word of Pascal, T a type, P a built-in procedure or function, D a device, B true and false, I maxint, C a small number: the colours,
W a word that only units have, V a variable: the K2's own memory.  names.c, from_beginning(), says how they lie there."""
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
o+=[('T',i,n) for n,i in {'INTEGER':1,'SMALLINT':1,'BYTE':2,'CHAR':3,'BOOLEAN':4,'REAL':5,'SINGLE':5,'DOUBLE':5,'EXTENDED':5,'POINTER':7,'TEXT':9,'WORD':11,'SHORTINT':12,'LONGINT':13,'CARDINAL':14,'LONGWORD':14,'DWORD':14,'Q8.8':15,'Q12.12':16,'ANSISTRING':17,'WIDECHAR':18,'UNICODESTRING':19}.items()]
o+=[('P',v,k[2:]) for k,v in P.items() if k not in('P_FUNCTIONS','P_NOTYET','P_AT')]+[('P',P['P_NOTYET'],n) for n in NOTYET]+[('P',P['P_'+b],a) for a,b in ALIAS.items()]+[('C',i,n) for i,n in enumerate(COLOURS)]
o+=[('D',0,'KBD')]+[('D',1,n) for n in 'CON TRM INPUT OUTPUT LST AUX USR'.split()]+[('B',1,'TRUE'),('B',0,'FALSE'),('I',1,'MAXINT'),('V',1,'MEM')]
o+=[('W',i,n) for i,n in enumerate('UNIT USES INTERFACE IMPLEMENTATION INITIALIZATION FINALIZATION ASM INTERRUPT CONSTRUCTOR DESTRUCTOR OPERATOR CLASS VIRTUAL OVERRIDE ABSTRACT PROPERTY PRIVATE PROTECTED PUBLIC INHERITED IS AS TRY EXCEPT FINALLY RAISE ON'.split(),1)]
rows=[[] for _ in range(32)]
for k,v,n in o: rows[ord(n[0])+ord(n[-1])*3+len(n)&31].append(bytes(['KTPDBICWV'.index(k)<<4|len(n),v])+n.encode()); assert len(n)<16
at=66; b=b''; starts=[]
for r in rows: starts.append(at+len(b)); b+=b''.join(r)
starts.append(at+len(b)); b=b''.join(x.to_bytes(2,'little') for x in starts)+b
open(out,'w').write('/* made by tools/make_words.py */\n'+''.join(','.join(map(str,b[i:i+24]))+',\n' for i in range(0,len(b),24))); print(out+':',len(o),'words,',len(b),'bytes; the longest row has',max(map(len,rows)))
