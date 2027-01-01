"""A program for PascalOS, as a file for the card:   python tools/make_program.py OUT PROGRAM.pas        (the file needs no ending: as in Unix, its name is what one types)

POS1, how many blocks of 8 KB it wants (its zero page and stack, and all from $2000 to the end of its highest {$...}), 0, how long the code is, and the code."""
import sys
from make_os import made,highest
def program(path):
    at,c=made(path); assert at==0x2000,path; n=(highest(path)>>13)+1; assert n<7,path+': too large'; return b'POS1'+bytes([n,0])+len(c).to_bytes(2,'little')+c
if __name__=='__main__': b=program(sys.argv[2]); open(sys.argv[1],'wb').write(b); print(f'{sys.argv[1]}: {len(b)} bytes, {b[4]*8} KB when it runs')
