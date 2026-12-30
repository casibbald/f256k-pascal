"""The messages as a table for the K2:   python tools/make_messages.py IN.txt OUT.h"""
import sys
o=['/* made by tools/make_messages.py: a number, the words, 0; the last number is 0 */']; name='mistakes'
def flush(l):
    if l: o.append('static const u8_t %s[] = {'%name); o.extend('\t%d, %s, 0,'%(n,', '.join("'%s'"%(c if c not in "'\\" else '\\'+c) for c in t)) for n,t in l); o.append('};')
l=[]
for x in open(sys.argv[1]):
    x=x.rstrip('\n')
    if x=='--': flush(l); l=[]; name='troubles' if name=='accidents' else 'accidents'
    elif x and x[0]!='#': n,t=x.split(' ',1); assert len(t)<=76,t; l.append((int(n),t))
flush(l); open(sys.argv[2],'w').write('\n'.join(o).replace('u8_t','unsigned char')+'\n')
