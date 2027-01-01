"""A program on a real K2, over the cable, and what is then to be seen in its memory:

   python tools/on_k2.py [--port PORT] run FILE.pgz [SECONDS]           sends it, starts it, waits
   python tools/on_k2.py [--port PORT] read ADDRESS LENGTH [OUT]        both in hexadecimal; the program is stopped for that moment, and goes on
   python tools/on_k2.py [--port PORT] find TEXT                        where in all 16 MB

A look can leave the program standing afterwards: so look once, when it should be done.  What print writes lies from 70000 on, if tools/make_os.py was told -d TOLD.
Nothing in the flash or on the card is changed.  The K2's debug port is, of the four that it shows on a Mac, the one that ends in 2.  Needs pyserial.
What is spoken there: 55, what, three bytes of address, two of length, the bytes, and all of them exclusive-or;  the answer AA, two bytes, the bytes, one."""
import glob,sys,time
# The port's reset does not put the memory map back.  So whatever lies at $E000 then, its last bytes lead here: the kernel's block to $E000, and start it
BACK=bytes([0x78,0xA9,0xB3,0x85,0x00,0xA9,0x7F,0x85,0x0F,0xA9,0x00,0x85,0x01,0x6C,0xFC,0xFF])
READ,WRITE,STOP,GO,TAKE,LEAVE=0x00,0x01,0x20,0x21,0x80,0x81
class K2:
    def __init__(self,port=None):
        import serial
        port=port or (sorted(glob.glob('/dev/cu.usbserial-*2')) or sys.exit('no K2 found'))[0]
        self.s=serial.Serial(port,6000000,timeout=5,write_timeout=5); self.s.reset_input_buffer()
    def say(self,what,at=0,data=b'',want=0):
        h=bytes([0x55,what])+at.to_bytes(3,'big')+(len(data) or want).to_bytes(2,'big'); x=0
        for b in h+data: x^=b
        self.s.write(h+data+bytes([x]))
        while True:
            b=self.s.read(1)
            if not b: sys.exit('the K2 does not answer')
            if b[0]==0xAA: break
        a=self.s.read(2+want+1); assert len(a)==3+want,(len(a),want); return a[2:-1]
    def read(self,at,n):
        out=b''                         # never much at once: asked for 2 KB or more the port stops, and the K2 with it, until somebody resets it
        while n: k=min(n,128); out+=self.say(READ,at,want=k); at+=k; n-=k
        return out
    def write(self,at,b):
        for i in range(0,len(b),1024): self.say(WRITE,at+i,b[i:i+1024])
    def run(self,pgz):
        """as its kernel wants it after a reset: CROSSDEV, and where it begins"""
        assert pgz[0]==0x5A; i=1; start=None; self.say(TAKE); self.write(0x0300,BACK)
        for b in range(64): self.write(b*8192+0x1FFC,b'\x00\x03')
        while i<len(pgz):
            at,n=(int.from_bytes(pgz[i+k:i+k+3],'little') for k in(0,3)); i+=6
            if n: self.write(at,pgz[i:i+n]); assert self.read(at,n)==pgz[i:i+n],'not the same at %X'%at
            elif at: start=at
            i+=n
        self.write(0x80,b'CROSSDEV'+start.to_bytes(2,'little')); self.write(0xFA,b'\0\0'); self.say(LEAVE)
    def still(self,f):
        self.say(STOP)
        try: return f()
        finally: self.say(GO)
    def find(self,text):
        def f():
            last=b''; got=[]
            for at in range(0,1<<24,65536):
                b=last+self.read(at,65536); i=-1
                while (i:=b.find(text,i+1))>=0: got.append(at-len(last)+i)
                last=b[-len(text)+1:]
            return got
        return self.still(f)
def main(a):
    port=None
    if a[0]=='--port': port=a[1]; a=a[2:]
    k=K2(port)
    if a[0]=='run': k.run(open(a[1],'rb').read()); print('started'); time.sleep(float(a[2]) if len(a)>2 else 0)
    elif a[0]=='read':
        b=k.still(lambda: k.read(int(a[1],16),int(a[2],16)))
        if len(a)>3: open(a[3],'wb').write(b)
        else: print(b.hex(' ',-16))
    elif a[0]=='find': print(' '.join('%06X'%x for x in k.find(a[1].encode())) or 'nowhere')
if __name__=='__main__': main(sys.argv[1:])
