"""Assemble showoff/scene.asm -> showoff/scene.bin.  Needs rgbds, and seasons.sym from a build of
https://github.com/Stewmath/oracles-disasm in ext/oracles-disasm.  Any name used in the source and found there becomes
an EQU."""
import re, subprocess, os, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
def symbols():
    s = {}
    for l in open(ROOT + '/ext/oracles-disasm/seasons.sym'):
        p = l.split()
        if len(p) == 2 and re.match(r'^[0-9a-f]+:[0-9a-f]{4}$', p[0]):
            b, a = p[0].split(':'); s.setdefault(p[1], (int(b, 16), int(a, 16)))
    return s
def build(src='scene.asm'):
    text = open(HERE + '/' + src).read(); s = symbols()
    code = re.sub(r'"[^"\n]*"', '""', re.sub(r';.*', '', text))
    used = set(re.findall(r'[A-Za-z_][A-Za-z0-9_]*', code))
    own = set(re.findall(r'^([A-Za-z_]\w*):', code, re.M))
    inc = ''
    for u in sorted(used - own - set(re.findall(r'(?:DEF|MACRO) (\w+)', code)) - set('ret call push pop set res bit inc dec add sub and or xor cp jp jr ld ldh ei di'.split())):
        n = u[5:] if u.startswith('BANK_') else u
        if n in s: inc += 'DEF %s EQU $%x\n' % (u, s[n][0] if u != n else s[n][1])
    with tempfile.TemporaryDirectory() as t:
        open(t + '/syms.inc', 'w').write(inc)
        subprocess.run(['rgbasm', '-I', t, '-I', HERE, '-o', t + '/a.o', HERE + '/' + src], check=True)
        subprocess.run(['rgblink', '-x', '-n', t + '/a.sym', '-o', t + '/a.bin', t + '/a.o'], check=True)
        syms = {}
        for l in open(t + '/a.sym'):
            p = l.split()
            if len(p) == 2 and ':' in p[0]: syms[p[1]] = int(p[0].split(':')[1], 16)
        return open(t + '/a.bin', 'rb').read(), syms
if __name__ == '__main__':
    b, y = build(); open(HERE + '/scene.bin', 'wb').write(b); print(len(b), 'bytes')
