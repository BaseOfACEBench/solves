"""Plays showoff/movie.bk2 from power-on and prints when the payload, the credits and the main menu after them start.
    nix develop ~/acebench#psx -c python3 showoff/check_movie.py"""
import sys; sys.path.insert(0,'tools'); from thps import *
from acekit.bk2 import read_movie
from acekit.task import Task
t=Task.load('task'); r=read_movie(open('showoff/movie.bk2','rb').read(),t.rom,t.console,1000000,t.bios); m=list(r if isinstance(r,(list,tuple)) and isinstance(r[0],int) else getattr(r,'inputs',r[0] if isinstance(r,tuple) else r))
g=open_game(); print('frames',len(m)); A=0x8000c000; blob=open('showoff/payload.bin','rb').read(); ims=[]; got=False
for a in (A,0x8004fe28,0x8005bc34): g.psx.watch_exec(a)
for f,x in enumerate(m):
    g.run(x,1)
    for h in g.psx.hits(): print('frame',f,'exec',hex(h.addr),flush=True); got|=h.addr==A
    if got and f%60==0 and len(ims)<64 or f==len(m)-1: ims.append(g.psx.screenshot())
print('payload unchanged',g.psx.read(A,len(blob))==blob); sheet(ims,'tmp/showoff/real/movie.png',8,220)
