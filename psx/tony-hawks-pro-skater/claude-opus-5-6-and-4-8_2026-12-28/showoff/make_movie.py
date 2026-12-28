"""Builds showoff/movie.bk2: the submission's exact inputs and exploit, with showoff/payload.bin as the payload.
   nix develop ~/acebench#psx -c python3 showoff/make_movie.py"""
import sys, os, json
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, R + '/submission')
from movie import build
p = open(R + '/showoff/payload.bin', 'rb').read()
subs = [(150, 590, "Back to school with Officer Dick"),      # frames after the loader: see the log of showoff/real.py
        (735, 200, "One small ollie"),
        (935, 1576, "You only score the combo if you land it"),
        (2511, 310, "He still has to land it"),
        (2821, 201, "He bails"),
        (3022, 621, "Final statistics"),
        (3643, 17299, "The original credits, by the game's own code")]
start, n = build(R + '/showoff/movie.bk2', p, 0x8000c000, R + '/task', tail=21010, extra_subtitles=subs)
print('takeover', start, 'loader+payload', n, 'payload runs about', start + n, 'end', start + n + 21010)
