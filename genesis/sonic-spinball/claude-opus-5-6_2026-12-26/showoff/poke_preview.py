"""POKE preview only (not the real route): boots the game, writes the payload to RAM, lets the VBlank callback call it. OUTDIR FRAMES STEP [START]"""
import sys; from acekit.genesis import Genesis
rom=open('Sonic Spinball (USA).gen','rb').read(); pl=open('showoff/payload.bin','rb').read(); out=sys.argv[1]; N=int(sys.argv[2]); st=int(sys.argv[3]); s0=int(sys.argv[4]) if len(sys.argv)>4 else 0
R=lambda a,n:int.from_bytes(g.read(a,n),'big')
with Genesis(rom) as g:
    g.frame(0,900); g.write(0xff6000,pl); g.write(0xfff872,bytes.fromhex('00ff5ffc')); g.write(0xfff2c8,b'\xff')
    for i in range(N):
        g.frame(0)
        if i>=s0 and (i-s0)%st==0:
            open('%s/s%05d.png'%(out,i),'wb').write(g.screenshot())
            print(i,'state',R(0xff3cb4,4),'x %d y %d'%(R(0xff5766,2),R(0xff576a,2)),'fl %04x'%R(0xff5764,2),'cam',R(0xff5754,2),R(0xff55aa,2),'hits',R(0xffabba,2),'boss %08x'%R(0xff951e,4),'st %x'%R(0xff7844,1),'pc %06x'%g.registers()['pc'])
