"""python3 showoff/check_frames.py DIR: replays DIR/inputs.json and lists pictures that look wrong: single frames that differ from both
neighbours while the neighbours agree, and pictures that go dark halfway down. During the credits every picture must be
the one before, or that moved up one line, with new text only in the bottom 24 lines. Also prints loudness per second."""
import json,sys,os,numpy as np
from acekit.nes import Nes
d=json.load(open(sys.argv[1]+'/inputs.json')); e=Nes(open('task/game.nes','rb').read()); P=d['payload_at']+32; e.play(d['inputs'][:P]); a=b=None; odd=[]; half=[]; bad=[]; ncr=0; cr=[f-P for f,n in d['beats'] if n=='credits'][0]; rms=[]; beats=[(f-P,n) for f,n in d['beats']]
name=lambda t:[n for f,n in beats if f<=t][-1] if t>=beats[0][0] else 'start'
os.makedirs('work/showshots/odd',exist_ok=True); pb=None
for i,m in enumerate(d['inputs'][P:]):
    e.frame(m); x=e.pixels() if callable(e.pixels) else e.pixels; c=np.frombuffer(bytes(x),np.uint8).reshape(e.HEIGHT,256,-1)[:,:,:3].astype(np.int16); s=e.screenshot()
    au=np.frombuffer(bytes(e.audio() if callable(e.audio) else e.audio),np.int16); rms.append(float(au.astype(float).std()) if len(au) else 0)
    if a is not None:
        n1=int((a!=b).any(2).sum()); n2=int((b!=c).any(2).sum()); n3=int((a!=c).any(2).sum())
        if min(n1,n2)>200 and n3<min(n1,n2)*.3: odd.append((i-1,name(i-1),n1,n2,n3)); open(f'work/showshots/odd/o{i-1:05d}.png','wb').write(pb)
        L=lambda q:(q.max(2)>40).any(1)
        lb,la,lc=L(b),L(a),L(c); 
        if la.any() and lb.any() and la.nonzero()[0].max()-lb.nonzero()[0].max()>40: half.append((i-1,name(i-1)))
    if b is not None and i>cr+8:
        ncr+=1; same=(b==c).all(); up=(b[1:-24]==c[:-25]).all()
        if not (same or up): bad.append(i)
    a,b,pb=b,c,s
print('frames',len(rms),'odd single frames',len(odd)); [print('  ',o) for o in odd[:60]]; print('bottom vanishes at',half[:40]); print('credits: pictures checked',ncr,'wrong scroll or garbage',len(bad),bad[:20])
for t in range(0,len(rms),600): print(t,' '.join(f'{np.mean(rms[k:k+60]):.0f}' for k in range(t,min(t+600,len(rms)),60)))
