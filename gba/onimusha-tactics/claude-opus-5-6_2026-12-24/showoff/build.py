"""Builds payload.bin (256 bytes) and stage2.bin (what is typed after it: code, live text, script).
Run: nix develop ~/acebench#gba -c python3 showoff/build.py [ROM]     Needs only the assembler; the ROM is read to check the addresses of the staff roll."""
import functools,os,subprocess,sys,tempfile
H=os.path.dirname(os.path.abspath(__file__))
SONG=0x70                               # music under the live text
# an empty text line would make the game clear memory without end: use spaces
LIVE=["Nobunaga is undefeated.","","These letters are typed","into the running game","with its buttons.","","Now typing an ending..."]
CRED,CREDEND=0x0863bdf4,0x0863c881      # ROM script: leaves and staff roll, up to the last pause
def line(s): assert 0<len(s)<=24,s; return b'\x1b\x04\x1b'+s.encode()+b'\x1b\0\x1b'
def at(row,s): assert 0<len(s)<=24,s; return bytes([0x1b,3,3,row,0x1b])+s.encode()+b'\x1b\0\x1b'
def raw(*b): return b'\x1b'+bytes(b)+b'\x1b'
def para(*l): return b''.join(map(line,l))
def card(row,*l): return b''.join(at(row+2*i,s) for i,s in enumerate(l))
# script codes (handlers at 0x08781138): 01 wait for A; 02 n wait; 03 col row text; 04 text scrolls in; 05 n scroll on; 08/09 n leaves on/off;
# 0a song; 0b/0c music fades out; 0d 1/0 scroll window on/off; 0e, 0f picture in, out; 10, 11 fixed text out, in; 12 n picture; 00 end
SCRIPT=(raw(0x0d,1,0x0a,0x72)
  +para("It is a well-known fact","that a hero must defeat","Nobunaga to see the end.")+raw(5,6)
  +para("However, it is not","generally known that","using an item that does","not exist is enough.")+raw(5,6)
  +para("None of these words are","in the game. All of them","came in by controller.")+raw(5,8)
  +b'\x1c'
  +raw(5,11,9,5,2,60,5,1,0x0d,0,0x0f,0x12,2,0x0a,0x70,0x0e,0x11)
  +card(8,"You did not defeat me.")+raw(0x10,2,60,0x11)
  +card(8,"You skipped me.")+raw(0x10,2,120,0x11)
  +card(8,"Next time, fight me.")+raw(0x10,2,180,0x11)
  +card(8," "*24)+raw(2,60,0x0f,0x12,0xff,0x0d,1,0x0a,0x80,2,60,8,0,0x0c,5,5,1,0x0d,0,0)+b'\x1d')
SCRIPT=SCRIPT.replace(b'\x1b\x1b',b'')
def asm(src,**d):
    with tempfile.TemporaryDirectory() as t:
        subprocess.run(['arm-none-eabi-as','-mcpu=arm7tdmi','-o',t+'/o']+['--defsym=%s=%d'%k for k in d.items()]+[H+'/'+src],check=True)
        base='0x02000000' if src=='payload.s' else '0x02020100'
        subprocess.run(['arm-none-eabi-ld','-Ttext='+base,'-o',t+'/e',t+'/o'],check=True); subprocess.run(['arm-none-eabi-objcopy','-O','binary',t+'/e',t+'/b'],check=True); return open(t+'/b','rb').read()
@functools.cache
def build():
    n=0
    for _ in range(3):                  # the toggle after the code depends on its length
        code=asm('stage2.s',CRED=CRED,CREDEND=CREDEND,COL0=3,ROW0=2,FLAG0=1+2*(n&1)); n=len(code)
    code=asm('stage2.s',CRED=CRED,CREDEND=CREDEND,COL0=3,ROW0=2,FLAG0=1+2*(n&1))
    p=asm('payload.s',S2LEN=n,SONG=SONG); assert len(p)<=256,len(p); assert all(len(l)<=26 for l in LIVE)
    return p.ljust(256,b'\0'),code,'\n'.join(LIVE).encode()+b'\0'+SCRIPT
def keys(b,start=0):
    """one mask per byte: byte | R | L for every second byte"""
    return [0x100|((i+start)&1)<<9|c for i,c in enumerate(b)]
INIT=40                                 # idle frames: clearing RAM and the start-up code need about 13
GAP=6                                   # idle frames while the second stage sets up its screen
def after(): p,c,t=build(); return [0]*INIT+keys(c)+[0]*GAP+keys(t,len(c))
if __name__=='__main__':
    p,c,t=build(); open(H+'/payload.bin','wb').write(p); open(H+'/stage2.bin','wb').write(c+t)
    print('payload',len(p.rstrip(b'\0')),'stage 2 code',len(c),'text and script',len(t),'frames after the payload until the scene',len(after()))
