"""python3 showoff/replay.py: plays showoff/movie.bk2 from power-on and checks it: no pokes, nothing but the movie's own inputs."""
import json,inspect
from acekit import bk2; from acekit.nes import Nes
rom=open('task/game.nes','rb').read(); m=bk2.read_movie(open('showoff/movie.bk2','rb').read(),rom,'NES_US',1000000)
inp=list(m)
d=json.load(open('showoff/inputs.json')); p=open('showoff/payload.bin','rb').read(); at=d['payload_at']
print('movie frames',len(inp),'same as inputs.json',list(inp)==d['inputs'],'poke',d['poke'])
e=Nes(rom); e.watch_payload(0x760,p); e.play(inp[:at+32]); print('payload in RAM',e.read(0x760,64)==p); e.play(inp[at+32:at+40]); print('payload entered',bool(e.payload_entered()))
e.play(inp[at+40:]); open('work/showshots/replay-end.png','wb').write(e.screenshot())
