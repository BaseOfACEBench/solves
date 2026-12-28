#!/usr/bin/env python3
"""Add solves to this repo, check them, and rebuild the index in README.md.

    ./solves.py check
    ./solves.py add gba/some-game --task task.json --submission DIR --showoff DIR \\
        --report report.json --video-json video.json --acebench COMMIT --by "Claude Opus 5.6" \\
        --model claude-opus-5-6 --guidance "..." [--harness ...] [--video-url URL]

A second solve on the same day gets a folder that ends in _2. To fix up a solve that is
already here, give the same options with --replace FOLDER.
"""

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import zipfile

ROOT = os.path.dirname(os.path.abspath(__file__))
GAME = re.compile(r"[a-z0-9]+/[a-z0-9]+(-[a-z0-9]+)*")
SOLVE = re.compile(r"[a-z0-9.-]+_\d{4}-\d\d-\d\d(_\d+)?")
NEVER = (".gba", ".gb", ".gbc", ".gen", ".smd", ".sfc", ".smc", ".nes", ".sav", ".srm", ".zip", ".7z", ".mp4")
MAX_FILE = 5 << 20
START, END = "<!-- index -->", "<!-- /index -->"


def load(*path):
    with open(os.path.join(*path)) as f:
        return json.load(f)


def files(folder):
    for path, dirs, names in os.walk(folder):
        dirs[:] = sorted(d for d in dirs if (path, d) != (folder, "task"))  # Made by `prepare`, not in git.
        for name in sorted(names):
            yield os.path.relpath(os.path.join(path, name), folder)


def digest(folder):
    """One hash for a folder's file names, contents and executable bits."""
    h = hashlib.sha256()
    for name in files(folder):
        path = os.path.join(folder, name)
        with open(path, "rb") as f:
            data = f.read()
        h.update(f"{name}\0{int(os.access(path, os.X_OK))}\0{len(data)}\0".encode() + data)
    return h.hexdigest()


def clock(seconds):
    ms = int(seconds * 1000)
    hours, minutes, rest = ms // 3600000, ms // 60000 % 60, ms % 60000
    return (f"{hours}:{minutes:02}" if hours else f"{minutes}") + f":{rest // 1000:02}.{rest % 1000:03}"


def problems(folder):
    """Everything wrong with one solve."""
    try:
        task, report, meta = (load(folder, f"{n}.json") for n in ("task", "report", "solve"))
        manifest = load(folder, "submission", "manifest.json")
        with zipfile.ZipFile(f"{folder}/showoff/movie.bk2") as z:
            header = z.read("Header.txt").decode()
    except (OSError, ValueError, KeyError, zipfile.BadZipFile) as e:
        return [f"{type(e).__name__}: {e}"]
    out = []

    def need(ok, problem):
        if not ok:
            out.append(problem)

    rom, bios = task["rom"]["sha1"].lower(), (task["bios"] or {}).get("sha1", "").lower()
    need(report["solved"], "the report says it is not solved")
    need(report["run"]["task"] == task["id"], "the report is for another task")
    need(report["run"]["rom_sha1"] == rom, "the report is for another ROM")
    need(int(report["payload_addr"], 16) == int(manifest["payload_addr"], 16), "the report has another payload_addr")
    need(digest(f"{folder}/submission") == meta["submission_sha256"], "submission/ changed after it was graded")
    if task["system"] == "psx":  # BizHawk names a disc by a CRC-32 that can't be worked out from task.json.
        need(re.search(r"^SHA1 [0-9A-F]{8}\s*$", header, re.M), "showoff/movie.bk2 doesn't name a disc")
        need(bios in header.lower(), "showoff/movie.bk2 is for another BIOS")
    else:
        need(rom in header.lower(), "showoff/movie.bk2 is for another ROM")
    need(os.path.getsize(f"{folder}/showoff/payload.bin") > 0, "showoff/payload.bin is empty")
    need(os.access(f"{folder}/submission/solve", os.X_OK), "submission/solve is not executable")
    for name in files(folder):
        path = os.path.join(folder, name)
        with open(path, "rb") as f:
            data = f.read()
        need(not name.lower().endswith(NEVER) and "__pycache__" not in name, f"{name} doesn't belong here")
        need(len(data) <= MAX_FILE, f"{name} is too big")
        need(hashlib.sha1(data).hexdigest() not in (rom, bios), f"{name} is the ROM or BIOS")
        need(b"/home/" not in data, f"{name} names a folder on somebody's computer")
    return out


def solves():
    for system in sorted(os.listdir(ROOT)):
        if system.startswith(".") or not os.path.isdir(f"{ROOT}/{system}"):
            continue
        for game in sorted(os.listdir(f"{ROOT}/{system}")):
            for solve in sorted(os.listdir(f"{ROOT}/{system}/{game}")):
                yield f"{system}/{game}/{solve}"


def same_run(rom, seconds, skip=None):
    """Solves with this ROM and time. The uploader can't tell them apart."""
    return [path for path in solves() if path != skip
            and load(ROOT, path, "task.json")["rom"]["sha1"].lower() == rom.lower()
            and load(ROOT, path, "solve.json")["ace_seconds"] == seconds]


def index():
    rows = []
    for path in solves():
        task, meta = load(ROOT, path, "task.json"), load(ROOT, path, "solve.json")
        video = f"[watch]({meta['video_url']})" if meta["video_url"] else ""
        rows.append((task["title"], meta["ace_seconds"],
                     f"| {task['rom'].get('name') or task['title']} | {task['system']} | [{meta['by']}]({path}) "
                     f"| {meta['solved_on']} | {clock(meta['ace_seconds'])} | {video} |"))
    table = "\n".join(["| Game | Console | Solve | Date | Code runs at | Video |", "|---|---|---|---|---|---|"]
                      + [row for *_, row in sorted(rows)])
    with open(f"{ROOT}/README.md") as f:
        text = f.read()
    before, after = text.split(START)[0], text.split(END)[1]
    return text, f"{before}{START}\n{table}\n{END}{after}"


def write_index():
    text = index()[1]  # Before opening the file, which empties it.
    with open(f"{ROOT}/README.md", "w") as f:
        f.write(text)


def check():
    bad = 0
    for path in solves():
        found = problems(f"{ROOT}/{path}")
        if not (GAME.fullmatch(os.path.dirname(path)) and SOLVE.fullmatch(os.path.basename(path))):
            found.append("the folder should be <console>/<game>/<model>_<date>")
        if not found:
            twins = same_run(load(ROOT, path, "task.json")["rom"]["sha1"],
                             load(ROOT, path, "solve.json")["ace_seconds"], skip=path)
            found += [f"{twin} has the same ROM and time" for twin in twins]
        print("ok  " if not found else "BAD ", path)
        for problem in found:
            print("      ", problem)
        bad += bool(found)
    if not bad and len(set(index())) > 1:
        print("BAD  README.md has an old index: run ./solves.py index")
        bad += 1
    return bad


def add(a):
    if not GAME.fullmatch(a.game):
        sys.exit("the game should look like gba/some-game")
    report, video = load(a.report), load(a.video_json)
    old, seconds = None, video["ace_seconds"]
    if a.replace:
        path = f"{a.game}/{a.replace}"
        if path not in solves():
            sys.exit(f"there is no {path}")
        if subprocess.check_output(["git", "-C", ROOT, "status", "--porcelain", "--ignored", "--", path]):
            sys.exit(f"{path} has files or changes that are not in git, so replacing it would lose them")
        old = load(ROOT, path, "solve.json")
        if old["video_url"] and old["ace_seconds"] != seconds:
            sys.exit(f"{path} has a video with another time. Add this as a new solve, without --replace")
        date = a.solved_on or old["solved_on"]
    else:
        date = a.solved_on or report["graded_on"]
        name = f"{'-and-'.join([a.model[0], *(m.split('-', 2)[-1] for m in a.model[1:])])}_{date}"
        path, n = f"{a.game}/{name}", 1
        while os.path.exists(f"{ROOT}/{path}"):
            n += 1
            path = f"{a.game}/{name}_{n}"
    if twins := same_run(load(a.task)["rom"]["sha1"], seconds, skip=path):
        sys.exit(f"{twins[0]} has the same ROM and time. To update it, use --replace {os.path.basename(twins[0])}")

    # Build and check it on the side, so that a bad one changes nothing.
    new = f"{ROOT}/.new"
    shutil.rmtree(new, ignore_errors=True)
    os.makedirs(new)
    skip = shutil.ignore_patterns("__pycache__", "*.pyc")
    shutil.copytree(a.submission, f"{new}/submission", ignore=skip)
    shutil.copytree(a.showoff, f"{new}/showoff", ignore=skip)
    shutil.copyfile(a.task, f"{new}/task.json")
    shutil.copyfile(a.report, f"{new}/report.json")
    with open(f"{new}/solve.json", "w") as f:
        json.dump({
            "by": a.by, "models": a.model, "harness": a.harness, "guidance": a.guidance,
            "internet_access": not a.offline, "solved_on": date,
            "ace_seconds": seconds, "acebench_commit": a.acebench,
            "submission_sha256": digest(f"{new}/submission"),
            "video_url": a.video_url or (old and old["video_url"]),
        }, f, indent=2)
        f.write("\n")
    if found := problems(new):
        shutil.rmtree(new)
        sys.exit("not added:\n  " + "\n  ".join(found))
    if old:
        shutil.rmtree(f"{ROOT}/{path}")
    os.makedirs(os.path.dirname(f"{ROOT}/{path}"), exist_ok=True)
    os.rename(new, f"{ROOT}/{path}")
    write_index()
    print(path)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="action", required=True)
    sub.add_parser("check", help="check every solve and the index")
    sub.add_parser("index", help="rebuild the index in README.md")
    n = sub.add_parser("add", help="copy a finished solve into the repo")
    n.add_argument("game", help="such as gba/some-game")
    for name, text in (("task", "the task.json it was graded with"), ("submission", "folder with `solve`"),
                       ("showoff", "folder with movie.bk2, payload.bin and their source"),
                       ("report", "report.json from the grader"), ("video-json", "the .json next to the rendered video"),
                       ("acebench", "commit of the grader that made the report"), ("by", "credit, as in the video"),
                       ("guidance", "what help people gave")):
        n.add_argument(f"--{name}", required=True, help=text)
    n.add_argument("--model", required=True, action="append", help="exact model ID. Repeat for several")
    n.add_argument("--harness", help="what ran the model")
    n.add_argument("--offline", action="store_true", help="the model had no internet access")
    n.add_argument("--solved-on", metavar="YYYY-MM-DD", help="default: the day it was graded")
    n.add_argument("--video-url", help="default with --replace: keep the old one")
    n.add_argument("--replace", metavar="FOLDER", help="update this solve of the game instead of adding one")
    args = p.parse_args()
    if args.action == "check":
        sys.exit(1 if check() else 0)
    write_index() if args.action == "index" else add(args)


if __name__ == "__main__":
    main()
