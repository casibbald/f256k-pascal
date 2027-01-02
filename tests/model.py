"""Turbo Pascal 3's reals, as found by putting many thousands of sums to it: the fraction has 40 bits, and what is behind them is cut off."""
from fractions import Fraction as F
import re,os
def dec(b):
    if b[0]==0: return F(0)
    v=F(int.from_bytes(bytes(b[1:5])+bytes([b[5]&127|128]),'little'))*F(2)**(b[0]-168); return -v if b[5]&128 else v
def enc(v):
    """cut off; None: too large"""
    if v==0: return bytes(6)
    s=v<0; v=abs(v); e=v.numerator.bit_length()-v.denominator.bit_length(); 
    if v>=F(2)**e: e+=1
    if v<F(2)**(e-1): e-=1
    m=int(v*F(2)**(40-e)); e+=128
    if e>255: return None
    if e<1: return bytes(6)
    b=bytearray(m.to_bytes(5,'little')); b[4]=b[4]&127|s<<7; return bytes([e])+bytes(b)
def neg(a): return a[:5]+bytes([a[5]^128]) if a[0] else a
def add(a,b):
    if not a[0]: return b
    if not b[0]: return a
    if a[0]<b[0]: a,b=b,a
    d=a[0]-b[0]; m=int.from_bytes(bytes(b[1:5])+bytes([b[5]&127|128]),'little')>>d     # the smaller one loses its last bits first
    v=F(m)*F(2)**(a[0]-168); return enc(dec(a)+(-v if b[5]&128 else v))
def sub(a,b): return add(a,neg(b))
def mul(a,b): return None if a[0]+b[0]-128>255 and a[0] and b[0] else enc(dec(a)*dec(b))
def div(a,b): return enc(dec(a)/dec(b))
TEN=[]
for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','src','run','65c02','consts.s')):
    m=re.match(r'\s+\.byte (.*?)\s+; 1E\d+',l)
    if m: TEN.append(bytes(int(x[1:],16) for x in m[1].split(',')))
def scale(v,n):
    while n>38: v=mul(v,TEN[38]); n-=38
    while n<-38: v=div(v,TEN[38]); n+=38
    return v if n==0 or v is None else mul(v,TEN[n]) if n>0 else div(v,TEN[-n])
def digits(a):
    v=a[:5]+bytes([a[5]&127]); e=((a[0]-128)*77+5)>>8; v=scale(v,-e)
    while dec(v)<1: v=mul(v,TEN[1]); e-=1
    while dec(v)>=10: v=div(v,TEN[1]); e+=1
    return str(int(dec(v)*10**11)),e
def rounded(d,e,n):
    """n digits of d"""
    if n<0: return '0'*12,e
    k=int(d[:n] or 0)+(d[n]>='5'); s=str(k).rjust(n,'0') if n else ('1' if k else '')
    if len(s)>n: return s.ljust(12,'0'),e+1
    return s.ljust(12,'0'),e
def write(a,w=18,d=-1):
    if a[0]==0: g,e,s='0'*12,0,''
    else: g,e=digits(a); s='-' if a[5]&128 else ''
    if 0<=d<=24:
        if a[0]: g,e=rounded(g,e,min(11,e+1+d))
        g=g+'0'*60; i=g[:e+1] if e>=0 else '0'; f=(g[e+1:e+1+d] if e>=0 else ('0'*(-e-1)+g)[:d])
        return (s+i+('.'+f if d else '')).rjust(w)
    n=max(1,min(10,w-6-len(s)))
    if a[0]: g,e=rounded(g,e,n+1)
    return (s+g[0]+'.'+g[1:n+1]+'E%s%02d'%('-' if e<0 else '+',abs(e))).rjust(w)
def read(t):
    m=re.fullmatch(r'(-?)(\d*)\.?(\d*)(?:[eE]([-+]?\d+))?',t); v=bytes(6)
    for c in m[2]+m[3]: v=add(mul(v,TEN[1]),enc(F(int(c))))
    v=scale(scale(v,-len(m[3])),int(m[4] or 0)); return neg(v) if m[1] else v
