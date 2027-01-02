"""A card image for an emulator:   python machines/f256k2/tests/card.py PASCAL.pgz IMAGE      the program (in /P too, which is quicker to type) and programs/"""
import glob,os,struct,sys
from pyfatfs.PyFat import PyFat; from pyfatfs.PyFatFS import PyFatFS
pgz,img=sys.argv[1:3]; size=48*1024*1024; part=img+'.part'; here=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..','programs')
open(part,'wb').truncate(size); f=PyFat(); f.mkfs(part,fat_type=PyFat.FAT_TYPE_FAT32,size=size,label='K2TEST')
try: f.close()
except Exception: pass
fs=PyFatFS(part,encoding='ascii')
for d in('/P','/Applications','/Applications/Programming','/Applications/Programming/Pascal','/Applications/Programming/Pascal/Examples','/Projects'): fs.makedir(d)
def put(to,b):
    with fs.openbin(to,'w') as o: o.write(b)
b=open(pgz,'rb').read(); put('/P/p.pgz',b); put('/Applications/Programming/Pascal/pascal.pgz',b)
s=os.path.join(os.path.dirname(os.path.abspath(pgz)),'pascalc.pgz')
if os.path.exists(s): put('/P/c.pgz',open(s,'rb').read())
s=s.replace('pascalc','psh')
if os.path.exists(s):
    put('/P/h.pgz',open(s,'rb').read()); put('/P/t.sh',b'mkdir /w; cd /w; git init; git config user.name Ana; git config user.email a@b\nfor i in 1 2; do echo "line $i" >> a.txt; git add .; git commit -m "Number $i"; done\ngit log --oneline | wc -l\necho more >> a.txt; git status; git diff; cat a.txt | grep 2\nls -l; cp /P/h.pgz big; ls -l big; cat a.txt a.txt > twice; wc twice; rm -r .git; date\n')
s=os.path.join(os.path.dirname(os.path.abspath(pgz)),'start.pgz')
if os.path.exists(s): put('/P/s.pgz',open(s,'rb').read())
for s in glob.glob(os.path.join(os.path.dirname(os.path.abspath(pgz)),'os','*.pgz')): put('/P/'+os.path.basename(s),open(s,'rb').read())
for p in sorted(glob.glob(here+'/*.pas')+glob.glob(here+'/*.inc')+glob.glob(here+'/*.bin')): put('/Applications/Programming/Pascal/Examples/'+os.path.basename(p),open(p,'rb').read())
for top,to in ((here+'/shapes','Examples/shapes'),(here+'/../units','Units'),(here+'/../machines/f256k2/units','Units')):
    for d,_,files in sorted(os.walk(top)):
        at='/Applications/Programming/Pascal/'+to+('' if d==top else '/'+os.path.relpath(d,top)); fs.makedir(at,recreate=True)
        for n in sorted(files): put(at+'/'+n,open(d+'/'+n,'rb').read())
put('/Projects/endless.pas',b"program Endless;\nvar\n  n: integer;\nbegin\n  repeat\n    n := n + 1;\n    write(n:7)\n  until false\nend.\n")
put('/Projects/quiet.pas',b"program Quiet;\nbegin\n  writeln('I say nothing more.');\n  while true do\nend.\n")
fs.close(); p=open(part,'rb').read(); m=bytearray(512*2048); m[446:462]=struct.pack('<B3sB3sII',0,b'\xfe\xff\xff',12,b'\xfe\xff\xff',2048,len(p)//512); m[510:512]=b'\x55\xaa'
open(img,'wb').write(m+p); os.remove(part)
