#!/usr/bin/env python3
"""Kachelbares Detailbild für shaders/skin.gdshader: r Abstand zur Risskante, g Wolken, b Korn. 512 px."""
import numpy as np, cv2
S = 512; r = np.random.default_rng(4); y, x = np.mgrid[0:S, 0:S].astype('f4') / S
def zellen(N, sd):
    q = np.random.default_rng(sd); P = np.stack([(np.arange(N)[None] + q.random((N, N))) / N, (np.arange(N)[:, None] + q.random((N, N))) / N], -1); gx, gy = (x * N).astype(int), (y * N).astype(int); d1 = np.full((S, S), 9., 'f4'); d2 = d1.copy()
    for j in range(-2, 3):
        for i in range(-2, 3): p = P[(gy + j) % N, (gx + i) % N]; dx = np.abs(p[..., 0] - x); dx = np.minimum(dx, 1 - dx); dy = np.abs(p[..., 1] - y); dy = np.minimum(dy, 1 - dy); d = np.hypot(dx, dy) * N; d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
    return d2 - d1
def rausch(f): g = np.pad(r.random((f, f), dtype='f4'), 2, mode='wrap'); k = cv2.resize(g, (int(S * (f + 4) / f),) * 2, interpolation=cv2.INTER_CUBIC); o = int(2 * S / f); return k[o:o + S, o:o + S]
def wolken(f, n):
    a = np.zeros((S, S), 'f4'); w = 1.; t = 0.
    for _ in range(n): a += rausch(f) * w; t += w; w *= .52; f *= 2
    return a / t
wx, wy = (wolken(4, 4) - .5) * 34, (wolken(4, 4) - .5) * 34; yy, xx = np.mgrid[0:S, 0:S].astype('f4'); e = cv2.remap(np.tile(zellen(7, 1), (3, 3)), xx + wx + S, yy + wy + S, cv2.INTER_LINEAR)
w = wolken(3, 7); w = (w - w.mean()) / w.std() * .11 + .5; k = wolken(64, 4); k = (k - k.mean()) / k.std() * .2 + .5
cv2.imwrite('tex/skin_detail.png', np.clip(np.dstack([k, w, e]) * 255, 0, 255).astype('u1'))
