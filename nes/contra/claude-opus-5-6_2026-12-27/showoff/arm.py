"""Arm poses. The NES draws an arm as N orbs: hand + i*step + i(i-1)/2*bend, step in 1/8 px, bend in 1/32 px.
solve() picks step and bend so that the orbs are evenly spaced, leave the hand in a chosen direction and pass the top of the screen at x = sx."""
import math, functools, numpy as np
def chain(h, v, N): return [(h[0] + i * v[0] + i * (i - 1) / 2 * v[2], h[1] + i * v[1] + i * (i - 1) / 2 * v[3]) for i in range(N)]
def xtop(c):
    for (x0, y0), (x1, y1) in zip(c, c[1:]):
        if y0 > 0 >= y1: return x0 + (x1 - x0) * y0 / (y0 - y1)
    return c[-1][0]
@functools.lru_cache(None)
def _solve(h, sx, ang, N, wa, gap):
    """ang: direction in degrees (0 = right, 90 = down) in which the arm leaves the hand"""
    ux, uy = math.cos(math.radians(ang)), math.sin(math.radians(ang)); hx, hy = h
    def res(v):
        c = chain(h, v, N); r = [wa * 3 * (v[0] / gap - ux), wa * 3 * (v[1] / gap - uy)]
        for i in range(N - 1):
            d = math.hypot(c[i + 1][0] - c[i][0], c[i + 1][1] - c[i][1]); r.append((d - gap) * .5)
        r += [(xtop(c) - sx) * .15, max(0, c[-1][1] + 4) * .4]
        return np.array(r)
    best = None
    M = N - 1; T = M * (M - 1) / 2
    starts = [np.array([ux * gap, uy * gap, (sx - hx - M * ux * gap) / T, (-10 - hy - M * uy * gap) / T]), np.array([(sx - hx) / M, (-hy - 10) / M, 0, 0.])]
    for v in starts:
        lam = 1e-2; r = res(v)
        for _ in range(60):
            J = np.array([(res(v + np.eye(4)[k] * 1e-4) - r) / 1e-4 for k in range(4)]).T
            dv = np.linalg.solve(J.T @ J + lam * np.eye(4), -J.T @ r); nv = np.clip(v + dv, [-15.8, -15.8, -3.9, -3.9], [15.8, 15.8, 3.9, 3.9]); nr = res(nv)
            if nr @ nr < r @ r: v, r, lam = nv, nr, lam * .5
            else: lam *= 4
            if lam > 1e8: break
        if best is None or r @ r < best[0] - 1e-3: best = (r @ r, v)
    return best[1]
def solve(h, sx, ang, N=18, wa=2.0, gap=14.5, below=False):
    if below: v = _solve((h[0], 236 - h[1]), sx, -ang, N, wa, gap); return np.array([v[0], -v[1], v[2], -v[3]])   # comes from the bottom edge
    return _solve(tuple(h), sx, ang, N, wa, gap)
def enc(h, v):
    return [round(h[0]) & 255, round(h[1]) & 255, round(v[0] * 8) & 255, round(v[1] * 8) & 255, round(v[2] * 32) & 255, round(v[3] * 32) & 255]
