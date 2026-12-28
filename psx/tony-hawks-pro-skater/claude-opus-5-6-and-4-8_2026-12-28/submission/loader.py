"""Loader stage: turns any payload into pad input, once the game executes the raw pad buffer at 0x800c0d20.

    from loader import inputs
    masks = inputs(payload, 0x80100000)      # one acekit mask per frame

Where it goes: masks[0] IS the X press on the tape screen (X must be up on the frame before). It presses X+Square and
sets the sticks, because the buffer must already hold valid code when the game reacts, which may be on the same frame or
the next. The first GUARD masks are the same harmless instruction, so the takeover may come on any of those frames.
The pad must be in analog mode, and the masks must follow each other with no gap.

Needs at entry: v1 = 0x800c0d20 and a valid sp. No other register is used. See notes/loader.md.
"""
import struct
BUF=0x800c0d20
GUARD=6
T=0x8001cc00            # where `j` with a low half of 0x7300 goes
LOADER=0x8000f040       # free kernel RAM, never executed by BIOS or game
FRAME_BYTES=6; CHUNK=254

def pad(w0,w1):
    """The mask that makes the pad buffer hold w0 (low half is always 0x7300) and w1 (no byte may be 0xff)."""
    assert w0&0xffff==0x7300, hex(w0)
    b=struct.pack('<I',w1); assert 255 not in b, hex(w1)
    m=~(w0>>16)&0xffff
    for i,v in enumerate(b):
        if v>=128: v+=1                     # BizHawk rounds places above 128 down by one
        m|=(v^128)<<(32+8*i)
    return m

R={n:i for i,n in enumerate('zero at v0 v1 a0 a1 a2 a3 t0 t1 t2 t3 t4 t5 t6 t7 s0 s1 s2 s3 s4 s5 s6 s7 t8 t9 k0 k1 gp sp fp ra'.split())}
def I(op,rt,rs,imm): return op<<26|R[rs]<<21|R[rt]<<16|imm&0xffff
def RR(fn,rd,rs,rt,sa=0): return R[rs]<<21|R[rt]<<16|R[rd]<<11|sa<<6|fn
def J(a,op=2): return op<<26|(a>>2)&0x3ffffff
ADDIU,ANDI,ORI,XORI,LUI,LB,LW,LHU,SH,SW,BEQ,BNE=9,12,13,14,15,32,35,37,41,43,4,5
LOOP=J(BUF)
EVICT=J(0x80053c04)      # game code `jalr v1; addu a0,a2,a0`: back to BUF, and pushes the old 0x8001cc00 out of the i-cache
HOLD=0x3fff7300         # lui ra,0x7300: only X and Square pressed

def stage1():
    """word0 only (imm = 0x7300), word1 = LOOP. Writes `jalr v1` (0x0060f809) to T. Each step may repeat any number of times."""
    k=0x7300
    w=[I(LB,'t0','v1',k),               # [0x800c8020] = 0xe8 -> ffffffe8 (constant data)
       k|R['t0']<<16,                   # sll t6,t0,12    -> fffe8000
       I(ADDIU,'t1','t6',k), I(ADDIU,'t2','t1',k), I(ADDIU,'t3','t2',k), I(ADDIU,'t4','t3',k),   # -> 00004c00
       I(XORI,'t5','t4',k),             # 00003f00
       I(ADDIU,'t7','t5',k),            # 0000b200
       I(LW,'t9','t7',k),               # [0x12500] = 0060f809 = jalr v1 (game code)
       I(ADDIU,'t1','zero',k), I(ADDIU,'t2','t1',k), I(ADDIU,'t3','t2',k),   # 00015900
       I(SW,'t9','t3',k)]               # [0x1cc00] = jalr v1
    return [pad(x,LOOP) for x in w[:-1]]+[pad(w[-1],EVICT)]

def const(reg,v,tmp='t0',tmp2='t1'):
    """Instructions (no 0xff bytes, may repeat) for reg = v."""
    for d in (0,1,0x100,0x101):
        u=(v-d)&0xffffffff
        if 255 not in struct.pack('<I',u):
            return [I(LUI,tmp,'zero',u>>16),I(ORI,tmp2,tmp,u),I(ADDIU,reg,tmp2,d)]
    raise ValueError(hex(v))

def loader_code():
    """s2 = destination, s3 = entry, s4 = 0x800c0000. Frames: header (buttons = n data frames, sticks = XOR key),
    then n frames of 2 button bytes + 4 stick bytes. n = 0 ends: FlushCache, jump to s3."""
    A=LOADER; c=[]; lab={}; fix=[]
    def L(n): lab[n]=A+4*len(c)
    def e(w): c.append(w)
    def b(op,rs,rt,n): fix.append((len(c),n)); e(I(op,rt,rs,0))
    def j(n,op=2): fix.append((len(c),n)); e(op<<26)
    L('chunk'); j('get',3); e(RR(0x21,'s5','zero','zero'))      # i = 0
    b(BEQ,'v0','zero','done'); e(RR(0x21,'s6','v0','zero'))     # n
    e(RR(0x21,'s7','a0','zero'))                                # key
    L('data'); j('get',3); e(I(ADDIU,'s5','s5',1))
    e(RR(0x26,'a0','a0','s7'))
    e(I(SH,'v0','s2',0)); e(I(SH,'a0','s2',2)); e(RR(2,'a0','zero','a0',16)); e(I(SH,'a0','s2',4))
    b(BEQ,'s5','s6','chunk1'); e(I(ADDIU,'s2','s2',6))
    j('data'); e(0)
    L('chunk1'); j('chunk'); e(0)
    L('get'); e(I(SH,'zero','s4',0xd20))                        # wait until the vblank handler rewrites the buffer
    L('wait'); e(I(LHU,'v0','s4',0xd20)); e(0)
    b(BNE,'v0','zero','got'); e(I(LHU,'v0','s4',0xd22))
    j('wait'); e(0)
    L('got'); e(I(LW,'a0','s4',0xd24)); e(RR(8,'zero','ra','zero')); e(0)
    L('done'); e(I(ADDIU,'t2','zero',0xa0)); e(RR(9,'ra','t2','zero')); e(I(ADDIU,'t1','zero',0x44))   # FlushCache
    e(RR(8,'zero','s3','zero')); e(0)
    for k,n in fix:
        c[k]|= J(lab[n],0) if c[k]>>26 in (2,3) else ((lab[n]-(A+4*k+4))>>2)&0xffff
    return c

def stage2(addr,entry):
    """word0 = `j T`, word1 = any instruction (in the delay slot; it runs many times)."""
    w=[I(LUI,'t7','zero',0x8001)]; hi=None
    for k,x in enumerate(loader_code()):
        o=LOADER+4*k-0x80010000; r='t1'
        if x==0: r='zero'
        elif x>>16==0: w.append(I(ORI,'t1','zero',x))
        else:
            if x>>16!=hi: hi=x>>16; w.append(I(LUI,'t0','zero',hi))
            if x&0xffff: w.append(I(ORI,'t1','t0',x))
            else: r='t0'
        w.append(I(SW,r,'t7',o))
    w+=const('s2',addr)+const('s3',entry)+[I(LUI,'s4','zero',0x800c)]
    # The first frame keeps word1 = LOOP: if the interrupt comes between word0 and word1, the old word0 is followed by the
    # new word1, so that must still be a jump. (Later frames are safe: word1 is in the delay slot of `j T`.)
    return [pad(J(T),LOOP)]+[pad(J(T),x) for x in w]+[pad(I(LUI,'t7','zero',0x7300),J(LOADER))]

def data(blob):
    blob+=bytes(-len(blob)%FRAME_BYTES); out=[]
    fr=[blob[i:i+6] for i in range(0,len(blob),6)]
    frame=lambda h,w: pad(h<<16|0x7300,w)
    for c in range(0,len(fr),CHUNK):
        q=fr[c:c+CHUNK]; key=bytearray()
        for col in range(2,6):                                  # a key byte that makes no 0xff: always exists for <=254 values
            bad={f[col]^255 for f in q}|{255}; key.append(next(x for x in range(256) if x not in bad))
        out.append(frame(len(q),int.from_bytes(key,'little')))
        for f in q: out.append(frame(f[0]|f[1]<<8,int.from_bytes(bytes(a^b for a,b in zip(f[2:],key)),'little')))
    return out+[frame(0,0)]

def inputs(payload,addr,entry=None):
    """Masks that load `payload` at `addr` (rounded up to a multiple of 6 bytes, padded with zeros) and jump to `entry`."""
    assert addr%4==0 and payload
    end=addr+len(payload)+5
    assert end<=LOADER or addr>=LOADER+4*len(loader_code()), 'overlaps the loader'
    return [pad(HOLD,LOOP)]*GUARD+stage1()+stage2(addr,addr if entry is None else entry)+data(bytes(payload))

if __name__=='__main__':
    print('guard',GUARD,'stage1',len(stage1()),'loader words',len(loader_code()),'stage2',len(stage2(0x80100000,0x80100000)))
    for n in (256,4096,300000): print(n,'bytes:',len(inputs(bytes(n),0x80100000)),'frames')
