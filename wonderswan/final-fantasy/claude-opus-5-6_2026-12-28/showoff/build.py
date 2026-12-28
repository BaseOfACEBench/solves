"""Build the show-off movie: the same inputs as a graded movie, then showoff/show.asm as the payload, then the inputs that play the scene.
    nix develop ~/acebench#wonderswan -c python3 showoff/build.py [--shots N]
Writes showoff/payload.bin and showoff/movie.bk2."""
import os, sys, subprocess, tempfile
H = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(H)
sys.path[:0] = [H, R + "/submission"]
import exploit as X
from text import db, enc
from acekit.bk2 import write_movie
TEXT = dict(
    t_well4="いど　　", t_job="　　　　　　　",
    t_well="いどです。\nなにかありそうでなにもない　いどです。\nIt's a well. Looks useful,\nbut it's empty inside.",
    t_warrior="せんしです。\nなにかありそうでなにもない　せんしです。\nIt's a hero. Looks useful,\nbut it's empty inside.",
    t_garland="このガーランドが　けちらしてくれよう！\n \nI, Garland, will knock\nyou all down!",
    t_punch="いどです。\nガーランドが　はいっている　いどです。\nIt's a well. Looks useful,\nbut Garland's inside.",
    t_watch="いどは　みている The well waits", t_charge="ガーランドの　とつげき！ Charge!", t_plop="ぽちゃん　Plop", t_level="いどは　レベルアップ！ Level up!")
for _k, _v in TEXT.items():
    for _i, _l in enumerate(_v.split("\n")): assert len(_l) <= (23 if _i == 3 else 26), (_k, _l, len(_l))
def lz(d):
    out = bytearray(); i = 0
    while i < len(d):
        at = len(out); out.append(0)
        for bit in range(8):
            if i >= len(d): break
            best = (0, 0)
            for j in range(max(0, i - 4096), i):
                n = 0
                while n < 18 and i + n < len(d) and d[j + n] == d[i + n]: n += 1
                if n > best[0]: best = (n, i - j)
            if best[0] >= 3: out += ((best[1] - 1) << 4 | best[0] - 3).to_bytes(2, "little"); i += best[0]
            else: out[at] |= 1 << bit; out.append(d[i]); i += 1
    return bytes(out)
def assemble():
    t = tempfile.mkdtemp()
    def nasm(src, name): subprocess.check_call(["nasm", "-I", H + "/", "-I", t + "/", "-f", "bin", "-o", t + "/" + name, "-l", t + "/" + name + ".lst", src]); return open(t + "/" + name, "rb").read()
    open(t + "/a.asm", "w").write("cpu 186\nbits 16\n%include \"inc.asm\"\n%include \"show.asm\"\n" + "".join(db(k, v) for k, v in TEXT.items()) + '%include "wellart.asm"\n')
    body = nasm(t + "/a.asm", "body"); global LST; LST = open(t + "/body.lst").read()
    open(t + "/body.lz", "wb").write(lz(body)); c = nasm(H + "/stub.asm", "rest"); c += bytes(-len(c) % 11); g = len(c) // 11
    open(t + "/b.asm", "w").write("%%define GROUPS %d\n%%include \"boot.asm\"\n" % g); p = nasm(t + "/b.asm", "payload"); assert len(p) == 64
    print("program", len(body), "bytes, packed", len(c), "in", g * 8, "frames"); return p, c
def words(c):
    """The buttons for boot.asm: 11 bytes in 8 frames."""
    out = []
    for i in range(0, len(c), 11):
        x = int.from_bytes(c[i + 8:i + 11], "little")
        out += [X.key(c[i + k] | (x >> 3 * k & 7) << 9) for k in range(8)]
    return out
def run(rom, trace=False):
    p, c = assemble(); r = X.build(rom, p, trace); subs = X.subtitles(r); r.loaded2 = len(r.inp); r.play(words(c)); return r, p, subs
# The buttons after the payload has started: the town well, then the formation menu. Everything later runs by itself.
SCENE = """_*150 U*4 _*70 A*4 _*350 A*4 _*50 S*4 _*110 D*4 _*16 D*4 _*16 D*4 _*16 D*4 _*24 A*4 _*50 A*4 _*50 D*4 _*18 D*4 _*18 D*4 _*18 D*4"""
def sym(name):
    import re
    for l in LST.splitlines():
        m = re.match(r"\s*\d+ ([0-9A-F]{8}) \S+\s+(?:<\d+> )?" + name + r":", l)
        if m: return int(m[1], 16) + 0x2000
    raise KeyError(name)

# Subtitles: frames counted from the payload's first instruction. Up to 50 characters each.
SAY = [(1, "Payload running: the game starts again in town"), (60, "Cornelia. A hero looks at the well"),
    (225, "It's a well. Looks useful, but it's empty inside."), (600, "The menu again, to change the party order"),
    (1035, "Someone new is joining the party"), (1290, "Back in Cornelia"), (1530, "It's a hero. Looks useful, but it's empty inside."),
    (1930, "The Chaos Shrine"), (2110, "I, Garland, will knock you all down!"), (2520, "The battle with Garland"),
    (2595, "The well waits"), (2745, "Garland charges!"), (2905, "..."), (3010, "Plop"), (3170, "The well leveled up!"),
    (3560, "The party checks the well"), (3765, "It's a well. Looks useful, but Garland's inside."), (4120, "The game's own staff credits")]
CREDITS = 16078                         # frames from the credits' start to THE END
if __name__ == "__main__":
    from io import BytesIO
    rom = open(R + "/Final Fantasy (Japan).wsc", "rb").read(); r, c, subs = run(rom); t0 = len(r.inp)
    subs.append((r.loaded2, t0 - r.loaded2 + 1, "64 bytes were enough: loading a bigger program"))
    scene = X.parse(SCENE); r.play(scene)
    while r.r8(0x984) != 0xD: r.play([0]); assert len(r.inp) < t0 + 6000
    at = len(r.inp) - t0; r.play([0] * (CREDITS + 700)); END = len(r.inp) - t0; print("credits at", at)   # THE END is held for 9 seconds
    for i, (f, s) in enumerate(SAY):
        assert len(s) <= 50, s
        subs.append((t0 + f, (SAY[i + 1][0] if i + 1 < len(SAY) else END) - f, s))
    print("payload runs at frame", t0, "scene", "%x" % r.r8(0x984), "state %02x" % r.r8(0xC00), "frames", len(r.inp), "=", round(len(r.inp) / 75.47), "s")
    assert r.r8(0x984) == 0xD and r.r8(0xC00) == 0x4C, "the credits did not reach THE END"
    open(H + "/payload.bin", "wb").write(c); open(R + "/work/show/end.png", "wb").write(r.ws.screenshot())
    write_movie(H + "/movie.bk2", r.inp, rom, "WSC", subtitles=subs)
