"""Robustness test for the show: python3 showoff/check_show.py submission/route.json. The other prefixes are POKED: they only supply other leftovers."""
import sys,json,random,hashlib,io,contextlib; sys.path.insert(0,'showoff')
import build; from build import *
R=ROOT+'/work/stageb2/'; real=sys.argv[1]; build.SHOTDIR='robust'
def play(name,scr=None):
    d=json.load(open(name)); steps=[(d['movie'],d.get('pokes') or []),(d.get('mid') or [],d.get('pokes2') or [])]
    if isinstance(d.get('poke'),int): steps[0][1].append([0x2d,d['poke']])
    json.dump(dict(movie=[],tail=[]),open(OUT+'/empty.json','w')); o=Show.__init__
    def init(s,*a,**k):
        o(s,*a,**k)
        for m,p in steps:
            s.e.play(m)
            for x,v in p: s.e.write(x,bytes([v]))
        s.e.play(d['tail'])
    Show.__init__=init
    try:
        with contextlib.redirect_stdout(io.StringIO()): s=run(OUT+'/empty.json',0x760,None,scr)
    finally: Show.__init__=o
    return s
# Pictures 30 frames after these beats, without the rows that show scores. The island's shoreline (rows 150-159) shimmers with the frame
# counter, so it is compared as the set of pictures it goes through. PHASE k adds k to the frame counter in both fights (a poke, test only):
# the stage changes its palette every 8 frames, and that must never reach a menu.
MARKS=('GAME OVER','BOSS GAME OVER','claw looks','island','last screen'); PHASE=0
_mark=Show.mark; _f=Show.f
def mark(s,m):
    _mark(s,m); s.due={**getattr(s,'due',{}),s.n+30:m}
    if m in ('both dead','boss defeated') and PHASE: s.e.write(0x1a,bytes([(s.r(0x1a)+PHASE)&255]))
def f(s,m=0):
    _f(s,m); k=getattr(s,'due',{}).pop(s.n,None); g=[v for v,n in s.marks if n=='island']
    if not hasattr(s,'pics'): s.pics={}; s.shore=set()
    if k in MARKS or g and s.n<=g[0]+80:
        w=bytes(s.e.pixels() if callable(s.e.pixels) else s.e.pixels); r=1024
        if g and s.n<=g[0]+80: s.shore.add(w[150*r:160*r])
        if k in MARKS: s.pics[k]=hashlib.md5(w[96*r:150*r]+w[160*r:] if k=='island' else w[96*r:]).hexdigest()
Show.mark=mark; Show.f=f
ref=None; allok=True
L=[('real',real,None,0)]+[(n,R+f'built_{n}.json',None,0) for n in ('basesB2_0','basesB2_2','semip_0','wins4_9_0_42_1')]+[('old poked',ROOT+'/work/stageb/out_kill_03_3.json',None,0)]+[(f'real, scrambled RAM {i}',real,random.Random(i),0) for i in range(6)]+[(f'real, frame counter +{k}',real,None,k) for k in range(1,8)]
for i,(n,p,r,PHASE) in enumerate(L):
    try: s=play(p,r)
    except Exception as x: print(n,'FAIL',repr(x)[:300],flush=True); allok=False; continue
    m=dict((k,v) for v,k in s.marks); [s.f(0) for _ in range(40)]; q=[s.pics[k] for k in MARKS]+[s.shore]; ref=ref or q; ok=[a==b for a,b in zip(q,ref)]; allok&=all(ok); s.shot(f'v{i:02d}'); print(n,'END selected',m['END selected'],'last screen',m['last screen'],'PASS' if all(ok) else ('DIFFERS',dict(zip(MARKS+('shore',),ok)),len(s.shore)),flush=True)
print('ALL PASS' if allok else 'NOT ALL PASS')
