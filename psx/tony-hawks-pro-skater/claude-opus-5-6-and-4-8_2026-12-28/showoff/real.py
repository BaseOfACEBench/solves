"""Plays the payload in the real chain (work/fast2_final.state: real inputs only) through the loader, to the end of the credits.
    nix develop ~/acebench#psx -c python3 showoff/real.py [frames after the jump]
Writes tmp/showoff/real/{sheet*.png,audio.wav} and prints when each part starts, counted from the payload's first instruction."""
import sys,os,wave; sys.path.insert(0,'tools'); from thps import *; import loader
N=int(sys.argv[1]) if len(sys.argv)>1 else 22200; O='tmp/showoff/real'; os.makedirs(O,exist_ok=True)
sym={l.split()[2]:int(l.split()[0],16) for l in open('showoff/build/payload.sym')}
blob=open('showoff/payload.bin','rb').read(); A=0x8000c000; exe=open('work/disc/SLUS_008.60','rb').read()[0x800:]
g=open_game(); g.load('work/fast2_final.state'); m=loader.inputs(blob,A)
for a in (A,0x8004fe28,0x8005bc34): g.psx.watch_exec(a)
g.play(m); start=None; hits=[(len(g.log),h.addr) for h in g.psx.hits()]; print('loader frames',len(m),'hits',[(f,hex(a)) for f,a in hits]); g.psx.audio()
w=wave.open(O+'/audio.wav','wb'); w.setparams((2,2,44100,0,'NONE','')); ims=[]; late=[]; last=None; cs=None
for f in range(1,N+1):
    g.run(0,1); w.writeframes(bytes(g.psx.audio()))
    for h in g.psx.hits():
        print(f,'exec',hex(h.addr),flush=True)
        if h.addr==0x8004fe28: cs=f
    if cs is None:
        v=(g.u32(sym['state']),g.u32(sym['step'])) if f>720 else None
        if v!=last: print(f,'state,step',v,flush=True); last=v
        if f%60==0: ims.append(g.psx.screenshot())
    elif f%600==0: late.append(g.psx.screenshot())
    if cs and f==cs+300:
        t=g.psx.read(0x80010000,0x758ac); print('payload changed',g.psx.read(A,len(blob))!=blob,'code words changed',sum(t[i:i+4]!=exe[i:i+4] for i in range(0,len(t),4)),'SFX/music level',g.u32(0x800d13cc),g.u32(0x800d13d0),flush=True)
w.close(); sheet(ims[:36],O+'/sheet0.png',6,300); sheet(ims[36:],O+'/sheet1.png',6,300)
if late: sheet(late,O+'/credits.png',8,220)
