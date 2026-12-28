"""Text -> game bytes. enc("ガーランド\nだ!") ; "\n" = FE (new line), end = FF. db(label, text) = a nasm line.
Glyph image: work/engine/font.png (made from ROM 9000:8000, 32 bytes a glyph)."""
_t = {}
def _run(start, s):
    for i, c in enumerate(s): _t.setdefault(c, start + i)
_run(0x00, "あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわをんがぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽぁぃぅぇぉっゃゅょ")
_run(0x50, "アイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワヲンガギグゲゴザジズゼゾダヂヅデドバビブベボパピプペポァィゥェォッャュョヴ")
_run(0xA1, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")
_run(0xE0, "「」『』‘’“”,.、。‥…！？：ー／～")
_t.update({"!": 0xEE, "?": 0xEF, ":": 0xF0, "-": 0xF1, "/": 0xF2, "'": 0xE5, "・": 0xF5, " ": 0xFB, "　": 0xFB, "\n": 0xFE})
assert _t["ん"] == 0x2D and _t["ド"] == 0x8C and _t["ょ"] == 0x4F and _t["ヴ"] == 0xA0 and _t["9"] == 0xDE and _t["ー"] == 0xF1
def enc(s, end=True): return bytes(_t[c] for c in s) + (b"\xff" if end else b"")
def db(label, s): return "%s: db %s\n" % (label, ",".join("0x%02x" % b for b in enc(s)))
REV = {v: k for k, v in reversed(list(_t.items()))}
def dec(b): return "".join(REV.get(x, "<%02x>" % x) for x in b)
