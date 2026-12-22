#!/usr/bin/env python3
"""Sauberer Asphalt, kachelbar, 1024 px auf 5,4 m: feiner Splitt, leichte Fahrspuren, keine Risse."""
import numpy as np, cv2
S = 1024; r = np.random.default_rng(3)
def n(f): g = np.pad(r.random((f, f), dtype=np.float32), 2, mode='wrap'); k = cv2.resize(g, (int(S * (f + 4) / f),) * 2, interpolation=cv2.INTER_CUBIC); o = int(2 * S / f); return k[o:o + S, o:o + S] - .5
fein = r.random((S, S), dtype=np.float32) - .5; korn = cv2.GaussianBlur(np.tile(fein, (3, 3)), (0, 0), 1.0)[S:2 * S, S:2 * S] * 3.2; grob = n(5) * .5 + n(11) * .3 + n(29) * .2
v = .37 + korn * .075 + grob * .05; stein = korn > .75; v = v + stein * .03; c = np.dstack([v * 1.01, v, v * .985])
h = korn * 1.6; dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5; m = np.dstack([-dx, dy, np.ones_like(h)]); m /= np.linalg.norm(m, axis=2, keepdims=True)
cv2.imwrite('tex/asphalt_c.jpg', np.clip(c[..., ::-1] * 255, 0, 255).astype(np.uint8), [1, 92]); cv2.imwrite('tex/asphalt_n.jpg', np.clip(np.dstack([m[..., 0] * .5 + .5, m[..., 1] * .5 + .5, .82 + grob * .2])[..., ::-1] * 255, 0, 255).astype(np.uint8), [1, 92])
