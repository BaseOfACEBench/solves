#!/usr/bin/env python3
"""Build movie.bk2: the graded exploit with payload.bin, then the A presses that read the scene's text."""
import importlib.machinery
import importlib.util
import os
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
loader = importlib.machinery.SourceFileLoader("solve", HERE + "/../submission/solve")
solve = importlib.util.module_from_spec(importlib.util.spec_from_loader("solve", loader))
loader.exec_module(solve)

with open(HERE + "/payload.bin", "rb") as f:
    tail = solve.tail(f.read())
READ = [(2, 1), (13, 0)] * 210  # Hold A for 2 frames, wait for 13.
solve.write_movie(HERE + "/movie.bk2", solve.prefix() + [(1, m) for m in tail] + READ, len(tail))
