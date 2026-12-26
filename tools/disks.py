"""Takes old disk images apart:   python tools/disks.py IMAGE FOLDER

.dsk of 160 KB   CP/M 2.2 on a Coleco ADAM: 40 tracks of 8 sectors of 512 bytes, stored in the order 0 5 2 7 4 1 6 3;
                 blocks of 1 KB, the first of them, with the directory, at $3400
.atr             Atari DOS 2: sectors of 128 bytes, the directory in 361 to 368; each sector ends with where the next one is
"""
import os,re,struct,sys
ORDER=(0,5,2,7,4,1,6,3); FIRST=0x3400
TEXT=('PAS','BOX','TXT','BAT','DOC')
def cpm(b):
    b=b''.join(b[t+512*s:t+512*s+512] for t in range(0,len(b),4096) for s in ORDER); parts={}
    for o in range(FIRST,FIRST+2048,32):
        e=b[o:o+32]
        if e[0]>15 or not 33<(e[1]&127)<127: continue
        n=bytes(c&127 for c in e[1:12]).decode('latin1'); parts.setdefault(n[:8].strip()+'.'+n[8:].strip(),[]).append((e[12]+32*e[14],e[15],e[16:32]))
    for n,x in parts.items():
        d=b''
        for _,records,blocks in sorted(x): d+=b''.join(b[FIRST+k*1024:FIRST+k*1024+1024] for k in blocks if k)[:records*128]
        yield n,d.split(b'\x1a')[0] if n.endswith(TEXT) else d
def atari(b):
    assert struct.unpack_from('<H',b,4)[0]==128,'only single density'
    b=b[16:]; sector=lambda n:b[(n-1)*128:n*128]
    for s in range(361,369):
        for i in range(0,128,16):
            e=sector(s)[i:i+16]
            if not e[0]&0x40 or e[0]&0x80: continue
            count,k=struct.unpack_from('<HH',e,1); d=b''
            while k and count: z=sector(k); d+=z[:z[127]]; k=(z[125]&3)<<8|z[126]; count-=1
            n=e[5:13].decode('latin1').strip()+'.'+e[13:16].decode('latin1').strip()
            yield n,d.replace(b'\x9b',b'\n') if n.endswith(TEXT) else d
if __name__=='__main__':
    image,folder=sys.argv[1:]; b=open(image,'rb').read(); os.makedirs(folder,exist_ok=True)
    for n,d in (atari if b[:2]==b'\x96\x02' else cpm)(b):
        n=re.sub(r'[^\w.-]','_',n); open(os.path.join(folder,n),'wb').write(d); print(f'{len(d):7} {n}')
