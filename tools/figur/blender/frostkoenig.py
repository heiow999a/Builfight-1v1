# FROSTKÖNIG: geschlossener Eisritter. Aufruf: python3 frostkoenig.py [probe|voll] [ansichten]
from basis import *
from platten import *
from mathutils import Vector, geometry
from mathutils.bvhtree import BVHTree
import random, bmesh, os
ORDNER = '/tmp/frost/'; os.makedirs(ORDNER, exist_ok=True); rnd = random.Random(11); rng = np.random.default_rng(11); D2R = np.pi/180
sm = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); mn = lambda *a: np.minimum.reduce(a)
# ================= Körper =================
def grundkoerper():
    start(); mo = mensch(dict(gender=1.0, age=.5, muscle=.88, weight=.60, proportions=.80, height=.565)); mo.name = 'Mensch_Grundlage'; HS = hol('mpfb.services.humanservice', 'HumanService'); rig = HS.add_builtin_rig(mo, 'mixamo')
    gi = {g.name: g.index for g in mo.vertex_groups}; koerper = set(i for i, v in enumerate(mo.data.vertices) if any(g.group == gi['body'] for g in v.groups))
    kb = mo.data.shape_keys.key_blocks; n = len(mo.data.vertices); a = np.zeros(n*3); kb[0].data.foreach_get('co', a); s = a.copy()
    for k in kb[1:]: b = np.zeros(n*3); k.data.foreach_get('co', b); s += (b-a)*k.value
    R = s.reshape(-1, 3); fl = [list(p.vertices) for p in mo.data.polygons if all(i in koerper for i in p.vertices)]; me = bpy.data.meshes.new('k'); me.from_pydata(R.tolist(), [], fl); ko = bpy.data.objects.new('k', me); bpy.context.scene.collection.objects.link(ko)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(me); bm.free(); su = ko.modifiers.new('s', 'SUBSURF'); su.levels = 2; ko.modifiers.new('t', 'TRIANGULATE'); e = ko.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V = np.zeros(len(e.vertices)*3); e.vertices.foreach_get('co', V); V = V.reshape(-1, 3); T = np.zeros(len(e.polygons)*3, 'i4'); e.polygons.foreach_get('vertices', T); T = T.reshape(-1, 3).astype(np.int64); bpy.data.objects.remove(ko); mo.hide_render = True; mo.hide_viewport = True; rig.hide_render = True
    x, y, z = V.T; ax = np.abs(x); hd = np.array(rig.data.bones['mixamorig:LeftHand'].head_local); fest = np.where((ax > hd[0]-.01), 1., 0.); A_ = nachbarn(len(V), T)
    for _ in range(6): fest = A_@fest
    S = glatt(V, T, 70, fest); return S, T, rig
SP = ORDNER+'grund'
if os.environ.get('SCHNELL') and os.path.exists(SP+'.npz'):
    bpy.ops.wm.open_mainfile(filepath=SP+'.blend'); q_ = np.load(SP+'.npz'); S, T = q_['S'], q_['T']; rig = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
else:
    S, T, rig = grundkoerper()
    if os.environ.get('SCHNELL'): np.savez(SP, S=S, T=T); bpy.ops.wm.save_as_mainfile(filepath=SP+'.blend')
kn = {b.name.split(':')[1]: (np.array(b.head_local), np.array(b.tail_local)) for b in rig.data.bones}
NS = normalen(S, T); x, y, z = S.T; ax = np.abs(x)
def knoten(name, P=S):
    a, b = kn[name]; d = b-a; L = np.linalg.norm(d); d = d/L; Q = np.c_[np.abs(P[:, 0]), P[:, 1:]]-a; t = Q@d; r = Q-t[:, None]*d; return t, L, np.linalg.norm(r, axis=1), r, d
tA, LA, rA, vA, dA = knoten('LeftArm'); tU, LU, rU, vU, dU = knoten('LeftForeArm'); tH, LH, rH, vH, dH = knoten('LeftHand'); tB, LB, rB, vB, dB = knoten('LeftLeg'); tO, LO, rO, vO, dO = knoten('LeftUpLeg')
# Rumpf breiter und taillenlos: kräftiger Ritter
f_ = (.17*np.exp(-((z-1.17)/.10)**2)+.05*np.exp(-((z-1.33)/.06)**2))*sm(.75, .95, z)*sm(1.42, 1.36, z)*np.where((tA > .10) & (ax > .20), 0, 1); S = S*np.c_[1+f_, 1+f_*.55, np.ones(len(S))]; NS = normalen(S, T); x, y, z = S.T; ax = np.abs(x)
# ================= Karten: Winkel (Grad) und Höhe um eine Achse, Radius aus dem Körper =================
class Karte:
    def __init__(s, a, d, vorn, t0, t1, maske=None, huelle=False, weich=2., rfun=None, nt=120, na=180):
        s.a = np.array(a, float); s.d = np.array(d, float)/np.linalg.norm(d); e = np.array(vorn, float); e -= s.d*(e@s.d); s.e1 = e/np.linalg.norm(e); s.e2 = np.cross(s.d, s.e1)
        if s.e2[0] < 0: s.e2 = -s.e2
        s.t0, s.t1, s.nt, s.na = t0, t1, nt, na; W_ = np.arange(na)*2*np.pi/na; tt = np.linspace(t0, t1, nt)
        if rfun is not None: s.R = np.array([[rfun(w, t) for w in W_] for t in tt])
        else:
            TT = T[maske[T].all(1)]; bv = BVHTree.FromPolygons(S.tolist(), TT.tolist()); s.R = np.full((nt, na), np.nan)
            for i, t in enumerate(tt):
                o = Vector(s.a+s.d*t)
                for j, w in enumerate(W_):
                    ri = Vector(s.e1*np.cos(w)+s.e2*np.sin(w)); h = bv.ray_cast(o+ri*.5, -ri, .5)
                    if h[0] is not None: s.R[i, j] = .5-h[3]
            for i in range(nt):
                g = np.isfinite(s.R[i])
                if g.sum() > 5: s.R[i] = np.interp(np.arange(na), np.r_[np.where(g)[0]-na, np.where(g)[0], np.where(g)[0]+na], np.tile(s.R[i][g], 3))
            gut = np.isfinite(s.R[:, 0]); k = np.arange(nt)
            for j in range(na): s.R[:, j] = np.interp(k, k[gut], s.R[gut, j])
        if huelle:
            c = np.cos(W_[:, None]-W_[None]); h = np.max(s.R[:, :, None]*c[None], axis=1); cc = np.where(c > .05, c, np.nan); s.R = np.nanmin(h[:, None, :]/cc[None], axis=2)
        if weich:
            k = int(weich*3); g = np.exp(-.5*(np.arange(-k, k+1)/weich)**2); g /= g.sum(); a_ = s.R.copy(); s.R = sum(g[i]*np.roll(a_, i-k, 1) for i in range(2*k+1)); p = np.pad(s.R, ((k, k), (0, 0)), 'edge'); s.R = sum(g[i]*p[i:i+nt] for i in range(2*k+1)); 
            if weich < 5: s.R = np.maximum(s.R, a_-.004)
            else:  # Stoffhülle: fehlenden Abstand weich ergänzen statt hart begrenzen
                gl = lambda X: (lambda Y: sum(g[i]*np.pad(Y, ((k, k), (0, 0)), 'edge')[i:i+nt] for i in range(2*k+1)))(sum(g[i]*np.roll(X, i-k, 1) for i in range(2*k+1)))
                for _ in range(6): s.R = s.R+gl(np.maximum(a_-s.R, 0))*1.2
        s.R0 = float(np.median(s.R))
    def r(s, w, t):
        w = np.asarray(w, float)/(2*np.pi)*s.na; t = np.clip((np.asarray(t, float)-s.t0)/(s.t1-s.t0)*(s.nt-1), 0, s.nt-1.001); i = t.astype(int); j = np.floor(w).astype(int); u = t-i; v = w-j; R_ = s.R; q = lambda a, b: R_[a, b % s.na]
        return (q(i, j)*(1-v)+q(i, j+1)*v)*(1-u)+(q(i+1, j)*(1-v)+q(i+1, j+1)*v)*u
    def ort(s, w, t, h=0.):
        w, t, h = np.broadcast_arrays(np.asarray(w, float), np.asarray(t, float), np.asarray(h, float)); return s.a+t[..., None]*s.d+(np.cos(w)[..., None]*s.e1+np.sin(w)[..., None]*s.e2)*(s.r(w, t)+h)[..., None]
    def w(s, q, t, hinten=False, h=0.):  # Winkel in Grad zu einem Seitenabstand q
        g = np.linspace(0, 90, 181); f = (s.r(np.pi-g*D2R if hinten else g*D2R, np.full(181, t))+h)*np.sin(g*D2R); return float(np.interp(q, np.maximum.accumulate(f), g))
# ================= Netzbau =================
def neues(name, V, T_, mats, mi=None, reif=None, winkel=26, uv=None, grat=None):
    o = objekt(name, np.asarray(V), np.asarray(T_), [M[m] for m in mats], mi, True); me = o.data
    if reif is not None: c = me.color_attributes.new('reif', 'FLOAT_COLOR', 'POINT'); r = np.clip(np.asarray(reif), 0, 1); c.data.foreach_set('color', np.c_[r, r, r, np.ones(len(r))].astype('f4').ravel())
    if uv is not None: l = me.uv_layers.new(name='UVMap'); q = np.zeros(len(me.loops), 'i4'); me.loops.foreach_get('vertex_index', q); l.data.foreach_set('uv', uv[q].astype('f4').ravel())
    if winkel: me.set_sharp_from_angle(angle=winkel*D2R)
    if grat is not None:  # auf der Oberseite nur echte Grate scharf, sonst glatt
        ev = np.zeros(len(me.edges)*2, 'i4'); me.edges.foreach_get('vertices', ev); ev = ev.reshape(-1, 2); at = me.attributes['sharp_edge']; sh = np.zeros(len(ev), bool); at.data.foreach_get('value', sh); n = len(grat); ob = (ev < n).all(1); sh[ob] = grat[ev[ob]].all(1); at.data.foreach_set('value', sh)
    return o
def teile(P, d, zu=True):  # Linienzug gleichmässig unterteilen
    P = np.asarray(P, float); Q = []; n = len(P)
    for i in range(n if zu else n-1):
        a, b = P[i], P[(i+1) % n]; k = max(1, int(np.ceil(np.linalg.norm((b-a)[:2])/d))); Q += [a+(b-a)*j/k for j in range(k)]
    return np.array(Q if zu else Q+[P[-1]])
def flaeche(P): return .5*np.sum(P[:, 0]*np.roll(P[:, 1], -1)-np.roll(P[:, 0], -1)*P[:, 1])
def innen(P, L):
    a, b = L, np.roll(L, -1, 0); d = np.zeros(len(P), bool)
    for p, q in zip(a, b):
        k = (p[1] > P[:, 1]) != (q[1] > P[:, 1]); d ^= k & (P[:, 0] < (q[0]-p[0])*(P[:, 1]-p[1])/(q[1]-p[1]+1e-15)+p[0])
    return d
def abstand(P, segs):
    d = np.full(len(P), 9.)
    for a, b in segs: v = b-a; t = np.clip(((P-a)@v)/(v@v+1e-12), 0, 1); d = np.minimum(d, np.linalg.norm(P-a-t[:, None]*v, axis=1))
    return d
def gehrung(L):  # Aussenrichtung je Ecke eines gegen den Uhrzeigersinn laufenden Rings, Länge begrenzt
    e = np.roll(L, -1, 0)-L; e /= np.linalg.norm(e, axis=1, keepdims=True)+1e-12; n = np.c_[e[:, 1], -e[:, 0]]; m = n+np.roll(n, 1, 0); m /= np.linalg.norm(m, axis=1, keepdims=True)+1e-9; return m/np.maximum((m*n).sum(1), .4)[:, None]
def sperr(P, segs, E_, d):  # Punkte und Kanten für die Zerlegung sammeln
    n = len(E_[0]); E_[0] += [tuple(p) for p in P]; E_[1] += segs(n)
def eisplatte(name, K, umriss, grate=(), h=.004, dicke=.007, fase=.0028, loecher=(), mats=('Eis',), spiegel=False, sym=False, mitte=0., netz=.0075, kruemmung=1., lift=None, matf=None, reifbreite=.0042, rueck=True, reiff=None, winkel=26):
    f3 = lambda p: (p[0], p[1], p[2] if len(p) > 2 else 0.)
    if sym: umriss = [f3(p) for p in umriss]; umriss = umriss+[(-p[0], p[1], p[2]) for p in umriss[::-1] if abs(p[0]) > 1e-6]; grate = [[f3(p) for p in g] for g in grate]; grate = grate+[[(-p[0], p[1], p[2]) for p in g] for g in grate if any(abs(p[0]) > 1e-6 for p in g)]; loecher = list(loecher)+[[(-p[0], p[1]) for p in l] for l in loecher]
    sk = np.array([K.R0*D2R, 1, 1]); U = np.array([f3(p) for p in umriss])*sk; U = U if flaeche(U) > 0 else U[::-1]; GR = [np.array([f3(p) for p in g])*sk for g in grate]; LO = [np.array([f3(p) for p in l])*sk for l in loecher]; LO = [l if flaeche(l) < 0 else l[::-1] for l in LO]
    # grobe Zerlegung für die Facettenhöhe
    P = [tuple(p) for p in U]; E = [(i, (i+1) % len(U)) for i in range(len(U))]
    for g in GR: n = len(P); P += [tuple(p) for p in g]; E += [(n+i, n+i+1) for i in range(len(g)-1)]
    P = np.array(P); vg, _, tg, vo, _, _ = geometry.delaunay_2d_cdt([Vector(p[:2]) for p in P], E, [], 0, 1e-6); vg = np.array([tuple(v) for v in vg]); hg = np.array([np.mean(P[o, 2]) if len(o) else np.nan for o in vo])
    for i in np.where(np.isnan(hg))[0]: d = np.linalg.norm(P[:, :2]-vg[i], axis=1); w_ = 1/(d+1e-5)**2; hg[i] = (w_*P[:, 2]).sum()/w_.sum()
    tg = np.array(tg); vg3 = K.ort((vg[:, 0]/K.R0)+mitte*D2R, vg[:, 1], hg+h)
    def grob(Q):
        best = np.full(len(Q), -9.); H = np.zeros(len(Q)); X = np.zeros((len(Q), 3))
        for t in tg:
            a, b, c = vg[t]; D = (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
            if abs(D) < 1e-10: continue
            v = ((Q[:, 0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Q[:, 1]-a[1]))/D; w_ = ((b[0]-a[0])*(Q[:, 1]-a[1])-(Q[:, 0]-a[0])*(b[1]-a[1]))/D; u = 1-v-w_; g = np.minimum(np.minimum(u, v), w_); k = g > best; best[k] = g[k]; B = np.clip(np.c_[u, v, w_], 0, 1); B /= B.sum(1, keepdims=True); H[k] = (B@hg[t])[k]; X[k] = (B@vg3[t])[k]
        return H, X
    # feine Zerlegung
    U2 = U[:, :2]; ringe = [U2]+[l[:, :2] for l in LO]; ein = [teile(L-gehrung(L)*fase, netz) for L in ringe]; P = []; E = []
    for L in ein: n = len(P); P += list(map(tuple, L)); E += [(n+i, n+(i+1) % len(L)) for i in range(len(L))]
    for g in GR: q = teile(g[:, :2], netz, False); n = len(P); P += list(map(tuple, q)); E += [(n+i, n+i+1) for i in range(len(q)-1)]
    lo, hi = U2.min(0), U2.max(0); gx, gy = np.meshgrid(np.arange(lo[0], hi[0], netz), np.arange(lo[1], hi[1], netz*.866)); gx = gx+(np.arange(gx.shape[0]) % 2)[:, None]*netz*.5; G_ = np.c_[gx.ravel(), gy.ravel()]
    segs = [(a, b) for L in ein for a, b in zip(L, np.roll(L, -1, 0))]+[(a[:2], b[:2]) for g in GR for a, b in zip(g[:-1], g[1:])]; k = innen(G_, ein[0])
    for L in ein[1:]: k &= ~innen(G_, L)
    BG = []
    for g in GR:
        for a, b in zip(g[:-1, :2], g[1:, :2]):
            v_ = b-a; L_ = np.linalg.norm(v_); v_ = v_/L_; k_ = max(2, int(L_/netz)); BG += [a+v_*L_*(i+.5)/k_+s_*w_*np.array([-v_[1], v_[0]]) for i in range(k_) for s_ in (1, -1) for w_ in (reifbreite*.5,)]
    BR = [L-gehrung(L)*reifbreite for L in ein]; BG = np.vstack([np.array(BG).reshape(-1, 2)]+BR); BG = BG[innen(BG, ein[0])]
    for L in ein[1:]: BG = BG[~innen(BG, L)]
    BG = BG[abstand(BG, segs) > reifbreite*.42]
    G_ = G_[k]; G_ = G_[abstand(G_, segs) > max(netz*.45, reifbreite*1.5)] if len(G_) else G_; G_ = np.vstack([G_, BG]); P += list(map(tuple, G_)); vf, _, tf, _, _, _ = geometry.delaunay_2d_cdt([Vector(p) for p in P], E, [], 0, 1e-6); vf = np.array([tuple(v) for v in vf]); tf = np.array(tf); c = vf[tf].mean(1); k = innen(c, ein[0])
    for L in ein[1:]: k &= ~innen(c, L)
    a_ = vf[tf]; ar = (a_[:, 1, 0]-a_[:, 0, 0])*(a_[:, 2, 1]-a_[:, 0, 1])-(a_[:, 2, 0]-a_[:, 0, 0])*(a_[:, 1, 1]-a_[:, 0, 1]); tf = np.where((ar < 0)[:, None], tf[:, ::-1], tf)[k & (np.abs(ar) > 1e-10)]; be = np.unique(tf); zz = np.zeros(len(vf), int); zz[be] = np.arange(len(be)); vf = vf[be]; tf = zz[tf]; n = len(vf)
    # Rand
    ed = np.r_[tf[:, [0, 1]], tf[:, [1, 2]], tf[:, [2, 0]]]; key = ed[:, 0]*n+ed[:, 1]; rk = ed[:, 1]*n+ed[:, 0]; rand_ = ed[~np.isin(key, rk)]; nach = {}
    for a, b in rand_: nach.setdefault(a, []).append(b)
    summe = np.zeros((n, 2)); e = vf[rand_[:, 1]]-vf[rand_[:, 0]]; e /= np.linalg.norm(e, axis=1, keepdims=True)+1e-12; nn = np.c_[e[:, 1], -e[:, 0]]; np.add.at(summe, rand_[:, 0], nn); np.add.at(summe, rand_[:, 1], nn); rb = np.unique(rand_); m = summe[rb]; m /= np.linalg.norm(m, axis=1, keepdims=True)+1e-9; co = np.ones(n)
    np.minimum.at(co, rand_[:, 0], (nn*(summe[rand_[:, 0]]/(np.linalg.norm(summe[rand_[:, 0]], axis=1, keepdims=True)+1e-9))).sum(1)); aus = vf[rb]+m*(fase/np.maximum(co[rb], .4))[:, None]
    H, X = grob(vf); Ha = H[np.searchsorted(np.arange(n), rb)]
    if lift is not None: L1 = lift(vf[:, 0]/K.R0/D2R, vf[:, 1]); H = H+L1; X = X+(K.ort(vf[:, 0]/K.R0+mitte*D2R, vf[:, 1], 1.)-K.ort(vf[:, 0]/K.R0+mitte*D2R, vf[:, 1], 0.))*L1[:, None]; Ha = Ha+L1[rb]
    W_ = vf[:, 0]/K.R0+mitte*D2R; oben = K.ort(W_, vf[:, 1], h+H)
    if kruemmung < 1:  # ebene Facetten, aber nie in den Körper hinein
        Y = X+(oben-X)*kruemmung; q = Y-K.a; t = q@K.d; r = q-t[:, None]*K.d; rl = np.linalg.norm(r, axis=1); w_ = np.arctan2(r@K.e2, r@K.e1); soll = np.maximum(rl, K.r(w_, t)+dicke*.6+.001); oben = K.a+t[:, None]*K.d+r/rl[:, None]*soll[:, None]
    rr = K.ort(W_, vf[:, 1], 1.)-K.ort(W_, vf[:, 1], 0.); wa = aus[:, 0]/K.R0+mitte*D2R; ver = K.ort(wa, aus[:, 1], 0.)-K.ort(W_[rb], vf[rb, 1], 0.); r2 = oben[rb]+ver-rr[rb]*fase*.75; r3 = oben[rb]+ver-rr[rb]*dicke; z2 = np.zeros(n, int); z2[rb] = np.arange(len(rb)); m_ = len(rb); VV = [oben, r2, r3]; TT = [tf]
    a, b = z2[rand_[:, 0]], z2[rand_[:, 1]]; A, B = rand_[:, 0], rand_[:, 1]; TT += [np.c_[A, n+a, n+b], np.c_[A, n+b, B], np.c_[n+a, n+m_+a, n+m_+b], np.c_[n+a, n+m_+b, n+b]]
    if rueck: VV.append(oben-rr*dicke); o4 = n+2*m_; TT += [tf[:, ::-1]+o4, np.c_[n+m_+a, o4+A, o4+B], np.c_[n+m_+a, o4+B, n+m_+b]]
    V_ = np.vstack(VV); T_ = np.vstack(TT); dr = abstand(vf, [(a, b) for L in ein for a, b in zip(L, np.roll(L, -1, 0))]); dg = abstand(vf, [(a[:2], b[:2]) for g in GR for a, b in zip(g[:-1], g[1:])]) if GR else np.full(n, 9.); re = np.maximum(np.exp(-dr/reifbreite), .62*np.exp(-dg/(reifbreite*.45)))
    if reiff is not None: re = np.maximum(re*reiff[0], reiff[1](vf[:, 0]/K.R0/D2R, vf[:, 1]))
    re = np.r_[re, np.full(m_, 1.), np.full(m_, .45), np.zeros(n if rueck else 0)]; mi = None
    if matf is not None: mi = np.zeros(len(T_), int); mi[:len(tf)] = matf(vf[tf].mean(1)[:, 0]/K.R0/D2R, vf[tf].mean(1)[:, 1])
    uv = np.c_[np.r_[vf[:, 0], aus[:, 0], aus[:, 0], vf[:, 0] if rueck else []], np.r_[vf[:, 1], aus[:, 1], aus[:, 1], vf[:, 1] if rueck else []]]
    # Drehsinn: Normale muss von der Achse weg zeigen
    q = V_[T_[:len(tf)]]; nn = np.cross(q[:, 1]-q[:, 0], q[:, 2]-q[:, 0]); T_ = T_[:, ::-1] if (nn*rr[tf[:, 0]]).sum() < 0 else T_; o = []
    for s_, zu in ((1, '_L'), (-1, '_R')) if spiegel else ((1, ''),): o.append(neues(name+zu, V_*[s_, 1, 1], T_ if s_ == 1 else T_[:, ::-1], mats, mi, re, winkel, uv, dg < 1e-5))
    return o
def ring(name, K, profil, mats=('Eis',), tf=None, n=96, reif=None, spiegel=False, oval=None):  # umlaufendes Band, Profil = [(t, h), ...] geschlossen
    W_ = np.arange(n)*2*np.pi/n; P = np.array(profil, float); m = len(P); V_ = []
    for t, h in P: tt = t+(tf(W_/D2R) if tf else 0); V_.append(K.ort(W_, tt, h))
    V_ = np.stack(V_, 1).reshape(-1, 3); T_ = []
    for i in range(n):
        for j in range(m): a, b, c, d = i*m+j, i*m+(j+1) % m, ((i+1) % n)*m+(j+1) % m, ((i+1) % n)*m+j; T_ += [(a, b, c), (a, c, d)]
    T_ = np.array(T_); q = V_[T_]; vol = (q[:, 0]*np.cross(q[:, 1], q[:, 2])).sum(); T_ = T_[:, ::-1] if vol < 0 else T_; re = np.tile(np.array(reif if reif else [.3]*m), n); uv = np.c_[np.repeat(W_*K.R0, m), np.tile(P[:, 0]*1., n)]
    for s_, zu in ((1, '_L'), (-1, '_R')) if spiegel else ((1, ''),): neues(name+zu, V_*[s_, 1, 1], T_ if s_ == 1 else T_[:, ::-1], mats, None, re, 30, uv)
def band(t0, t1, h, d, f=.002): return [(t0, h-d), (t0, h-f), (t0+f*np.sign(t1-t0), h), (t1-f*np.sign(t1-t0), h), (t1, h-f), (t1, h-d)]
def flaechennetz(bm, d):  # jede ebene Fläche einzeln gleichmässig vernetzen, gemeinsame Kanten gleich geteilt
    VV, TT = [], []; n = 0
    for f in bm.faces:
        no = np.array(f.normal); e = np.array(f.verts[1].co-f.verts[0].co); e /= np.linalg.norm(e)+1e-12; g = np.cross(no, e); L = []
        for l in f.loops:
            a, b = l.vert, l.link_loop_next.vert; tausch = tuple(a.co) > tuple(b.co); p, q = (np.array(b.co), np.array(a.co)) if tausch else (np.array(a.co), np.array(b.co)); k = max(1, int(np.ceil(np.linalg.norm(q-p)/d))); s_ = [p+(q-p)*i/k for i in range(k+1)]; s_ = s_[::-1] if tausch else s_; L += s_[:-1]
        L = np.array(L); m = L.mean(0)
        if len(L) == 3: VV.append(L); TT.append(np.array([[n, n+1, n+2]])); n += 3; continue
        P2 = np.c_[(L-m)@e, (L-m)@g]; lo, hi = P2.min(0), P2.max(0); gx, gy = np.meshgrid(np.arange(lo[0], hi[0], d), np.arange(lo[1], hi[1], d*.866)); gx = gx+(np.arange(gx.shape[0]) % 2)[:, None]*d*.5; G_ = np.c_[gx.ravel(), gy.ravel()]
        if len(G_): G_ = G_[innen(G_, P2)]
        if len(G_): G_ = G_[abstand(G_, list(zip(P2, np.roll(P2, -1, 0)))) > d*.45]
        Q = np.r_[P2, G_] if len(G_) else P2; k = len(P2); vf, _, tf, _, _, _ = geometry.delaunay_2d_cdt([Vector(p) for p in Q], [(i, (i+1) % k) for i in range(k)], [], 0, 1e-9); vf = np.array([tuple(v) for v in vf]); tf = np.array(tf)
        if not len(tf): continue
        a_ = vf[tf]; ar = (a_[:, 1, 0]-a_[:, 0, 0])*(a_[:, 2, 1]-a_[:, 0, 1])-(a_[:, 2, 0]-a_[:, 0, 0])*(a_[:, 1, 1]-a_[:, 0, 1]); tf = np.where((ar < 0)[:, None], tf[:, ::-1], tf)[(np.abs(ar) > 1e-15) & innen(a_.mean(1), P2)]; h = np.zeros(len(vf)); 
        X = m+vf[:, :1]*e+vf[:, 1:]*g; dd = np.linalg.norm(L[:, None]-X[None], axis=2); i_ = dd.argmin(1); X[i_] = L; VV.append(X); TT.append(tf+n); n += len(X)
    V, T_ = np.vstack(VV), np.vstack(TT); _, erst, inv = np.unique(np.round(V*1e6).astype(np.int64), axis=0, return_index=True, return_inverse=True); T_ = inv.reshape(-1)[T_]; return V[erst], T_[(T_[:, 0] != T_[:, 1]) & (T_[:, 1] != T_[:, 2]) & (T_[:, 0] != T_[:, 2])]
KBV = None
def facetten(name, V_, F, dicke=.008, fase=.002, mats=('Eis',), spiegel=False, frei=None, netz=.007, reifbreite=.0042, segs=1, winkel=18):
    """geschlossener oder offener Facettenkörper; offene Flächen bekommen Wandstärke nach innen. frei = Abstand zum Körper"""
    global KBV
    V_ = np.array(V_, float)
    if frei is not None:
        KBV = KBV or BVHTree.FromPolygons(S.tolist(), T.tolist()); g = [(i/6, j/6, 1-(i+j)/6) for i in range(7) for j in range(7-i)]
        for _ in range(12):
            add = np.zeros_like(V_); ge = np.zeros(len(V_)); ok = True
            for f in F:
                for k in range(1, len(f)-1):
                    t = [f[0], f[k], f[k+1]]
                    for b in g:
                        p = np.array(b)@V_[t]; lo, no, _, d = KBV.find_nearest(Vector(p)); sd = (Vector(p)-lo).dot(no)
                        if sd < frei-1e-4 and d < .08:
                            ok = False
                            for q, w_ in zip(t, b):
                                if w_*(frei-sd) > ge[q]: ge[q] = w_*(frei-sd); add[q] = np.array(no)*w_*(frei-sd)*1.3
            if ok: break
            V_ = V_+add
    bm = bmesh.new(); vs = [bm.verts.new(v) for v in V_]; [bm.faces.new([vs[i] for i in f]) for f in F]; bm.normal_update()
    if any(e.is_boundary for e in bm.edges): bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=dicke)
    else: bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.normal_update(); ks = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > winkel*D2R]; seg = [(np.array(e.verts[0].co), np.array(e.verts[1].co)) for e in ks if e.calc_face_angle(0) > 42*D2R]
    if fase: bmesh.ops.bevel(bm, geom=ks, offset=fase, segments=segs, profile=.5, affect='EDGES', clamp_overlap=True)
    V2, T2 = flaechennetz(bm, netz); bm.free(); re = np.exp(-np.maximum(abstand(V2, seg)-fase, 0)/reifbreite)
    for s_, zu in ((1, '_L'), (-1, '_R')) if spiegel else ((1, ''),): neues(name+zu, V2*[s_, 1, 1], T2 if s_ == 1 else T2[:, ::-1], mats, None, re, 16)
def zacke(name, ort, ri, lang, r, mats=('Kristall',), flach=.7, n=6, seit=None, bauch=.22, spiegel=False, bieg=0., tief=.25, fase=.0012):  # schlanker Eiszacken mit Facetten
    d = np.array(ri, float); d /= np.linalg.norm(d); a = np.array(seit if seit is not None else (0, 1, 0), float); a -= d*(a@d); a /= np.linalg.norm(a); b = np.cross(d, a); V_ = []; F = []; pro = ((-tief, .8), (bauch, 1.), (.60, .52), (.86, .17))
    for h, f in pro:
        for k in range(n): w_ = (k+.5)*2*np.pi/n; V_.append(np.array(ort)+d*lang*h+(a*np.cos(w_)*flach+b*np.sin(w_))*r*f+b*bieg*h*h)
    V_.append(np.array(ort)+d*lang+b*bieg)
    for j in range(len(pro)-1):
        for k in range(n): q = (k+1) % n; F.append((j*n+k, j*n+q, j*n+n+q, j*n+n+k))
    m = (len(pro)-1)*n
    for k in range(n): F.append((m+k, m+(k+1) % n, len(V_)-1))
    F.append(tuple(range(n))[::-1]); facetten(name, V_, F, fase=fase, mats=mats, spiegel=spiegel, reifbreite=.005)
# ================= Materialien =================
def mat(name, art):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b = n['Principled BSDF']; geo = n.new('ShaderNodeTexCoord')
    def neu(t, ein=None, **k):
        q = n.new(t)
        for a, v in k.items(): setattr(q, a, v)
        for a, v in (ein or {}).items():
            if hasattr(v, 'is_output'): l.new(v, q.inputs[a])
            else: q.inputs[a].default_value = v
        return q
    def rampe(q, punkte):
        r = neu('ShaderNodeValToRGB'); el = r.color_ramp.elements
        while len(el) < len(punkte): el.new(.5)
        for e_, (p, c) in zip(el, punkte): e_.position = p; e_.color = (*c, 1)
        l.new(q, r.inputs[0]); return r.outputs[0]
    def rechne(op, a, c, d=None):
        e = {0: a, 1: c}; e.update({2: d} if d is not None else {}); return neu('ShaderNodeMath', e, operation=op).outputs[0]
    def misch(f, a, c, art_='MIX'): return neu('ShaderNodeMix', {0: f, 6: a, 7: c}, data_type='RGBA', blend_type=art_).outputs[2]
    def rausch(sk, det=6, verz=0., streck=(1, 1, 1), ort=None): v = neu('ShaderNodeMapping', {'Vector': ort or geo.outputs['Object'], 'Scale': streck}).outputs[0]; return neu('ShaderNodeTexNoise', {'Vector': v, 'Scale': sk, 'Detail': det, 'Distortion': verz}).outputs[0]
    reif = neu('ShaderNodeVertexColor', layer_name='reif').outputs[0]; rs = neu('ShaderNodeSeparateColor', {0: reif}).outputs[0]
    if art in ('eis', 'kristall'):
        gr = rausch(7, 8, 1.2, (1, 1, .55)); fe = rausch(34, 8, .8, (1, 1, .45)); w = rechne('ADD', rechne('MULTIPLY', gr, .72), rechne('MULTIPLY', fe, .28))
        f = rampe(w, [(.35, (.010, .034, .066)), (.44, (.030, .090, .150)), (.51, (.085, .195, .280)), (.58, (.200, .355, .440)), (.68, (.44, .59, .66))] if art == 'eis' else [(.34, (.006, .060, .17)), (.46, (.016, .17, .38)), (.56, (.055, .34, .60)), (.66, (.20, .56, .76)), (.76, (.55, .82, .92))])
        kr = rechne('MULTIPLY', rs, rampe(rausch(60, 5), [(.30, (.45, .45, .45)), (.55, (1, 1, 1))])); f = misch(kr, f, (.62, .76, .84, 1)); l.new(f, b.inputs['Base Color'])
        ro = rechne('ADD', rechne('MULTIPLY', w, .30), rechne('MULTIPLY', kr, .28)); l.new(ro, b.inputs['Roughness']); b.inputs['Metallic'].default_value = .18; b.inputs['Coat Weight'].default_value = .45 if art == 'eis' else .9; b.inputs['Coat Roughness'].default_value = .12
        l.new(f, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .04 if art == 'eis' else .30
        l.new(neu('ShaderNodeBump', {'Height': fe, 'Strength': .22, 'Distance': .003}).outputs[0], b.inputs['Normal'])
    if art == 'kette':  # versetzte Ringreihen aus der Abwicklung
        uv = neu('ShaderNodeSeparateXYZ', {0: geo.outputs['UV']}); g = .0085; v_ = rechne('DIVIDE', uv.outputs[1], g*.62); ze = rechne('FLOOR', v_, 0); u_ = rechne('ADD', rechne('DIVIDE', uv.outputs[0], g), rechne('MULTIPLY', rechne('MODULO', rechne('ADD', ze, 4000), 2), .5)); fu = rechne('SUBTRACT', rechne('FRACT', u_, 0), .5); fv = rechne('SUBTRACT', rechne('FRACT', v_, 0), .5); r_ = rechne('SQRT', rechne('ADD', rechne('MULTIPLY', fu, fu), rechne('MULTIPLY', rechne('MULTIPLY', fv, fv), .55)), 0); h_ = neu('ShaderNodeMapRange', {0: rechne('ABSOLUTE', rechne('SUBTRACT', r_, .36), 0), 1: .17, 2: .03, 3: 0., 4: 1.}).outputs[0]
        fr = rausch(9, 6); f = misch(h_, (.006, .008, .012, 1), misch(rampe(fr, [(.40, (0, 0, 0)), (.68, (1, 1, 1))]), (.13, .15, .18, 1), (.42, .54, .62, 1))); l.new(f, b.inputs['Base Color']); b.inputs['Metallic'].default_value = .65; b.inputs['Roughness'].default_value = .42; l.new(neu('ShaderNodeBump', {'Height': h_, 'Strength': .9, 'Distance': .002}).outputs[0], b.inputs['Normal'])
    if art in ('leder', 'hose', 'handschuh'):
        c = {'leder': [(.35, (.010, .007, .006)), (.55, (.030, .021, .018)), (.75, (.085, .070, .066))], 'hose': [(.35, (.005, .010, .018)), (.55, (.014, .030, .050)), (.78, (.05, .10, .15))], 'handschuh': [(.35, (.008, .010, .014)), (.6, (.030, .038, .048)), (.8, (.12, .17, .21))]}[art]
        f = misch(rechne('MULTIPLY', rs, .55), rampe(rausch(11, 8, .5), c), (.34, .42, .48, 1)); l.new(f, b.inputs['Base Color']); b.inputs['Roughness'].default_value = .62 if art != 'hose' else .85; l.new(neu('ShaderNodeBump', {'Height': rausch(16 if art == 'hose' else 120, 5, 1.5, (1, 1, 2.6)), 'Strength': .55 if art == 'hose' else .25, 'Distance': .012 if art == 'hose' else .002}).outputs[0], b.inputs['Normal'])
    if art == 'stoff':
        w = rausch(9, 9, .8, (1, 1, .5)); fa = rausch(170, 3, 0, (1, 1, .12)); f = rampe(rechne('ADD', rechne('MULTIPLY', w, .8), rechne('MULTIPLY', fa, .2)), [(.36, (.014, .034, .052)), (.50, (.042, .092, .130)), (.62, (.130, .220, .280)), (.74, (.32, .45, .52))]); kr = rechne('MULTIPLY', rs, rampe(rechne('ADD', rechne('MULTIPLY', fa, .5), rechne('MULTIPLY', w, .5)), [(.35, (.25, .25, .25)), (.60, (1, 1, 1))])); f = misch(kr, f, (.40, .49, .54, 1)); l.new(f, b.inputs['Base Color']); b.inputs['Roughness'].default_value = .9; b.inputs['Sheen Weight'].default_value = .25; l.new(neu('ShaderNodeBump', {'Height': fa, 'Strength': .35, 'Distance': .002}).outputs[0], b.inputs['Normal'])
    if art == 'fell': f = rampe(rs, [(0, (.07, .085, .10)), (.35, (.25, .29, .32)), (.75, (.52, .57, .60)), (1, (.74, .78, .81))]); l.new(f, b.inputs['Base Color']); b.inputs['Roughness'].default_value = .75; b.inputs['Sheen Weight'].default_value = .4; b.inputs['Subsurface Weight'].default_value = .0
    if art == 'dunkel': b.inputs['Base Color'].default_value = (.004, .010, .020, 1); b.inputs['Roughness'].default_value = .6
    if art == 'auge': b.inputs['Base Color'].default_value = (0, .05, .2, 1); b.inputs['Roughness'].default_value = .5; l.new(rampe(rs, [(.06, (.10, .72, 1.)), (.22, (.01, .42, 1.)), (.55, (0, .12, .80))]), b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1.7
    return m
M = {a: mat(a, b) for a, b in (('Eis', 'eis'), ('Kristall', 'kristall'), ('Kette', 'kette'), ('Leder', 'leder'), ('Hose', 'hose'), ('Handschuh', 'handschuh'), ('Stoff', 'stoff'), ('Fell', 'fell'), ('Dunkel', 'dunkel'), ('Auge', 'auge'))}
# ================= Karten =================
keinarm = ~((tA > .05) & (ax > .19)) & (z < 1.56) & ~((ax > .36))
KR = Karte((0, -.028, 0), (0, 0, 1), (0, -1, 0), .45, 1.54, keinarm, True, 2.4, nt=140)
KS = Karte((0, -.028, 0), (0, 0, 1), (0, -1, 0), .60, 1.54, keinarm, True, 7., nt=140)  # weichere Hülle für Stoff
armm = (ax > .19) & (tU < LU+.02); KO = Karte(kn['LeftArm'][0], dA, (.72, 0, .69), .055, LA+.02, armm & (tA > .02) & (tA < LA+.05) & (x > 0), True, 2.)
KU = Karte(kn['LeftForeArm'][0], dU, (.80, .45, .40), .0, LU+.02, (x > 0) & (tU > -.05) & (tU < LU+.06) & (rU < .10) & (ax > .30), True, 2.)
dE = dA+dU; dE /= np.linalg.norm(dE); KE = Karte(kn['LeftForeArm'][0]-dE*.09, dE, dA-dU, .0, .18, (x > 0) & (np.linalg.norm(np.c_[ax, y, z]-kn['LeftForeArm'][0], axis=1) < .16), True, 3., nt=60)
bA = np.array([.150, -.020, .70]); bE = kn['LeftFoot'][0]+[0, 0, .0]; dK = (bE-bA)/np.linalg.norm(bE-bA); KB = Karte(bA, dK, (0, -1, 0), .0, np.linalg.norm(bE-bA)+.0, (x > 0) & (z < .75) & (z > .03) & (y > -.17+.0*z) & ~((z < .10) & (y < -.075)), True, 2., nt=130)
bt = lambda z_: (bA[2]-z_)/-dK[2]
vx = lambda L, h=.0: [(KR.w(p[0], p[1], False, h), p[1], *(p[2:])) for p in L]; hx = lambda L, h=.0: [(KR.w(p[0], p[1], True, h), p[1], *(p[2:])) for p in L]
# ================= Körper: Kettenhemd, Hose, Handschuhe =================
c_ = S[T].mean(1); am = (tA[T].mean(1) > .0) & (np.abs(c_[:, 0]) > .19) & (c_[:, 2] > .95); un = am & (tU[T].mean(1) > .03); ha = am & (tU[T].mean(1) > LU-.02); mi = np.where(c_[:, 2] < .99, 1, 0); mi[am] = 0; mi[un] = 2; mi[ha] = 3
def abw(K, P): q = P-K.a; t = q@K.d; return np.c_[np.arctan2(q@K.e2, q@K.e1)*.105, t]
Sp = np.c_[ax, y, z]; uR = abw(KR, S)*[1.35, 1]; uO = abw(KO, Sp)*[.62, 1]; C_ = np.where(am[:, None, None], uO[T], uR[T]); um = np.where(am, .105*.62, .105*1.35)*2*np.pi; g_ = .0085; k_ = np.round(um/g_)*g_/um; C_[:, :, 0] *= k_[:, None]; um *= k_
d_ = C_[:, :, 0]-C_[:, :1, 0]; C_[:, :, 0] -= np.round(d_/um[:, None])*um[:, None]
weg = (c_[:, 2] > 1.575) | ((c_[:, 2] < .06)); ko = objekt('Koerper_Kettenhemd', S, T[~weg], [M['Kette'], M['Hose'], M['Leder'], M['Handschuh']], mi[~weg]); l = ko.data.uv_layers.new(name='UVMap'); l.data.foreach_set('uv', C_[~weg].reshape(-1, 2).astype('f4').ravel())
bm = bmesh.new(); bm.from_mesh(ko.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(ko.data); bm.free()
# ================= Rumpf =================
hs = .012
eisplatte('Bauchplatte', KR, vx([(0, 1.24), (.062, 1.27), (.095, 1.24, .002), (.083, 1.17, .004), (.072, 1.085, .004), (0, 1.085, .010)]), [vx([(0, 1.24, .010), (0, 1.085, .010)])], h=.005, sym=True)
for i, zt in enumerate((1.118, 1.152)): eisplatte('Bauchwinkel_%d' % (i+1), KR, vx([(0, zt+.060, .010), (.066, zt+.105, .002), (.074, zt+.062, .002), (0, zt, .012)]), [vx([(0, zt+.060, .010), (0, zt, .012)])], h=.010+.005*i, dicke=.006, sym=True)
eisplatte('Brust_unten', KR, vx([(0, 1.30, .008), (.10, 1.30, .004), (.135, 1.262), (.105, 1.243, .002), (.050, 1.205, .006), (0, 1.165, .014)]), [vx([(0, 1.30, .008), (0, 1.165, .014)])], h=.018, sym=True, mats=('Kristall',))
br = [*vx([(0, 1.452, .002), (.055, 1.462, .001), (.115, 1.486), (.150, 1.478), (.163, 1.435), (.168, 1.385)]), (84, 1.335), (92, 1.30), (92, 1.205), (74, 1.185, .002), *vx([(.128, 1.232, .004), (.092, 1.268, .006), (.050, 1.272, .008), (0, 1.232, .016)])]
eisplatte('Brustpanzer', KR, br, [vx([(0, 1.452, .002), (0, 1.36, .012), (0, 1.232, .016)]), vx([(0, 1.330, .014), (.070, 1.335, .010), (.135, 1.345, .010)])+[(70, 1.33, .008), (92, 1.27, .002)], vx([(.135, 1.345, .010), (.168, 1.400)])], h=hs+.006, dicke=.009, fase=.0032, sym=True)
eisplatte('Brustwappen', KR, vx([(0, 1.440, .012), (.010, 1.405, .016), (.034, 1.424, .010), (.080, 1.458, .006), (.054, 1.408, .012), (.030, 1.372, .016), (.058, 1.386, .013), (.100, 1.420, .010), (.066, 1.362, .014), (.034, 1.312, .018), (0, 1.236, .022)]), [vx([(0, 1.440, .012), (0, 1.38, .022), (0, 1.236, .026)]), vx([(0, 1.370, .022), (.034, 1.405, .016), (.070, 1.445, .008)]), vx([(0, 1.315, .025), (.034, 1.352, .020), (.086, 1.403, .013)])], h=hs+.008, dicke=.008, fase=.002, sym=True, mats=('Kristall',), reifbreite=.003, netz=.006)
ru = [*hx([(0, 1.475), (.10, 1.480), (.145, 1.470), (.165, 1.430), (.170, 1.375)]), (88, 1.325), (93, 1.30), (93, 1.20), (72, 1.185, .002), *hx([(.100, 1.222, .004), (.055, 1.275, .008), (0, 1.262, .014)])]
eisplatte('Rueckenpanzer', KR, ru, [hx([(0, 1.475), (0, 1.36, .012), (0, 1.262, .014)]), hx([(0, 1.30, .010), (.070, 1.40, .014), (.115, 1.475, .004)]), hx([(.070, 1.40, .014), (.130, 1.36, .014)])+[(76, 1.29, .005)]], h=hs+.003, dicke=.009, fase=.0032, sym=True, mitte=180)
eisplatte('Rueckenkristall', KR, hx([(0, 1.330, .012), (.016, 1.290, .014), (0, 1.235, .012)]), [[(0, 1.330, .012), (0, 1.235, .018)]], h=hs+.008, sym=True, mitte=180, mats=('Kristall',), fase=.002, reifbreite=.004)
# Halstuch in Lagen
NG = NS.copy(); A_ = nachbarn(len(S), T)
for _ in range(40): NG = A_@NG
NG /= np.linalg.norm(NG, axis=1, keepdims=True); G = glatt(S, T, 120)
n1, n2 = 120, 60; HP = []
for i in range(n2):
    v_ = i/(n2-1)
    for j in range(n1):
        w_ = j*2*np.pi/n1; c, s_ = np.cos(w_), np.sin(w_); vo = max(c, 0); zz = 1.590-v_*(.075+.075*vo**1.5+.012*(c < 0)*-c); rx = .072+.075*v_**1.2; ry = (.078+.040*v_ if c > 0 else .062+.030*v_); r_ = 1/np.hypot(c/ry, s_/rx); fl = np.array([.002+.010*abs(np.sin(np.pi*(4*v_+.12*np.sin(w_*3+i*.02))))**.55]); r_ = r_+fl[0]
        if vo > .5: r_ = max(r_, float(KR.r(w_, min(zz, 1.535)))+.002+fl[0])
        HP.append((s_*r_, -.030-c*r_, zz))
HT_ = np.array([t_ for i in range(n2-1) for j in range(n1) for a, b, c, d in ((i*n1+j, i*n1+(j+1) % n1, (i+1)*n1+(j+1) % n1, (i+1)*n1+j),) for t_ in ((a, c, b), (a, d, c))]); neues('Halstuch', HP, HT_, ['Leder'], None, np.full(len(HP), .30), 0)
# ================= Gürtel =================
ring('Guertel', KR, [(1.012, .002), (1.010, .012), (1.016, .015), (1.022, .0135), (1.080, .0135), (1.086, .015), (1.092, .012), (1.090, .002)], ('Leder',), reif=[.2, .9, .9, .15, .15, .9, .9, .2])
bu = [(0, 1.128, .010), (.040, 1.092, .008), (.066, 1.090, .004), (.062, 1.045, .004), (0, .972, .010)]
eisplatte('Guertelfassung', KR, vx(bu, .02), [vx([(0, 1.128, .010), (0, .972, .010)], .02)], h=.016, dicke=.014, sym=True, kruemmung=.2)
eisplatte('Guertelkristall', KR, vx([(0, 1.112, .010), (.048, 1.078, .010), (.046, 1.048, .010), (0, .990, .010)], .02), [vx([(0, 1.112, .010), (0, 1.060, .030), (0, .990, .010)], .02), vx([(0, 1.060, .030), (.048, 1.078, .010)], .02), vx([(0, 1.060, .030), (.046, 1.048, .010)], .02)], h=.018, dicke=.012, sym=True, kruemmung=.1, mats=('Kristall',), reifbreite=.005)
for i, w_ in enumerate((52, 76, 104, 132, 158)):
    q = [(np.cos(a)*.011/KR.R0/D2R, 1.051+np.sin(a)*.013) for a in np.arange(6)*np.pi/3]; eisplatte('Guertelniete_%d' % (i+1), KR, q, [[(0, 1.051, .007), (3, 1.056, .004)]], h=.0155, dicke=.006, fase=.0018, spiegel=True, mitte=w_, mats=('Kristall',), reifbreite=.003, netz=.006)
# ================= Rock =================
weit = lambda s_: (lambda w_, z_: s_*np.maximum(1.02-z_, 0))
def fetzen(wa, wb, z0, tief, n, spitz=None):  # gezackte Unterkante von wa nach wb
    L = []
    for i in range(n+1):
        u = i/n; w_ = wa+(wb-wa)*u; zz = z0+(tief(u) if callable(tief) else 0); L.append((w_, zz+(rnd.uniform(.022, .045) if i % 2 else -rnd.uniform(.010, .040))))
    return L
frost = lambda z0, z1: (.55, lambda w_, z_: .8*sm(z1, z0, z_)**2.2)
falten = lambda s_, n_, a_, p_=0.: (lambda w_, z_: s_*np.maximum(1.02-z_, 0)+a_*sm(1.02, .80, z_)*np.sin(w_*n_*D2R+p_))
eisplatte('Kettenschurz', KR, vx([(.045, 1.03), (.150, 1.03)])+[(KR.w(.175, .80), .80), (KR.w(.128, .725), .715), (KR.w(.060, .78), .78)], h=.004, dicke=.004, fase=.0015, spiegel=True, mats=('Kette',), lift=weit(.03), reiff=(.0, lambda a, b: 0*a))
wm = KR.w(.082, .80); zug = [(wm, 1.03), (KR.w(.086, .62), .605)]+fetzen(KR.w(.086, .60), -KR.w(.086, .60), .600, lambda u: -.115*(1-abs(2*u-1))**1.4, 12)[1:-1]+[(-KR.w(.086, .62), .605), (-wm, 1.03)]
eisplatte('Schurz_vorn', KS, zug, h=.011, dicke=.005, fase=.0018, mats=('Stoff',), lift=falten(.045, 9, .0035, 1.), reiff=frost(.52, .80), netz=.008)
a0, a1 = KR.w(.140, .80), 100; sei = [(KR.w(.112, 1.03), 1.03), (KR.w(.135, .70), .70)]+fetzen(KR.w(.135, .68), 104, .655, lambda u: -.02*np.sin(u*9), 8)+[(104, 1.03)]
eisplatte('Rock_seitlich', KS, sei, h=.017, dicke=.005, fase=.0018, mats=('Stoff',), spiegel=True, lift=falten(.075, 11, .005), reiff=frost(.60, .84), netz=.008)
hi = [(82, 1.03), (84, .70)]+fetzen(84, -84, .655, lambda u: -.13*(1-abs(2*u-1))**1.3, 22)+[(-84, .70), (-82, 1.03)]
eisplatte('Rock_hinten', KS, hi, h=.006, dicke=.005, fase=.0018, mats=('Stoff',), mitte=180, lift=falten(.075, 8, .006), reiff=frost(.52, .80), netz=.009)
eisplatte('Schurzplatte', KR, vx([(0, 1.03, .010), (.076, 1.03, .002), (.080, .925, .002), (0, .845, .010)]), [vx([(0, 1.03, .010), (0, .845, .010)])], h=.020, sym=True, lift=weit(.045))
eisplatte('Gesaessplatte', KR, hx([(0, 1.03, .008), (.118, 1.03, .002), (.108, .955, .002), (0, .895, .010)]), [[(0, 1.03, .008), (0, .895, .010)]], h=.018, sym=True, mitte=180, lift=weit(.08))
for i, (zo, zu_, h_, wv, wh) in enumerate(((.935, .795, .023, 52, 120), (1.028, .885, .037, 46, 122))):
    mi_ = (wv+wh)/2; eisplatte('Hueftplatte_%d' % (i+1), KR, [(wv+4, zo, 0), (mi_, zo, .006), (wh-4, zo, 0), (wh+2, zu_+.03, 0), (mi_+4, zu_-.004, .012), (wv-4, zu_+.022, 0)], [[(mi_, zo, .006), (mi_+4, zu_-.004, .012)]], h=h_, dicke=.008, spiegel=True, kruemmung=.85, lift=weit(.12))
# ================= Schultern =================
sc = np.array(kn['LeftArm'][0])
SV = [(.212, -.008, 1.592), (.275, -.012, 1.552), (.368, -.012, 1.592), (.352, -.012, 1.508), (.380, -.012, 1.432),  # 0 Horn innen 1 Senke 2 Horn aussen 3 Kerbe 4 Ecke
      (.172, -.090, 1.512), (.196, -.128, 1.408), (.322, -.100, 1.388), (.256, -.110, 1.500),   # 5..8 vorn
      (.172, .075, 1.512), (.196, .105, 1.408), (.322, .078, 1.388), (.256, .090, 1.500)]       # 9..12 hinten
SF = [(0, 5, 8), (0, 8, 1), (1, 8, 2), (2, 8, 3), (5, 6, 8), (6, 7, 8), (7, 4, 8), (4, 3, 8)]; SF = [f[::-1] for f in SF]+[tuple({5: 9, 6: 10, 7: 11, 8: 12}.get(i, i) for i in f) for f in SF]
facetten('Schulterplatte', SV, SF, .010, .0028, spiegel=True, frei=.016)
for i, (t0, t1, h_) in enumerate(((.145, .212, .010), (.120, .182, .017), (.085, .152, .024))):
    eisplatte('Schulterlamelle_%d' % (i+1), KO, [(100, t0, 0), (0, t0, .004), (-100, t0, 0), (-96, t1-.022, 0), (-45, t1-.004, .002), (0, t1+.012, .012), (45, t1-.004, .002), (96, t1-.022, 0)], [[(0, t0, .004), (0, t1+.012, .012)]], h=h_, dicke=.007, spiegel=True, lift=lambda w_, t_, t0=t0: .16*np.maximum(t_-t0, 0), kruemmung=.6)
# ================= Unterarme =================
for i in range(7): ring('Armwickel_%d' % (i+1), KU, [(q[0], q[1]) for q in band(.012+i*.0245, .012+i*.0245+.030, .0055+.0022*(i % 2), .006, .0025)], ('Leder',), n=64, spiegel=True, reif=[.0, .30, .12, .12, .30, .0], tf=lambda w_, i=i: .006*np.sin(w_*D2R+i*1.7))
ring('Handgelenkring', KU, band(LU-.040, LU-.008, .011, .010, .003), n=64, spiegel=True, reif=[.3, 1, .6, .6, 1, .3])
eisplatte('Armschiene', KU, [(0, -.062, .052), (30, -.004, .024), (62, .030, .008), (78, .085, .002), (70, .150, .002), (64, LU-.022, .002), (0, LU-.006, .010), (-64, LU-.022, .002), (-70, .150, .002), (-78, .085, .002), (-62, .030, .008), (-30, -.004, .024)], [[(0, -.062, .052), (0, .06, .026), (0, LU-.006, .010)], [(0, .06, .026), (62, .030, .008)], [(0, .06, .026), (-62, .030, .008)], [(0, .06, .026), (64, LU-.022, .002)], [(0, .06, .026), (-64, LU-.022, .002)]], h=.013, dicke=.009, fase=.003, spiegel=True, kruemmung=.25)
P0 = KU.ort(-34*D2R, .055, .020); zacke('Armzacke', P0, -dU*.86+(P0-KU.a-dU*((P0-KU.a)@dU))*8., .085, .013, spiegel=True, mats=('Eis',), seit=dU)
eisplatte('Ellbogenkappe', KE, [(0, .035, .006), (38, .055, .0), (46, .092, 0), (34, .128, 0), (0, .145, .006), (-34, .128, 0), (-46, .092, 0), (-38, .055, 0)], [[(0, .035, .006), (0, .092, .022), (0, .145, .006)], [(46, .092, 0), (0, .092, .022), (-46, .092, 0)]], h=.008, spiegel=True, kruemmung=.3)
# ================= Hände =================
hn = {k: kn['LeftHand'+k] for k in [f+str(i) for f in ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky') for i in (1, 2, 3)]}; mk = hn['Middle1'][0]; hq = (hn['Index1'][0]-hn['Pinky1'][0]); hd = np.cross(mk-kn['LeftHand'][0], hq); hd /= np.linalg.norm(hd); hd = hd if hd@np.array([.8, .3, .5]) > 0 else -hd; dHd = (mk-kn['LeftHand'][0]); LHd = np.linalg.norm(dHd); dHd /= LHd
KH = Karte(kn['LeftHand'][0], dHd, hd, .0, LHd+.02, (x > 0) & (tU > LU-.03) & (np.linalg.norm(Sp-hn['Thumb2'][0], axis=1) > .035) & ((Sp-kn['LeftHand'][0])@dHd < LHd+.03), True, 2., nt=50)
eisplatte('Handruecken', KH, [(60, .004, 0), (0, -.004, .004), (-60, .004, 0), (-62, LHd*.55, 0), (-52, LHd-.006, .002), (0, LHd+.008, .006), (52, LHd-.006, .002), (62, LHd*.55, 0)], [[(0, -.004, .004), (0, LHd*.6, .010), (0, LHd+.008, .006)]], h=.005, dicke=.005, fase=.0018, spiegel=True, kruemmung=.5, reifbreite=.004, netz=.006)
SpN = NS*np.c_[np.sign(x), np.ones(len(x)), np.ones(len(x))]; wer = np.full(len(S), -1); dmin = np.full(len(S), 9.); se = {}
for i, (k, (a, b)) in enumerate(hn.items()):
    d = b-a; L = np.linalg.norm(d); d /= L; q = Sp-a; t = q@d; tc = np.clip(t, 0, L); dd = np.linalg.norm(q-tc[:, None]*d, axis=1); j = dd < dmin; wer[j] = i; dmin[j] = dd[j]; se[i] = (t, L, d)
for i, k in enumerate(hn):
    if k == 'Thumb1': continue
    t, L, d = se[i]; dors = hd-d*(hd@d)
    if 'Thumb' in k: dors = dors+.6*np.cross(d, hd)
    dors /= np.linalg.norm(dors); f = mn(t+.001, L+.003*(('3' in k)*2)-t-.002, ((SpN@dors)-.10)*.012, np.where((wer == i) & (ax > .4), .02, -.02))
    try: P, t_, _ = platte(S, NS, T, f, .0036, .002, .0008); neues('Fingerplatte_'+k, P, t_, ['Eis'], None, np.full(len(P), .35), 35)
    except ValueError as e: print(k, e)
# ================= Beine =================
bz = lambda L: [(p[0], bt(p[1]), *p[2:]) for p in L]
eisplatte('Wadenplatte', KB, bz([(-88, .425), (0, .440, .004), (88, .425), (96, .30), (90, .130), (0, .118, .006), (-90, .130), (-96, .30)]), [bz([(-93, .375, .007), (0, .375, .010), (93, .375, .007)])], h=.008, dicke=.008, spiegel=True, mitte=180, kruemmung=.8)
eisplatte('Beinschiene', KB, bz([(0, .400, .020), (62, .455, .010), (100, .432, .002), (102, .36, .002), (100, .135, .002), (50, .118, .004), (0, .142, .014), (-50, .118, .004), (-100, .135, .002), (-102, .36, .002), (-100, .432, .002), (-62, .455, .010)]), [bz([(0, .400, .020), (0, .142, .016)]), bz([(-102, .385, .010), (0, .315, .022), (102, .385, .010)]), bz([(0, .24, .018), (58, .345, .016)]), bz([(0, .24, .018), (-58, .345, .016)])], h=.014, dicke=.009, fase=.003, spiegel=True, kruemmung=.5)
eisplatte('Knieplatte', KB, bz([(0, .628, .010), (62, .588, .002), (72, .515, .002), (58, .455, .004), (0, .368, .022), (-58, .455, .004), (-72, .515, .002), (-62, .588, .002)]), [bz([(0, .628, .010), (0, .530, .040), (0, .368, .022)]), bz([(0, .530, .040), (62, .588, .002)]), bz([(0, .530, .040), (-62, .588, .002)]), bz([(0, .530, .040), (65, .480, .003)]), bz([(0, .530, .040), (-65, .480, .003)])], h=.022, dicke=.009, fase=.003, spiegel=True, kruemmung=.15)
ring('Beinriemen', KB, band(bt(.625), bt(.60), .005, .005), ('Leder',), n=72, spiegel=True, reif=[.2, .6, .4, .4, .6, .2])
# ================= Stiefel =================
k = (z[T] < .135).all(1); be = np.unique(T[k]); zz = np.zeros(len(S), int); zz[be] = np.arange(len(be)); fo = objekt('Stiefel', S[be]+NS[be]*.008, zz[T[k]], [M['Handschuh']]); bpy.ops.object.select_all(action='DESELECT'); fo.select_set(True); bpy.context.view_layer.objects.active = fo
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.region_to_loop(); bpy.ops.mesh.edge_face_add(); bpy.ops.object.mode_set(mode='OBJECT'); r_ = fo.modifiers.new('r', 'REMESH'); r_.mode = 'VOXEL'; r_.voxel_size = .0045; bpy.ops.object.modifier_apply(modifier='r'); c_ = fo.modifiers.new('c', 'SMOOTH'); c_.factor = .5; c_.iterations = 20; bpy.ops.object.modifier_apply(modifier='c')
for v in fo.data.vertices:
    if v.co.z < .010: v.co.z = -.004
fo.data.shade_smooth(); FV = np.array([tuple(v.co) for v in fo.data.vertices]); bf = BVHTree.FromObject(fo, bpy.context.evaluated_depsgraph_get()); fa = np.array([.203, .055, .035]); fd = np.array([.0, -1., -.03]); fd /= np.linalg.norm(fd); LF = .055-FV[:, 1].min()
class Fuss(Karte):
    def __init__(s):
        s.a, s.d = fa, fd; s.e1 = np.array([0, 0, 1.])-fd*fd[2]; s.e1 /= np.linalg.norm(s.e1); s.e2 = np.cross(s.d, s.e1); s.e2 = s.e2 if s.e2[0] > 0 else -s.e2; s.t0, s.t1, s.nt, s.na = 0., LF+.012, 80, 120; s.R = np.zeros((80, 120))
        for i, t in enumerate(np.linspace(s.t0, s.t1, 80)):
            for j in range(120): w_ = j*2*np.pi/120; ri = s.e1*np.cos(w_)+s.e2*np.sin(w_); h = bf.ray_cast(Vector(s.a+s.d*t+ri*.25), Vector(-ri), .25); s.R[i, j] = min(.25-h[3], .115) if h[0] is not None else .012
        for _ in range(3): p = np.pad(s.R, ((1, 1), (0, 0)), 'edge'); s.R = np.maximum((p[:-2]+p[1:-1]*2+p[2:])/4, 0); s.R = (np.roll(s.R, 1, 1)+2*s.R+np.roll(s.R, -1, 1))/4
        s.R0 = .05
KF = Fuss(); print('Fusslänge', LF)
for i, (t0, t1, h_, w_) in enumerate(((.045, .125, .006, 104), (.095, .170, .010, 106), (.140, .215, .014, 108))): eisplatte('Fusslamelle_%d' % (i+1), KF, [(w_, t0, 0), (0, t0, .004), (-w_, t0, 0), (-w_, t1-.030, 0), (0, t1, .006), (w_, t1-.030, 0)], [[(0, t0, .004), (0, t1, .006)]], h=.018-h_, dicke=.006, fase=.002, spiegel=True, kruemmung=.7)
FT = np.array([q for p in fo.data.polygons for q in ((p.vertices[0], p.vertices[1], p.vertices[2]),)+(((p.vertices[0], p.vertices[2], p.vertices[3]),) if len(p.vertices) == 4 else ())]); FN = normalen(FV, FT); FA = nachbarn(len(FV), FT)
for _ in range(6): FN = FA@FN
FN /= np.linalg.norm(FN, axis=1, keepdims=True); ft = (np.c_[np.abs(FV[:, 0]), FV[:, 1:]]-fa)@fd; f = mn(ft-.186+.25*np.abs(np.abs(FV[:, 0])-.203), FV[:, 2]-.010); P, t_, _ = platte(FV, FN, FT, np.minimum(f, .03), .009, .005, .001); neues('Schuhspitze', P, t_, ['Eis'], None, np.exp(-np.abs(np.abs(P[:, 0])-.203)/.0025)*.6+np.exp(-np.maximum(P[:, 2]-.010, 0)/.004)*.6, 30)
KA = Karte((.204, -.004, .20), (0, 0, -1), (0, -1, 0), .0, .16, (x > 0) & (z < .22) & (z > .02), False, 2., nt=50)
eisplatte('Fersenplatte', KA, [(-70, .085, 0), (0, .070, .004), (70, .085, 0), (62, .185, 0), (-62, .185, 0)], [[(0, .070, .004), (0, .185, .004)]], h=.013, dicke=.006, spiegel=True, mitte=180, kruemmung=.8)
# ================= Helm =================
hz = [1.50, 1.56, 1.62, 1.68, 1.75, 1.80, 1.90]; prof = lambda q, L: float(np.interp(q, hz, L)); ha_ = np.array([0, -.052, 0])
def hr(w_, z_): c, s_ = abs(np.cos(w_)), abs(np.sin(w_)); v_ = np.cos(w_) > 0; D = prof(z_, [.140, .140, .139, .135, .128, .120, .11] if v_ else [.108, .112, .114, .116, .115, .108, .10]); W_ = prof(z_, [.100, .102, .104, .106, .106, .101, .095]); p = 1.72 if v_ else 2.0; return ((c/D)**p+(s_/W_)**p)**(-1/p)
KK = Karte(ha_, (0, 0, 1), (0, -1, 0), 1.50, 1.90, rfun=hr, weich=0, nt=60, na=240)
kopf = z > 1.60; q = S[kopf]-ha_; w_ = np.arctan2(q[:, 0], -q[:, 1]); print('Kopf über Helm max', (np.hypot(q[:, 0], q[:, 1])-KK.r(w_, q[:, 2])).max())
ob = [(0, 1.772, .004), (60, 1.768), (98, 1.768)]; auge = [(9, 1.668), (22, 1.664), (36, 1.680), (45, 1.706), (32, 1.706), (17, 1.692)]
eisplatte('Helm_Visier', KK, ob+[(100, 1.600), (78, 1.585), (46, 1.552), (15, 1.512, .004), (12, 1.560, .002), (8.5, 1.648), (0, 1.655, .004)], [[(0, 1.772, .004), (0, 1.655, .004)], [(15, 1.512, .004), (30, 1.60, .009), (50, 1.655, .007), (62, 1.72, .004), (64, 1.768)], [(50, 1.655, .007), (99, 1.68)], [(9, 1.715, .010), (36, 1.722, .010), (62, 1.72, .004)]], h=.004, dicke=.010, fase=.0024, loecher=[auge], sym=True, netz=.006, reifbreite=.005)
eisplatte('Helm_Nacken', KK, [(0, 1.772), (95, 1.772), (95, 1.592, .003), (60, 1.572, .015), (0, 1.565, .022)], [[(95, 1.655, .003), (0, 1.655, .004)], [(0, 1.655, .004), (0, 1.565, .022)]], h=.001, dicke=.008, fase=.0024, sym=True, mitte=180, netz=.007)
ring('Helm_Innenschale', KK, [(1.545, -.012), (1.62, -.010), (1.70, -.010), (1.775, -.010), (1.775, -.014), (1.545, -.016)], ('Dunkel',), n=120)
eisplatte('Augen', KK, [(5.5, 1.664), (8, 1.656), (22, 1.655), (38, 1.673), (51, 1.713), (32, 1.715), (12, 1.703)], h=-.0015, dicke=.003, fase=.001, spiegel=True, mats=('Auge',), netz=.004, reifbreite=.0065)
eisplatte('Helm_Nasenkristall', KK, [(0, 1.640, .010), (6, 1.672, .010), (12, 1.712, .008), (17, 1.742, .006), (12, 1.790, .008), (0, 1.840, .010)], [[(0, 1.640, .010), (0, 1.735, .026), (0, 1.840, .012)], [(0, 1.735, .026), (17, 1.742, .006)], [(0, 1.735, .026), (12, 1.712, .008)]], h=.008, dicke=.012, fase=.0022, sym=True, mats=('Kristall',), kruemmung=.3, reifbreite=.004, netz=.006)
# Kuppel
KP = []; n1, n2 = 64, 14
for i in range(n2):
    a = i/(n2-1)*np.pi/2; zk = 1.755+.098*np.sin(a)
    for j in range(n1): w_ = j*2*np.pi/n1; r_ = (hr(w_, 1.755)-.003)*max(np.cos(a)**.75, 1e-3); KP.append((np.sin(w_)*r_, -.052-np.cos(w_)*r_, zk))
KT = [(i*n1+j, i*n1+(j+1) % n1, (i+1)*n1+(j+1) % n1, (i+1)*n1+j) for i in range(n2-1) for j in range(n1)]; KT = np.array([t for q in KT for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3]))]); neues('Helm_Kuppel', KP, KT[:, ::-1] if False else KT, ['Eis'], None, np.full(len(KP), .12), 0)
# Kronreif mit Zinken: Blech aus einem Stück, vorne und hinten überlappt
def kron(wl, wr, zi): L = [(wl, 1.742)]+[(w_, 1.742, .002) for w_ in np.linspace(wl, wr, 9)[1:-1]]+[(wr, 1.742), (wr, 1.786)]; return L+[p for w_, h_ in zi for p in ((w_+9, 1.790, .003), (w_+4.5, 1.803, .005), (w_, 1.803+h_, .008), (w_-4.5, 1.803, .005), (w_-9, 1.790, .003))]+[(wl, 1.786)]
eisplatte('Kronreif_vorn', KK, kron(-97, 97, [(84, .012), (56, .012), (28, .016), (0, .016), (-28, .016), (-56, .012), (-84, .012)]), [[(-97, 1.768, .004), (-40, 1.768, .008), (0, 1.768, .010), (40, 1.768, .008), (97, 1.768, .004)]], h=.008, dicke=.010, fase=.0022, netz=.006, reifbreite=.005)
eisplatte('Kronreif_hinten', KK, kron(-90, 90, [(68, .012), (34, .012), (0, .014), (-34, .012), (-68, .012)]), [[(-90, 1.768, .004), (0, 1.768, .008), (90, 1.768, .004)]], h=.007, dicke=.009, fase=.0022, netz=.006, mitte=180, reifbreite=.005)
def kz(name, w_, lang, r_, mats, sp=True): p = KK.ort(np.array(w_*D2R), np.array(1.785), np.array(.004)); a = KK.e1*np.cos(w_*D2R)+KK.e2*np.sin(w_*D2R); zacke(name, p, np.array([0, 0, 1])+a*(.10 if w_ else -.03), lang, r_, mats, .62, 6, a, .12, sp, 0., .22)
kz('Krone_Mitte', 0, .165, .020, ('Kristall',), False)
for i, (w_, l_, r_) in enumerate(((38, .085, .0125), (72, .100, .0140), (108, .092, .0135), (146, .080, .0125))): kz('Kronzacken_%d' % (i+1), w_, l_, r_, ('Eis',))
kz('Kronzacken_hinten', 180, .100, .015, ('Eis',), False)
# ================= Fellkragen =================
hintn = y > -.02; f_v = mn(.030-np.abs(ax-.118), z-1.462, -(y+.01)+.03); kra = np.where(hintn, mn(z-(1.352+.62*ax), .172-ax, .02+0*z), mn(z-1.462, .045-np.abs(ax-.122))); oben_ = mn(.044-np.abs(ax-.118), z-1.44); f = np.maximum(np.where(hintn, kra, -1), oben_); f = mn(f, 1.555-z, np.where(hintn, .03, ax-.070))
for _ in range(10): f = A_@f
P, t, _ = platte(G, NG, T, np.minimum(f, .03), .032, .026, .001); neues('Fell_Grund', P, t, ['Fell'], None, np.full(len(P), .25), 0)
q = P[t]; nn = np.cross(q[:, 1]-q[:, 0], q[:, 2]-q[:, 0]); ar = np.linalg.norm(nn, axis=1); nn /= ar[:, None]+1e-12; HV, HT, HR = [], [], []; nges = 0
for art, (anz, ln, br_, K_, SE) in enumerate(((1500, .060, .0062, 5, 6), (9000, .056, .0014, 3, 5))):
    idx = rng.choice(len(t), anz, p=ar/ar.sum()); u = rng.random((anz, 2)); u = np.where(u.sum(1, keepdims=True) > 1, 1-u, u); X = q[idx, 0]+(q[idx, 1]-q[idx, 0])*u[:, :1]+(q[idx, 2]-q[idx, 0])*u[:, 1:]; N = nn[idx]
    for p, no in zip(X, N):
        aus_ = np.array([p[0]*.9, (p[1]+.02)*(1.0 if p[1] > 0 else .7), 0]); aus_ /= np.linalg.norm(aus_)+1e-6; ri = aus_*.55+np.array([0, 0, -.75 if p[2] < 1.50 else -.35])+rng.normal(0, .16, 3); ri -= no*(ri@no); ri /= np.linalg.norm(ri)+1e-9; L = ln*rng.uniform(.7, 1.2); s_ = np.cross(no, ri); b0 = len(HV); hell = rng.uniform(.75, 1.1); c = p-no*.004
        for i in range(SE+1):
            v_ = i/SE; auf = .62*(1-v_)**1.3+.10; d = ri*(1-auf*.4)+no*auf+np.array([0, 0, -.28*v_]); d /= np.linalg.norm(d); c = c+d*L/SE if i else c; w_ = br_*(np.sin(np.pi*min(v_*.75+.22, 1))**.8)*(1 if i < SE else .05)
            for j in range(K_): a = j*2*np.pi/K_; HV.append(c+s_*np.cos(a)*w_+no*np.sin(a)*w_*(.40 if art == 0 else 1)); HR.append((.18+.78*v_)*hell)
        for i in range(SE):
            for j in range(K_): a, b, c2, d2 = b0+i*K_+j, b0+i*K_+(j+1) % K_, b0+(i+1)*K_+(j+1) % K_, b0+(i+1)*K_+j; HT += [(a, b, c2), (a, c2, d2)]
neues('Fell_Straehnen', np.array(HV), np.array(HT), ['Fell'], None, np.array(HR), 0)
# Broschen
wb = KR.w(.122, 1.432, h=.02); rb_ = float(KR.r(wb*D2R, 1.432))+.03
q = [(np.cos(a)*.030/rb_/D2R, 1.432+np.sin(a)*.030) for a in np.arange(20)*np.pi/10]; q2 = [(np.cos(a)*(.021 if i % 2 else .009)/rb_/D2R, 1.432+np.sin(a)*(.021 if i % 2 else .009)) for i, a in enumerate(np.arange(12)*np.pi/6)]
eisplatte('Brosche', KR, q, h=.046, dicke=.030, fase=.004, spiegel=True, mitte=wb, kruemmung=.0, reifbreite=.004, netz=.006); eisplatte('Brosche_Stern', KR, q2, [[(0, 1.432, .008), (1.5, 1.434, .006)]], h=.049, dicke=.008, fase=.0012, spiegel=True, mitte=wb, kruemmung=0, mats=('Kristall',), reifbreite=.003, netz=.006)
# ================= Ausgabe =================
for o in bpy.data.objects:  # Prüfung: offene Kanten und ungültige Ecken
    if o.type != 'MESH' or o.hide_render: continue
    bm = bmesh.new(); bm.from_mesh(o.data); a = sum(e.is_boundary for e in bm.edges); b = sum(len(e.link_faces) > 2 for e in bm.edges); q = any(v.co.length > 5 or v.co.length != v.co.length for v in bm.verts); bm.free()
    if a or b or q: print('PRUEF', o.name, 'offen', a, 'mehrfach', b, 'ungueltig', q)
dreiecke = sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in bpy.data.objects if o.type == 'MESH' and not o.hide_render); print('DREIECKE', dreiecke)
ART = sys.argv[1] if len(sys.argv) > 1 else 'voll'; WAS = sys.argv[2] if len(sys.argv) > 2 else 'vshk'
if ART == 'voll': bpy.ops.wm.save_as_mainfile(filepath=ORDNER+'frostkoenig.blend', compress=True)
gr, sa = ((760, 1300), 16) if ART == 'voll' else ((500, 850), 8)
for n, o_r in (('v', (0, -5, 1.15)), ('s', (-3.4, -3.7, 1.25)), ('h', (0, 5, 1.2))):
    if n in WAS: bild(f'{ORDNER}{n}.jpg', o_r, (0, -.03, .93), 84, gr, sa)
if 'k' in WAS: bild(ORDNER+'k.jpg', (-.75, -1.9, 1.72), (0, -.05, 1.52), 72, (1000, 1000) if ART == 'voll' else (800, 800), sa+4)
for n, a, b in (('x', (-.7, -1.7, .75), (0, -.05, .40)), ('a', (1.2, -1.5, 1.35), (.42, -.12, 1.25)), ('b', (1.6, 1.2, 1.3), (.40, -.05, 1.25)), ('c', (1.7, -.7, .85), (.15, -.03, .80)), ('y', (.9, 1.9, 1.7), (0, 0, 1.45))):
    if n in WAS: bild(ORDNER+n+'.jpg', a, b, 60, (800, 800), sa+2)
