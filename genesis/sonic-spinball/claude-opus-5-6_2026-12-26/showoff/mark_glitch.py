#!/usr/bin/env python3
"""mark_glitch.py <movie.bk2>: move the `ACE start` subtitle to where the game first looks weird.

The graded solve puts it at the first of the five score games, which look like ordinary pinball.
Viewers look for the moment at 2:33:55 when Sonic falls out of the bottom of the map. Only the
subtitles change, not the inputs."""
import sys, zipfile

MOVES = {
    # The first message fills the gap that the mark leaves.
    "subtitle 20 0 0 131 FFFFFFFF The high score table will become the program":
        "subtitle 20 0 0 252 FFFFFFFF The high score table will become the program",
    "subtitle 151 0 0 121 FFFFFFFF ACE start": None,
    "subtitle 553471 0 0 5219 FFFFFFFF A map pointer in memory is now corrupted":
        "subtitle 553387 0 0 84 FFFFFFFF ACE start\n"
        "subtitle 553471 0 0 5219 FFFFFFFF A map pointer in memory is now corrupted",
}
with zipfile.ZipFile(sys.argv[1]) as z:
    files = {info: z.read(info) for info in z.infolist()}
subtitles = next(info for info in files if info.filename == "Subtitles.txt")
lines = files[subtitles].decode().splitlines()
if missing := [old for old in MOVES if old not in lines]:
    sys.exit(f"unexpected subtitles, build the movie again: {missing}")
lines = [MOVES.get(line, line) for line in lines]
files[subtitles] = "".join(f"{line}\n" for line in lines if line is not None).encode()
with zipfile.ZipFile(sys.argv[1], "w") as z:
    for info, data in files.items():
        z.writestr(info, data)
