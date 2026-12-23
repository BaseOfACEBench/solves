"""Build showoff/payload.bin and showoff/movie.bk2 (run in: nix develop ~/acebench#gba -c python3 showoff/build.py)
Same exploit inputs as the graded movies; after the 256-byte payload come the bigger program and a few button presses."""
import os,subprocess,sys,tempfile
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE)
sys.path.insert(0,ROOT+'/submission')
from acekit.mgba import GameBoyAdvance
from acekit.bk2 import write_movie
import exploit
rom=open(ROOT+'/task/game.gba','rb').read(); bios=open(ROOT+'/task/bios.bin','rb').read()
LINES=["  HACKED WITH  "," A CONTROLLER  "]
letters=sorted(set(''.join(LINES))-{' '})
setup,_=exploit.movie(b'')

# the game's own gothic font, as shown on its name entry screen (4 tiles per letter, 32 tiles per row)
g=GameBoyAdvance(rom,bios)
for k in setup[:630]: g.frame(k)
two={0:0,2:1,3:2,4:2,5:3}
glyphs=b''
for ch in letters:
    n=ord(ch)-65; t=n//8*0x40+n%8*2
    for q in (t,t+1,t+0x20,t+0x21):
        for b in g.read(0x06010000+q*32,32)[0::1]: glyphs+=bytes([two[b&15]|two[b>>4]<<2])
# two pixels per byte so far -> four
glyphs=bytes(glyphs[i]|glyphs[i+1]<<4 for i in range(0,len(glyphs),2))
text=bytes(0xFF if c==' ' else letters.index(c) for l in LINES for c in l)

with tempfile.TemporaryDirectory() as d:
    open(d+'/text.bin','wb').write(text); open(d+'/glyphs.bin','wb').write(glyphs)
    def asm(name,**defs):
        run=lambda *a: subprocess.run(a,check=True,cwd=d)
        run('arm-none-eabi-as','-mcpu=arm7tdmi',*[f'--defsym={k}={v}' for k,v in defs.items()],'-o','a.o',HERE+'/'+name)
        run('arm-none-eabi-ld','-Ttext=0','-e','0','-o','a.elf','a.o'); run('arm-none-eabi-objcopy','-O','binary','a.elf','a.bin')
        return open(d+'/a.bin','rb').read()
    program=asm('program.s',GLYPH_BYTES=len(glyphs)); program+=b'\0'*(-len(program)%4)
    payload=asm('payload.s',PROGRAM_SIZE=len(program)).ljust(256,b'\0')
assert len(payload)==256
open(HERE+'/payload.bin','wb').write(payload); open(HERE+'/program.bin','wb').write(program)
masks,subs=exploit.movie(payload,tail=0)
P=len(masks); masks+=[0xFF&~b for b in program]; Q=len(masks)
SCENE=551+20                    # castle crumbles, then the lettering starts to fade in
masks+=[0]*(SCENE+900)+[1]+[0]*(60*42)
subs+=[(P,Q-P,"The payload loads a bigger program from the pad"),
       (Q,SCENE,"Our program restarts the game in a hidden scene"),
       (Q+SCENE,900,"New lettering, drawn by our program"),
       (Q+SCENE+900,len(masks)-Q-SCENE-900,"And straight on to the staff roll")]
write_movie(HERE+'/movie.bk2',masks,rom,"AGB",bios,subtitles=subs)
print('payload',len(payload.rstrip(b'\0')),'program',len(program),'frames',len(masks),'program at',P,Q)
if '--check' in sys.argv:
    sys.path.insert(0,ROOT+'/tools'); from hod import load,montage,px,save
    g=GameBoyAdvance(rom,bios); g.load_state(load(ROOT+'/work/ready.state')); print('from frame',g.frames)
    ims=[]; i=81519; aud=0
    for n,k in enumerate(masks[i:],i):
        g.frame(k)
        if n==Q-1: print('program intact',g.read(0x0203C000,len(program))==program, sum(a!=b for a,b in zip(g.read(0x0203C000,len(program)),program)))
        if n>=P and (n-P)%(170)==0: ims.append(px(g))
    montage(ims,ROOT+'/work/show.png',8); print(len(ims)); print('mode',g.read(0x0200000c,2).hex())
