"""Builds the movie: fixed inputs from power-on to the tape screen (prefix.json.gz), then the loader and the payload."""
import gzip, json, os
from acekit.bk2 import write_movie, ACE_START, PAYLOAD_ENTRY
from acekit.task import Task
import loader
HERE = os.path.dirname(os.path.abspath(__file__))
SETUP = 113   # loader frames before the first payload frame (notes/loader.md)

def build(out, payload, addr, task_dir="/task", tail=240, extra_subtitles=()):
    pre = json.load(gzip.open(os.path.join(HERE, "prefix.json.gz"), "rt"))
    masks = [m for m, n in pre["inputs"] for _ in range(n)]
    start = len(masks)
    load = loader.inputs(payload, addr)
    subs = [(f, n, t.replace("ACE_START", ACE_START) if t == "ACE_START" else t) for f, n, t in pre["subtitles"]]
    ace = max(f + n for f, n, t in pre["subtitles"])      # right after the ACE start mark
    subs += [(ace, start + SETUP - ace, "Old tape pointer hits the skater: pad runs as code"),
             (start + SETUP, max(1, len(load) - SETUP), PAYLOAD_ENTRY)]
    subs += [(start + len(load) + f, n, t) for f, n, t in extra_subtitles]
    task = Task.load(task_dir)
    write_movie(out, masks + load + [0] * tail, task.rom, task.console, task.bios, subtitles=subs)
    return start, len(load)
