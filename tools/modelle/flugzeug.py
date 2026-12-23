#!/usr/bin/env python3
"""Viermotoriges Transportflugzeug (eigenes Modell, frei erfunden, Anordnung wie bei üblichen Militärtransportern).
Aufruf: flock /tmp/schwer.lock python3 flugzeug.py [Texturgröße]  -> teile/flieger.dat (Zelle), flieger_r.dat (Rampe), flieger_p.dat (Propeller)"""
import sys, numpy as np
from werk import *
G = int(sys.argv[1]) if len(sys.argv) > 1 else 2048
LACK, GLAS, GUMMI, INNEN, BODEN, SITZ, DUNKEL, PROP, METALL, RAMPE, FELGE = range(11)
BODEN_Y = -2.65; FL = -1.30; SCH = 6.0; OE = 10.9; KL = 4.75
S = np.array([  # z, halbe Breite, oben, unten
    [-14.05, .0, -.55, -.55], [-13.98, .30, -.24, -.86], [-13.8, .58, .02, -1.10], [-13.45, .88, .30, -1.36], [-13.0, 1.14, .55, -1.56], [-12.6, 1.32, .76, -1.68], [-12.3, 1.45, .95, -1.76], [-11.95, 1.58, 1.30, -1.83], [-11.55, 1.72, 1.68, -1.89], [-11.15, 1.84, 1.95, -1.93], [-10.6, 1.97, 2.10, -1.97], [-9.8, 2.08, 2.18, -2.0], [-8.8, 2.15, 2.2, -2.0], [-7.0, 2.16, 2.2, -2.0], [-5.0, 2.16, 2.2, -2.0], [-3.0, 2.16, 2.2, -2.0], [-1.0, 2.16, 2.2, -2.0], [1.0, 2.16, 2.2, -2.0], [3.0, 2.16, 2.2, -2.0], [4.6, 2.16, 2.2, -2.0], [6.0, 2.16, 2.2, -1.98], [7.0, 2.14, 2.2, -1.74], [8.0, 2.09, 2.2, -1.42], [9.0, 2.01, 2.2, -1.08], [10.0, 1.89, 2.19, -.74], [10.9, 1.75, 2.18, -.44], [12.0, 1.53, 2.15, -.08], [13.0, 1.29, 2.12, .24], [14.0, 1.02, 2.08, .58], [15.0, .70, 2.03, .96], [15.8, .40, 1.96, 1.28], [16.25, .12, 1.85, 1.55]])
def quer(w, yt, yb, z, na=17, nb=8, e=2.35):
    """halber Querschnitt von oben Mitte bis unten Mitte, mit Naht an der Rampenkante"""
    yc = (yt+yb)/2; h = (yt-yb)/2; xe = min(1.5, w*.86); fe = np.pi-np.arcsin(min(1, (xe/max(w, 1e-6))**(e/2))); f = np.concatenate([np.linspace(0, fe, na), np.linspace(fe, np.pi, nb+1)[1:]]); sn, cs = np.sin(f), np.cos(f); return np.stack([w*np.abs(sn)**(2/e), yc+h*np.sign(cs)*np.abs(cs)**(2/e), np.full(len(f), z)], 1)
NA = 17; R = np.array([quer(s[1], s[2], s[3], s[0]) for s in S]); T = []
T.append(gitter(R, LACK, um=True, weg=lambda i, j: j >= NA-1 and S[i, 0] >= SCH-.01 and S[i, 0] < OE-.01, name='rumpf'))
# Rahmen der Heckluke und Innenraum
auf = np.where((S[:, 0] >= SCH-.01) & (S[:, 0] <= OE+.01))[0]; K = R[auf, NA-1]; rk = np.stack([K, K+[-.02, .16, 0]], 1); T.append(zeige(gitter(rk, DUNKEL), [0, -.5, 8.5])); e = R[auf[-1], NA-1:]; T.append(zeige(gitter(np.stack([e, e+[0, .16, -.02]]), DUNKEL), [0, -.5, 5]))
def innen(i):
    p = R[i, :NA].copy(); p[:, 0] *= .925; yc = p[0, 1]; p[:, 1] = p[:, 1]*.94; z = p[0, 2]
    if z < SCH-.01:  # auf Bodenhöhe abschneiden
        k = np.argmax(p[:, 1] < FL); a, b = p[k-1], p[k]; t = (FL-a[1])/(b[1]-a[1]); p[k:] = a+(b-a)*t
        q = np.linspace(0, k, NA); p = np.stack([np.interp(q, np.arange(k+1), p[:k+1, c]) for c in range(3)], 1)
    else: p[-1] = R[i, NA-1]+[-.02, .16, 0]
    return p
ii = [i for i in range(len(S)) if -7.01 <= S[i, 0] <= OE+.01]; I = np.array([innen(i) for i in ii]); T.append(zeige(gitter(I, INNEN, dichte=.62, name='innen'), [0, .2, 0])); vor = [k for k, i in enumerate(ii) if S[i, 0] < SCH+.01]
F = I[vor, -1]; T.append(zeige(gitter(np.stack([F*[0, 1, 1], F*[.5, 1, 1], F], 1), BODEN, dichte=.62), [0, 5, 0]))
b = I[0]; T.append(deckel(np.concatenate([b, [[0, b[-1, 1], b[0, 2]]], b[:1]]), INNEN, [0, 0, 0], dichte=.62)); h = I[-1]; T.append(deckel(np.concatenate([h, [[0, h[-1, 1], h[0, 2]]], h[:1]]), INNEN, [0, 0, 0], dichte=.62))
T.append(zeige(gitter(np.array([[[0, FL, SCH], [F[-1, 0], FL, SCH]], [[0, -1.98, SCH], [1.5, -1.80, SCH]]]), DUNKEL), [0, -1.5, 20]))
for z0 in np.arange(-6.4, 5.4, 1.96): T += kasten([1.42, -.86, z0+.93], [.44, .05, 1.84], SITZ, dichte=.6, fase=.02); T += rohr([1.24, -.87, z0+.05], [1.24, FL, z0+.05], .018, .018, METALL, 5, (), dichte=.5)
for z0 in (-4.5, -1.5, 1.5, 4.5): T += kasten([0, 1.98, z0], [.42, .06, .16], FELGE, dichte=.5)
for x in (.35, .95): T += kasten([x, FL+.02, -.5], [.09, .04, 12.6], METALL, dichte=.35)
# Tragwerk
def profil(n=13):
    t = (1-np.cos(np.linspace(0, np.pi, n)))/2; d = 5*(.2969*np.sqrt(t)-.126*t-.3516*t**2+.2843*t**3-.1036*t**4); return t, d
def fluegel(st, achse='x', stoff=LACK, n=13, dw=1.0, **k):
    """st: [(entlang, Vorderkante z, Tiefe, Dicke, Lage quer)]; oben und unten je ein Bogen"""
    t, d = profil(n); o = []
    for s in (1, -1):
        P = []
        for w, z, c, di, y in st: u = z+t*c; q = y+s*d*c*di+(.018*c*np.sin(np.pi*t) if achse == 'x' else 0); P.append(np.stack([np.full(n, w), q, u] if achse == 'x' else [q, np.full(n, w), u], 1))
        o.append(gitter(np.array(P), stoff, um=(s < 0) != (achse == 'y'), dichte=dw, knick=60, **k))
        if achse == 'y': break
    return o
FY = 2.32; W = [(x, -4.25+.95*(x/20.2), 4.95-2.45*(x/20.2), .155-.03*x/20.2, FY+x*.035) for x in (0, 1.7, 3.3, 5.1, 7.6, 10.2, 13, 16, 18.5, 19.7)]
def spitze(st, w, f=((.55, .82), (.85, .5), (1.0, .12))): a = st[-1]; return st+[(a[0]+w*q, a[1]+a[2]*(1-r)*.45, a[2]*r, a[3]*r, a[4]) for q, r in f]
T += fluegel(spitze(W, .5)); H = [(0, 11.55, 4.5, .11, 1.92), (1.2, 11.75, 4.25, .11, 1.95), (3.5, 12.35, 3.5, .10, 2.0), (7.6, 13.35, 2.35, .09, 2.08)]; T += fluegel(spitze(H, .4))
V = [(2.02, 6.4, 9.9, .012, 0), (2.35, 8.0, 8.3, .03, 0), (2.75, 9.55, 6.75, .055, 0), (3.3, 10.6, 5.68, .075, 0), (4.4, 11.25, 4.98, .085, 0), (6.2, 12.15, 4.02, .085, 0), (8.3, 13.2, 2.92, .08, 0)]; T += fluegel(spitze(V, .38), 'y')
Z = np.linspace(-5.7, 2.6, 13); g_ = np.sin(np.pi*np.clip((Z+5.7)/8.3, 0, 1))**.55; T.append(gitter(np.array([[[np.sin(f)*(1.0+.62*q), 1.72+(1.06*q+.35)*np.cos(f)**.8 if np.cos(f) > 0 else 1.72, z] for f in np.linspace(0, np.pi/2, 8)] for z, q in zip(Z, g_)]), LACK, um=True))
def motor(x):
    y = FY+x*.035-.42; z = -7.55; q = [(0, .40, .40, .62), (.05, .46, .46, .70), (.25, .54, .53, .82), (.8, .63, .62, .97), (1.7, .69, .68, 1.0), (2.8, .70, .70, .92), (3.8, .66, .70, .78), (4.8, .54, .62, .58), (5.7, .36, .46, .36), (6.3, .22, .30, .20)]; n = 18; w = np.linspace(0, 2*np.pi, n+1); P = np.array([[[x+np.sin(f)*a, y+(o if np.cos(f) > 0 else u)*np.cos(f)*(1 if np.cos(f) > 0 else 1), z+d] for f in w] for d, a, o, u in q]); o = [gitter(P, LACK, um=True)]
    i = P[0]; m = np.array([x, y, z]); o.append(gitter(np.stack([i, m+(i-m)*.88+[0, 0, .10], m+(i-m)*.3+[0, 0, .14]]), DUNKEL, um=False, dichte=.7)); o.append(deckel(P[-1], DUNKEL, [x, y, 9], dichte=.3)); return o
E1 = motor(5.1); T += E1; dx = 10.2-5.1; T += kopie(E1, lambda V: V+[dx, dx*.035, 0])
# Fahrwerk
Q = [(-5.0, .05), (-4.6, .42), (-3.9, .74), (-2.8, .95), (-1.2, 1.0), (1.6, 1.0), (3.0, .93), (4.2, .66), (5.0, .32), (5.4, .05)]; wn = np.linspace(0, 1, 11); sp_ = np.array([[[1.55+(1.32*np.sin(np.pi*np.clip(t*.94, 0, 1))**.62)*q if 0 < t < 1 else 1.55, -1.28+(.92*np.cos(np.pi*t)*(.35+.65*q)) if 1 else 0, z] for t in wn] for z, q in Q]); sp_[:, -1] = [[1.55-.3*q, -1.28-.65*q, z] for z, q in Q]; T.append(gitter(sp_, LACK, um=True))
def rad(x, y, z, r, b): p = [(-b*.5, r*.52), (-b*.5, r*.80), (-b*.40, r*.94), (-b*.2, r), (b*.2, r), (b*.40, r*.94), (b*.5, r*.80), (b*.5, r*.56)]; return [dreh(p, [x, y, z], [1, 0, 0], GUMMI, 20, dichte=.8), dreh([(b*.5, r*.56), (b*.36, r*.50), (b*.34, r*.24), (b*.48, r*.2), (b*.48, .001)], [x, y, z], [1, 0, 0], FELGE, 16, dichte=.8), dreh([(-b*.4, .001), (-b*.4, r*.52), (-b*.5, r*.52)], [x, y, z], [1, 0, 0], FELGE, 12, dichte=.5)]
RR = rad(2.42, BODEN_Y+.64, -.75, .64, .46); T += RR; T += kopie(RR, lambda V: V+[0, 0, 1.55]); NR = rad(.27, BODEN_Y+.50, -10.2, .50, .30); T += NR; T += rohr([.0, BODEN_Y+.50, -10.2], [0, -1.7, -10.05], .075, .10, METALL, 8, (), spiegel=False); T += rohr([-.27, BODEN_Y+.5, -10.2], [.27, BODEN_Y+.5, -10.2], .06, .06, METALL, 8, (), spiegel=False); T += rohr([.0, -1.9, -9.4], [0, BODEN_Y+.62, -10.1], .04, .04, METALL, 6, (), spiegel=False)
T += kasten([.42, -2.12, -10.1], [.03, .42, 1.5], LACK, fase=.01); T += rohr([0, 2.18, -6.6], [0, 2.75, -6.35], .035, .02, DUNKEL, 6, (1,), spiegel=False); T += rohr([.0, 2.75, -6.35], [0, 4.0, 11.0], .008, .008, DUNKEL, 4, (), spiegel=False, dichte=.1); T += rohr([1.0, -1.6, -12.3], [1.42, -1.5, -13.0], .03, .015, METALL, 6, (1,))
# Rampe: Ursprung am Scharnier, liegt nach +z
rg = dict(gruppe='_r'); T += kasten([0, -.08, KL/2], [2.94, .14, KL], RAMPE, spiegel=False, fase=.02, **rg); T += kasten([1.44, .06, KL/2], [.07, .20, KL-.1], LACK, fase=.02, **rg)
for z0 in np.arange(.35, KL-.1, .38): T += kasten([.0, .012, z0], [2.5, .035, .05], METALL, spiegel=False, dichte=.3, **rg)
T += rohr([1.42, .05, 2.9], [1.36, 2.0, 1.55], .035, .025, METALL, 6, (), **rg)
# Propeller: Ursprung Nabe, Achse z, vier Blätter
pg = dict(gruppe='_p', spiegel=False); T.append(dreh([(-.72, .001), (-.68, .10), (-.5, .22), (-.25, .32), (0, .37), (.12, .37)], [0, 0, 0], [0, 0, 1], PROP, 16, **pg)); T.append(scheibe([0, 0, .12], [1, 0, 0], [0, 1, 0], .37, DUNKEL, 16, **pg)); BL = []
for s in (1, -1):
    P = [];
    for r, c, tw, d in ((.30, .20, 62, .30), (.50, .30, 55, .20), (.80, .42, 46, .13), (1.2, .48, 37, .09), (1.6, .46, 30, .07), (1.92, .40, 26, .06), (2.08, .30, 24, .05), (2.12, .12, 24, .04)):
        t = np.linspace(-.5, .5, 7); q = np.radians(tw); x = t*c; y = s*d*c*np.sqrt(np.clip(1-(2*t)**2, 0, 1))*.5; P.append(np.stack([x*np.cos(q)-y*np.sin(q), np.full(7, r), x*np.sin(q)+y*np.cos(q)], 1))
    BL.append(gitter(np.array(P), PROP, um=s < 0, knick=60, **pg))
T += BL
for k in range(1, 4): M_ = rot([0, 0, 1], k*np.pi/2); T += kopie(BL, lambda V: V@M_.T)
B = Bild(flach(T), G)
# ---------- Malen
P, N, st, u, v = B.P, B.NO, B.stoff, B.met[..., 0], B.met[..., 1]; x, y, z = P[..., 0], P[..., 1], P[..., 2]; px = B.mm; rk = lambda f, s=0, o=3, st_=(1, 1, 1): rausch(P*np.array(st_), f, s, o)
farbe = np.zeros(P.shape, 'f4'); h = np.zeros(st.shape); rau = np.full(st.shape, .6); met = np.zeros(st.shape); ist = lambda *a: np.isin(st, a)
r1, r2, fein, strom = rk(.16, 1), rk(.19, 5), rk(2.2, 3), rausch(P*[3.2, 3.2, .35], 1., 4)
ol, hell, tief = np.array([.455, .46, .375]), np.array([.56, .54, .435]), np.array([.315, .34, .285]); lack = mix(np.broadcast_to(ol, P.shape).copy(), hell, np.clip((r1-.52)*16+(fein-.5)*2, 0, 1)); lack = mix(lack, tief, np.clip((r2-.56)*16+(fein-.5)*2, 0, 1)); lack *= (.86+.22*fein+.16*(strom-.5))[..., None]
rumpf = ist(LACK) & (np.abs(x) < 2.25) & (y < 2.4) & (z < 16.3); trag = ist(LACK) & ~rumpf
sp = linie(kachel(z, 1.55), .016, px); ln = linie(kachel(u, .95), .013, px); quer_ = linie(kachel(np.where(np.abs(N[..., 1]) > .6, x, y), 1.7), .015, px); lng = linie(kachel(z-.045*np.abs(x), 1.05), .013, px); stoss = np.where(rumpf, np.maximum(sp, ln), np.maximum(quer_, lng)); d1 = np.where(rumpf, np.abs(kachel(z, 1.55)), np.abs(kachel(np.where(np.abs(N[..., 1]) > .6, x, y), 1.7))); q1 = np.where(rumpf, u, z); niet = np.clip(1-np.hypot(d1-.05, kachel(q1, .09))/.017, 0, 1); d2 = np.where(rumpf, np.abs(kachel(u, .95)), np.abs(kachel(z-.045*np.abs(x), 1.05))); niet = np.maximum(niet, np.clip(1-np.hypot(d2-.05, kachel(np.where(rumpf, z, np.where(np.abs(N[..., 1]) > .6, x, y)), .09))/.017, 0, 1))
L_ = ist(LACK); h -= .006*stoss*L_; h += .003*niet*L_; lack *= (1-.42*stoss-.10*niet)[..., None]; bl = rk(1.4, 9, 2); lack = mix(lack, np.array([.46, .46, .43]), np.clip((bl-.70)*8, 0, .35)*np.clip((fein-.45)*6, 0, 1))
# Beulen zwischen den Spanten: das macht Blech glaubwürdig
h += .010*L_*(np.cos(kachel(z, 1.55)/1.55*2*np.pi)*-.5)*np.where(rumpf, 1, 0)*(.4+.6*rk(.5, 21, 1)); rau = np.where(L_, .50+.16*(fein-.5)+.10*(strom-.5), rau)
def rahmen(m, d, b, c, tiefe=.0):  # umlaufende Naht, optional farbiger Strich
    global lack, h
    n = linie(d, .02, px)*m; lack = lack*(1-.6*n)[..., None]; h -= .008*n
    if b: s_ = linie(d-.07, b, px)*m; lack = mix(lack, np.array(c), s_*.85)
sei = rumpf & (N[..., 0] > .5); gelb = (.80, .60, .16)
rahmen(sei, runde_box(z, y, 4.3, -.22, .50, 1.02, .16), .045, gelb); rahmen(sei, runde_box(z, y, -9.35, -.28, .44, .92, .14), .045, gelb); rahmen(sei, runde_box(z, y, 2.35, .80, .42, .34, .10), .03, gelb); rahmen(sei, runde_box(z, y, -7.4, -1.05, .7, .4, .06), 0, gelb); rahmen(sei & (z < -11), runde_box(z, y, -12.0, -.75, .32, .32, .05), 0, gelb)
for zz in (4.3, -9.35): g_ = linie(np.hypot(z-zz-.32, y+.15)-.05, .03, px)*sei; lack = lack*(1-.6*g_)[..., None]
for zz, yy, a_, b_ in ((-5.6, -.15, .30, .22), (-3.1, 1.25, .22, .16), (.6, 1.1, .34, .24), (5.9, -.55, .24, .30), (8.0, 1.35, .30, .18), (10.6, 1.3, .20, .26), (12.6, 1.25, .26, .16), (-7.2, .62, .20, .13)): rahmen(sei, runde_box(z, y, zz, yy, a_, b_, .04), 0, gelb)
for zz, a_ in ((-2.2, .5), (1.9, .62)): rahmen(sei & (y < -1.0), runde_box(z, y, zz, -1.55, a_, .2, .05), 0, gelb)
kr = np.clip((rk(9., 31, 2, (1, 1, .12))-.74)*14, 0, 1)*L_; lack = mix(lack, np.array([.60, .59, .53]), kr*.35); fl_ = rk(3.5, 17, 3); lack *= (.93+.16*fl_)[..., None]
# Ruderspalte, Streifen am Leitwerk, Ruß, blanke Vorderkanten
def spalt(m, d): global lack, h; n = linie(d, .035, px)*m; lack = lack*(1-.72*n)[..., None]; h -= .015*n
fin = trag & (np.abs(x) < .6) & (y > 2.4) & (z > 6); hinten = z-(16.22-(y-2.3)*.012); spalt(fin & (y > 3.2) & (y < 8.35), hinten+1.55-.10*(y-2.3)); wt = trag & (y > 2.1) & (np.abs(N[..., 1]) > .5) & (z < 2.5); hk = -4.25+4.95-(1.5/20.2)*np.abs(x); spalt(wt & (np.abs(x) > 2.3) & (np.abs(x) < 19.6), z-hk+1.05-.022*np.abs(x)); [spalt(wt & (z > hk-1.05+.022*np.abs(x)), np.abs(x)-q) for q in (2.3, 7.6, 13.0, 19.6)]; ht = trag & (z > 11) & (np.abs(N[..., 1]) > .5); spalt(ht & (x > .9) & (x < 7.5), z-16.0+1.25+.035*x*0+.04*x)
for a, b in ((6.05, 6.42), (6.72, 7.09)): m = fin*np.clip((np.minimum(y-.10*(z-14.5)-a, b-(y-.10*(z-14.5))))/px+.5, 0, 1); lack = mix(lack, np.array([.76, .58, .20])*(.86+.25*fein)[..., None], m*.93)
nac = trag & (y < 2.55) & (np.minimum(np.abs(np.abs(x)-5.1), np.abs(np.abs(x)-10.2)) < 1.1) & (z < -1.2); russ = (np.exp(-np.minimum(np.abs(np.abs(x)-5.1), np.abs(np.abs(x)-10.2))**2/.16)*np.clip((z+4.2)/2, 0, 1)*np.where(N[..., 1] < -.2, .8, .28))*trag*(z < 1)*(y < 3.6); lack *= (1-.75*russ*(.6+.5*strom))[..., None]
vk = wt*np.clip((-4.25+.047*np.abs(x)+.13-z)/.08, 0, 1); lack = mix(lack, np.array([.52, .52, .50]), vk*.8); met = np.where(L_, .10+.55*vk, met); rau -= .15*vk*L_
for r_ in (5.1, 10.2): m = nac & (np.abs(np.abs(x)-r_) < 1.1); spalt(m, kachel(z+7.0, 1.3)); spalt(m & (N[..., 0] > .4), y-(FY+r_*.035-.42))
schmutz = np.clip((-.9-y)/1.2, 0, 1)*rumpf*(.25+.5*strom); lack = mix(lack, np.array([.27, .25, .20]), schmutz*.6)
# Scheiben: Cockpit (Rahmen aus Abständen) und Bullaugen
def scheibe_(m, d): global lack, h, rau, met; g_ = np.clip(-d/px+.5, 0, 1)*m; r_ = np.clip((.055-d)/px+.5, 0, 1)*m-g_; lack = mix(mix(lack, np.array([.13, .135, .12]), np.clip(r_, 0, 1)), np.array([.045, .06, .07])+.10*np.clip((y[..., None]-.6)/1.4, 0, 1)*np.array([.5, .7, .85]), g_); h += .012*np.clip(r_, 0, 1); rau = rau*(1-g_)+.05*g_; met = met*(1-g_)+.55*g_
nase = rumpf & (z < -9.6); vorn = nase & (N[..., 2] < -.42) & (z > -12.6) & (y > .7)
for cx, b in ((.34, .29), (1.0, .29)): scheibe_(vorn, runde_box(x-.10*(y-1.4), y, cx, 1.42, b, .33, .06))
sf = nase & (N[..., 0] > .35) & (N[..., 2] > -.62)
scheibe_(sf, runde_box(z+.20*(y-1.2), y, -11.52, 1.12, .26, .32, .06)); scheibe_(sf, runde_box(z, y, -10.88, 1.14, .30, .32, .06)); scheibe_(sf, runde_box(z, y, -10.2, 1.16, .28, .29, .06)); scheibe_(nase & (N[..., 2] < -.2) & (y < .7), runde_box(z+.5*y, y, -12.35, .42, .30, .20, .06))
for zz in (-8.1, -5.9, 6.9, 8.9, 4.3): scheibe_(sei, np.hypot(z-zz, y-(.62 if zz != 4.3 else .30))-.17)
farbe = np.where(L_[..., None], lack, farbe)
def setz(s, c, r, m=0., k=.16): global farbe, rau, met; w = ist(s); farbe = np.where(w[..., None], np.array(c)*(1-k/2+k*fein)[..., None], farbe); rau = np.where(w, r+.12*(fein-.5), rau); met = np.where(w, m, met)
setz(GUMMI, (.085, .083, .08), .88); setz(DUNKEL, (.06, .06, .058), .7); setz(METALL, (.50, .50, .48), .38, .75); setz(FELGE, (.62, .62, .58), .5, .25); setz(PROP, (.075, .075, .078), .42, .1); setz(INNEN, (.42, .45, .40), .72); setz(BODEN, (.27, .275, .27), .62, .25); setz(RAMPE, (.29, .30, .275), .60, .2); setz(SITZ, (.44, .135, .09), .9)
gm_ = ist(GUMMI) & (np.abs(N[..., 0]) < .5); h -= .02*linie(kachel(P[..., 0], .09), .022, px)*gm_
i_ = ist(INNEN); w = i_ & (np.abs(z) < 12); sp_ = np.clip(1-np.abs(kachel(z, .98))/.07, 0, 1)*w; h += .03*np.clip(sp_*2, 0, 1); farbe = mix(farbe, farbe*1.28, np.clip(sp_*2, 0, 1)); lg = linie(kachel(y, .52), .03, px)*i_; h += .01*lg; farbe *= (1-.25*lg)[..., None]; gurt = i_ & (y > -.85) & (y < .25) & (x > 1.2) & (z < 5.4); gn = np.maximum(linie(kachel(y, .19), .05, px), linie(kachel(z, .19), .05, px))*gurt; farbe = mix(farbe, np.array([.46, .13, .085]), gn*.9); polst = i_ & (y > .4); farbe = mix(farbe, np.array([.36, .37, .33]), polst*.6)
wt_ = i_ & (np.abs(N[..., 2]) > .8) & (z < -6); d = runde_box(x, y, 0, -.35, .42, .92, .08); farbe *= (1-.6*linie(d, .04, px)*wt_)[..., None]
b_ = ist(BODEN); ri = linie(kachel(z, .5), .02, px)*b_; h -= .006*ri; farbe *= (1-.35*ri)[..., None]; ran = linie(np.abs(x)-1.16, .07, px)*b_; farbe = mix(farbe, np.array(gelb), ran*.8)
r_ = ist(RAMPE); ra = r_*(N[..., 1] > .5)*np.clip((np.abs(x)-1.24)/px, 0, 1)*np.clip((1.36-np.abs(x))/px, 0, 1); wz = ((z+x*.0) % .5 < .25); farbe = mix(farbe, np.where(wz[..., None], np.array(gelb), np.array([.08, .08, .08])), ra*.9); unter = r_ & (N[..., 1] < -.5); farbe = np.where(unter[..., None], lack, farbe)
p_ = ist(PROP); rr = np.hypot(x, y); sp2 = p_*np.clip((rr-1.93)/px, 0, 1)*(np.abs(N[..., 2]) > .2); farbe = mix(farbe, np.array([.84, .64, .16]), sp2); ring = p_*(rr < .40); farbe = mix(farbe, np.array([.24, .25, .23]), ring)
AO = B.ao(dist=2.4, proben=64, g=1024, boden=BODEN_Y-.0); inn = ist(INNEN, BODEN, SITZ); AO = np.where(inn, .35+.65*AO, AO); farbe = farbe*(.52+.48*np.clip(AO*1.25, 0, 1))[..., None]
B.schreib('flieger', farbe, B.relief(h, 1.0), np.clip(rau, .05, 1), met, np.clip(AO*1.15, 0, 1), gn=G//2, gm=G//4, q=86)
if '--schau' in sys.argv:
    E4 = lambda t, R_=np.eye(3): np.block([[R_, np.array(t, float)[:, None]], [np.zeros((1, 3)), np.ones((1, 1))]]); A = np.arcsin((FL-BODEN_Y)/KL); pr = [E4([s*e, FY+e*.035-.42, -7.55], rot([0, 0, 1], .5+e)) for e in (5.1, 10.2) for s in (1, -1)]
    schau('flieger', ('/tmp/bild_b/flieger.jpg', BODEN_Y), [([-21, -.6, 19], [-1, .8, 0], 26), ([24, 3, -26], [0, 1, 0], 32), ([-3.2, -.9, 15.5], [0, -.6, 0], 26), ([-9, -.2, -19], [0, 0, -9], 40)], extra=[('_r', [E4([0, FL, SCH], rot([1, 0, 0], A))]), ('_p', pr)])
