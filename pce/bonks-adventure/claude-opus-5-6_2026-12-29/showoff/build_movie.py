"""showoff/payload.bin -> showoff/movie.bk2, through the graded exploit (submission/solve). Run: tools/py python3 showoff/build_movie.py [extra frames]
The payload plays about TAIL frames: our scene, then the game's own ending."""
import importlib.machinery, importlib.util, json, os, sys
from acekit.bk2 import write_movie
D = os.path.dirname(os.path.abspath(__file__)); R = D + "/.."
l = importlib.machinery.SourceFileLoader("solve", R + "/submission/solve"); m = importlib.util.module_from_spec(importlib.util.spec_from_loader("solve", l)); l.exec_module(m)
from build_payload import build
TAIL = int(sys.argv[1]) if len(sys.argv) > 1 else 26000
count = json.load(open(D + "/route.json"))["aborts"]
payload = build(count); open(D + "/payload.bin", "wb").write(payload)
beats = json.load(open(D + "/beats.json")) if os.path.exists(D + "/beats.json") else []   # [[frame after the payload starts to run, frames, text]]
base = m.build(payload)[0]; run = len(base) - 30 - next(f for f, n, t in m.build(payload)[1] if t == m.PAYLOAD_ENTRY)   # frames of payload input
inputs, subs = m.build(payload, extra=[0] * TAIL, more_subtitles=[(f + run, n, t) for f, n, t in beats])
write_movie(D + "/movie.bk2", inputs, open(R + "/task/game.pce", "rb").read(), "TG16", subtitles=subs)
print(len(inputs), "frames,", len(payload), "byte payload, count", count)
