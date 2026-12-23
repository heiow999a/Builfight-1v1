#!/usr/bin/env python3
"""Leichter Mehrzweckhubschrauber mit Kabine, vier Sitzen, offener Schiebetür (eigenes Modell).
Aufruf: python3 hubschrauber.py [Texturgröße] [--schau] -> teile/kopter.dat, kopter_g (Scheiben), kopter_r (Hauptrotor), kopter_h (Heckrotor)"""
import sys, numpy as np
from werk import *
G = int(sys.argv[1]) if len(sys.argv) > 1 else 2048
LACK, GLAS, INNEN, SITZ, DUNKEL, METALL, ROTOR, AUSPUFF, TAFEL, SCHWARZ = range(10)
S = np.array([[-2.44, .0, 1.0, 1.0], [-2.41, .20, 1.13, .86], [-2.33, .38, 1.24, .76], [-2.18, .56, 1.40, .66], [-1.96, .71, 1.60, .57], [-1.68, .83, 1.83, .51], [-1.40, .895, 2.02, .48], [-1.15, .925, 2.13, .465], [-1.04, .932, 2.165, .46], [-.6, .94, 2.21, .46], [-.17, .94, 2.22, .46], [-.06, .94, 2.22, .46], [.3, .94, 2.22, .46], [.7, .94, 2.22, .46], [1.06, .94, 2.22, .46], [1.17, .94, 2.22, .46], [1.5, .93, 2.21, .48], [1.9, .875, 2.18, .58], [2.25, .74, 2.14, .77], [2.6, .575, 2.10, 1.0], [2.95, .44, 2.06, 1.20], [3.3, .345, 2.03, 1.34]])
t = np.array([0, .0012, .013, .052, .10, .20, .35, .50, .575, .72, .87, .94, .985, 1.]); e = 2.6; bx = (1-np.abs(2*t-1)**e)**(1/e); bx[[0, -1]] = 0
R = np.array([[[w*q, yt+(yb-yt)*f, z] for f, q in zip(t, bx)] for z, w, yt, yb in S]); mi = np.stack([np.zeros(len(S)), (S[:, 2]+S[:, 3])/2, S[:, 0]], 1)[:, None]; dk = .045; ab = np.maximum(np.stack([S[:, 1], (S[:, 2]-S[:, 3])/2], 1), .02); I = R.copy(); I[..., 0] *= np.maximum(1-dk/ab[:, None, 0], .3); I[..., 1] = mi[..., 1]+(R[..., 1]-mi[..., 1])*np.maximum(1-dk/ab[:, None, 1], .3); I[:, :, 2] += np.where(S[:, 0] < -1.9, .04, 0)[:, None]
art = np.zeros((len(S)-1, len(t)-1), int)
for i in range(len(S)-1):
    a, b = S[i, 0], S[i+1, 0]
    for j in range(len(t)-1):
        if a >= -2.34 and b <= -1.14 and 1 <= j <= 7: art[i, j] = 1       # Frontscheibe
        if a >= -2.19 and b <= -1.39 and j == 9: art[i, j] = 1            # Kinnfenster
        if a >= -1.05 and b <= -.16 and 4 <= j <= 7: art[i, j] = 1        # Vordertür
        if a >= -.07 and b <= 1.07 and 4 <= j <= 9: art[i, j] = 2         # Schiebetür offen
T, GL = schale(R, art, dk, LACK, INNEN, GLAS, I); T = [T, GL]
i0, i1 = 11, 14; D = R[i0:i1+1, 4:11].copy(); D[..., 0] += .055; D[..., 2] += 1.14; DI = D.copy(); DI[..., 0] -= .035; da = np.zeros((i1-i0, 6), int); da[:, 0:4] = 1; da[0, :4] = da[-1, :4] = 1; w_, g_ = schale(D, da, .03, LACK, DUNKEL, GLAS, DI)
fr = []
for a, b in (((0, 0), (i1-i0, 0)), ((0, 4), (i1-i0, 4)), ((0, 0), (0, 4)), ((i1-i0, 0), (i1-i0, 4))): fr += rohr(D[a]-[.012, 0, 0], D[b]-[.012, 0, 0], .028, .028, LACK, 6, (0, 1))
T += [w_, g_, fr]; T += [zeige(gitter(np.stack([D[k], DI[k]]), LACK, dichte=.5), D.mean((0, 1)), False) for k in (0, -1)]; T += [zeige(gitter(np.stack([D[:, k], DI[:, k]]), LACK, dichte=.5), D.mean((0, 1)), False) for k in (0, -1)]; T += rohr([.965, 2.03, -.1], [.965, 2.03, 2.05], .012, .012, METALL, 5, ()); T += rohr([.985, .585, -.1], [.985, .585, 2.0], .012, .012, METALL, 5, ())
# Kabine: Boden, Trennwand, Sitze, Tafel, Knüppel
bo = [k for k in range(5, 17)]; T.append(zeige(gitter(np.array([[[0, .575, S[k, 0]], [I[k, 11, 0]*.97, .575, S[k, 0]]] for k in bo]), SCHWARZ, dichte=.35), [0, 9, 0])); q = (I[15]+I[16])/2; q[:, 2] = 1.36; mp = np.array([0, 1.35, 1.36]); T.append(zeige(gitter(np.stack([np.repeat(mp[None], len(q), 0), q]), INNEN, dichte=.4), [0, 1.3, -5]))
def sitz(x, z): return [kasten([x, .80, z], [.42, .06, .42], METALL, dichte=.3, fase=.01), kasten([x, .885, z-.01], [.46, .13, .48], SITZ, fase=.05, dichte=.7), kasten([x, 1.27, z+.285], [.44, .62, .11], SITZ, rot([1, 0, 0], .16), fase=.045, dichte=.7), kasten([x, 1.68, z+.35], [.24, .17, .09], SITZ, rot([1, 0, 0], .16), fase=.035, dichte=.7), kasten([x, .68, z], [.30, .2, .30], SCHWARZ, dichte=.2), kasten([x+.215, .945, z-.02], [.05, .07, .36], SITZ, fase=.02, dichte=.5)]
A = sitz(.40, -.33); T += A; T += kopie(A, lambda V: V+[-.02, 0, 1.24]); T += kasten([.20, 1.10, -1.52], [.42, .40, .20], SCHWARZ, rot([1, 0, 0], -.25), fase=.03, dichte=.5); T.append(gitter(np.array([[[0, .95, -1.43], [.40, .95, -1.43]], [[0, 1.30, -1.345], [.40, 1.30, -1.345]]])+[0, 0, .022], TAFEL, dichte=1.2)); zeige(T[-1], [0, 1.4, 5]); T += kasten([.0, .74, -.95], [.22, .30, .95], SCHWARZ, fase=.02, dichte=.4, spiegel=False)
T += rohr([.40, .60, -1.06], [.40, .92, -.93], .014, .012, METALL, 6, ()); T += rohr([.40, .90, -.94], [.40, 1.04, -.89], .022, .020, SCHWARZ, 7); T += rohr([.67, .62, -.26], [.67, 1.0, -.58], .014, .020, SCHWARZ, 7)
# Triebwerkshaube, Mast, Auspuff
Q = np.array([[-.75, .16, 2.215], [-.62, .30, 2.30], [-.35, .42, 2.42], [.0, .50, 2.55], [.5, .54, 2.62], [1.1, .54, 2.62], [1.7, .52, 2.58], [2.2, .47, 2.50], [2.6, .41, 2.38], [2.9, .34, 2.24], [3.15, .26, 2.08]]); f = np.linspace(0, np.pi/2, 9); T.append(gitter(np.array([[[w*np.sin(q)**.62, u+(o-u)*np.cos(q)**.62 if q < np.pi/2-1e-6 else u, z] for q in f] for z, w, o in Q for u in [np.interp(z, [1.3, 2.2, 3.15], [2.165, 2.09, 2.0])]]), LACK, um=True))
T += rohr([.0, 2.33, 2.55], [0, 2.44, 3.22], .165, .15, AUSPUFF, 16, (), spiegel=False); T.append(zeige(scheibe([0, 2.44, 3.218], [.0, .987, -.16], [1, 0, 0], .148, SCHWARZ, 16, spiegel=False, dichte=.3), [0, 2.5, 20])); T += rohr([0, 2.5, .16], [0, 2.98, .16], .13, .075, METALL, 12, (), spiegel=False)
for w in range(3): q = w*2.094+.5; T += rohr([.20*np.cos(q), 2.58, .16+.20*np.sin(q)], [.12*np.cos(q), 2.90, .16+.12*np.sin(q)], .016, .016, METALL, 6, (), spiegel=False)
# Heckausleger, Leitwerke
hz = np.linspace(0, 1, 8); n = 13; T.append(gitter(np.array([[[np.sin(q)*(.345-.205*s), 1.685+.26*s+np.cos(q)*(.345-.195*s), 3.3+s*4.05] for q in np.linspace(0, np.pi, n)] for s in hz]), LACK, um=True)); T.append(gitter(np.array([[[np.sin(q)*.14*r, 1.945+np.cos(q)*.15*r, 7.35+d] for q in np.linspace(0, np.pi, n)] for d, r in ((0, 1), (.06, .8), (.09, .02))]), LACK, um=True, dichte=.6))
def blatt(st, achse, stoff, n=9, **k):
    t_ = (1-np.cos(np.linspace(0, np.pi, n)))/2; d = 5*(.2969*np.sqrt(t_)-.126*t_-.3516*t_**2+.2843*t_**3-.1036*t_**4); o = []
    for s in ((1,) if achse == 'y' else (1, -1)): o.append(gitter(np.array([np.stack([np.full(n, w), y+s*d*c*di, z+t_*c], 1) if achse == 'x' else np.stack([y+s*d*c*di, np.full(n, w), z+t_*c], 1) for w, z, c, di, y in st]), stoff, um=(s < 0) != (achse == 'y'), knick=60, **k))
    return o
T += blatt([(1.93, 6.62, .74, .11, 0), (2.4, 6.86, .62, .11, 0), (2.9, 7.12, .50, .10, 0), (3.08, 7.24, .40, .08, 0), (3.12, 7.34, .22, .02, 0)], 'y', LACK); u_ = blatt([(1.12, 6.98, .30, .03, 0), (1.16, 6.90, .42, .10, 0), (1.5, 6.76, .56, .11, 0), (1.93, 6.62, .74, .11, 0)], 'y', LACK); T += u_
T += blatt([(.0, 5.62, .46, .12, 1.86), (.9, 5.68, .40, .12, 1.88), (1.12, 5.72, .33, .11, 1.885), (1.15, 5.78, .2, .03, 1.885)], 'x', LACK); q = [np.array(p) for p in ([0, 1.16, 7.2], [0, .98, 7.38], [0, .92, 7.2], [0, 1.02, 6.7], [0, 1.30, 6.2], [0, 1.66, 5.8])]; T += [rohr(q[i], q[i+1], .013, .013, SCHWARZ, 5, (), spiegel=False) for i in range(5)]
# Kufen
def zug(P, r, st, n=8, **k): return [rohr(P[i], P[i+1], r, r, st, n, (0, 1), **k) for i in range(len(P)-1)]
T += zug([[1.05, .40, -2.18], [1.05, .20, -2.02], [1.05, .085, -1.80], [1.05, .055, -1.55], [1.05, .055, 1.55]], .045, SCHWARZ)
for z in (-1.02, .98): T += zug([[0, .50, z], [.50, .48, z], [.82, .36, z], [.99, .20, z], [1.05, .07, z]], .036, SCHWARZ)
T += kasten([1.0, .40, -.35], [.20, .025, .62], SCHWARZ, dichte=.4, fase=.008); T += rohr([.80, .38, -.35], [.93, .40, -.35], .016, .016, SCHWARZ, 5, ()); T += rohr([1.05, .06, -.1], [1.0, .39, -.1], .014, .014, SCHWARZ, 5, ())
T += rohr([0, 2.16, -.95], [0, 2.52, -1.12], .016, .006, SCHWARZ, 6, (), spiegel=False); T += rohr([0, .47, -1.0], [0, .22, -1.2], .016, .006, SCHWARZ, 6, (), spiegel=False); T += rohr([.0, 2.02, 4.2], [0, 2.38, 4.45], .009, .004, SCHWARZ, 5, (), spiegel=False); T += rohr([0, 2.06, 3.7], [0, 2.14, 3.72], .035, .03, METALL, 10, (1,), spiegel=False); T += kasten([.62, .50, -1.45], [.16, .05, .16], METALL, fase=.02, dichte=.5)
# Hauptrotor (Ursprung Nabe, Achse y) und Heckrotor (Achse x)
rg = dict(gruppe='_r', spiegel=False); T.append(dreh([(-.10, .10), (-.06, .17), (.02, .19), (.06, .15), (.12, .10), (.15, .001)], [0, 0, 0], [0, 1, 0], METALL, 18, **rg)); T.append(dreh([(-.16, .12), (-.13, .20), (-.10, .20), (-.10, .10)], [0, -.03, 0], [0, 1, 0], SCHWARZ, 18, **rg)); BL = []
for s in (1, -1):
    P = []
    for r, c, tw, d in ((.42, .12, 12, .45), (.60, .15, 12, .30), (.85, .27, 11, .12), (1.8, .27, 9, .11), (3.0, .27, 6, .10), (4.25, .27, 3, .10), (4.42, .24, 3, .09), (4.46, .12, 3, .04)):
        q_ = np.linspace(0, 1, 7); w = np.radians(tw); x = (q_-.3)*c; y = s*d*c*np.sqrt(np.clip(4*q_*(1-q_), 0, 1))*.5; P.append(np.stack([x*np.cos(w)+y*np.sin(w), -.022*(r-.4)**1.55*.55-x*np.sin(w)+y*np.cos(w), np.full(7, -r)], 1))
    BL.append(gitter(np.array(P), ROTOR, um=s < 0, knick=70, **rg))
BL += [rohr([0, 0, -.14], [0, 0, -.48], .055, .045, METALL, 8, (1,), **rg), kasten([.0, .0, -.40], [.13, .075, .20], SCHWARZ, fase=.015, dichte=.6, **rg), rohr([.13, -.05, -.10], [.11, -.02, -.44], .012, .012, METALL, 5, (), **rg)]; T += BL
for k in range(1, 4): M_ = rot([0, 1, 0], k*np.pi/2); T += kopie(BL, lambda V: V@M_.T)
hg = dict(gruppe='_h', spiegel=False); T += rohr([-.10, 0, 0], [.06, 0, 0], .05, .05, METALL, 10, (0, 1), **hg); hb = []
for s in (1, -1): P = [np.stack([s*d*c*np.sqrt(np.clip(1-(2*q)**2, 0, 1))*.5+q*c*.18, np.full(6, r), q*c], 1) for r, c, d in ((.07, .07, .5), (.20, .16, .16), (.88, .16, .11), (.93, .10, .05)) for q in [np.linspace(-.5, .5, 6)]]; hb.append(gitter(np.array(P), ROTOR, um=s > 0, knick=70, **hg))
T += hb; T += kopie(hb, lambda V: V*[1, -1, -1]); T += rohr([.0, 1.98, 7.02], [.22, 1.98, 7.02], .05, .05, METALL, 10, (), spiegel=False)
B = Bild(flach(T), G); P, N, st = B.P, B.NO, B.stoff; x, y, z = P[..., 0], P[..., 1], P[..., 2]; px = B.mm; fein = rausch(P, 5., 3); gr = rausch(P, .9, 7); ist = lambda *a: np.isin(st, a); farbe = np.zeros(P.shape, 'f4'); rau = np.full(st.shape, .6); met = np.zeros(st.shape); h = np.zeros(st.shape)
def setz(s, c, r, m=0., k=.12): global farbe, rau, met; w = ist(s); farbe = np.where(w[..., None], np.array(c)*(1-k/2+k*fein)[..., None], farbe); rau = np.where(w, r+.10*(fein-.5), rau); met = np.where(w, m, met)
setz(LACK, (.115, .150, .245), .24, .30, .06); setz(GLAS, (.05, .06, .07), .05, 0); setz(INNEN, (.20, .205, .215), .82); setz(SITZ, (.17, .17, .18), .58, 0, .25); setz(DUNKEL, (.10, .11, .14), .6); setz(METALL, (.46, .46, .46), .36, .8); setz(ROTOR, (.105, .108, .112), .48, .05); setz(AUSPUFF, (.42, .34, .25), .42, .85, .3); setz(TAFEL, (.055, .055, .06), .5); setz(SCHWARZ, (.075, .075, .08), .55, .1)
L_ = ist(LACK); u, v = B.met[..., 0], B.met[..., 1]; seite = L_ & (N[..., 0] > .45)
def naht(m, d, b=.012, t=.004): global farbe, h; n = linie(d, b, px)*m; farbe = farbe*(1-.62*n)[..., None]; h -= t*n
rumpf = L_ & (z < 3.4); naht(rumpf & (y > .5), z+1.095); naht(rumpf & (y > .5) & (y < 2.1), z+.115); naht(rumpf & (y > .55) & (y < 2.1) & (z > 1.05), z-1.11); [naht(L_ & (z > 3.2), z-q) for q in (3.31, 4.5, 5.5, 6.45)]; naht(rumpf & (z > 1.15) & (y < 2.02) & (N[..., 0] > .3), y-1.13); naht(rumpf & (z > -1.05) & (z < -.12), y-.615)
hb_ = L_ & (y > 2.05) & (z > -.8) & (z < 3.2) & (np.abs(x) < .6); [naht(hb_, z-q) for q in (.02, .95, 1.9, 2.62)]; [naht(hb_ & (z > .02) & (z < 2.6), y-q) for q in (2.18,)]
gi = hb_ & (N[..., 0] > .5) & (z > 1.05) & (z < 1.75) & (y > 2.24) & (y < 2.47); la = linie(kachel(y, .036), .015, px)*gi; farbe *= (1-.75*la)[..., None]; h -= .01*la; ei = hb_ & (N[..., 0] > .35) & (z > -.32) & (z < -.04) & (y > 2.18) & (y < 2.40); farbe = np.where(ei[..., None], np.array([.03, .03, .035]), farbe); rau = np.where(ei, .8, rau)
d1 = np.abs(kachel(z, 1.18)); nt = np.clip(1-np.hypot(kachel(y+x, .055), np.abs(z-np.round(z/1.18)*1.18)-.03)/.008, 0, 1)*L_*(z > 3.2); h += .002*nt
gf = seite & (np.hypot(z+.24, (y-1.05)*2.2) < .07); farbe = mix(farbe, np.array([.55, .55, .55]), gf*1.); met = np.where(gf, .8, met); schr = np.clip((fein-.60)*7, 0, 1)*np.clip((gr-.5)*4, 0, 1)*L_; rau += .10*schr+.05*(gr-.5)*L_; farbe *= (1+.10*(gr-.5)*L_)[..., None]
fl = L_ & (z > 6.6) & (y > 2.52) & (np.abs(x) < .1); s_ = np.clip((np.minimum(y-2.62, 2.80-y))/px+.5, 0, 1)*fl; farbe = mix(farbe, np.array([.72, .70, .66]), s_*.9); w_ = ist(INNEN) & (np.abs(N[..., 1]) < .9); h += .004*np.clip(np.sin(y*60), 0, 1)*w_
si = ist(SITZ); nh = np.maximum(linie(kachel(y-1.02, .125), .010, px)*(np.abs(N[..., 2]) > .5), linie(kachel(z, .125), .010, px)*(np.abs(N[..., 1]) > .6))*si; h -= .012*nh; farbe *= (1-.45*nh)[..., None]; la = si & (np.abs(np.abs(x-.39)-.0) < .2)
for c in (.12, .30, .5): si2 = 0
gu = si & (N[..., 2] < -.5) & (np.minimum(np.abs(x-.29), np.abs(x-.51)) < .022); farbe = np.where(gu[..., None], np.array([.21, .20, .18]), farbe)
ta = ist(TAFEL)
for cx, cy, r_ in ((.09, 1.20, .055), (.215, 1.20, .055), (.335, 1.20, .045), (.09, 1.06, .055), (.215, 1.06, .055), (.335, 1.08, .045)): d = np.hypot(x-cx, (y-cy)*1.03)-r_; farbe = np.where((ta & (d < 0))[..., None], np.array([.018, .02, .022]), farbe); rg_ = linie(d, .008, px)*ta; farbe = mix(farbe, np.array([.5, .5, .5]), rg_); wi = np.arctan2(y-cy, x-cx); st_ = linie(d+.010, .010, px)*(np.abs(kachel(wi, .52)) < .09)*ta; farbe = mix(farbe, np.array([.85, .87, .82]), st_); ze = ta & (d < -.008) & (np.abs((x-cx)*np.sin(.9+cx*9)-(y-cy)*np.cos(.9+cx*9)) < .003) & ((x-cx)*np.cos(.9+cx*9)+(y-cy)*np.sin(.9+cx*9) > 0); farbe = np.where(ze[..., None], np.array([.9, .6, .2]), farbe)
ro = ist(ROTOR); r_ = np.maximum(np.abs(z), np.abs(y)*3*(np.abs(y) > .15)); hauptb = ro & (np.abs(z) > .5); farbe = mix(farbe, np.array([.86, .62, .13]), hauptb*np.clip((np.abs(z)-4.18)/px, 0, 1)); heckb = ro & (np.abs(z) < .2); farbe = mix(farbe, np.array([.86, .62, .13]), heckb*np.clip((np.abs(y)-.80)/px, 0, 1)); au = ist(AUSPUFF); farbe = mix(farbe, np.array([.16, .12, .10]), au*np.clip((z-2.95)/.3, 0, 1)*.7)
AO = B.ao(dist=1.4, proben=64, g=1024, boden=0.); farbe = farbe*(.55+.45*np.clip(AO*1.2, 0, 1))[..., None]; B.schreib('kopter', farbe, B.relief(h), np.clip(rau, .05, 1), met, np.clip(AO*1.15, 0, 1), gn=G//2, gm=G//4, q=88)
if '--schau' in sys.argv:
    E4 = lambda t, R_=np.eye(3): np.block([[R_, np.array(t, float)[:, None]], [np.zeros((1, 3)), np.ones((1, 1))]])
    schau('kopter', ('/tmp/bild_b/kopter.jpg', 0), [([7.5, 2.0, -5.5], [0, 1.4, 1.2], 32), ([-9, 2.6, 5.5], [0, 1.4, 2.2], 34), ([3.4, 1.7, -2.2], [0, 1.2, 0], 30), ([.9, 6, -8], [0, 1.5, 1], 34)], extra=[('_r', [E4([0, 3.02, .16], rot([0, 1, 0], .5))]), ('_h', [E4([.24, 1.98, 7.02], rot([1, 0, 0], .6))])])
