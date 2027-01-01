"""All of programs/ on the whole K2 in an emulator, with its real kernel, chosen from the list and typed into: is on the screen at the end what the
.out files say?   python tests/test_card.py      (needs what tests/k2.sh needs)"""
import subprocess,glob,os,re,sys
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
def screen(at,keys,png='build/shots/last.png'):
    o=subprocess.run(['tests/k2.sh',str(at),png]+keys,capture_output=True,text=True,cwd=R); assert not o.returncode,o.stderr; return [l[2:78].rstrip() for l in o.stdout.split('\n')[2:]]
def main():
    if 'K2EMU' not in os.environ: print('No emulator (K2EMU): not tried.'); return 0
    names=['endless','quiet']+sorted(os.path.basename(p)[:-4] for p in glob.glob(R+'/programs/*.pas')); bad=n=0; left=[]
    for i,name in enumerate(names[2:],2):
        b=f'{R}/programs/{name}'
        if not os.path.exists(b+'.out'): left.append(name); continue
        source=open(b+'.pas').read(); typed=open(b+'.in').read() if os.path.exists(b+'.in') else ''; want=open(b+'.out').read()
        if re.search(r"[^\w\n ./,*?-]",typed): left.append(name); continue        # (letters that tests/keys.py cannot press)
        at=900+10*i+260; keys=['LOAD','@900']+['DOWN']*i+['ENTER','@%d'%at]
        for l in typed.split('\n')[:-1]: keys+=([l] if l else [])+['ENTER']
        s=[l for l in screen(at+len(typed)*16+400,keys) if l]; w=[l.rstrip() for l in want.split('\n') if l.strip()]; n+=1
        if 'gotoxy' in source: s=[l.strip() for l in s]
        if w[0][:5]=='Error': ok='(Turbo Pascal\'s error %s)'%re.findall(r'\d+',w[0])[0] in s
        else:
            e=re.fullmatch(r'(Run-time|I/O) error \w+',w[-1]); w=w[:-1] if e else w; w=[l[j:j+76].rstrip() for l in w for j in range(0,len(l),76)]; body=s[:-1]
            ok=s and (s[-1][:5]=='Line ' if e else 'has ended' in s[-1]) and body and body==w[-len(body):] and len(body)>=min(len(w),20)
        if not ok: bad+=1; print(name+': on the screen',s[-5:],'; wanted',w[-3:])
    s=[l for l in screen(1200,['TOLD']) if l]; n+=1; told=s[:1]==['   1   5   6  10  14  15  19  20']; bad+=not told; told or print('started with a program to run:',s)
    s=[l for l in screen(1700,['LOAD','@900','DOWN','ENTER','@1200','STOP']) if l]; n+=1; ok=s[-1][:8]=='Stopped.'; bad+=not ok; ok or print('RUN/STOP:',s)
    l='/projects/quiet'; s=[l for l in screen(3900,['MAKER','@1100',l,'ENTER','y','ENTER','@2600','ENTER','@2700','ENTER','@3400','RUN='+l+'.pgz'])]; h='I say nothing more.'; n+=1; ok=any(x.strip()==h for x in s); bad+=not ok; ok or print('made there, and started:',s)
    a,b=[[int(x) for l in screen(f,['RUN=/p/step0.pgz']) for x in re.findall(r'(?:upts|e it): *(\d+)','  '+l)] for f in(900,1100)]; n+=1; ok=len(a)==len(b)==2 and b[0]-a[0]==200 and b[1]!=a[1]; bad+=not ok; ok or print('PascalOS, step 0: an interrupt for each picture, and something beside it:',a,b)
    s=[x.strip() for x in screen(1000,['RUN=/p/taken.pgz'])]; n+=1; ok=any('and here it ends' in x for x in s) and not any('never' in x for x in s); bad+=not ok; ok or print('takeover:',s)
    print(f'the whole K2, with its kernel: {n} programs, {bad} wrong; not tried:',', '.join(left) or 'none'); return bad>0
if __name__=='__main__': sys.exit(main())
