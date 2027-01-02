"""A program on a real K2, over the cable, and what is then to be seen in its memory:

   python machines/f256k2/tools/on_k2.py [--port PORT] run FILE.pgz [SECONDS]           sends it, starts it, waits
   python machines/f256k2/tools/on_k2.py [--port PORT] read ADDRESS LENGTH [OUT]        both in hexadecimal; the program is stopped for that moment, and goes on
   python machines/f256k2/tools/on_k2.py [--port PORT] find TEXT                        where in all 16 MB
   python machines/f256k2/tools/on_k2.py [--port PORT] revision                         of the debug port.  The program goes on
   python machines/f256k2/tools/on_k2.py [--port PORT] press KEY...                     as on the K2's own optical keyboard, and the program goes on.  Letters, or ENTER STOP TAB HOME
                                                                        BACK SPACE UP DOWN LEFT RIGHT F1 to F8, CTRL+x, SHIFT+x, ALT+x;  @1.5 waits so many seconds.  Needs revision 5

A look can leave the program standing afterwards: so look once, when it should be done.  What print writes lies from 70000 on, if tools/make_os.py was told -d TOLD.
Nothing in the flash or on the card is changed.  The K2's debug port is, of the four that it shows on a Mac, the one that ends in 2.  Needs pyserial.
What is spoken there: 55, what, three bytes of address, two of length, the bytes, and all of them exclusive-or;  the answer AA, two bytes, the bytes, one."""
import glob,sys,time
# The port's reset does not put the memory map back.  So whatever lies at $E000 then, its last bytes lead here: the kernel's block to $E000, and start it
BACK=bytes([0x78,0xA9,0xB3,0x85,0x00,0xA9,0x7F,0x85,0x0F,0xA9,0x00,0x85,0x01,0x6C,0xFC,0xFF])
READ,WRITE,STOP,GO,TAKE,LEAVE,WHICH=0x00,0x01,0x20,0x21,0x80,0x81,0xFE
# The place where a picture of the optical keyboard can be put in is from wdb, by Matthias Brukner (https://github.com/mbrukner/wdb, MIT).
PICTURE=0xF01DE0
PLAIN=['BACK','ENTER','LEFT','F7','F1','F3','F5','UP',*'3wa4zse','SHIFT',*'5rd6cftx',*'7yg8bhuv',*'9ij0mkon',*'-pl','CAPS',*'.;[,',*"=]'",'HOME','','ALT','TAB','/','1','','CTRL','2','SPACE','','q','STOP','DOWN','RIGHT']     # as in kernel/keys.pas
ABOVE=dict(zip('!@#$%^&*()_+{}:"<>?','1234567890-=[];\',./')); ABOVE.update(F2='F1',F4='F3',F6='F5',F8='F7')
def picture(name):
    """the 16 bytes while that key is pressed;  '' for none"""
    held=[]
    while '+' in name[1:]: h,name=name.split('+',1); held.append(h)
    if name in ABOVE: held.append('SHIFT'); name=ABOVE[name]
    elif len(name)==1 and name.isupper(): held.append('SHIFT'); name=name.lower()
    if name==' ': name='SPACE'
    b=bytearray(x for line in range(8) for x in(line<<4,0))
    for n in held+([name] if name else []):
        k=PLAIN.index(n)
        if k>63: b[(0 if k==64 else 6)*2]|=1    # down and right are in the ninth column
        else: b[k//8*2+1]|=1<<k%8
    return bytes(b)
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
        a=self.s.read(2+want+1); assert len(a)==3+want,(len(a),want); self.state=a[:2]; return a[2:-1]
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
    def revision(self): self.say(WHICH); return self.state[1]
    def press(self,names):
        if self.revision()<5: sys.exit('this core cannot take keys over the cable')
        for n in names:
            if n[0]=='@' and len(n)>1: time.sleep(float(n[1:])); continue
            for b in(picture(n),picture('')): self.write(PICTURE,b); time.sleep(.05)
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
    elif a[0]=='revision': print(k.revision())
    elif a[0]=='press': k.press(a[1:])
    elif a[0]=='find': print(' '.join('%06X'%x for x in k.find(a[1].encode())) or 'nowhere')
if __name__=='__main__': main(sys.argv[1:])
