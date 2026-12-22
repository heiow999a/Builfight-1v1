#!/usr/bin/env python3
"""Baut das Textur-Array aller Baustoffe: 16 Lagen zu 1024 px in einem 4x4-Bogen.
flaechen_c.png = Farbe, flaechen_n.png = Normale (rg) + Rauheit (b). Aufruf: flaechen.py <Ordner mit Fotoscans> <Ziel>"""
import sys, numpy as np, cv2
Q, Z = sys.argv[1], sys.argv[2]; S = 1024; R = np.random.default_rng(5)
yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
def rausch(fx, fy, seed=None):  # kachelbares Rauschen
    r = np.random.default_rng(seed) if seed is not None else R
    g = r.random((fy, fx), dtype=np.float32); g = np.pad(g, 2, mode='wrap')
    k = cv2.resize(g, (int(S * (fx + 4) / fx), int(S * (fy + 4) / fy)), interpolation=cv2.INTER_CUBIC)
    ox, oy = int(2 * S / fx), int(2 * S / fy); return k[oy:oy + S, ox:ox + S] - .5
def fbm(fx, fy, n, p=.5, seed=1):
    a = np.zeros((S, S), np.float32); w = 1; t = 0
    for i in range(n):
        if fx > S or fy > S: break
        a += rausch(min(fx, S), min(fy, S), seed + i * 17) * w; t += w; w *= p; fx *= 2; fy *= 2
    return a / t
def normale(h, st):  # h in Bildpunkten Höhe
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * st; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * st
    n = np.dstack([-dx, dy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); return n[..., :2] * .5 + .5
def aus(farbe, h, st, rauh):
    n = normale(h, st); r = np.broadcast_to(np.float32(rauh), (S, S)); return np.clip(farbe, 0, 1), np.dstack([n, np.clip(r, 0, 1)])
def grau(v): return np.repeat(np.float32(v)[..., None], 3, 2) if np.ndim(v) == 2 else np.full((S, S, 3), v, np.float32)
def foto(n, satt=1., mittel=None, kontrast=1., nst=1.):
    c = cv2.imread(f'{Q}/{n}_c.jpg')[..., ::-1].astype(np.float32) / 255; m = cv2.imread(f'{Q}/{n}_n.jpg')[..., ::-1].astype(np.float32) / 255; r = cv2.imread(f'{Q}/{n}_r.jpg')[..., ::-1].astype(np.float32) / 255
    g = c.mean(2, keepdims=True); c = g + (c - g) * satt; tief = np.dstack([cv2.GaussianBlur(np.tile(c, (3, 3, 1)), (0, 0), 90)[S:2 * S, S:2 * S]]); c = c - (tief - c.mean((0, 1))) * .75  # große Flecken raus
    mi = c.mean((0, 1)); c = mi + (c - mi) * kontrast
    if mittel is not None: c = c * (np.float32(mittel) / mi)
    return np.clip(c, 0, 1), np.dstack([(m[..., :2] - .5) * nst + .5, r[..., 1]])
def holz(ton, laeng_x, seed, fein=1.):  # frische Maserung entlang x
    a = fbm(2, 48, 5, .62, seed); b = fbm(3, 7, 4, .55, seed + 90); ring = np.sin((yy * 26 + b * 5.5) * 6.2832 * .5) * .5
    f = a * .42 * fein + ring * .10 * fein + rausch(24, 512, seed + 7) * .10; c = np.float32(ton)[None, None] * (1 + f[..., None] * np.float32([.85, 1.0, 1.15])); h = a * 1.6 + ring * .3
    return (c, h) if laeng_x else (c.transpose(1, 0, 2), h.T)
def bretter(n, versatz, ton, seed, fuge, streu, rund=.0):  # n Bretter übereinander, Maserung entlang x
    r = np.random.default_rng(seed); c = np.zeros((S, S, 3), np.float32); h = np.zeros((S, S), np.float32); hb = S / n; f0, h0 = holz(ton, True, seed)
    f1, h1 = holz(ton, True, seed + 300)
    for i in range(n):
        y0, y1 = round(i * hb), round((i + 1) * hb); st = sorted(r.choice(np.arange(1, 16), versatz, replace=False) * 64) if versatz else []; kanten = [0] + list(st) + [S]; sh = r.integers(0, S)
        for k in range(len(kanten) - 1):
            a, b = kanten[k], kanten[k + 1]; q, w = (f0, h0) if r.random() < .5 else (f1, h1); dy = r.integers(0, S); dx = r.integers(0, S); iy = (np.arange(y0, y1) + dy) % S; ix = (np.arange(a, b) + (dx if versatz else sh)) % S
            t = 1 + r.normal(0, streu); war = r.normal(0, streu * .35); c[y0:y1, a:b] = q[np.ix_(iy, ix)] * t * np.float32([1 + war, 1, 1 - war]); h[y0:y1, a:b] = w[np.ix_(iy, ix)]
            if versatz: h[y0:y1, a:a + 2] -= 3; c[y0:y1, a:a + 2] *= .45
        y = np.arange(y0, y1); d = np.minimum(y - y0, y1 - 1 - y).astype(np.float32); k = np.clip(d / fuge, 0, 1); c[y0:y1] *= (.10 + .90 * k ** .7)[:, None, None]; h[y0:y1] += (np.clip(d / (fuge * 1.6), 0, 1) * 7)[:, None] + (np.sin(np.pi * (y - y0) / (y1 - y0)) * rund)[:, None]
    return c, h
L = []
# 0 Putz: feiner Reibeputz, 2,5 m
k = fbm(170, 170, 3, .7, 11); g = fbm(4, 4, 4, .5, 12); L.append(aus(grau(.80 + k * .11 + g * .035), k * 5.2, .5, .90 + k * .1))
# 1 Holzlamellen waagrecht, 2 m, 16 Lamellen
c, h = bretter(16, 0, (.475, .335, .225), 21, 4.0, .07, 1.2); L.append(aus(c, h, .55, .62))
# 2 Stehfalz, 2 m, 4 Bahnen: neutral hell, wird getönt
d = np.abs(((xx * 4) % 1) - .5) * 2; naht = np.clip((d - .955) / .03, 0, 1); f = fbm(3, 5, 4, .5, 31); L.append(aus(grau(.74 + f * .05 - .16 * np.clip((d - .90) / .06, 0, 1) * (1 - naht) + .10 * naht), naht * 9 + fbm(2, 3, 3, .5, 32) * 2.5, .6, .46 + f * .12))
# 3 Klinker, 2 m: 8 x 24 Steine
r = np.random.default_rng(41); nx, ny = 8, 24; ry = (yy * ny).astype(int); vx = (xx * nx + (ry % 2) * .5) % nx; ix = vx.astype(int); fx = vx - ix; fy = yy * ny - ry; dx = np.minimum(fx, 1 - fx) * 250; dy = np.minimum(fy, 1 - fy) * 83.3; e = np.minimum(dx, dy) + fbm(60, 60, 3, .6, 42) * 3; st = np.clip((e - 4.2) / 2.2, 0, 1); pal = np.float32([[.47, .235, .165], [.40, .19, .14], [.53, .29, .20], [.33, .17, .135], [.44, .25, .185]]); wahl = r.integers(0, 5, (ny, nx)); hell = r.normal(1, .10, (ny, nx)); korn = fbm(90, 90, 4, .65, 43); c = pal[wahl[ry, ix]] * hell[ry, ix][..., None] * (1 + korn[..., None] * .42); m = grau(.56 + korn * .12) * np.float32([1, .97, .92]); L.append(aus(m + (c - m) * st[..., None], st * 7 + korn * 4 * st, .5, .92 - .16 * st))
# 4 Sichtbeton, 2,5 m, ein Schalbrett-Stoß
c, n = foto('concrete_wall_008', .35, (.60, .595, .58), .75, .8); fu = np.clip(1 - np.minimum(np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy)) * S / 2.5, 0, 1); lo = np.zeros((S, S), np.float32)
for a in (.2, .8):
    for b in (.25, .75): dd = np.hypot(xx - a, yy - b) * S; lo = np.maximum(lo, np.clip((9 - dd) / 2, 0, 1))
L.append((np.clip(c * (1 - .45 * fu - .42 * lo)[..., None], 0, 1), n))
# 5 Parkett, 2 m, 12 Dielen mit Stößen
c, h = bretter(12, 2, (.56, .405, .265), 51, 1.8, .075); L.append(aus(c, h * .35, .5, .42 + fbm(9, 9, 4, .5, 52) * .12))
# 6 Holz glatt, 1,5 m, neutral warm
c, h = holz((.62, .46, .31), True, 61, .85); L.append(aus(c, h, .5, .55))
# 7 Lack: glatt lackiertes Metall, 1 m
k = fbm(6, 6, 6, .6, 71); L.append(aus(grau(.78 + k * .045), fbm(220, 220, 2, .7, 72) * .8, .5, .42 + k * .10))
# 8 Trapezblech senkrecht, 2 m, 8 Sicken
d = (xx * 8) % 1; p = np.clip((np.abs(d - .5) - .18) / .09, 0, 1); f = fbm(3, 4, 4, .5, 81); L.append(aus(grau(.72 + f * .05 - .12 * (1 - np.abs(p * 2 - 1)) + .03 * p), p * 14, .5, .48 + f * .1))
# 9 Terrassenplatten, 2,4 m, 4 x 4
r = np.random.default_rng(91); ix, iy = (xx * 4).astype(int), (yy * 4).astype(int); e = np.minimum(np.minimum((xx * 4) % 1, 1 - (xx * 4) % 1), np.minimum((yy * 4) % 1, 1 - (yy * 4) % 1)) * 256; st = np.clip((e - 1.6) / 1.8, 0, 1); k = fbm(140, 140, 3, .7, 92); L.append(aus(grau((.60 + k * .13 + fbm(5, 5, 4, .5, 93) * .06) * r.normal(1, .035, (4, 4))[iy, ix] * (.38 + .62 * st)) * np.float32([1, .985, .955]), st * 4 + k * 1.6, .5, .86))
# 10 Bauholz, 1 m
L.append(foto('weathered_planks', .85, (.52, .405, .285), .85))
# 11 Fels
L.append(foto('rock_face_03', .7, (.50, .48, .45)))
# 12 Solarmodul, 1 m breit x 1,7 hoch auf eine Kachel
cx, cy = (xx * 6) % 1, (yy * 10) % 1; z = np.minimum(np.minimum(cx, 1 - cx) * S / 6, np.minimum(cy, 1 - cy) * S / 10); li = np.minimum(np.abs((cx * 3) % 1 - .5) * S / 18, 99); ra = np.minimum(np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy)) * S; c = np.zeros((S, S, 3), np.float32) + np.float32([.018, .028, .058]); c += (np.clip(1 - z / 1.6, 0, 1) * .16)[..., None]; c += (np.clip(1 - li, 0, 1) * .05)[..., None]; rr = np.clip((16 - ra) / 2, 0, 1)[..., None]; c = c + (.62 - c) * rr; L.append(aus(c, rr[..., 0] * 4, .5, .16 + .3 * rr[..., 0]))
# 13 Stoff, 0,5 m
w = np.sin(xx * 6.2832 * 128) * np.sign(np.sin(yy * 6.2832 * 64)) * .5; k = fbm(8, 8, 5, .6, 131); L.append(aus(grau(.74 + w * .05 + k * .10), w * 1.2 + k * 3, .5, .97))
# 14 Zierkies, 1,2 m: Voronoi-Steine
r = np.random.default_rng(141); N = 46; px = (np.arange(N)[None] + r.random((N, N)) * .9) / N; py = (np.arange(N)[:, None] + r.random((N, N)) * .9) / N; d1 = np.full((S, S), 9., np.float32); d2 = d1.copy(); idn = np.zeros((S, S), int); gx, gy = (xx * N).astype(int), (yy * N).astype(int)
for j in range(-2, 3):
    for i in range(-2, 3):
        a, b = (gx + i) % N, (gy + j) % N; ddx = np.abs(px[b, a] - xx); ddx = np.minimum(ddx, 1 - ddx); ddy = np.abs(py[b, a] - yy); ddy = np.minimum(ddy, 1 - ddy); d = np.hypot(ddx, ddy) * N; nah = d < d1; d2 = np.where(nah, d1, np.minimum(d2, d)); idn = np.where(nah, b * N + a, idn); d1 = np.where(nah, d, d1)
ho = np.clip((d2 - d1) * 1.7, 0, 1) ** .55; hell = r.normal(.60, .10, N * N)[idn]; war = r.normal(0, .02, N * N)[idn]; L.append(aus(np.dstack([hell + war, hell, hell - war * 1.4]) * (.22 + .78 * ho)[..., None], ho * 13, .5, .85))
# 15 Rostmetall (Fässer, Altteile)
L.append(foto('rusty_metal_04', .8))
C = np.zeros((S * 4, S * 4, 3), np.uint8); NN = C.copy()
for i, (c, n) in enumerate(L):
    y, x = i // 4 * S, i % 4 * S; C[y:y + S, x:x + S] = np.round(np.clip(c, 0, 1) * 255); NN[y:y + S, x:x + S] = np.round(np.clip(n, 0, 1) * 255)
cv2.imwrite(f'{Z}/flaechen_c.jpg', C[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 93]); cv2.imwrite(f'{Z}/flaechen_n.jpg', cv2.resize(NN, (2048, 2048), interpolation=cv2.INTER_AREA)[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 94])
