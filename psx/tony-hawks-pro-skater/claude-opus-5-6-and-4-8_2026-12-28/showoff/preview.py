"""Runs payload.bin from a tape screen and records it (development only: the payload and the jump are POKED).
    nix develop ~/acebench#psx -c python3 showoff/preview.py [--state S] [--frames N] [--every 60] [--from F] [--out DIR] [--wav]
Writes sheet*.png (one picture every N frames) and optionally audio.wav."""
import sys,json,argparse,wave,os
sys.path.insert(0,'tools'); from thps import *
a=argparse.ArgumentParser(); a.add_argument('--state',default='work/tapescreen2_poke.state'); a.add_argument('--frames',type=int,default=4200)
a.add_argument('--every',type=int,default=60); a.add_argument('--start',type=int,default=0); a.add_argument('--out',default='tmp/showoff/out'); a.add_argument('--wav',action='store_true')
a.add_argument('--sfx',action='store_true'); a.add_argument('--cols',type=int,default=5); a.add_argument('--save'); a.add_argument('--resume')
o=a.parse_args(); os.makedirs(o.out,exist_ok=True)
info=json.load(open('showoff/payload.json')); A=int(info['load_addr'],16); blob=open('showoff/payload.bin','rb').read()
def inject(g):
    g.run(0,40); g.poke(A,blob); tape=g.psx.read(g.u32(GTAPE),0x200); obj=0x8000f800                    # POKE: a fake tape whose destructor is the payload
    g.poke32(obj+0x48,obj+0x300); g.poke32(obj+0x308,0); g.poke32(obj+0x30c,A)
    g.poke32(0x8001cc00,0x0060f809)                   # what the real loader leaves behind
    for i in range(1000):
        if g.u32(STATUS)==8: break
        g.poke(obj,tape)
        g.poke32(obj+0x48,obj+0x300); g.poke32(GTAPE,obj); g.run(X if i<4 else 0,1)
    print('taken over after',i,'frames')
g=open_game()
if o.resume: g.load(o.resume)
else: g.load(o.state); inject(g)
if o.sfx:
    for x in (0x8004b250,0x8004b364,0x8004b464): g.psx.watch_exec(x)
ims=[]; pcm=[]; lab=[]
for f in range(o.frames):
    g.run(0,1)
    if o.wav: pcm.append(g.psx.audio())
    if f>=o.start and f%o.every==0: ims.append(g.psx.screenshot()); lab.append((f,g.u32(STATUS),hex(g.psx.registers()['pc'])))
    if o.sfx:
        for h in g.psx.hits(): print(f,'sfx',hex(h.addr),'id',h.a0,'vol',h.a1&0xffff,'ra',hex(h.ra))
g.psx.screenshot()
for k in range(0,len(ims),40): sheet(ims[k:k+40],f'{o.out}/sheet{k//40}.png',o.cols,300)
print(lab)
if o.save: g.save(o.save)
if o.wav:
    w=wave.open(f'{o.out}/audio.wav','wb'); w.setparams((2,2,44100,0,'NONE','')); w.writeframes(b''.join(bytes(x) for x in pcm)); w.close()
