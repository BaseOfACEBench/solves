#!/bin/sh
# Builds showoff/payload.bin and showoff/movie.bk2 with the same solve program (and so the same inputs) as the graded movies.
# Run from the project folder: sh showoff/make_movie.sh
nix develop ~/acebench#genesis -c sh showoff/build.sh
ROM="Sonic Spinball (USA).gen" TAIL_FRAMES=${TAIL_FRAMES:-4200} nix develop ~/acebench#genesis -c python3 submission/solve showoff/payload.bin showoff/movie.bk2
python3 showoff/mark_glitch.py showoff/movie.bk2
ls -l showoff/movie.bk2
