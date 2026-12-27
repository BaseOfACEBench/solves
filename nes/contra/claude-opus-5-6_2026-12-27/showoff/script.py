"""The choreography, as 8-byte packets of 4 frames each (see P in show.s)."""
import math
from arm import solve, enc
CONT, END = 0xA2, 0xB2
TING, CRUNCH, STEP = 0x16, 0x24, 0x05
class Scene:
    """Collects packets. h = hand, sx = where the arm leaves the top of the screen, a = direction out of the hand"""
    def __init__(s, fy=CONT, n=(18, 12)):
        s.n = n
        s.out = []; s.fy = fy; s.marks = {}
        s.arm = [dict(h=(45., -16.), sx=45., a=-90.) for _ in range(2)]; s.which = 0; s.carry = 0; s.prev = [None, None]
    def mark(s, n): s.marks[n] = len(s.out)
    def put(s, snd=0):
        A = s.arm[s.which]
        if A['h'][1] <= -8: v = (0, -14, 0, 0); s.prev[s.which] = None
        else: v = solve(A['h'], A['sx'], A['a'], s.n[s.which], below=A.get('below', False)); s.prev[s.which] = v
        s.out.append(bytes(enc(A['h'], v) + [round(s.fy), s.which << 7 | s.carry << 6 | snd]))
    def wait(s, n, snd=0):
        for i in range(n): s.put(snd if i == 0 else 0)
    def move(s, n, h=None, a=None, sx=None, fy=None, snd=0, ease='io'):
        """n packets to a new pose; snd plays when it arrives"""
        A = s.arm[s.which]; h0, a0, x0, f0 = A['h'], A['a'], A['sx'], s.fy
        h = h or h0; a = a0 if a is None else a; sx = x0 if sx is None else sx; fy = f0 if fy is None else fy
        for i in range(1, n + 1):
            t = i / n; t = {'io': t * t * (3 - 2 * t), 'in': t * t, 'out': 1 - (1 - t) ** 2, 'lin': t}[ease]
            L = lambda p, q: p + (q - p) * t
            A.update(h=(L(h0[0], h[0]), L(h0[1], h[1])), a=L(a0, a), sx=L(x0, sx)); s.fy = L(f0, fy); s.put()
        if snd: s.wait(1, snd)
    def fetch(s, addr, data): s.out.append(('fetch', addr, data))
    def leave(s): s.out.append(bytes([0] * 6 + [round(s.fy) & 255, 0x3E]))
    def freeze(s): s.out.append(s.out[-1][:7] + bytes([0x3F]))
def menu1(chunks):
    """chunks: three pieces of (address, bytes) to fetch while no arm is on the screen"""
    s = Scene()
    s.fetch(*chunks[0]); s.wait(4)
    s.mark('cursor to END'); s.move(1, fy=END); s.wait(6)
    s.mark('arm comes down'); s.arm[0].update(h=(48., -12.), sx=44., a=-95.)
    s.move(13, h=(50, 150), a=-100, sx=40)
    s.wait(3)
    s.move(3, h=(54, 178), a=-110); s.wait(2)
    s.mark('tap'); s.move(1, h=(66, 178), snd=TING); s.move(1, h=(56, 180)); s.wait(3)
    s.move(3, h=(60, 196), a=-150); s.move(3, h=(80, 194), a=-190); s.wait(2)
    s.mark('push'); s.move(4, h=(80, 178), fy=CONT, snd=TING); s.wait(6)
    s.move(3, h=(60, 188), a=-150); s.move(3, h=(48, 160), a=-100); s.wait(1)
    s.mark('arm leaves'); s.move(11, h=(46, -12), a=-92, sx=44, ease='in')
    s.fetch(*chunks[1])
    s.mark('END again'); s.move(1, fy=END); s.wait(2)
    s.arm[0].update(h=(48., -12.), sx=40., a=-95.)
    s.mark('snap'); s.move(1, h=(46, 110), a=-95, ease='lin'); s.move(1, h=(62, 194), a=-150, ease='lin'); s.move(1, h=(80, 194), a=-190, ease='lin')
    s.move(1, h=(80, 178), fy=CONT, snd=TING); s.wait(6); s.move(2, h=(80, 194))
    s.mark('fast')
    for hold in (3, 1, 1):
        s.move(1, fy=END, h=(80, 194)); s.move(1, h=(80, 178), fy=CONT, snd=TING); s.wait(hold)
    s.wait(3)
    s.move(2, h=(60, 188), a=-150); s.move(8, h=(46, -12), a=-92, sx=44, ease='in')
    s.wait(3)
    s.mark('creep'); s.move(1, fy=166); s.wait(4); s.move(1, fy=170); s.wait(4); s.move(3, fy=END); s.wait(4)
    s.arm[0].update(h=(186., -12.), sx=190., a=-85.)
    s.mark('other arm'); s.move(9, h=(152, 160), a=-60, sx=186); s.wait(2)
    s.move(3, h=(131, 180), a=-45, sx=186); s.wait(3)
    s.mark('grab'); s.carry = 1; s.wait(3, TING)
    for x in (135, 131, 137, 130): s.move(1, h=(x, 180))
    s.wait(2)
    s.mark('rip'); s.move(3, h=(172, 178), a=-70, sx=190, ease='in', snd=STEP); s.move(5, h=(190, 60), a=-90, sx=192, ease='lin'); s.move(3, h=(190, -10), a=-90, ease='lin')
    s.carry = 0; s.wait(5)
    s.mark('crunch'); s.wait(5, CRUNCH); s.wait(2, CRUNCH)
    s.mark('gives up'); s.wait(3); s.move(4, fy=CONT); s.wait(4)
    s.mark('start'); s.leave()
    return s
class Boss(Scene):
    """the last menu: arm 0 is the boss's claw, coming from below; the other arm's packets fly the falcon"""
    def __init__(s):
        super().__init__(fy=-26, n=(18, 18)); s.fx = 150.
        s.arm[0].update(h=(82., 162.), sx=34., a=140., below=True)
    def fly(s, n, x=None, y=None, snd=0, ease='io'):
        x0, y0 = s.fx, s.fy; x = x0 if x is None else x; y = y0 if y is None else y
        for i in range(1, n + 1):
            t = i / n; t = {'io': t * t * (3 - 2 * t), 'in': t * t, 'out': 1 - (1 - t) ** 2, 'lin': t}[ease]
            s.fx = x0 + (x - x0) * t; s.fy = y0 + (y - y0) * t; s.hover(1, snd if i == 1 else 0)
    def hover(s, n, snd=0):
        for i in range(n): s.out.append(bytes([round(s.fx) & 255, 0, 0, 0, 0, 0, round(s.fy) & 255, 0x80 | s.carry << 6 | (snd if i == 0 else 0)]))
    def put(s, snd=0):
        f = s.fy; s.fy = 0; super().put(snd); s.fy = f; s.out[-1] = s.out[-1][:6] + bytes([round(f) & 255]) + s.out[-1][7:]
def menu2():
    """the boss's menu, the mirror of menu1: the falcon does to the claw what the arm did to the falcon"""
    s = Boss(); c = s.arm[0]
    s.hover(1); s.put(); s.wait(28)
    s.mark('claw waits'); s.move(1, h=(86, 162)); s.move(1, h=(82, 162)); s.wait(4)
    s.mark('falcon comes'); s.fly(8, 96, 118); s.fly(2, 82, 124); s.hover(2)
    s.fly(1, y=120); s.fly(1, y=152, ease='lin')
    s.mark('falcon pushes'); s.move(1, h=(82, 178), fy=168, ease='lin'); s.hover(5, TING)
    s.fly(3, y=124); s.hover(1)
    s.mark('claw creeps'); s.move(1, h=(82, 174)); s.wait(3); s.move(1, h=(82, 170)); s.wait(3); s.move(2, h=(82, 162)); s.wait(3)
    s.fly(1, y=152, ease='lin')
    s.mark('falcon pushes again'); s.move(1, h=(82, 178), fy=168, ease='lin'); s.hover(6, TING)
    s.mark('falcon leaves'); s.fly(2, 86, 149); s.fly(5, 128, 149); s.hover(2)
    s.mark('falcon grabs'); s.carry = 1; s.hover(3, TING)
    for x in (131, 125, 132, 126): s.fly(1, x)
    s.fly(1, 128); s.hover(1)
    s.mark('falcon rips'); s.fly(3, 132, 128, ease='in', snd=STEP); s.fly(4, 150, 20, ease='lin'); s.fly(2, 156, -26, ease='lin')
    s.carry = 0; s.hover(4)
    s.mark('claw looks'); s.move(3, h=(82, 163)); s.wait(5)
    s.mark('claw droops'); s.move(5, h=(76, 190), a=120); s.wait(6)
    s.mark('END'); s.move(3, h=(82, 178), a=140); s.wait(7, TING)
    s.mark('END selected'); s.leave()
    return s
