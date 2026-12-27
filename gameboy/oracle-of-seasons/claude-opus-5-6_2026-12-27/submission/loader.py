"""Inputs from the A press on the map screen up to the payload (one button mask per frame)."""
import subprocess, tempfile, os
HERE = os.path.dirname(os.path.abspath(__file__))
CODE_AT, TOP = 0xC60E, 0xC7CC        # the name code writes downward from here
def swap(b): return b >> 4 | (b & 15) << 4      # the game keeps buttons in the low nibble, the movie mask in the high one
def stage2(length):
    with tempfile.TemporaryDirectory() as t:
        subprocess.run(['rgbasm', '-DPAYLOAD_LEN=%d' % length, '-o', t+'/a.o', HERE+'/stage2.asm'], check=True)
        subprocess.run(['rgblink', '-x', '-o', t+'/a.bin', t+'/a.o'], check=True)
        return open(t+'/a.bin', 'rb').read()
def typed(length):
    """bytes in the order they are typed: $C7CC down to $C60D, then the new jr offset at $C60C"""
    code = stage2(length); mem = bytearray(TOP + 1 - 0xC60C)
    mem[CODE_AT-0xC60C:CODE_AT-0xC60C+len(code)] = code
    mem[0] = 1                         # $C60B: jr $C60E
    assert 0x0F not in code and 0x0F not in mem, 'A+B+Start+Select resets the game'
    return bytes(reversed(mem))
