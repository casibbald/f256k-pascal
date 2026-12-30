"""Shapes drawn with letters, as a file for loadsprites (the same as SuperBASIC's and Deluxe Paint's):   python tools/make_sprites.py IN.txt OUT.bin

A line that begins with ; is a remark; the one with "." in it says which letter is which colour.  A shape: its name, then its lines, 8, 16, 24 or 32 of them."""
import re,sys
def main(a,b):
    colour={'.':0}; shapes=[]
    for l in open(a):
        l=l.rstrip('\n')
        if l[:1]==';': colour.update({k:int(v,16) for k,v in re.findall(r'\b([A-Z]) ([0-9A-F]{2})\b',l)}) if '. nothing' in l else None
        elif re.fullmatch(r'[A-Z.]+',l): shapes[-1].append(l)
        elif l: shapes.append([])
    o=b'\x11'
    for s in shapes: n=len(s); assert n in(8,16,24,32) and all(len(l)==n for l in s),(n,{len(l) for l in s}); o+=bytes([n//8-1,0])+bytes(colour[c] for l in s for c in l)
    open(b,'wb').write(o+b'\x80'); print(b+':',len(shapes),'shapes,',len(o)+1,'bytes')
if __name__=='__main__': main(*sys.argv[1:])
