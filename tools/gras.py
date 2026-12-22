#!/usr/bin/env python3
"""Zeichnet vier kurze Wiesenbüschel (je 512x256) und setzt Rinden in den Pflanzenbogen, damit Stamm und Laub ein Material teilen."""
import numpy as np, cv2, sys
W, H, F = 512, 256, 3; r = np.random.default_rng(9); bogen = np.zeros((H * 2, W * 2, 4), np.uint8)
pal = np.float32([[.36, .40, .20], [.42, .44, .23], [.31, .37, .17], [.50, .48, .28], [.39, .43, .22], [.58, .52, .33]])
for q in range(4):
    c = np.zeros((H * F, W * F, 3), np.float32); a = np.zeros((H * F, W * F), np.float32); n = [120, 95, 140, 105][q]
    for k in range(n):
        t = k / n; x0 = W * (.5 + np.clip(r.normal(0, .19), -.40, .40)); hh = H * r.uniform(.42, .93) * (1 - .45 * abs(x0 / W - .5) * 2) * (.72 + .28 * t if q != 1 else .85); nei = r.normal(0, .30) + (x0 / W - .5) * .55; br = r.uniform(2.2, 4.6); f = pal[r.choice(6, p=[.26, .24, .2, .1, .14, .06])] * r.uniform(.78, 1.16) * (.62 + .38 * t)
        s = np.linspace(0, 1, 15); px = x0 + nei * hh * s ** 1.7; py = H - 2 - hh * s * (1 - .16 * abs(nei) * s); b = br * (1 - s ** 1.8) * .5 + .25; dx, dy = np.gradient(px), np.gradient(py); l = np.hypot(dx, dy); ox, oy = -dy / l * b, dx / l * b
        for i in range(14):
            for halb in (0, 1):
                A = np.float32([[px[i] - ox[i] * (halb == 0), py[i] - oy[i] * (halb == 0)], [px[i] + ox[i] * (halb == 1), py[i] + oy[i] * (halb == 1)], [px[i + 1] + ox[i + 1] * (halb == 1), py[i + 1] + oy[i + 1] * (halb == 1)], [px[i + 1] - ox[i + 1] * (halb == 0), py[i + 1] - oy[i + 1] * (halb == 0)]]) * F
                g = f * (.40 + .72 * s[i] ** .8) * (1.10 if halb else .88); cv2.fillConvexPoly(c, np.int32(np.round(A * 16)), g.tolist(), shift=4); cv2.fillConvexPoly(a, np.int32(np.round(A * 16)), 1.0, shift=4)
    a = cv2.resize(a, (W, H), interpolation=cv2.INTER_AREA); c = cv2.resize(c, (W, H), interpolation=cv2.INTER_AREA) / np.maximum(a, 1e-3)[..., None]; voll = c * (a > .02)[..., None]; m = (a > .02).astype(np.float32)
    for g in (2, 6, 18, 60): bl = cv2.GaussianBlur(voll, (0, 0), g); bm = cv2.GaussianBlur(m, (0, 0), g); fehl = m < .01; voll[fehl] = (bl / np.maximum(bm, 1e-4)[..., None])[fehl]; m = np.maximum(m, (bm > .02) * 1.)
    y, x = q // 2 * H, q % 2 * W; bogen[y:y + H, x:x + W, :3] = np.round(np.clip(voll, 0, 1) ** (1 / 1.35) * 255)[..., ::-1]; bogen[y:y + H, x:x + W, 3] = np.round(a * 255)
cv2.imwrite('tex/gras.png', bogen)
if len(sys.argv) < 2: sys.exit()
l = cv2.imread('tex/laub.png', -1)
for n, x, w in (('rinde', 0, 512), ('birke', 512, 256)): i = cv2.imread(f'tex/{n}_c.jpg'); l[1536:2048, x:x + w, :3] = i; l[1536:2048, x:x + w, 3] = 255
l[1536:2048, 768:] = 0; cv2.imwrite('tex/laub.png', l)
