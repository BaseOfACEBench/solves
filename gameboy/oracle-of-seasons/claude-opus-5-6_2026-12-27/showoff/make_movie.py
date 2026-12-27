"""Build showoff/payload.bin and showoff/movie.bk2: the graded inputs up to payload entry, a 64-byte payload that calls the
loader again (it is still at $C60E) to read showoff/scene.bin to $D000, then the scene.
Needs acekit (nix develop $ACE#gameboy) and the `task` folder made by the grader's `prepare`, with the ROM and the boot ROM."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
SUB = os.environ.get('SUBMISSION', ROOT + '/submission')
sys.path[:0] = [SUB, HERE]
import importlib.machinery, importlib.util
from acekit.bk2 import write_movie
import scene, loader
l = importlib.machinery.SourceFileLoader('solve', SUB + '/solve')
solve = importlib.util.module_from_spec(importlib.util.spec_from_loader('solve', l)); l.exec_module(solve)
code = loader.stage2(64); LOOP = 0xC60E + code.index(bytes([0xF0, 0x44, 0xFE, 0x50]))      # .byte: ldh a,[$ff44] / cp $50
n = len(scene.payload)
payload = (bytes([0x21, 0x00, 0xD0, 0x11, n & 255, n >> 8, 0xC3, LOOP & 255, LOOP >> 8])).ljust(64, b'\0')   # ld hl,$D000 / ld de,n / jp LOOP
def build():
    masks, subs = solve.movie(payload)
    entry = len(masks) - 10 - 64; go = entry + 64
    subs = subs + [(go, n, 'The payload reads a bigger program')] + [(go + s[0],) + tuple(s[1:]) for s in scene.SUBTITLES]
    return masks[:go] + list(scene.masks()), subs, go
if __name__ == '__main__':
    open(HERE + '/payload.bin', 'wb').write(payload)
    masks, subs, go = build(); os.environ.setdefault('GAME_ROM', ROOT + '/task/game.gbc'); os.environ.setdefault('GAME_BIOS', ROOT + '/task/bios.bin')
    bios = hasattr(solve, 'bios')          # submission-bios: Nintendo's boot ROM
    write_movie(HERE + '/movie.bk2', masks, solve.rom(), 'CGB_E', *([solve.bios()] if bios else []), subtitles=subs); print(len(masks), 'frames, scene bytes from', go, 'loop at %04x' % LOOP)
