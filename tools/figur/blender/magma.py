# MAGMA: Körper aus glühendem Obsidian. Aufruf: python3 magma.py [probe|ende] [ansichten z.B. vshk]
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from basis import *
from platten import *
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import bmesh, time
t0 = time.time(); start(); rng = np.random.default_rng(11)
W = dict(gender=1.0, age=.5, muscle=1.0, weight=.60, proportions=.9, height=.545)
Z = [('torso/torso-muscle-pectoral-incr', .7), ('torso/torso-muscle-dorsi-incr', .7), ('torso/torso-vshape-incr', .45), ('stomach/stomach-tone-incr', .8), ('neck/neck-scale-horiz-incr', .5)]
for s_ in 'lr': Z += [(f'arms/{s_}-upperarm-muscle-incr', .6), (f'arms/{s_}-upperarm-shoulder-muscle-incr', .7), (f'arms/{s_}-lowerarm-muscle-incr', .7), (f'legs/{s_}-upperleg-muscle-incr', .7), (f'legs/{s_}-lowerleg-muscle-incr', .6)]
mo = mensch(W, Z); HS = hol('mpfb.services.humanservice', 'HumanService'); rig = HS.add_builtin_rig(mo, 'mixamo'); rig.name = 'Skelett'
gi = {g.name: g.index for g in mo.vertex_groups}
def gruppe(n): return np.array([i for i, v in enumerate(mo.data.vertices) if any(g.group == gi[n] for g in v.groups)])
def roh():
    kb = mo.data.shape_keys.key_blocks; n = len(mo.data.vertices); a = np.zeros(n*3); kb[0].data.foreach_get('co', a); s = a.copy()
    for k in kb[1:]: b = np.zeros(n*3); k.data.foreach_get('co', b); s += (b-a)*k.value
    return s.reshape(-1, 3)
R = roh(); koerper = set(gruppe('body').tolist()); kn = {b.name.split(':')[1]: (np.array(b.head_local), np.array(b.tail_local)) for b in rig.data.bones}
fl = [list(p.vertices) for p in mo.data.polygons if all(i in koerper for i in p.vertices)]; me = bpy.data.meshes.new('k'); me.from_pydata(R.tolist(), [], fl); ko = bpy.data.objects.new('k', me); bpy.context.scene.collection.objects.link(ko)
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(me); bm.free()
su = ko.modifiers.new('s', 'SUBSURF'); su.levels = 2; ko.modifiers.new('t', 'TRIANGULATE'); e = ko.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); V = np.zeros(len(e.vertices)*3); e.vertices.foreach_get('co', V); V = V.reshape(-1, 3); T = np.zeros(len(e.polygons)*3, 'i4'); e.polygons.foreach_get('vertices', T); T = T.reshape(-1, 3)
bpy.data.objects.remove(ko); nip = R[gruppe('nipple')]; mo.name = 'Mensch_Vorlage'; mo.hide_render = mo.hide_viewport = True; rig.hide_render = True
sm = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); mn = lambda *a: np.minimum.reduce(a); mx = lambda *a: np.maximum.reduce(a)
A_ = nachbarn(len(V), T); x, y, z = V.T; dn = np.min([np.linalg.norm(V-nip[nip[:, 0]*s_ > 0].mean(0), axis=1) for s_ in (1, -1)], axis=0); wb = np.maximum(sm(.045, .022, dn), sm(.05, .02, np.linalg.norm(V-V[np.argmin(np.where((np.abs(x) < .02) & (np.abs(z-1.09) < .006), y, 9))], axis=1)))
for _ in range(150): V += (A_@V-V)*(.6*wb)[:, None]
S = V; NS = normalen(S, T)
for _ in range(3): NS = A_@NS
NS /= np.linalg.norm(NS, axis=1, keepdims=True); bvS = BVHTree.FromPolygons(S.tolist(), T.tolist())
print('Körper', len(V), len(T), 'Höhe', S[:, 2].max(), 'Zeit', time.time()-t0)

# ---------- Rauschen, Netzteilung ----------
class Welle:  # billiges stetiges Rauschen aus Sinuswellen
    def __init__(s, laenge, seed, n=14): r = np.random.default_rng(seed); k = r.normal(size=(n, 3)); s.k = k/np.linalg.norm(k, axis=1, keepdims=True)*6.283/laenge*r.uniform(.6, 1.6, (n, 1)); s.p = r.uniform(0, 6.283, n); s.n = n
    def __call__(s, P): return np.sin(P@s.k.T+s.p).sum(1)*1.4/np.sqrt(s.n)
def teile(X, T, wahl):  # wahl(a,b) -> Maske, Anteil u; teilt die gewählten Kanten, alle Dreiecke bleiben dicht verbunden
    n = len(X); E = np.sort(np.stack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]], 1).reshape(-1, 2), 1).astype(np.int64); key, inv = np.unique(E[:, 0]*n+E[:, 1], return_inverse=True); a, b = key//n, key % n
    m, u = wahl(a, b)
    if not m.any(): return X, T
    nr = np.full(len(key), -1); nr[m] = n+np.arange(m.sum()); X = np.vstack([X, X[a[m]]+(X[b[m]]-X[a[m]])*u[m][:, None]]); M_ = nr[inv.reshape(-1)].reshape(-1, 3); c = (M_ >= 0).sum(1); neu = [T[c == 0]]
    q, m_ = T[c == 3], M_[c == 3]; neu += [np.c_[q[:, 0], m_[:, 0], m_[:, 2]], np.c_[q[:, 1], m_[:, 1], m_[:, 0]], np.c_[q[:, 2], m_[:, 2], m_[:, 1]], m_]
    q, m_ = T[c == 1], M_[c == 1]; r = np.arange(len(q)); k = m_.argmax(1); A, B, C, D = q[r, k], q[r, (k+1) % 3], q[r, (k+2) % 3], m_[r, k]; neu += [np.c_[A, D, C], np.c_[D, B, C]]
    q, m_ = T[c == 2], M_[c == 2]; r = np.arange(len(q)); k = m_.argmin(1); B, C, A = q[r, k], q[r, (k+1) % 3], q[r, (k+2) % 3]; mc, ma = m_[r, (k+1) % 3], m_[r, (k+2) % 3]; neu += [np.c_[A, ma, mc], np.c_[ma, B, C], np.c_[ma, C, mc]]
    return X, np.vstack(neu)
def feiner(X, T, ziel, mal=7):  # ziel(P) -> erlaubte Kantenlänge
    for _ in range(mal):
        z_ = ziel(X[:, :3]); n = len(T); X, T = teile(X, T, lambda a, b: (np.linalg.norm(X[a, :3]-X[b, :3], axis=1) > np.minimum(z_[a], z_[b]), np.full(len(a), .5)))
        if len(T) == n: break
    return X, T
def inseln(n, T):  # zusammenhängende Teile
    L = np.arange(n)
    while 1:
        m = np.minimum(np.minimum(L[T[:, 0]], L[T[:, 1]]), L[T[:, 2]]); N = L.copy()
        for k in range(3): np.minimum.at(N, L[T[:, k]], m); np.minimum.at(N, T[:, k], m)
        for _ in range(4): N = N[N]
        if (N == L).all(): return L
        L = N
# ---------- Risse als Linienzüge auf der Oberfläche ----------
def strahl(o, d, b=None): p = (b or bvS).ray_cast(Vector(o), Vector(d))[0]; assert p is not None, (o, d); return np.array(p)
vo = lambda x, z, w, b=None: (strahl((x, -1, z), (0, 1, 0), b), w)
hi = lambda x, z, w, b=None: (strahl((x, 1, z), (0, -1, 0), b), w)
def achse(name):
    a, b = kn[name]; d = b-a; L = np.linalg.norm(d); d = d/L; f = np.array([0, -1., 0]); f -= d*(f@d); f /= np.linalg.norm(f); s = np.cross(f, d); s *= np.sign(s[0]) or 1; return a, d, L, f, s
def glied(name): a, d, L, f, s = achse(name); return lambda u, g, w: (strahl(a+d*L*u, f*np.cos(np.radians(g))+s*np.sin(np.radians(g))), w)
Oa, Ua, Os, Us = (glied(n) for n in ('LeftArm', 'LeftForeArm', 'LeftUpLeg', 'LeftLeg'))
class Risse:
    def __init__(s, bv=None): s.L = []; s.bv = bv or bvS
    def add(s, *p, zack=.0035, spiegeln=True, seed=None):
        P = np.array([q[0] for q in p], float); w = np.array([q[1] for q in p], float)
        for v in ((1, -1) if spiegeln else (1,)):
            Q = P*[v, 1, 1]; l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; n = max(3, int(l[-1]/.0035)); u = np.linspace(0, l[-1], n); C = np.stack([np.interp(u, l, Q[:, k]) for k in range(3)], 1); ww = np.interp(u, l, w)
            for _ in range(3): C[1:-1] = (C[:-2]+C[1:-1]*2+C[2:])/4
            ker = max(2, int(l[-1]/.016)); kx = np.linspace(0, l[-1], ker); r = np.random.default_rng(len(s.L)*7+3); J = np.stack([np.interp(u, kx, r.uniform(-1, 1, ker)) for _ in range(3)], 1); C += J*(zack*np.minimum(1, np.minimum(u, l[-1]-u)/.02))[:, None]; ww *= 1+.30*np.interp(u, kx, r.uniform(-1, 1, ker))
            C = np.array([s.bv.find_nearest(Vector(c))[0] for c in C]); s.L.append((C, ww))
        return s
    def feld(s, P, weit=.05):
        F = np.full(len(P), weit)
        for C, w in s.L:
            i = np.where(((P > C.min(0)-weit) & (P < C.max(0)+weit)).all(1))[0]
            for i in np.array_split(i, len(i)//6000+1):
                if not len(i): continue
                a, ab = C[:-1], C[1:]-C[:-1]; ap = P[i][:, None]-a; t = np.clip((ap*ab).sum(2)/((ab*ab).sum(1)+1e-12), 0, 1); d = np.linalg.norm(ap-t[..., None]*ab, axis=2)-(w[:-1]+t*(w[1:]-w[:-1])); F[i] = np.minimum(F[i], d.min(1))
        return F
# ---------- Felsfläche ----------
def netz(name, P, T, mats, mi, maske):  # maske je Dreiecksecke: R helle Kante, G Glut, B Zellton
    k = np.linalg.norm(np.cross(P[T[:, 1]]-P[T[:, 0]], P[T[:, 2]]-P[T[:, 0]]), axis=1) > 1e-11; T, mi, maske = T[k], mi[k], maske[k]; be = np.unique(T); zz = np.zeros(len(P), int); zz[be] = np.arange(len(be))
    o = objekt(name, P[be], zz[T], mats, mi); me = o.data; me.set_sharp_from_angle(angle=.40); ca = me.color_attributes.new('maske', 'FLOAT_COLOR', 'CORNER'); ca.data.foreach_set('color', np.c_[maske.reshape(-1, 3), np.ones(len(T)*3)].astype('f4').ravel()); return o
def facetten(X, N, T, F, weite, kipp, hohl=5.):
    """zerlegt jede Insel (F>=0) in ebene Schlagflächen: Hülle aus Tangentialebenen"""
    fels = (F[T] >= -1e-6).all(1); L = inseln(len(X), T[fels]); hat = np.zeros(len(X), bool); hat[T[fels]] = True; L[~hat] = -1; Ebn = {}
    for c in np.unique(L[L >= 0]):
        i = np.where(L == c)[0]; P = X[i]; innen = np.where(F[i] >= min(.006, F[i].max()*.7))[0]; Q = P[innen]; k = [int(np.argmax(F[i][innen]))]; d = np.linalg.norm(Q-Q[k[0]], axis=1)
        while d.max() > weite and len(k) < 900: j = int(np.argmax(d*np.random.default_rng(len(k)).uniform(.75, 1, len(d)))); k.append(j); d = np.minimum(d, np.linalg.norm(Q-Q[j], axis=1))
        C = Q[k]; NN = []
        for c_ in C: g = np.exp(-(np.linalg.norm(P-c_, axis=1)/(weite*.45))**2); v = (N[i]*g[:, None]).sum(0); v = v/np.linalg.norm(v)+rng.normal(size=3)*kipp; NN.append(v/np.linalg.norm(v))
        NN = np.array(NN); Ebn[c] = (C, NN, (C*NN).sum(1))
    weg = lambda q: hohl*q+4*np.maximum(0, np.sqrt(np.maximum(q, 0))-1.1*weite)  # entfernte Flächen (Arm gegen Rumpf) dürfen nicht hineinschneiden
    def einzeln(e, k, c): C, NN, D = Ebn[c]; return (D[k]-(X[e]*NN[k]).sum(1))/np.maximum((N[e]*NN[k]).sum(1), .25)+weg(((X[e]-C[k])**2).sum(1))  # hohl geschlagene Flächen wie bei Glasbruch
    def hoehe(P, N, c):  # niedrigste Fläche je Punkt und Abstand zur zweitniedrigsten, in Häppchen wegen des Speichers
        C, NN, D = Ebn[c]; w, k, z2 = [], [], []
        for a in range(0, len(P), 5000):
            p = P[a:a+5000]; H = (D-p@NN.T)/np.maximum(N[a:a+5000]@NN.T, .25)+weg((p*p).sum(1)[:, None]+(C*C).sum(1)-2*p@C.T); k.append(H.argmin(1)); q = np.partition(H, 1, axis=1)[:, :2] if H.shape[1] > 1 else np.c_[H, H+9]; w.append(q[:, 0]); z2.append(q[:, 1]-q[:, 0])
        return np.concatenate(w), np.concatenate(k), np.concatenate(z2)
    lab = None
    def benennen():
        q = np.full(len(X), -1)
        for c in Ebn: i = np.where(L == c)[0]; q[i] = hoehe(X[i], N[i], c)[1]
        return q
    def wahl(a, b):
        m = (L[a] == L[b]) & (L[a] >= 0) & (lab[a] != lab[b]); u = np.full(len(a), .5)
        for c in Ebn:
            e = np.where(m & (L[a] == c))[0]
            if len(e): ea, eb, la, lb = a[e], b[e], lab[a[e]], lab[b[e]]; da = einzeln(ea, lb, c)-einzeln(ea, la, c); db = einzeln(eb, la, c)-einzeln(eb, lb, c); u[e] = da/(da+db+1e-12)
        m &= (u > .02) & (u < .98); return m, u
    for _ in range(2):  # zweiter Durchgang fängt Kanten, auf denen eine dritte Ebene liegt
        lab = benennen(); n0 = len(X); Y, T = teile(np.c_[X, N, F, np.where(L < 0, -1, L)], T, wahl); X, N, F = Y[:, :3], Y[:, 3:6], Y[:, 6]; N = N/np.linalg.norm(N, axis=1, keepdims=True); L = np.r_[L, np.round(Y[n0:, 7]).astype(int)]
    h = np.zeros(len(X)); kante = np.zeros(len(X))
    for c in Ebn: i = np.where(L == c)[0]; h[i], _, d2 = hoehe(X[i], N[i], c); kante[i] = np.exp(-d2/.0012)
    return X, N, T, F, h, L, kante
def bremse(P, T, h, m, steil=.7):  # begrenzt die Steigung, damit in Kehlen keine Überhänge oder Schlitze entstehen
    n = len(P); E = np.unique(np.sort(np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1).astype(np.int64)@[n, 1]); a, b = E//n, E % n; k = m[a] & m[b]; a, b = a[k], b[k]; l = np.linalg.norm(P[a]-P[b], axis=1)*steil; h = h.copy()
    for _ in range(250):
        d = h[a]-h[b]; u = np.sign(d)*np.maximum(np.abs(d)-l, 0); k = u != 0
        if not k.any(): break
        z_ = np.bincount(a[k], minlength=n)+np.bincount(b[k], minlength=n); h += (np.bincount(b[k], u[k], n)-np.bincount(a[k], u[k], n))*.5/np.maximum(z_, 1)
    return h
def fels(name, X, N, T, g, risse, dicke=.007, weite=.055, kipp=.03, anteil=.75, grob=.009, wand=.0016, fase=.0055, mats=('obsidian', 'glut'), glutrand=False, tief=-.0015, extra=None, streuung=.0015, rau=.0007, hmax=.011, sohle=.0006, hell=.8, rinne=.0068):
    """X,N,T Grundfläche; g Bereichsfeld (>0) oder None; Risse werden als leuchtende Rinnen eingeschnitten"""
    g = np.full(len(X), .05) if g is None else np.minimum(g, .05); ex = np.zeros(len(X)) if extra is None else extra; k = (g[T] > -.012).any(1); t = T[k]; be = np.unique(t); zz = np.zeros(len(X), int); zz[be] = np.arange(len(be)); X = np.c_[X, N, g, ex][be]; t = zz[t]
    w1, w2 = Welle(.012, 5), Welle(.03, 6)
    feld = lambda P: risse.feld(P)+rau*w1(P) if risse else np.full(len(P), .05)
    ziel = lambda P: np.clip(np.abs(feld(P))*.75, .0021, grob) if risse else np.full(len(P), grob)
    X, t = feiner(X, t, ziel); X = np.c_[X, feld(X[:, :3])]
    X, t, _ = schneide(X, t, X[:, 6], 0, True) if (X[:, 6] < 0).any() else (X, t, 0)
    for s in (.0012, .0045):
        if (X[:, 6] < s).any(): X, t, _ = schneide(X, t, X[:, 6], s)
    if risse:
        for s in (0, wand, fase, .012): X, t, _ = schneide(X, t, X[:, 8], s)
    N = X[:, 3:6]/np.linalg.norm(X[:, 3:6], axis=1, keepdims=True); F = np.where(np.abs(X[:, 8]) < 2e-6, 0, X[:, 8]); g, ex = X[:, 6], X[:, 7]
    n0 = len(X); Y = np.c_[X[:, :3], g, ex]; P, N, t, F, h, L, ka = facetten2(Y, N, t, F, weite, kipp); g, ex, P = P[:, 3], P[:, 4], P[:, :3]
    tone = np.zeros(len(P)); u = np.unique(L); r = np.random.default_rng(3).uniform(0, 1, len(u)); ton = r[np.searchsorted(u, L)]
    h = bremse(P, t, np.where(F >= 0, np.where(h > 0, hmax*np.tanh(h/hmax), .004*np.tanh(h/.004)), 0), F >= 0)*anteil+(ton-.5)*2*streuung; sohle = np.maximum(sohle, dicke+ex-rinne); voll = dicke+h+ex-sohle
    prof = np.where(F < 0, 0, np.interp(F, [0, wand, fase], [0, .62, 1])); hoch = np.where(F < 0, sohle, sohle+voll*prof); rand = np.interp(g, [0, .0012, .0045], [0, .7, 1]); hoch = tief+(hoch-tief)*rand; Q = P+N*hoch[:, None]
    mi = (F[t].mean(1) < -1e-6).astype(int); fm = F[t].mean(1); gm = g[t].mean(1); ka = np.where(F >= 0, ka*hell, 0); ka = np.maximum(ka[t], (((fm > wand*.9) & (fm < fase)).astype(float)*.35)[:, None]); ka = np.maximum(ka, ((gm > .0010) & (gm < .0045)).astype(float)[:, None])
    if glutrand: mi = np.where(gm < .0012, 1, mi)
    heiss = np.where(F < 0, np.clip(-F/.006, 0, 1), np.exp(-np.maximum(F, 0)/.007)); return netz(name, Q, t, [M[m] for m in mats], mi, np.stack([ka, heiss[t], ton[t]], 2))
def facetten2(Y, N, T, F, weite, kipp):  # trägt Zusatzspalten durch die Teilung mit
    X = Y[:, :3]; X2, N2, T2, F2, h, L, ka = facetten(X, N, T, F, weite, kipp); n = len(X)
    if len(X2) > n:  # Zusatzwerte der neuen Ecken vom nächsten alten Nachbarn
        Z_ = np.full((len(X2), Y.shape[1]-3), np.nan); Z_[:n] = Y[:, 3:]; E = np.vstack([T2[:, [0, 1]], T2[:, [1, 2]], T2[:, [2, 0]]]); E = np.vstack([E, E[:, ::-1]]); m = (E[:, 0] >= n) & (E[:, 1] < n); s = np.zeros((len(X2), Z_.shape[1])); c = np.zeros(len(X2)); d = 1/(np.linalg.norm(X2[E[m, 0]]-X2[E[m, 1]], axis=1)+1e-6)
        for k in range(Z_.shape[1]): np.add.at(s[:, k], E[m, 0], Y[E[m, 1], 3+k]*d)
        np.add.at(c, E[m, 0], d); Z_[n:] = s[n:]/np.maximum(c[n:], 1e-9)[:, None]
    else: Z_ = Y[:, 3:]
    return np.c_[X2, Z_], N2, T2, F2, h, L, ka
# ---------- Felsbrocken: konvexe Körper aus Punkten, Kanten gefast ----------
def huelle(P):
    bm = bmesh.new(); vs = [bm.verts.new(p) for p in P]; r = bmesh.ops.convex_hull(bm, input=vs); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.normal_update(); bm.verts.index_update(); Q = np.array([v.co for v in bm.verts]); t = np.array([[v.index for v in f.verts] for f in bm.faces]); bm.free(); n = np.cross(Q[t[:, 1]]-Q[t[:, 0]], Q[t[:, 2]]-Q[t[:, 0]]); m = Q.mean(0); f = ((Q[t].mean(1)-m)*n).sum(1) < 0; t[f] = t[f][:, ::-1]; return Q, t
def ebenen(Q, t):
    n = np.cross(Q[t[:, 1]]-Q[t[:, 0]], Q[t[:, 2]]-Q[t[:, 0]]); l = np.linalg.norm(n, axis=1); o = np.argsort(-l); E = []
    for k in o:
        if l[k] < 1e-9: continue
        v = n[k]/l[k]; d = v@Q[t[k, 0]]
        if not any(v@a > .9995 for a, _ in E): E.append((v, d))
    return np.array([e[0] for e in E]), np.array([e[1] for e in E])
def ecken(N, D):
    i, j, k = np.array([(a, b, c) for a in range(len(N)) for b in range(a) for c in range(b)]).T; A = np.stack([N[i], N[j], N[k]], 1); de = np.linalg.det(A); m = np.abs(de) > 1e-4; P = np.linalg.solve(A[m], np.stack([D[i], D[j], D[k]], 1)[m][..., None])[..., 0]; P = P[np.concatenate([(P[a:a+20000]@N.T <= D+1e-7).all(1) for a in range(0, len(P), 20000)])]; return P[np.unique(np.round(P*2e5).astype(np.int64), axis=0, return_index=True)[1]]
def brocken(name, punkte, risse=None, fase=.0032, splitter=5, grob=.012, seed=1, mats=('obsidian', 'glut'), ton=None, tiefe=.004, schlag=.10, blick=None):
    r = np.random.default_rng(seed); P = np.array(punkte, float); N, D = ebenen(*huelle(P)); gr = np.ptp(P, axis=0).mean()
    for _ in range(splitter): v = r.normal(size=3); v /= np.linalg.norm(v); s = P@v; N = np.vstack([N, v]); D = np.r_[D, s.max()-r.uniform(.3, 1)*schlag*gr]
    Q = ecken(N, D); nah = np.abs(Q@N.T-D) < 2e-6; n0 = len(N)
    for a in range(n0):
        for b in range(a):
            w = N[a]@N[b]
            if (nah[:, a] & nah[:, b]).sum() >= 2 and w < .97 and np.linalg.norm(N[a]+N[b]) > .15: s = N[a]+N[b]; l = np.linalg.norm(s); N = np.vstack([N, s/l]); D = np.r_[D, (D[a]+D[b])/l-fase*np.sqrt(max(0, (1-w)/2))*r.uniform(.7, 1.25)]
    Q, t = huelle(ecken(N, D)); n = np.cross(Q[t[:, 1]]-Q[t[:, 0]], Q[t[:, 2]]-Q[t[:, 0]]); n /= np.linalg.norm(n, axis=1, keepdims=True)+1e-15; e = (n@N.T).argmax(1); f_ = e >= n0; ton = r.uniform() if ton is None else ton
    X = np.c_[Q, np.zeros(len(Q))]
    if risse is None: return netz(name, Q, t, [M[m] for m in mats], np.zeros(len(t), int), np.stack([np.repeat(f_[:, None]*1., 3, 1), np.zeros((len(t), 3)), np.full((len(t), 3), ton)], 2))
    bv = BVHTree.FromPolygons(Q.tolist(), t.tolist()); ri = risse(bv); w1 = Welle(.012, 5); feld = lambda P: ri.feld(P)+.0006*w1(P); X, t = feiner(Q, t, lambda P: np.clip(np.abs(feld(P))*.75, .0016, grob), 9)
    F = feld(X); X = np.c_[X, F]
    for s in (0, .0014, .0045, .012): X, t, F = schneide(X, t, F, s)
    X = X[:, :3]; n = np.cross(X[t[:, 1]]-X[t[:, 0]], X[t[:, 2]]-X[t[:, 0]]); n /= np.linalg.norm(n, axis=1, keepdims=True)+1e-15; f_ = (n@N.T).argmax(1) >= n0; NN = normalen(X, t); q = nachbarn(len(X), t)
    for _ in range(3): NN = q@NN
    NN /= np.linalg.norm(NN, axis=1, keepdims=True)+1e-12; X = X-NN*(tiefe*np.interp(F, [0, .0014, .0045], [1, .38, 0]))[:, None]; fm = F[t].mean(1); ka = np.maximum(f_*1., ((fm > .0013) & (fm < .0045))*.35); heiss = np.where(F < 0, np.clip(-F/.006, 0, 1), np.exp(-np.maximum(F, 0)/.007))
    return netz(name, X, t, [M[m] for m in mats], (fm < -1e-6).astype(int)*(1 if blick is None else 1+blick(X[t].mean(1))), np.stack([np.repeat(ka[:, None], 3, 1), heiss[t], np.full((len(t), 3), ton)], 2))
def paar(name, punkte, **k):  # links und rechts gespiegelt
    p = np.array(punkte, float); return [brocken(name+'_L', p, **k), brocken(name+'_R', p*[-1, 1, 1], **{**k, 'seed': k.get('seed', 1)+100})]
# ---------- Material ----------
def mat(name, art):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b = n['Principled BSDF']; geo = n.new('ShaderNodeTexCoord').outputs['Object']
    def neu(t, *ein, **k):
        q = n.new(t)
        for a, v in k.items(): setattr(q, a, v)
        for i, e in ein: (l.new(e, q.inputs[i]) if isinstance(e, bpy.types.NodeSocket) else setattr(q.inputs[i], 'default_value', e))
        return q
    def rampe(q, punkte):
        r = neu('ShaderNodeValToRGB', (0, q)); el = r.color_ramp.elements
        while len(el) < len(punkte): el.new(.5)
        for e_, (p, c) in zip(el, punkte): e_.position = p; e_.color = (*c, 1)
        return r.outputs[0]
    mische = lambda f, a, c, bl='MIX': neu('ShaderNodeMix', (0, f), (6, a), (7, c), data_type='RGBA', blend_type=bl).outputs[2]
    rechne = lambda op, a, c: neu('ShaderNodeMath', (0, a), (1, c), operation=op).outputs[0]
    ma = neu('ShaderNodeSeparateColor', (0, neu('ShaderNodeVertexColor', layer_name='maske').outputs[0])).outputs
    if art in ('obsidian', 'haut'):
        stre = neu('ShaderNodeMapping', (0, geo), (3, (1, 1, .22)), (2, (.35, .5, 0))).outputs[0]; no = neu('ShaderNodeTexNoise', (0, stre), ('Scale', 64.), ('Detail', 9.), ('Roughness', .62), ('Distortion', .7)).outputs[0]; gr = neu('ShaderNodeTexNoise', (0, geo), ('Scale', 9.), ('Detail', 5.)).outputs[0]
        f = rampe(no, [(.28, (.016, .015, .016)), (.50, (.050, .045, .044)), (.72, (.125, .110, .103))]); f = mische(rechne('MULTIPLY', gr, .7), f, (.016, .015, .018, 1)); f = mische(rechne('MULTIPLY', ma[2], .45), f, (.075, .066, .062, 1))
        f = mische(rechne('MULTIPLY', ma[0], rampe(neu('ShaderNodeTexNoise', (0, geo), ('Scale', 26.), ('Detail', 6.)).outputs[0], [(.36, (.12,)*3), (.62, (.85,)*3)])), f, (.19, .17, .16, 1)); l.new(f, b.inputs['Base Color']); b.inputs['Specular IOR Level'].default_value = .6
        l.new(rechne('ADD', rechne('MULTIPLY', no, .30), .33), b.inputs['Roughness']); b.inputs['Coat Weight'].default_value = .15; b.inputs['Coat Roughness'].default_value = .22
        l.new(neu('ShaderNodeBump', ('Strength', .55), ('Distance', .0016), ('Height', no)).outputs[0], b.inputs['Normal']); b.inputs['Emission Color'].default_value = (1, .11, .0, 1); l.new(rechne('MULTIPLY', rechne('POWER', ma[1], 1.9), .38), b.inputs['Emission Strength'])
    if art == 'glut':
        l.new(rampe(ma[1], [(0, (1, .10, .0)), (.30, (1, .21, .0)), (.85, (1, .46, .02))]), b.inputs['Emission Color']); l.new(rechne('ADD', rechne('MULTIPLY', ma[1], 1.7), .72), b.inputs['Emission Strength']); b.inputs['Base Color'].default_value = (.1, .01, 0, 1)
    if art == 'auge': b.inputs['Base Color'].default_value = (.2, .06, 0, 1); b.inputs['Emission Color'].default_value = (1, .50, .03, 1); b.inputs['Emission Strength'].default_value = 4.5
    if art in ('stoff', 'leder', 'fuge'):
        no = neu('ShaderNodeTexNoise', (0, geo), ('Scale', 14.), ('Detail', 7.)).outputs[0]; c = {'stoff': ((.012, .013, .012), (.034, .035, .031)), 'leder': ((.020, .017, .015), (.060, .050, .043)), 'fuge': ((.004,)*3, (.008,)*3)}[art]; f = rampe(no, [(.35, c[0]), (.68, c[1])]); f = mische(rechne('MULTIPLY', ma[0], .5), f, (.20, .17, .15, 1)) if art == 'leder' else f; l.new(f, b.inputs['Base Color']); b.inputs['Roughness'].default_value = {'stoff': .82, 'leder': .45, 'fuge': .8}[art]
        w = neu('ShaderNodeTexNoise', (0, geo), ('Scale', 700. if art == 'stoff' else 160.), ('Detail', 2.)).outputs[0]; l.new(neu('ShaderNodeBump', ('Strength', .35), ('Distance', .0006), ('Height', w)).outputs[0], b.inputs['Normal'])
        if art == 'stoff': b.inputs['Sheen Weight'].default_value = .25; b.inputs['Sheen Roughness'].default_value = .4
    return m
M = {a: mat(a.capitalize(), a) for a in ('obsidian', 'glut', 'auge', 'stoff', 'leder', 'fuge')}
x, y, z = S.T; ax = np.abs(x)
def lage(name):  # Anteil entlang, Winkel (0 vorn, 90 aussen, 180 hinten), Achsenabstand je Ecke, gespiegelt
    a, d, L, f, s = achse(name); Q = np.c_[ax, y, z]-a; t = Q@d; r = Q-t[:, None]*d; return t/L, np.degrees(np.arctan2(r@s, r@f)), np.linalg.norm(r, axis=1), L
uA, wA, rA, LA = lage('LeftArm'); uU, wU, rU, LU = lage('LeftForeArm'); uO, wO, rO, LO = lage('LeftUpLeg'); uB, wB, rB, LB = lage('LeftLeg'); uH, wH, rH, LH = lage('LeftHand')
arm = ax > .24; bein = (z < .93) & (ax < .36)
# ---------- Obsidianhaut: Rumpf, Hals, Arme ----------
r = Risse()
r.add(vo(0, 1.447, .0045), vo(0, 1.40, .004), vo(0, 1.33, .0045), vo(0, 1.295, .009), vo(0, 1.275, .014), vo(0, 1.255, .006), vo(0, 1.235, .0005), spiegeln=False, zack=.0015)
r.add(vo(0, 1.275, .012), vo(.025, 1.268, .0055), vo(.06, 1.253, .003), vo(.115, 1.262, .0024), vo(.165, 1.292, .0026), vo(.198, 1.335, .003))
r.add(vo(0, 1.447, .006), vo(.045, 1.463, .003), vo(.11, 1.468, .0028), vo(.165, 1.462, .005), vo(.188, 1.41, .0035), vo(.198, 1.335, .003))
r.add(vo(0, 1.203, .003), vo(.045, 1.226, .0024), vo(.088, 1.226, .003)); r.add(vo(0, 1.122, .003), vo(.045, 1.148, .0022), vo(.083, 1.148, .003))
r.add(vo(.088, 1.259, .0018), vo(.088, 1.226, .003), vo(.085, 1.19, .003), vo(.083, 1.148, .0055), vo(.070, 1.09, .0032), vo(.060, 1.02, .0025))
r.add(vo(.083, 1.148, .004), vo(.112, 1.172, .0022), vo(.135, 1.215, .0004)); r.add(vo(.070, 1.09, .002), vo(.11, 1.115, .0015), vo(.135, 1.12, .0004)); r.add(vo(.115, 1.262, .002), vo(.145, 1.243, .0016), vo(.158, 1.212, .0003))
r.add(vo(.032, 1.345, .0002), vo(.07, 1.375, .0003), vo(.105, 1.385, .0003), vo(.14, 1.42, .0002), zack=.003); r.add(vo(.075, 1.315, .0002), vo(.11, 1.325, .0003), vo(.15, 1.36, .0002), zack=.003)
r.add(vo(.03, 1.52, .0004), vo(.045, 1.49, .001), vo(.045, 1.463, .0014))
r.add(hi(0, 1.505, .003), hi(0, 1.44, .005), hi(0, 1.36, .006), hi(0, 1.29, .0075), hi(0, 1.255, .009), spiegeln=False, zack=.002)
r.add(hi(0, 1.255, .009), hi(.025, 1.225, .0045), hi(.06, 1.20, .003), hi(.10, 1.19, .0022), hi(.135, 1.205, .0015)); r.add(hi(0, 1.255, .006), hi(.018, 1.18, .0025), hi(.03, 1.10, .0022), hi(.028, 1.03, .0018)); r.add(hi(.06, 1.20, .003), hi(.078, 1.13, .0022), hi(.075, 1.03, .0016))
r.add(hi(0, 1.485, .003), hi(.05, 1.468, .0022), hi(.10, 1.447, .002), hi(.15, 1.405, .003), hi(.158, 1.34, .0026), hi(.12, 1.275, .002), hi(.06, 1.20, .003)); r.add(hi(.15, 1.405, .003), hi(.19, 1.395, .003), hi(.205, 1.35, .003)); r.add(hi(.022, 1.38, .0003), hi(.06, 1.36, .0012), hi(.10, 1.33, .0003), zack=.005)
r.add(Oa(.50, -60, .002), Oa(.54, -10, .003), Oa(.56, 35, .0035), Oa(.53, 90, .003), Oa(.56, 150, .0024)); r.add(Oa(.56, 35, .003), Oa(.72, 42, .0026), Oa(.86, 22, .0024), Oa(1.0, 15, .003)); r.add(Oa(.72, 42, .002), Oa(.84, 80, .0016), Oa(.95, 100, .0004)); r.add(Oa(.56, 150, .0024), Oa(.75, 165, .002), Oa(.97, 150, .002))
g = mn(z-1.012, 1.575-z, np.where(arm, (.24-uU)*LU, .05))
fels('Obsidianhaut', S, NS, T, g, r, dicke=.0065, weite=.064, kipp=.05, anteil=.95, streuung=.002, hell=.5, hmax=.0095)
# ---------- Unterarme, Hände ----------
r = Risse(); r.add(Ua(.24, -28, .0008), Ua(.29, 5, .004), Ua(.5, 28, .007), Ua(.72, 18, .0035), Ua(.90, 14, .001)); r.add(Ua(.29, 5, .003), Ua(.23, 36, .0008)); r.add(Ua(.5, 28, .005), Ua(.40, 60, .003), Ua(.32, 78, .0006)); r.add(Ua(.5, 28, .005), Ua(.62, -20, .0026), Ua(.72, -65, .0014)); r.add(Ua(.18, 170, .0008), Ua(.33, 150, .0042), Ua(.56, 160, .0055), Ua(.90, 158, .001)); r.add(Ua(.33, 150, .004), Ua(.29, 116, .0006)); r.add(Ua(.56, 160, .004), Ua(.7, 118, .002), Ua(.86, 100, .0006))
auf = .010*sm(.35, .12, uU)*sm(20, 80, wU)+.002*sm(.72, .95, uU); g = mn(np.where(arm, .05, -.05), (uU-(.19-.10*sm(10, 90, np.abs(wU))))*LU, (.965-uU)*LU)
fels('Unterarmpanzer', S, NS, T, g, r, sohle=.007, rinne=.0052, rau=.0004, dicke=.017, weite=.05, kipp=.05, anteil=.9, extra=auf, tief=.003)
r = Risse(); [r.add(Ha(.05, w_, .0014), Ha(.5, w_, .0018), Ha(1.0, w_, .0022), Ha(1.12, w_, .0004), zack=.001) for Ha in (glied('LeftHand'),) for w_ in (55, 90, 125)]
fels('Handschuhe', S, NS, T, np.where(arm, (uU-.90)*LU, -.05), r, dicke=.0028, weite=.05, kipp=0, anteil=0, grob=.006, streuung=.0004, wand=.0010, fase=.0026)
# ---------- Hose mit Falten, Gürtel, Riemen ----------
def hose():
    g = mn(1.045-z, (uB*LB < .13)*.1-.05+0*z, .05-0*z); g = mn(1.045-z, np.where(z < .56, .105-uB*LB, .05)); k = (g[T] > -.01).any(1) & (~arm[T]).all(1); X, t = np.c_[S, NS, g, uO, np.where(z < .56, uB, 0), wO], T[k]; X, t = feiner(X, t, lambda P: np.full(len(P), .0058)); X, t, _ = schneide(X, t, X[:, 6], 0, True); P, N, uo, ub = X[:, :3], X[:, 3:6], X[:, 7], X[:, 8]; N = N/np.linalg.norm(N, axis=1, keepdims=True)
    w1, w2 = Welle(.16, 21), Welle(.10, 22); q = P[:, 2]+.35*np.abs(P[:, 0])*0+.020*w1(P)+.10*np.abs(P[:, 1]+.03); grat = lambda q, l: 1-np.abs(np.sin(q*np.pi/l))**.8
    knie = sm(.11, .03, np.abs(P[:, 2]-.55)); schritt = sm(.12, .02, np.linalg.norm(P*[.7, .5, 1]-[0, 0, .90], axis=1)); h = .0055+.0075*knie*grat(q, .030)+.0030*(1-knie)*grat(q*.5+.9*np.abs(P[:, 0])+.02*w2(P), .055)
    naht = np.abs(np.abs(X[:, 9])-90); h -= .0016*np.exp(-(naht/2.2)**2)*(P[:, 2] < .88); objekt('Hose', P+N*h[:, None], t, [M['stoff']])
hose()
fu = Risse(); [fu.add(*[(np.array(strahl((0, -.03, zz), (np.sin(w_), -np.cos(w_), 0))), .0012) for zz in (1.018, 1.04, 1.062)], zack=0) for w_ in np.radians([32, 58, 84, 110, 138, 166])]
fels('Guertel', S, NS, T, mn(.0245-np.abs(z-1.040-.012*sm(-.05, -.16, y)*0), np.where(arm, -.05, .05)), fu, dicke=.0135, weite=.2, kipp=0, anteil=.3, mats=('leder', 'fuge'), streuung=.0004, rau=0, tief=.004)
fels('Beinriemen', S, NS, T, mn(np.where(bein, .05, -.05), .013-np.abs((uO-.335)*LO+.018*np.cos(np.radians(wO)))), None, dicke=.0125, weite=.3, kipp=0, anteil=0, mats=('leder', 'fuge'), streuung=0, tief=.003)
# ---------- Oberschenkelfels ----------
r = Risse(); r.add(Os(.10, 5, .0026), Os(.25, 28, .0032), Os(.42, 14, .003), Os(.58, 30, .004), Os(.72, 16, .0050), Os(.88, 12, .0028)); r.add(Os(.25, 28, .003), Os(.20, 70, .0022), Os(.10, 105, .002)); r.add(Os(.58, 30, .003), Os(.52, 80, .0022), Os(.58, 128, .002), Os(.72, 150, .0016)); r.add(Os(.72, 16, .003), Os(.79, -8, .0018), Os(.76, -26, .0005)); r.add(Os(.52, 80, .002), Os(.36, 118, .002), Os(.24, 150, .0014))
g = mn(np.where((z < .97) & (ax < .34), .05, -.05), (uO-.085-.06*sm(60, 10, wO))*LO, (.875-uO)*LO, (98-np.abs(wO-66)-26*np.abs(uO-.55))*.0013); fels('Oberschenkelfels', S, NS, T, g, r, sohle=.0115, dicke=.021, weite=.065, kipp=.04, anteil=.8, tief=.003, glutrand=False)
# ---------- Schienbeine ----------
r = Risse(); sp = lambda w_: .225-.10*np.abs(np.sin(np.radians(w_))); r.add(*[Us(sp(w_), w_, .0065*np.cos(np.radians(w_))**2+.002) for w_ in (-105, -90, -60, -35, 0, 35, 60, 90, 105)], zack=.001)
for q in (1, -1): r.add(Us(.31, 48*q, .0006), Us(.42, 34*q, .0032), Us(.55, 22*q, .003), Us(.70, 32*q, .002), Us(.80, 28*q, .0006))
r.add(Us(.10, 180, .003), Us(.30, 180, .003), Us(.40, 180, .0045), Us(.50, 150, .003), Us(.66, 162, .0026), Us(.90, 172, .002)); r.add(Us(.40, 180, .004), Us(.50, -150, .003), Us(.62, -138, .0006)); r.add(Us(.30, 180, .002), Us(.24, 140, .002), Us(sp(105), 108, .0015)); r.add(Us(.30, 180, .002), Us(.24, -140, .002), Us(sp(105), -108, .0015))
g = mn(np.where(bein, .05, -.05), (uB-sp(wB)+.062)*LB, (.90-uB)*LB); fels('Beinschienen', S, NS, T, g, r, sohle=.0095, dicke=.019, weite=.065, kipp=.04, anteil=.9, extra=.006*sm(.35, .1, uB)*sm(30, 90, np.abs(wB)), tief=.003)
# ---------- Knie, Stiefel ----------
k_ = kn['LeftLeg'][0]; ky = strahl((k_[0], -1, k_[2]), (0, 1, 0))[1]
paar('Knieplatte', [(k_[0]+a, ky+b, k_[2]+c) for a, b, c in ((-.030, -.030, .034), (.030, -.030, .034), (-.022, -.040, .010), (.022, -.040, .010), (-.052, .012, .030), (.055, .012, .030), (-.050, -.002, -.012), (.052, -.002, -.012), (-.024, -.016, -.052), (.024, -.016, -.052), (-.03, .02, .058), (.03, .02, .058), (-.02, -.010, .058), (.02, -.010, .058), (-.03, .025, -.045), (.03, .025, -.045))], splitter=4, seed=5)
fx = .207
def st(P): return [(fx+s_*a+o, b, c) for a, b, c, o in P for s_ in (1, -1)]
k = (z[T] < .19).all(1); be = np.unique(T[k]); zz = np.zeros(len(S), int); zz[be] = np.arange(len(be)); Sf = S+NS*.004; fo = objekt('fuss', Sf[be], zz[T[k]], []); bpy.ops.object.select_all(action='DESELECT'); fo.select_set(True); bpy.context.view_layer.objects.active = fo
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.region_to_loop(); bpy.ops.mesh.edge_face_add(); bpy.ops.object.mode_set(mode='OBJECT'); r_ = fo.modifiers.new('r', 'REMESH'); r_.mode = 'VOXEL'; r_.voxel_size = .005; c_ = fo.modifiers.new('c', 'SMOOTH'); c_.factor = .5; c_.iterations = 14; fo.modifiers.new('t', 'TRIANGULATE')
e = fo.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); SF = np.array([v.co for v in e.vertices]); TF = np.array([p.vertices[:] for p in e.polygons]); bpy.data.objects.remove(fo); NF = normalen(SF, TF); q_ = nachbarn(len(SF), TF)
for _ in range(4): NF = q_@NF
NF /= np.linalg.norm(NF, axis=1, keepdims=True); bF = BVHTree.FromPolygons(SF.tolist(), TF.tolist()); oben = lambda x_, y_, w_: (strahl((x_, y_, 1), (0, 0, -1), bF) if y_ < -.06 else None, w_); nahe = lambda x_, y_, z_, w_: (np.array(bF.find_nearest(Vector((x_, y_, z_)))[0]), w_)
r = Risse(bF); r.add(oben(fx-.040, -.115, .002), oben(fx-.018, -.128, .0026), oben(fx+.012, -.122, .0026), oben(fx+.045, -.105, .002)); r.add(oben(fx-.018, -.128, .0024), oben(fx-.012, -.17, .0024), nahe(fx-.012, -.25, .015, .003)); r.add(oben(fx+.012, -.122, .002), oben(fx+.022, -.09, .0022), nahe(fx+.05, -.05, .10, .002), nahe(fx+.06, .0, .06, .0024), nahe(fx+.05, .03, .01, .003)); r.add(nahe(fx, .08, .11, .003), nahe(fx, .08, .06, .004), nahe(fx+.03, .07, .015, .003)); r.add(nahe(fx, .08, .06, .003), nahe(fx-.03, .07, .015, .003)); r.add(nahe(fx-.045, -.115, .03, .002), nahe(fx-.05, -.05, .06, .0022), nahe(fx-.05, .02, .015, .003))
fels('Stiefel', SF, NF, TF, mn(SF[:, 2]+.001, .172-SF[:, 2]), r, dicke=.0095, weite=.046, kipp=.05, anteil=1., tief=.001, hmax=.008)
sp_ = SF[(SF[:, 2] < .03) & (SF[:, 0] > 0)][:, :2]; ri_ = [np.array([np.cos(w_), np.sin(w_)]) for w_ in np.linspace(0, 2*np.pi, 14, endpoint=False)]; paar('Stiefelsohle', [(*(sp_[(sp_@v).argmax()]+v*q), h_) for v in ri_ for q, h_ in ((.0075, -.012), (.0115, -.007), (.0115, .009))], splitter=0, mats=('leder', 'glut'), fase=.002)
paar('Stiefelmanschette', st([(.047, -.056, .092, -.004), (.047, .034, .092, -.004), (.026, -.086, .088, -.004), (.024, .056, .092, -.004), (.051, -.052, .135, -.004), (.051, .034, .135, -.004), (.026, -.074, .140, -.004), (.024, .059, .136, -.004)]), seed=9, splitter=3, schlag=.05)
# ---------- Schultern ----------
aa = np.array(kn['LeftArm'][1])-kn['LeftArm'][0]; aa /= np.linalg.norm(aa); ao = np.array([-aa[2], 0, aa[0]]); J = kn['LeftArm'][0]
def sf(P): return [J+aa*a+ao*o+np.array([0, b, 0]) for a, o, b in P]
beid = lambda P: P+[(a, o, -b) for a, o, b in P if b]
def zacke(name, fuss, spitze, breit, tief, quer=(0, 1, 0), **k):  # flacher Felszahn: breiter Fuss, Knick, Spitze
    fuss, spitze = np.array(fuss, float), np.array(spitze, float); d = spitze-fuss; q = np.array(quer, float); q -= d*(q@d)/(d@d); q /= np.linalg.norm(q); n = np.cross(d, q); n /= np.linalg.norm(n); P = []
    for u, f in ((-.35, .85), (.0, 1.), (.38, .82)): P += [fuss+d*u+q*s_*breit*f for s_ in (1, -1)]+[fuss+d*u+n*s_*tief*f for s_ in (1, -1)]
    return paar(name, P+[spitze], **{**dict(splitter=2, fase=.0022, schlag=.05), **k})
def sr(*zuege):  # Risse auf der Schulterplatte, Punkte im Schulterrahmen
    def f(b):
        si = 1 if b.ray_cast(Vector((2, J[1], J[2])), Vector((-1, 0, 0)))[0].x > 0 else -1; r = Risse(b)
        for zug in zuege: r.add(*[(np.array(b.find_nearest(Vector(sf([(a, o, q)])[0]*[si, 1, 1]))[0]), w) for a, o, q, w in zug], spiegeln=False, zack=.002)
        return r
    return f
paar('Schulterplatte', sf(beid([(-.078, .040, .055), (-.070, .092, .040), (-.045, .110, 0), (.03, .112, .030), (.088, .092, .040), (.100, .070, .072), (.075, .0, .104), (-.045, .0, .096), (-.055, .070, .078), (.080, -.018, .088), (-.050, -.012, .080)])), seed=21, fase=.0045, splitter=6, schlag=.09, grob=.02,
    risse=sr([(-.07, .05, -.09, .0004), (-.03, .06, -.11, .0020), (.02, .05, -.12, .0024), (.06, .075, -.09, .0022), (.10, .09, -.05, .0020)], [(.02, .05, -.12, .002), (.05, .01, -.12, .0022), (.075, -.02, -.11, .0026)], [(-.06, .05, .10, .0004), (.0, .05, .11, .0022), (.05, .06, .10, .002), (.10, .09, .04, .0016)]))
paar('Schulterplatte_unten', sf(beid([(.045, .072, .076), (.060, .102, .030), (.150, .092, .032), (.182, .078, 0), (.158, .056, .070), (.130, -.008, .090), (.05, -.008, .098)])), seed=22, fase=.004, splitter=4, schlag=.08)
zacke('Schulterzacke1', *sf([(-.045, .085, -.010), (-.105, .150, .004)]), .066, .028, seed=31); zacke('Schulterzacke2', *sf([(.030, .090, .012), (-.012, .152, .022)]), .062, .027, seed=32); zacke('Schulterzacke3', *sf([(.115, .072, -.005), (.105, .132, .004)]), .052, .026, seed=33)
paar('Nackenfels', [(.068, -.080, 1.478), (.145, -.078, 1.466), (.066, .040, 1.490), (.145, .040, 1.480), (.082, -.060, 1.548), (.122, -.062, 1.530), (.076, .020, 1.556), (.128, .022, 1.534), (.100, -.095, 1.500)], seed=24, splitter=6, schlag=.14)
# ---------- Unterarmzacken ----------
a_, d_, L_, f_, s_ = achse('LeftForeArm')
def uz(name, u, w_, lang, hoch, b, t, **k): q = f_*np.cos(np.radians(w_))+s_*np.sin(np.radians(w_)); p = strahl(a_+d_*L_*u, q)+q*.006; zacke(name, p, p-d_*lang+q*hoch, b, t, quer=np.cross(d_, q), **k)
uz('Unterarmzacke1', .30, 88, .135, .050, .026, .016, seed=41); uz('Unterarmzacke2', .55, 80, .085, .034, .022, .013, seed=42); uz('Unterarmzacke3', .38, 128, .085, .034, .020, .012, seed=43)
# ---------- Kopf ----------
K_ = [(.020, -.158, 1.536), (.034, -.128, 1.532), (.034, -.171, 1.562), (.060, -.122, 1.560), (.068, -.055, 1.560), (.052, .040, 1.556), (.047, -.172, 1.60), (.077, -.120, 1.60), (.086, -.045, 1.60), (.066, .058, 1.60), (.050, -.170, 1.655), (.084, -.120, 1.660), (.093, -.040, 1.665), (.073, .066, 1.66), (.028, .084, 1.65), (.045, -.160, 1.715), (.078, -.108, 1.715), (.089, -.035, 1.715), (.070, .062, 1.715), (.026, .078, 1.715), (.030, -.125, 1.762), (.060, -.080, 1.762), (.066, -.025, 1.762), (.045, .040, 1.758), (.020, -.075, 1.788), (.020, .0, 1.786), (0.008, -.181, 1.625), (.008, -.178, 1.58)]
auge = lambda b: [vo(.0165, 1.638, .0012, b), vo(.027, 1.6435, .0066, b), vo(.041, 1.652, .0082, b), vo(.055, 1.662, .0052, b), vo(.066, 1.671, .0008, b)]
def kr(b):
    r = Risse(b); r.add(*auge(b), zack=0); r.add(vo(.064, 1.648, .0004, b), vo(.056, 1.625, .0022, b), vo(.044, 1.60, .0026, b), vo(.034, 1.57, .0028, b), vo(.022, 1.549, .0026, b), zack=.002); r.add(vo(.022, 1.549, .002, b), vo(.012, 1.556, .0016, b), vo(0, 1.549, .0018, b), zack=.001); r.add(vo(.056, 1.625, .002, b), vo(.066, 1.608, .0018, b), vo(.070, 1.59, .0004, b))
    r.add(vo(.020, 1.705, .0008, b), vo(.036, 1.73, .0024, b), vo(.034, 1.765, .0016, b)); r.add(hi(.050, 1.765, .0016, b), hi(.052, 1.72, .0026, b), hi(.030, 1.685, .003, b), hi(0, 1.675, .003, b)); r.add(hi(.030, 1.685, .0025, b), hi(.045, 1.64, .002, b), hi(.04, 1.58, .001, b)); return r
brocken('Kopf', [(s_*a, b, c) for a, b, c in K_ for s_ in (1, -1)], risse=kr, seed=51, splitter=0, fase=.003, tiefe=.005, grob=.010, ton=.5, mats=('obsidian', 'glut', 'auge'), blick=lambda P: ((P[:, 2] > 1.634) & (P[:, 2] < 1.68) & (P[:, 1] < -.10) & (P[:, 2] > 1.634+.0*np.abs(P[:, 0])) & ((P[:, 2]-1.645) > (np.abs(P[:, 0])-.055)*2)).astype(int))
paar('Braue', [(.003, -.186, 1.653), (.070, -.142, 1.683), (.092, -.100, 1.698), (.003, -.183, 1.680), (.060, -.145, 1.707), (.090, -.092, 1.728), (.006, -.150, 1.660), (.080, -.085, 1.69), (.004, -.150, 1.685), (.07, -.09, 1.715)], seed=52, splitter=2, fase=.0025, schlag=.05)
paar('Wange', [(.080, -.118, 1.660), (.098, -.060, 1.675), (.099, -.010, 1.660), (.090, -.015, 1.575), (.074, -.070, 1.548), (.064, -.125, 1.572), (.070, -.128, 1.610), (.050, -.09, 1.60), (.06, -.02, 1.63)], seed=53, splitter=3, fase=.0028, schlag=.05)
zacke('Kopfzacke_innen', (.032, -.080, 1.755), (.044, -.030, 1.806), .040, .015, quer=(.2, 1, 0), seed=61); zacke('Kopfzacke_mitte', (.066, -.060, 1.725), (.084, -.015, 1.782), .042, .015, quer=(.2, 1, 0), seed=62); zacke('Kopfzacke_aussen', (.085, -.040, 1.685), (.103, .012, 1.737), .038, .013, quer=(.2, 1, 0), seed=63); zacke('Kopfzacke_unten', (.090, -.025, 1.630), (.104, .026, 1.672), .034, .012, quer=(.2, 1, 0), seed=64)
brocken('Kopfkamm', [(s_*a, b, c) for s_ in (1, -1) for a, b, c in ((.020, -.150, 1.720), (.026, -.120, 1.755), (.024, -.05, 1.775), (.018, .03, 1.775), (.010, -.120, 1.790), (.008, .03, 1.79), (.012, .07, 1.74))]+[(0, -.170, 1.722), (0, -.066, 1.832), (0, -.112, 1.806)], seed=54, splitter=0, fase=.003)
# ---------- Gürtelschnalle ----------
gy = strahl((0, -1, 1.04), (0, 1, 0))[1]; brocken('Guertelschnalle', [(s_*a, gy+b, c) for s_ in (1, -1) for a, b, c in ((.052, -.006, 1.068), (.052, -.010, 1.035), (.010, -.022, 1.052), (.012, -.018, .996), (.05, .03, 1.066), (.05, .03, 1.035), (.01, .03, 1.0))], seed=55, splitter=0, ton=.7)
tris = {o.name: len(o.data.polygons) for o in bpy.context.scene.objects if o.type == 'MESH' and not o.hide_render}; print(tris, 'gesamt', sum(tris.values()), 'Spitze MB', __import__('resource').getrusage(0).ru_maxrss//1024, 'Zeit', round(time.time()-t0, 1))

AUS = '/tmp/magma/'; os.makedirs(AUS, exist_ok=True); ende = 'ende' in sys.argv; an = sys.argv[2] if len(sys.argv) > 2 else 'vshk'
gr, sa = ((760, 1300), 16) if ende else ((500, 850), 8)
if ende: bpy.ops.wm.save_as_mainfile(filepath=AUS+'magma.blend', compress=True)
for n, o_r in (('v', (0, -5, 1.15)), ('s', (-3.1, -3.95, 1.25)), ('h', (0, 5, 1.2))):
    if n in an: bild(f'{AUS}{n}.jpg', o_r, (0, -.03, .915), 86 if n == 's' else 76, gr, sa)
if 'a' in an: bild(AUS+'a.jpg', (1.0, -1.5, 1.35), (.53, -.25, 1.07), 110, (500, 500), sa)
if 'f' in an: bild(AUS+'f.jpg', (-.7, -1.7, .55), (0, -.08, .20), 80, (600, 500), sa)
if 'r' in an: bild(AUS+'r.jpg', (.6, 1.9, 1.6), (0, 0, 1.36), 72, (600, 600), sa)
if 'k' in an: bild(AUS+'k.jpg', (-.62, -1.9, 1.68), (0, -.05, 1.52), 80, (900, 800) if ende else (700, 620), sa)
