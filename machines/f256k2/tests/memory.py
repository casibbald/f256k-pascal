"""The F256K2's memory in the simulator (tests/sim65.c), for tests/rt.py and tests/test_sim.py: where a program lies, and which of it a test may use."""
MORE=[]                                 # what this machine's sim65.h has behind "far": (name, type of ctypes)
STACK,TOP,END=0x4000,0xB000,0xBF00      # the program's own stack, where the heap begins (it grows downwards), and where a routine comes back to
def begins(m,at): m.banks=1; m.mem[8:14]=[0,11,12,13,14,15]
def place(m,a): return (m.far,11*8192-0x2000+a) if 0x2000<=a<0xC000 else (m.mem,a)      # $2000 to $BFFF are the blocks 11 to 15
