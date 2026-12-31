"""How large and how quick is the code?   python tests/speed.py [NAMES]     (bytes, and cycles until it ends)"""
import os,sys
import pas
NAMES='scanner bubble primes quicksort sieve words find pointers use_units queens hanoi sorting matrix'.split()
def main(names):
    total=cyc=0
    for n in names or NAMES:
        p=f'{pas.R}/programs/{n}.pas'
        if not os.path.exists(p): continue
        k=p[:-4]+'.in'; out,r=pas.run(open(p).read(),open(k).read() if os.path.exists(k) else ''); print(f'{n:12} {r.size:6} bytes {r.cycles:10} cycles'); total+=r.size; cyc+=r.cycles
    print(f'{"together":12} {total:6} bytes {cyc:10} cycles')
if __name__=='__main__': main(sys.argv[1:])
