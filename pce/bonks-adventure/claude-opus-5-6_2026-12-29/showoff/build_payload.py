"""Assemble showoff/scene.s into showoff/payload.bin (loaded at $2800, entered there with irqs off). Usage: tools/py python3 showoff/build_payload.py [COUNT]
COUNT = number of times Bonk walked away from the rising volcano in the movie (default: the constant in scene.s)."""
import os,subprocess,sys,tempfile
D=os.path.dirname(os.path.abspath(__file__)); INC=os.path.join(D,'..','tools','scn')
CFG="""MEMORY{
 IMG: start=$2800,size=$1000,file=%O;
 BOOTR: start=$3805,size=$400,file="";
 MORER: start=$3a00,size=$200,file="";
 MIDR: start=$3105,size=$c0,file="";
 DATAR: start=$3335,size=$d0,file="";
 MAINR: start=$3ca0,size=$230,file="";
}
SEGMENTS{
 STUB: load=IMG,type=rw;
 TEXT: load=IMG,start=$28a0,type=rw;
 LOW: load=IMG,start=$2c9c,type=rw;
 MAIN: load=IMG,run=MAINR,type=rw,define=yes;
 MID: load=IMG,run=MIDR,type=rw,define=yes;
 DATA: load=IMG,run=DATAR,type=rw,define=yes;
 BOOT: load=IMG,run=BOOTR,type=rw,define=yes;
 MORE: load=IMG,run=MORER,type=rw,define=yes;
}
"""
def sun():
    """A quarter of the sun as showoff/sun.inc: 32x32 pixels, colours 1 (rim), 2, 3 (middle), four 16x16 cells, planes 0 and 1."""
    def px(x,y):
        d=((31.5-x)**2+(31.5-y)**2)**.5
        return 0 if d>31.6 else 1 if d>28.5 else 2 if d>21 else 3
    o=[]
    for cy in (0,16):
        for cx in (0,16):
            for pl in (0,1):
                for y in range(16): v=sum(((px(cx+x,cy+y)>>pl)&1)<<(15-x) for x in range(16)); o+=[v&255,v>>8]
    leaf=["................","................","............##..","..........####..",".......######...",".....#######....","...########.....","..#######.......",".#####..........",".##............."]+["."*16]*6
    star=["#......##......#",".##....##....##.","..##...##...##..","...##.####.##...","....########....","....########....","...##########...","################","################","...##########...","....########....","....########....","...##.####.##...","..##...##...##..",".##....##....##.","#......##......#"]
    def pl(g): return [b for r in g for v in [sum((c=='#')<<(15-i) for i,c in enumerate(r))] for b in (v&255,v>>8)]
    z=[0]*32; fx=z+z+pl(leaf)+z+pl(star)*2+z+z
    return 'SUNPIC: .byte '+','.join(map(str,o))+'\nFXPIC: .byte '+','.join(map(str,fx))+'\n'
def build(count=None,src=None,info=False):
    s=src or open(D+'/scene.s').read()
    with tempfile.TemporaryDirectory() as t:
        open(t+'/a.s','w').write(s); open(t+'/sun.inc','w').write(sun()); open(t+'/l.cfg','w').write(CFG)
        d=['-D','COUNT=%d'%count] if count else []
        for c in (['ca65',*d,'-I',INC,'-I',D,'-I',t,'-l',t+'/a.lst','-o',t+'/a.o',t+'/a.s'],['ld65','-C',t+'/l.cfg','-o',t+'/a.bin','-m',t+'/map',t+'/a.o']):
            r=subprocess.run(c,capture_output=True,text=True)
            if r.returncode or info: print(r.stdout+r.stderr)
            if r.returncode: raise SystemExit(1)
        m=open(t+'/map').read()
        if info: print(m[m.index('Segment list'):m.index('Exports list')])
        sz={l.split()[0]:int(l.split()[3],16) for l in m[m.index('Segment list'):].splitlines()[4:11]}
        print(sz) if info else 0; assert sz['STUB']<=0x80 and sz['TEXT']<=0x280 and sz['LOW']<=0xe4,sz
        b=open(t+'/a.bin','rb').read(); assert len(b)<=4096
        return b
if __name__=="__main__":
    b=build(int(sys.argv[1]) if len(sys.argv)>1 else None,info=True); open(D+'/payload.bin','wb').write(b); print(len(b),'bytes -> showoff/payload.bin')
