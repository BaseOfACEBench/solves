"""Builds the show-off movie: python3 showoff/build.py [--prefix PREFIX.json] [--base 0x0760] [--out showoff]. See README.md."""
import json,sys,os,subprocess,re,argparse
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE)
from acekit.nes import Nes
rv=lambda b:int('{:08b}'.format(b)[::-1],2)
pad=lambda a,b:rv(a)|rv(b)<<8
OUT=os.path.join(ROOT,'work','showbuild')
def first_stage(p):
    """the exploit's own loader: 64 bytes, two a frame, from the end down. Change this if the loader changes."""
    return [pad(p[i],p[32+i]) for i in range(31,-1,-1)]
def assemble():
    os.makedirs(OUT,exist_ok=True)
    subprocess.check_call(['ca65','-I',HERE,'-g','-o',OUT+'/show.o',HERE+'/show.s'])
    subprocess.check_call(['ld65','-C',HERE+'/show.cfg','-Ln',OUT+'/show.lbl','-o',OUT+'/show','-m',OUT+'/show.map',OUT+'/show.o'],cwd=OUT)
    lab={}
    for l in open(OUT+'/show.lbl'):
        a=l.split(); lab[a[2][1:]]=int(a[1],16)
    lab['idx']=lab['ldidx']+1
    f=lambda n:open(f'{OUT}/{n}.bin','rb').read()
    return lab,f
A,B,U,D,L,R=1,2,16,32,64,128
N2=220                          # bytes of the second stage, as in show.s
def even(b): return b+b'\0'*(len(b)%2)
class Show:
    """Plays the prefix, then feeds the payload while watching where the program is. Everything it feeds goes to self.inputs."""
    def __init__(s,prefix,base=0x0760,shots=None,scramble=None):
        s.lab,f=assemble(); s.bin=f; s.rom=open(ROOT+'/task/game.nes','rb').read(); s.e=Nes(s.rom); s.shots=shots; s.dir=SHOTDIR; os.makedirs(f'{ROOT}/work/showshots/{SHOTDIR}',exist_ok=True); s.n=0; s.marks=[]
        d=json.load(open(prefix)); s.poke=d.get('poke')
        s.e.play(d['movie'])
        if s.poke is not None: s.e.write(0x2d,bytes([s.poke]))
        s.e.play(d['tail']); s.inputs=list(d['movie'])+list(d['tail'])
        s.base=base; s.scramble=scramble; s.start=len(s.inputs); s.race=len(d['movie']); s.subs=[tuple(x) for x in d.get('subtitles',[])]
    def r(s,a): return s.e.read(a)[0]
    def f(s,m=0):
        s.e.frame(m); s.inputs.append(m); s.n+=1; assert s.n<9500,'too long'
        if s.shots and s.n>=s.shots[0] and s.n<=s.shots[1] and s.n%s.shots[2]==0: s.shot(f'f{s.n:04d}')
    def shot(s,n): open(f'{ROOT}/work/showshots/{s.dir}/{n}.png','wb').write(s.e.screenshot())
    def mark(s,m): s.marks.append((s.n,m)); print(f'{s.n:5d} {m}',flush=True)
    def boot(s):
        b=s.bin('boot')
        for m in first_stage(b): s.f(m)
        assert s.e.read(s.base,64)==b,'the first stage did not arrive'
        s.n=0; s2=even(s.bin('s2')); h=len(s2)//2; assert h==N2//2,('set N2 in show.s and build.py to',len(s2))
        for i in range(h):
            if i==1 and s.scramble:         # test only: the program must not depend on what the exploit leaves in RAM
                for a in range(2,0x800):
                    if not (0x1e0<=a<0x200 or 0x600<=a<0x700 or s.base<=a<s.base+64 or a in (0x1a,0x1b,0xfc,0xfd,0xfe,0xff)): s.e.write(a,bytes([s.scramble.randrange(256)]))
            s.f(pad(s2[i],s2[h+i]))
        assert s.e.read(0x600,len(s2))==s2,'the second stage did not arrive'
    def stream(s,data,limit=900):
        """feed one chunk through the resident's loader"""
        data=even(data); i=s.lab['idx']
        while s.r(i)==0:
            s.f(0); limit-=1
            assert limit>0,'no stream started'
        assert s.r(i)==len(data),(s.r(i),len(data))
        while s.r(i):
            k=s.r(i); s.f(pad(data[k-2],data[k-1])); limit-=1; assert limit>0,s.state()
    def state(s): return dict(n=s.n,z=s.e.read(0x18,0x30).hex(),idx=s.r(s.lab['idx']),hook=s.e.read(s.lab['go']+1,2).hex(),dst=s.e.read(s.lab['s1']+1,2).hex(),pc=s.e.registers())
    def wait_puppet(s):
        while s.e.read(s.lab['go']+1,2)!=s.lab['p'].to_bytes(2,'little'): s.f(0)
    def packet(s,p):
        ph=0xB8
        for k in range(0,8,2):
            t=0
            while s.r(ph)==k:
                s.f(pad(p[k],p[k+1])); t+=1; assert t<20,('packet stuck',k)
                if k==6 and s.r(0x2c)!=7: break
    def scene(s,sc):
        names={v:k for k,v in sc.marks.items()}
        for i,p in enumerate(sc.out):
            if i in names: s.mark(names[i])
            if p[0]=='fetch':
                d=even(p[2]); s.packet(bytes([p[1]&255,p[1]>>8,len(d),0,0,0,round(0),0x3D])); s.stream(d)
            else: s.packet(p)
P1RUN,P2RUN,CEASE=14,80,215
def fight(t):
    """scene 1: both players, real inputs. They stand where the fireballs from the mouth will land, and
    stop shooting in time: the puppeteer is loaded over the player bullets."""
    a=b=0
    if 4<=t<P1RUN: a|=R
    if 12<=t<P2RUN: b|=R
    if 34<=t<44: a|=A
    if 42<=t<52: b|=A
    if t>=116: f=B if t%8<4 and t<CEASE else 0; a|=U|f; b|=U|f
    return a|b<<8
def fight2(t):
    """scene 2: they drop in below the mouth and keep firing up"""
    f=B if t%4<2 else 0
    return (U|f)|(U|(B-f))<<8 if t>=20 else 0        # they take turns
SHOTDIR='.'                     # folder for screenshots under work/showshots
FIRST=180                       # bytes of F that are fetched before the cursor first moves
def run(prefix,base,shots=None,scramble=None):
    import script
    s=Show(prefix,base,shots,scramble); s.boot(); s.mark('program running'); s.stream(s.bin('h1')); s.stream(s.bin('x1')); s.mark('title card')
    while s.r(0x2c)!=4 or s.r(0xfe)==0: s.f(0)
    s.mark('fight'); t=0
    while s.r(s.lab['idx'])==0:
        s.f(fight(t)); t+=1
        assert t<900,'the players survived the first fight'
    s.mark('both dead'); s.stream(s.bin('p')); s.stream(s.bin('te1'))
    s.stream(s.bin('ext')); s.mark('GAME OVER'); s.wait_puppet()
    f=even(s.bin('f')); k=FIRST; ad=s.lab['fin']
    s.scene(script.menu1([(ad,f[:k]),(ad+k,f[k:])]))
    s.mark('title card again'); s.stream(s.bin('t')[:126])
    while s.r(0xfe)==0 or s.r(0x2c)!=4: s.f(0)
    s.mark('boss again'); t=0
    while s.r(s.lab['idx'])==0:
        s.f(fight2(t)); t+=1
        assert t<600 and 2 not in (s.r(0x90),s.r(0x91)),'the players did not win the second fight'
    s.mark('boss defeated'); s.stream(s.bin('w')); s.stream(s.bin('boss')); s.mark('stage clear'); s.stream(s.bin('ext2'))
    s.wait_puppet()
    s.mark('BOSS GAME OVER'); s.scene(script.menu2()); s.mark('end of input')
    while s.r(0x18)!=6: s.f(0)
    s.mark('ending')
    names={3:'island',4:'credits',5:'last screen'}; last=0
    while last!=5:
        s.f(0)
        if s.r(0x19)!=last: last=s.r(0x19); last in names and s.mark(names[last])
    return s
HOLD=300                        # frames of PRESENTED BY KONAMI at rest; the game restarts after 768
def subtitles(s):
    m={n:s.start+32+t for t,n in s.marks}
    beats=[('program running','The program in RAM loads its second stage'),('title card','It starts the game again at stage 3'),('GAME OVER','GAME OVER. Continue or end?'),
           ('cursor to END','The player chooses END'),('push','The player chooses CONTINUE'),('END again','The player keeps choosing END'),
           ('creep','The player chooses END, quietly'),('rip','END is no longer available'),('start','The player chooses CONTINUE'),('boss defeated','The boss is defeated'),
           ('BOSS GAME OVER','GAME OVER. Continue or end?'),('claw waits','The boss chooses CONTINUE'),('falcon pushes','The boss chooses END'),('claw creeps','The boss chooses CONTINUE'),
           ('falcon pushes again','The boss chooses END'),('falcon rips','CONTINUE is no longer available'),('END','The boss chooses END'),('ending','The end'),('credits','')]
    r=s.subs or [(s.race,10**4,'ACE start')]
    return r+[(s.start,32,'Payload entry')]+[(m[k],240,t) for k,t in beats if t]
if __name__=='__main__':
    ap=argparse.ArgumentParser(); ap.add_argument('--prefix',default=ROOT+'/submission/route.json'); ap.add_argument('--base',type=lambda x:int(x,0),default=0x0760)
    ap.add_argument('--out',default=HERE); ap.add_argument('--shots',type=lambda x:tuple(map(int,x.split(','))),help='FIRST,LAST,STEP: screenshots to work/showshots')
    ap.add_argument('--shotdir',default='.',help='folder under work/showshots')
    a=ap.parse_args(); SHOTDIR=a.shotdir; sys.path.insert(0,HERE); s=run(a.prefix,a.base,a.shots)
    from acekit.bk2 import write_movie
    end=len(s.inputs); s.inputs+=[0]*HOLD; os.makedirs(a.out,exist_ok=True)
    open(a.out+'/payload.bin','wb').write(s.bin('boot')); json.dump(dict(inputs=s.inputs,payload_at=s.start,base=a.base,poke=s.poke,poke_at=s.race if s.poke is not None else None,beats=[(s.start+32+t,m) for t,m in s.marks]),open(a.out+'/inputs.json','w'))
    name='movie.bk2' if s.poke is None else 'movie-POKED.bk2'; write_movie(a.out+'/'+name,s.inputs,s.rom,'NES_US',None,subtitles(s))
    print('payload at input frame',s.start,'; last needed input',end,'; movie',len(s.inputs),'frames')
    if s.poke is not None: print('WARNING: built on a POKE of $2D: movie-POKED.bk2 does not work from power-on')
