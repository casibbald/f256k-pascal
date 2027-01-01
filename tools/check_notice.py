"""Is everybody named whose work is in PascalOS?  (R11 in pascalos/PRD.md)        python tools/check_notice.py

It finds forgotten papers, not copied lines: pascalos/BORROWED.md has the rules."""
import os,re,sys
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','pascalos')
def main():
    bad=[]; notice=open(P+'/NOTICE',encoding='utf8').read()
    for d in sorted(os.listdir(P+'/third_party')):
        t=f'{P}/third_party/{d}'
        if not os.path.exists(t+'/LICENSE'): bad.append(d+' has no LICENSE')
        elif re.sub(r'\s+',' ',open(t+'/LICENSE',encoding='utf8').read()).strip() not in re.sub(r'\s+',' ',notice): bad.append(f'the licence of {d} is not in NOTICE')
        if not re.search(rf'^{d}: ',notice,re.M): bad.append(d+' is not named in NOTICE')
        for f in os.listdir(t):
            if f.endswith(('.s','.asm','.c','.pas')) and not re.search(r'copyright|\(c\)|license',open(f'{t}/{f}',encoding='utf8').read()[:1500],re.I) and f!='main.s': bad.append(f'{d}/{f} does not say whose it is')
    for r,_,F in os.walk(P):
        for f in F:
            if f.endswith(('.pas','.s','.asm','.inc','.c')) and re.search(r'GNU General Public|GPL',open(f'{r}/{f}',encoding='utf8',errors='replace').read()[:3000]): bad.append(f'{f} speaks of the GPL')
    print('\n'.join(bad) or 'everybody is named'); return bool(bad)
if __name__=='__main__': sys.exit(main())
