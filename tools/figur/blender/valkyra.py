# VALKYRA – Kriegerin im Silberharnisch. Aufbau wie galaxia.py; Zusatzwerkzeuge (Hülle, Tafel, Blech) stehen hier.
from basis import *
from platten import *
from mathutils import Vector, noise
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
import random, bmesh
start(); rnd = random.Random(11); rng = np.random.default_rng(11)
W = dict(gender=0.0, age=.5, muscle=.72, weight=.42, proportions=.9, height=.62, cupsize=.55, firmness=.85)
U_ = 'expression/units/caucasian/'
GESICHT = [('cheek/%s-cheek-bones-incr' % q, .45) for q in 'lr']+[('eyes/%s-eye-scale-incr' % q, .10) for q in 'lr']+[('mouth/mouth-scale-vert-decr', .55), ('mouth/mouth-lowerlip-volume-decr', .15), ('nose/nose-scale-horiz-decr', .35), ('nose/nose-point-width-decr', .25), ('chin/chin-width-decr', .25), (U_+'eyebrows-left-down', .40), (U_+'eyebrows-right-down', .40), (U_+'eye-left-slit', .12), (U_+'eye-right-slit', .12)]
mo = mensch(W, GESICHT); HS = hol('mpfb.services.humanservice', 'HumanService'); rig = HS.add_builtin_rig(mo, 'mixamo'); rig.name = 'Skelett'; mo.name = 'Grundkoerper'
gi = {g.name: g.index for g in mo.vertex_groups}
def gruppe(n): return np.array([i for i, v in enumerate(mo.data.vertices) if any(g.group == gi[n] for g in v.groups)])
def roh():
    kb = mo.data.shape_keys.key_blocks; n = len(mo.data.vertices); a = np.zeros(n*3); kb[0].data.foreach_get('co', a); s = a.copy()
    for k in kb[1:]:
        b = np.zeros(n*3); k.data.foreach_get('co', b); s += (b-a)*k.value
    return s.reshape(-1, 3)
R = roh(); koerper = set(gruppe('body').tolist()); kn = {b.name.split(':')[1]: (np.array(b.head_local), np.array(b.tail_local)) for b in rig.data.bones}
# Ohren anlegen (liegen unter dem Helm)
oh = gruppe('ears'); R[oh, 0] = np.sign(R[oh, 0])*np.minimum(np.abs(R[oh, 0]), .074)
# ---------- Körper fein auflösen und glätten ----------
fl = [list(p.vertices) for p in mo.data.polygons if all(i in koerper for i in p.vertices)]; me = bpy.data.meshes.new('k'); me.from_pydata(R.tolist(), [], fl); ko = bpy.data.objects.new('k', me); bpy.context.scene.collection.objects.link(ko)
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(me); bm.free()
su = ko.modifiers.new('s', 'SUBSURF'); su.levels = 2; ko.modifiers.new('t', 'TRIANGULATE'); e = ko.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); V = np.zeros(len(e.vertices)*3); e.vertices.foreach_get('co', V); V = V.reshape(-1, 3); T = np.zeros(len(e.polygons)*3, 'i4'); e.polygons.foreach_get('vertices', T); T = T.reshape(-1, 3)
bpy.data.objects.remove(ko); mo.hide_render = True; mo.hide_viewport = True; rig.hide_render = True
sm = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def knoten(name, P):
    a, b = kn[name]; d = b-a; L = np.linalg.norm(d); d = d/L; Q = np.c_[np.abs(P[:, 0]), P[:, 1:]]-a; t = Q@d; r = Q-t[:, None]*d; return t, L, np.linalg.norm(r, axis=1), r, d
x, y, z = V.T; ax = np.abs(x); tH, LH, *_ = knoten('LeftHand', V); CACHE = os.environ.get('VALK_CACHE')
if CACHE and os.path.exists(CACHE): c_ = np.load(CACHE); V, S, G = c_['V'], c_['S'], c_['G']
else:
    hand = (tH > -.005) & (ax > .38); fest = np.where(hand | (z > 1.50), 1., 0.); fest = np.maximum(fest, sm(1.46, 1.50, z)); A_ = nachbarn(len(V), T)
    for _ in range(6): fest = A_@fest
    bw = R[gruppe('nipple')]; dn = np.min([np.linalg.norm(V-bw[bw[:, 0]*s_ > 0].mean(0), axis=1) for s_ in (1, -1)], axis=0); wb = np.maximum(sm(.045, .022, dn), sm(.050, .020, np.linalg.norm(V-V[np.argmin(np.where((ax < .02) & (np.abs(z-1.065) < .004), y, 9))], axis=1)))
    for _ in range(220): V = V+(A_@V-V)*(.6*wb)[:, None]
    S = glatt(V, T, 60, fest); Ng = normalen(S, T)
    for _ in range(60): Ng = A_@Ng
    Ng /= np.linalg.norm(Ng, axis=1, keepdims=True); G = glatt(S, T, 260, fest); hub = np.maximum(((S-G)*Ng).sum(1), 0)
    for _ in range(40): hub = np.maximum(A_@hub, hub*.985)
    G = G+Ng*hub[:, None]
    if CACHE: np.savez(CACHE, V=V, S=S, G=G)
x, y, z = V.T; ax = np.abs(x); NS = normalen(S, T); Ng2 = normalen(G, T); A_ = nachbarn(len(V), T)
for _ in range(25): Ng2 = A_@Ng2
Ng2 /= np.linalg.norm(Ng2, axis=1, keepdims=True)
# ---------- Kettenbild: kachelbare Ringe (Höhe und Farbe) ----------
def kettenbild(n=512, nx=4, ny=8):  # nx Ringe je Reihe, ny Reihen; jede zweite Reihe versetzt und andersherum gekippt
    yy, xx = np.mgrid[0:n, 0:n]/n; H = np.full((n, n), -.5); p = 1/nx; q = 1/ny; Ri, dr = .40*p, .085*p
    for i in range(-2, ny+2):
        for j in range(-1, nx+2):
            cx, cy = (j+.5*(i % 2))*p, (i+.5)*q; dx, dy = xx-cx, (yy-cy)*1.08; rho = np.hypot(dx, dy); s = np.clip(1-((rho-Ri)/dr)**2, 0, 1); k = (1 if i % 2 else -1); h = np.sqrt(s)*.55+.42*k*dx/Ri*.8+.25*dy/Ri; H = np.where(s > 0, np.maximum(H, h), H)
    return (H+.5)/2.
kh = np.clip(kettenbild(), 0, 1)
def bildtextur(name, a, farbe=False):
    b = bpy.data.images.new(name, a.shape[1], a.shape[0], alpha=False, float_buffer=False); b.colorspace_settings.name = 'sRGB' if farbe else 'Non-Color'; p = np.ones((*a.shape[:2], 4), 'f4'); p[..., :3] = a if a.ndim == 3 else a[..., None]; b.pixels.foreach_set(p.ravel()); b.update(); b.pack(); return b
KH = bildtextur('Kette_Hoehe', kh); g_ = np.clip(kh*1.5, 0, 1)[..., None]; KF = bildtextur('Kette_Farbe', np.array([.06, .058, .056])+(np.array([.74, .73, .71])-.06)*g_**.8, True)
# ---------- Materialien ----------
def mat(name, art, **o):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b = n['Principled BSDF']; geo = n.new('ShaderNodeTexCoord')
    def neu(t, **k):
        q = n.new(t)
        for a, v in k.items(): setattr(q, a, v)
        return q
    def rausch(sk, det=5, ver=0., streck=None):
        q = neu('ShaderNodeTexNoise'); q.inputs['Scale'].default_value = sk; q.inputs['Detail'].default_value = det; q.inputs['Distortion'].default_value = ver; src = geo.outputs['Object']
        if streck: mp = neu('ShaderNodeMapping'); mp.inputs['Scale'].default_value = streck; l.new(src, mp.inputs[0]); src = mp.outputs[0]
        l.new(src, q.inputs['Vector']); return q.outputs[0]
    def rampe(q, punkte):
        r = neu('ShaderNodeValToRGB'); el = r.color_ramp.elements
        while len(el) < len(punkte): el.new(.5)
        for e_, (p, c) in zip(el, punkte): e_.position = p; e_.color = (*c, 1)
        l.new(q, r.inputs[0]); return r.outputs[0]
    def bereich(q, a, c, d, e_):
        r = neu('ShaderNodeMapRange'); r.inputs[1].default_value, r.inputs[2].default_value, r.inputs[3].default_value, r.inputs[4].default_value = a, c, d, e_; l.new(q, r.inputs[0]); return r.outputs[0]
    def hoecker(q, st, dist, nach=None):
        r = neu('ShaderNodeBump'); r.inputs['Strength'].default_value = st; r.inputs['Distance'].default_value = dist; l.new(q, r.inputs['Height'])
        if nach: l.new(nach, r.inputs['Normal'])
        return r.outputs[0]
    if art == 'metall':
        f = np.array(o['farbe']); r = o.get('rau', .3); q = rausch(9, 6, .4); l.new(rampe(q, [(.35, tuple(f*.95)), (.65, tuple(f))]), b.inputs['Base Color']); b.inputs['Metallic'].default_value = o.get('metall', 1.)
        l.new(bereich(rausch(26, 8, .6), .3, .75, r-.03, r+.06), b.inputs['Roughness']); k = hoecker(rausch(60, 3, 0, (1, 1, .06)), .05, .0006); l.new(hoecker(rausch(38, 2), o.get('delle', .06), .002, k), b.inputs['Normal'])
    if art == 'leder':
        f = np.array(o['farbe']); l.new(rampe(rausch(14, 7, .5), [(.32, tuple(f*.62)), (.55, tuple(f)), (.75, tuple(f*1.45))]), b.inputs['Base Color']); b.inputs['Roughness'].default_value = o.get('rau', .52); v = neu('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value = 330; l.new(geo.outputs['Object'], v.inputs['Vector']); l.new(hoecker(rausch(45, 6), .25, .0015, hoecker(v.outputs['Distance'], .16, .0008)), b.inputs['Normal'])
    if art == 'kette':
        for im, fa in ((KF, 1), (KH, 0)):
            t = neu('ShaderNodeTexImage'); t.image = im
            if fa: l.new(t.outputs[0], b.inputs['Base Color'])
            else: l.new(hoecker(t.outputs[0], 1., .0022), b.inputs['Normal']); l.new(bereich(t.outputs[0], .1, .5, .15, .95), b.inputs['Metallic'])
        b.inputs['Roughness'].default_value = .36
    if art == 'haut':
        a = neu('ShaderNodeVertexColor', layer_name='farbe'); mx_ = neu('ShaderNodeMix', data_type='RGBA'); mx_.blend_type = 'MULTIPLY'; mx_.inputs[0].default_value = 1; l.new(a.outputs[0], mx_.inputs[6]); l.new(rampe(rausch(55, 6), [(.3, (.90, .86, .84)), (.7, (1.05, 1.03, 1.02))]), mx_.inputs[7]); l.new(mx_.outputs[2], b.inputs['Base Color']); b.inputs['Subsurface Weight'].default_value = .18; b.inputs['Subsurface Radius'].default_value = (1, .35, .2); b.inputs['Subsurface Scale'].default_value = .006; l.new(bereich(rausch(30, 4), .3, .7, .42, .56), b.inputs['Roughness']); b.inputs['Specular IOR Level'].default_value = .4; l.new(hoecker(rausch(900, 3), .10, .0004), b.inputs['Normal'])
    if art == 'farbe':
        a = neu('ShaderNodeVertexColor', layer_name='farbe'); l.new(a.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = o.get('rau', .4); b.inputs['Coat Weight'].default_value = o.get('lack', 0); b.inputs['Coat Roughness'].default_value = .03; b.inputs['Metallic'].default_value = o.get('metall', 0)
    if art == 'feder':
        a = neu('ShaderNodeVertexColor', layer_name='farbe'); l.new(a.outputs[0], b.inputs['Base Color']); b.inputs['Metallic'].default_value = .85; b.inputs['Roughness'].default_value = .36; u = neu('ShaderNodeUVMap'); w = neu('ShaderNodeTexWave'); w.inputs['Scale'].default_value = 1.; l.new(u.outputs[0], w.inputs['Vector']); l.new(hoecker(w.outputs[1], .16, .0005), b.inputs['Normal'])
    return m
M = dict(stahl=mat('Stahl', 'metall', farbe=(.53, .54, .56), rau=.28, delle=.008), hell=mat('Stahl_hell', 'metall', farbe=(.74, .75, .77), rau=.22, delle=.02), dunkel=mat('Stahl_dunkel', 'metall', farbe=(.30, .305, .32), rau=.33, delle=.010), innen=mat('Stahl_innen', 'metall', farbe=(.10, .10, .105), rau=.5),
         gold=mat('Gold', 'metall', farbe=(.80, .53, .21), rau=.25, delle=.03), altgold=mat('Altgold', 'metall', farbe=(.50, .32, .12), rau=.34, delle=.08), leder=mat('Leder', 'leder', farbe=(.088, .040, .024)), lederd=mat('Leder_dunkel', 'leder', farbe=(.052, .030, .022)), stoff=mat('Hose', 'leder', farbe=(.026, .025, .027), rau=.62),
         kette=mat('Kettenhemd', 'kette'), haut=mat('Haut', 'haut'), auge=mat('Auge', 'farbe', rau=.12, lack=1.), haar=mat('Haar', 'farbe', rau=.42), feder=mat('Federn', 'feder'))
# ---------- Werkzeuge ----------
def teile(X, T, m):  # markierte Kanten (Funktion von i, j) halbieren, mit leichter Wölbung nach den Normalen
    n = len(X); E = np.sort(np.r_[T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]].astype(np.int64), 1); u, inv = np.unique(E[:, 0]*n+E[:, 1], return_inverse=True); i, j = u//n, u % n; k = m(i, j); idx = np.full(len(u), -1); idx[k] = n+np.arange(k.sum()); a, b = X[i[k]], X[j[k]]; Y = (a+b)/2; nn = Y[:, 3:6]/(np.linalg.norm(Y[:, 3:6], axis=1, keepdims=True)+1e-9); Y[:, :3] += nn*(((b[:, :3]-a[:, :3])*(b[:, 3:6]-a[:, 3:6])).sum(1)/8)[:, None]; X = np.r_[X, Y]; Q = idx[inv.reshape(-1)].reshape(3, -1).T; c = (Q >= 0).sum(1); aus = [T[c == 0]]
    t, q = T[c == 3], Q[c == 3]; aus += [np.c_[t[:, 0], q[:, 0], q[:, 2]], np.c_[q[:, 0], t[:, 1], q[:, 1]], np.c_[q[:, 2], q[:, 1], t[:, 2]], q]
    t, q = T[c == 1], Q[c == 1]; s = (q >= 0).argmax(1); r = np.arange(len(t)); A, B, C, p = t[r, s], t[r, (s+1) % 3], t[r, (s+2) % 3], q[r, s]; aus += [np.c_[A, p, C], np.c_[p, B, C]]
    t, q = T[c == 2], Q[c == 2]; s = ((q < 0).argmax(1)+1) % 3; r = np.arange(len(t)); A, B, C, p1, p2 = t[r, s], t[r, (s+1) % 3], t[r, (s+2) % 3], q[r, s], q[r, (s+1) % 3]; aus += [np.c_[p1, B, p2], np.c_[A, p1, p2], np.c_[A, p2, C]]
    return X, np.vstack(aus)
def randabstand(X, T, richtung=False):  # Abstand jeder Ecke zum tatsächlichen Rand
    n = len(X); E = np.sort(np.r_[T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]].astype(np.int64), 1); u, c = np.unique(E[:, 0]*n+E[:, 1], return_counts=True); u = u[c == 1]; a, b = X[u//n, :3], X[u % n, :3]; k = np.maximum(1, np.ceil(np.linalg.norm(b-a, axis=1)/.0015).astype(int)); w = np.repeat(np.arange(len(k)), k); s0 = np.concatenate([np.arange(q) for q in k])/k[w]; A = a[w]+(b-a)[w]*s0[:, None]; D = (b-a)[w]/k[w][:, None]
    kd = KDTree(len(A)); [kd.insert(p, i) for i, p in enumerate((A+D/2).tolist())]; kd.balance(); ix = np.array([[f[1] for f in (kd.find_n(p, 4)*4)[:4]] for p in X[:, :3].tolist()]); Pa, Dd = A[ix], D[ix]; s = np.clip(((X[:, None, :3]-Pa)*Dd).sum(2)/((Dd**2).sum(2)+1e-15), 0, 1); q = X[:, None, :3]-Pa-Dd*s[..., None]; dd = np.linalg.norm(q, axis=2); d = dd.min(1); ra = np.unique(np.r_[u//n, u % n]); d[ra] = 0
    if not richtung: return d
    v = q[np.arange(n), dd.argmin(1)]; v = v/(np.linalg.norm(v, axis=1, keepdims=True)+1e-9); z = np.zeros(n, bool); z[ra] = True; c = np.zeros((n, 3))  # am Rand: Mittel der inneren Nachbarn
    for a, b in ((0, 1), (1, 2), (2, 0), (1, 0), (2, 1), (0, 2)): k = z[T[:, a]] & ~z[T[:, b]]; np.add.at(c, T[k, a], v[T[k, b]])
    v[ra] = c[ra]/(np.linalg.norm(c[ra], axis=1, keepdims=True)+1e-9); return d, v
def baue(name, V, T, mats, mi=None, uv=None, paar=False, farbe=None, normale=None):  # paar: linke Seite gegeben, rechte wird gespiegelt
    for s, e_ in ((1, '_L'), (-1, '_R')) if paar else ((1, ''),):
        o = objekt(name+e_, V*[s, 1, 1], T[:, ::s], [M[q] for q in mats], mi)
        if uv is not None: o.data.uv_layers.new(name='UVMap').data.foreach_set('uv', uv[:, ::s].astype('f4').ravel() if uv.ndim == 3 else uv[T[:, ::s]].astype('f4').ravel())
        if normale is not None: o.data.normals_split_custom_set((normale[:, ::s]*[s, 1, 1]).reshape(-1, 3).tolist())
        if farbe is not None: o.data.color_attributes.new('farbe', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', np.c_[farbe, np.ones(len(farbe))].astype('f4').ravel())
    return o
def blech(name, V, N, T, felder, dicke=.005, rund=.0016, saum=.0055, wulst=.0016, mats=('stahl', 'gold'), hinten=True, fuss=0., fein=.0052, uv=None, paar=False, seite=None, mitte=None):
    """Schneidet nacheinander an allen Feldern (scharfe Ecken), misst den echten Randabstand und gibt Dicke, runden Saum und Rückseite."""
    if uv is None: uv = np.zeros((len(V), 2))
    ein = [] if mitte is None else [(np.asarray(mitte)*1.)]; nm_ = len(ein)
    for f in felder: ein += [f[0], f[1]] if isinstance(f, tuple) else [f]
    X = np.c_[V, N, uv, np.stack(ein, 1)] if ein else np.c_[V, N, uv]; k = np.ones(len(T), bool); c = 8+nm_
    for f in felder:
        if isinstance(f, tuple): k &= (np.maximum(f[0], f[1])[T] > 0).any(1); c += 2
        else: k &= (f[T] > 0).any(1); c += 1
    T = T[k]
    if seite is not None: T = T[(V[T][:, :, 0] > -1e-6).all(1)]
    if not len(T): raise ValueError('leer: '+name)
    be = np.unique(T); zz = np.zeros(len(V), int); zz[be] = np.arange(len(be)); X, T = X[be], zz[T]; c = 8+nm_
    if nm_: X, T, _ = schneide(X, T, X[:, 8], 0)
    for f in felder:
        if isinstance(f, tuple): X, T, _ = schneide(X, T, X[:, c]-X[:, c+1], 0); X, T, _ = schneide(X, T, np.maximum(X[:, c], X[:, c+1]), 0, True); c += 2
        else: X, T, _ = schneide(X, T, X[:, c], 0, True); c += 1
    if not felder: X, T, _ = schneide(X, T, np.ones(len(X)), 0, True)
    X = X[:, :8]; g = max(saum, rund)
    for _ in range(3):
        d = randabstand(X, T); L = lambda i, j: np.linalg.norm(X[i, :3]-X[j, :3], axis=1); X, T = teile(X, T, lambda i, j: (np.minimum(d[i], d[j]) < g*1.4) & (L(i, j) > fein*np.where(np.minimum(d[i], d[j]) < g*.7, 1, 1.8)) | ((d[i] < 1e-6) & (d[j] < 1e-6) & (L(i, j) > fein*.6)))
    d = randabstand(X, T); Xb, Tb, db = X, T, d; h1 = dicke+(wulst if saum else 0); xs = [0, rund*.3, rund]; ys = [fuss, fuss+(h1-fuss)*.72, h1]
    if saum: xs += [saum-.0004, saum+.0002, saum+.0012]; ys += [h1-.0001, dicke+wulst*.25 if wulst > .0004 else dicke, dicke]
    for s in xs[1:]: X, T, d = schneide(X, T, d, s)
    h = np.interp(d, xs, ys); nn = lambda Y: Y[:, 3:6]/(np.linalg.norm(Y[:, 3:6], axis=1, keepdims=True)+1e-9); P = X[:, :3]+nn(X)*h[:, None]; mi = (d[T].max(1) < saum+.00025) if saum else np.zeros(len(T), bool); mi = mi.astype(int); uvs = X[:, 6:8]; da, ri_ = randabstand(X, T, True); rs = [2.6, 1.1, 0]+([-.12, -1.1, 0] if saum else [])
    NO = nn(X)-ri_*np.interp(d, xs, rs)[:, None]; NO /= np.linalg.norm(NO, axis=1, keepdims=True); NO = NO[T]
    if hinten:  # Rückseite: unverdickte Fläche, umgedreht, am Rand verschweißt
        n = len(P); P = np.r_[P, Xb[:, :3]+nn(Xb)*fuss]; NO = np.r_[NO, -nn(Xb)[Tb[:, ::-1]]]; T = np.r_[T, Tb[:, ::-1]+n]; uvs = np.r_[uvs, Xb[:, 6:8]]; dd = np.r_[d, db]; mi = np.r_[mi, np.full(len(Tb), 2)]; ri = np.where(dd < 1e-6)[0]; kd = KDTree(max(1, len(ri))); [kd.insert(P[i], int(i)) for i in ri]; kd.balance(); z_ = np.arange(len(P))
        for i in ri[ri >= n]:
            q = min((f[1] for f in kd.find_range(P[i], 2e-5)), default=i); z_[i] = q
        T = z_[T]
    ok = (T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 2] != T[:, 0]); T, mi, NO = T[ok], mi[ok], NO[ok]; be = np.unique(T); zz = np.zeros(len(P), int); zz[be] = np.arange(len(be)); return baue(name, P[be], zz[T], (*(mats if len(mats) > 1 else mats*2), 'innen')[:3], mi, uvs[be], paar, normale=NO)
class Huelle:  # glatte, konvexe Hüllfläche um eine Achse; Winkel 0 = Richtung e1, positiv zu e2
    def __init__(s, P, o, d, e1, e2, t0, t1, luft=.004, K=96, nt=48, halb=.012, gl=2, fall=0., rmin=0.):
        s.o = np.array(o, float); s.d = np.array(d, float)/np.linalg.norm(d); e1 = np.array(e1, float); e1 -= s.d*(e1@s.d); s.e1 = e1/np.linalg.norm(e1); c = np.cross(s.d, s.e1); s.e2 = c*np.sign(c@np.array(e2, float)); s.K, s.nt, s.t0, s.t1 = K, nt, t0, t1; Q = P-s.o; tt = Q@s.d; q = np.c_[Q@s.e1, Q@s.e2]; w = np.arange(K)*2*np.pi/K; U = np.c_[np.cos(w), np.sin(w)]; r = np.full((nt, K), np.nan); dw = np.cos(w[:, None]-w[None])
        for i, t in enumerate(np.linspace(t0, t1, nt)):
            k = np.abs(tt-t) < halb
            if k.sum() < 12: continue
            h = (q[k]@U.T).max(0); r[i] = np.where(dw > .08, np.maximum(h, 1e-3)[:, None]/np.maximum(dw, .08), 9).min(0)
        g = np.where(~np.isnan(r[:, 0]))[0]
        for i in range(nt):
            if np.isnan(r[i, 0]): r[i] = r[g[np.abs(g-i).argmin()]]
        if fall:
            for i in range(1, nt): r[i] = np.maximum(r[i], r[i-1]*fall)
        r = np.maximum(r, rmin)
        for _ in range(gl*3): r = (np.roll(r, 1, 1)+2*r+np.roll(r, -1, 1))/4; e = np.r_[r[:1]*2-r[1:2], r, r[-1:]*2-r[-2:-1]]; r = (e[:-2]+2*e[1:-1]+e[2:])/4
        s.r = r+luft
    def rad(s, ph, t):
        a = ph/(2*np.pi)*s.K; b = np.clip((t-s.t0)/(s.t1-s.t0), 0, 1)*(s.nt-1); i, j = np.floor(a).astype(int), np.floor(b).astype(int); f, g = a-i, b-j; B = lambda u: ((1-u)**3/6, (3*u**3-6*u*u+4)/6, (-3*u**3+3*u*u+3*u+1)/6, u**3/6); fa, gb = B(f), B(g); return sum(gb[m]*fa[n]*s.r[np.clip(j+m-1, 0, s.nt-1), (i+n-1) % s.K] for m in range(4) for n in range(4))
    def P(s, ph, t, off=0): ph, t = np.asarray(ph, float), np.asarray(t, float); return s.o+s.d*t[..., None]+(s.e1*np.cos(ph)[..., None]+s.e2*np.sin(ph)[..., None])*(s.rad(ph, t)+off)[..., None]
class Tafel:  # Gitter aus einer Abbildung (u, v) -> Raum, mit Normalen nach aussen
    def __init__(s, f, u, v, uvk=None):
        u, v = np.asarray(u), np.asarray(v); n, m = len(u), len(v); s.u, s.v = (q.ravel() for q in np.meshgrid(u, v)); s.V = f(s.u, s.v); i = (np.arange(m-1)[:, None]*n+np.arange(n-1)).ravel(); s.T = np.r_[np.c_[i, i+1, i+n+1], np.c_[i, i+n+1, i+n]]; _, e, inv = np.unique(np.round(s.V*2e5).astype(np.int64), axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1); N = normalen(s.V[e], inv[s.T])[inv]; s.N = N; s.uv = np.c_[s.u, s.v] if uvk is None else uvk(s.u, s.v)
    def drehe(s, mitte):  # Normalen nach aussen richten
        if ((s.V-mitte)*s.N).sum() < 0: s.N = -s.N; s.T = s.T[:, ::-1]
        return s
def huellentafel(H, ph, t, off=0., n=0, m=0, rm=None):
    L_ = abs(ph[1]-ph[0])*H.r.mean(); n = n or max(9, int(L_/.0065)) | 1; m = m or max(5, int((t[1]-t[0])/.0065)); rm = rm or H.r.mean(); o = off if callable(off) else (lambda a, b: off); q = Tafel(lambda a, b: H.P(a, b, o(a, b)), np.linspace(*ph, n), np.linspace(*t, m), lambda a, b: np.c_[a*rm, -b]); q.w = q.u*rm; q.t = q.v
    if (((q.V-H.o)-((q.V-H.o)@H.d)[:, None]*H.d)*q.N).sum() < 0: q.N = -q.N; q.T = q.T[:, ::-1]
    return q
def drehkoerper(ort, n, prof, seg=40, mod=None):  # Profil (r, h) um die Achse n
    n = np.array(n, float); n /= np.linalg.norm(n); a = np.cross(n, [0, 0, 1.] if abs(n[2]) < .9 else [0, 1., 0]); a /= np.linalg.norm(a); b = np.cross(n, a); P, F = [], []
    for r, h in prof:
        for k in range(seg): w = k*2*np.pi/seg; hh = h+(mod(r, w) if mod else 0); P.append(np.array(ort)+n*hh+(a*np.cos(w)+b*np.sin(w))*r)
    for i in range(len(prof)-1):
        for k in range(seg): q = (k+1) % seg; A, B, C, D = i*seg+k, i*seg+q, (i+1)*seg+q, (i+1)*seg+k; F += [(A, C, B), (A, D, C)]
    P, F = np.array(P), np.array(F); m = P.mean(0)-n*.01; fn = np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]); 
    if (fn*(P[F].mean(1)-m)).sum() < 0: F = F[:, ::-1]
    return P, F
class Sammler:
    def __init__(s): s.P, s.F, s.n, s.C, s.U = [], [], 0, [], []
    def dazu(s, P, F, c=None, u=None): s.P.append(P); s.F.append(F+s.n); s.n += len(P); s.C.append(np.zeros((len(P), 3)) if c is None else c); s.U.append(np.zeros((len(P), 2)) if u is None else u)
    def fertig(s, name, mat, paar=False, farbe=False): return baue(name, np.vstack(s.P), np.vstack(s.F), [mat], None, np.vstack(s.U), paar, np.vstack(s.C) if farbe else None)
def nietprofil(r, h): return [(r*1.0, -.0015), (r, h*.35), (r*.80, h*.78), (r*.45, h*.97), (r*.02, h)]
def kugelniete(s, p, n, r=.0042, h=.0030): s.dazu(*drehkoerper(p, n, nietprofil(r, h), 12))
def naechst(pt):  # nächster Punkt der Hülle G samt Normale
    i = np.linalg.norm(G-np.array(pt), axis=1).argmin(); return G[i], Ng2[i]

# ---------- Büste runden ----------
GP = G.copy(); bs = np.array([(R[gruppe('nipple')]*[np.sign(q), 1, 1])[R[gruppe('nipple')][:, 0]*q > 0].mean(0) for q in (1, -1)]).mean(0); dv = np.linalg.norm(np.c_[ax, y, z]-bs, axis=1); bg = sm(.075, .045, dv)
for _ in range(1400): GP += (A_@GP-GP)*(.75*bg)[:, None]
for q in (1, -1):  # je Seite eine saubere Ellipsoidschale, weich mit dem Brustkorb verschmolzen
    C_ = np.array([q*.0705, -.098, 1.293]); u_ = GP-C_; l_ = np.linalg.norm(u_, axis=1); u_ = u_/l_[:, None]; el_ = 1/np.linalg.norm(u_/np.array([.0650, .0700, .0670]), axis=1); neu_ = .5*(l_+el_+np.sqrt((l_-el_)**2+.005**2)); m_ = sm(.120, .095, np.linalg.norm(GP-C_, axis=1))*sm(.25, -.10, u_[:, 1])*(q*x > -.002); GP = GP+u_*((neu_-l_)*m_)[:, None]
bg = sm(.10, .08, dv)
for _ in range(10): GP += (A_@GP-GP)*(.6*bg)[:, None]
Ng2 = normalen(GP, T)
for _ in range(12): Ng2 = A_@Ng2
Ng2 /= np.linalg.norm(Ng2, axis=1, keepdims=True)
SK = S+Ng2*(np.minimum(((GP-S)*Ng2).sum(1)-.0030, 0)*sm(.12, .10, dv))[:, None]  # Kettenhemd bleibt unter dem Panzer
# ---------- Anzug: Kettenhemd, Hose, Handschuhe, Haut ----------
tA, LA, rA, vA, dA = knoten('LeftArm', V); tU, LU, rU, vU, dU = knoten('LeftForeArm', V); tO, LO, rO, vO, dO = knoten('LeftUpLeg', V); tB, LB, rB, vB, dB = knoten('LeftLeg', V)
fH = z-(1.497+.06*(y+.03)); fK = z-.82; fA = np.minimum(tU-.05, (ax-.30)*2); lippe = gruppe('lips'); ringe = lambda w, t, br=.034, ho=.0344: np.c_[w/br, t/ho]
e1A = np.array([.7, 0, .7]); e1A -= dA*(e1A@dA); e1A /= np.linalg.norm(e1A); e2A = np.cross(dA, e1A); phA = np.arctan2(vA@e2A, vA@e1A); phT = np.arctan2(x, -(y+.035)); am = np.clip((tA-.045)/.03, 0, 1)*(ax > .15)
X, Tn, _ = schneide(np.c_[SK, NS, fH, fK, fA, phT, phA, tA, am], T, fH, 0); X, Tn, _ = schneide(X, Tn, X[:, 7], 0); X, Tn, _ = schneide(X, Tn, X[:, 8], 0); mt = lambda k: X[:, k][Tn].mean(1); mi = np.where(mt(6) > 0, 2, np.where(mt(8) > 0, 3, np.where(mt(7) > 0, 0, 1)))
arm = X[Tn][:, :, 12].mean(1) > .5; w = X[Tn][:, :, 9]; w = np.where((w.max(1)-w.min(1) > np.pi)[:, None] & (w < 0), w+2*np.pi, w); wa = X[Tn][:, :, 10]; wa = np.where((wa.max(1)-wa.min(1) > np.pi)[:, None] & (wa < 0), wa+2*np.pi, wa); uv = np.where(arm[:, None, None], np.stack([wa/(2*np.pi)*8, X[Tn][:, :, 11]/.0344], 2), np.stack([w/(2*np.pi)*22, X[Tn][:, :, 2]/.0344], 2))
P = X[:, :3]+X[:, 3:6]*(.0015*(X[:, 6] < -1e-4))[:, None]
# Hautfarbe
def nah(p, q, r): return np.exp(-((p-np.array(q))**2).sum(1)/r**2)
Px = X[:, :3]*[1, 1, 1]; Pm = np.c_[np.abs(Px[:, 0]), Px[:, 1:]]; co = np.tile(np.array([.56, .285, .185]), (len(P), 1)); LR = R[lippe]; Lz = LR[:, 2]
li_ = set(lippe.tolist()); lf = [list(p.vertices) for p in mo.data.polygons if all(i in li_ for i in p.vertices)]; LB_ = BVHTree.FromPolygons(R.tolist(), lf); gs = np.where((X[:, 2] > 1.54) & (X[:, 2] < 1.62) & (X[:, 1] < -.09))[0]; ld = np.full(len(P), 9.); ld[gs] = [LB_.find_nearest(Vector(X[i, :3]))[3] for i in gs]
AM = np.array([R[gruppe('helper-l-eye')].min(0), R[gruppe('helper-l-eye')].max(0)]).mean(0); AR = np.ptp(R[gruppe('helper-l-eye')], axis=0)[0]/2
def misch(m, c): global co; co = co*(1-m[:, None])+np.array(c)*m[:, None]
misch(.45*nah(Pm, (.045, -.125, 1.602), .020), (.62, .20, .13)); misch(.35*nah(Pm, (0, -.158, 1.605), .012), (.60, .20, .13)); misch(.30*nah(Pm, (0, -.145, 1.55), .012), (.58, .23, .15)); ed = np.linalg.norm((Pm-AM)*[1, .8, 1.3], axis=1); misch(.60*sm(.0245, .0165, ed), (.20, .085, .060)); misch(sm(.0022, .0002, ld)*.78, (.40, .095, .085))
zz_ = P[Tn][:, :, 2]; kw = (zz_ > .085).any(1) & (zz_ < 1.705).any(1); be = np.unique(Tn[kw]); zz = np.zeros(len(P), int); zz[be] = np.arange(len(be)); o = baue('Koerper', P[be], zz[Tn[kw]], ['kette', 'stoff', 'haut', 'lederd'], mi[kw], uv[kw], farbe=co[be]); o.name = 'Koerper'; vg = o.vertex_groups.new(name='fein'); vz = P[be][:, 2]; vg.add([int(i) for i in np.where(vz < 1.50)[0]], 1., 'REPLACE'); dm = o.modifiers.new('d', 'DECIMATE'); dm.ratio = .5; dm.vertex_group = 'fein'; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='d'); o.vertex_groups.clear()
# ---------- Augen, Brauen, Wimpern ----------
sa = Sammler(); g = [0, .10, .20, .225, .25, .27, .40, .55, .66, .70, .74, .80, 1.1, 1.7, 2.4, 3.1]; g = np.interp(np.linspace(0, len(g)-1, 61), range(len(g)), g); AF = lambda a: np.where(a < .235, .004, 0)
P_, F_ = drehkoerper((0, 0, 0), (0, -1, 0), [(np.sin(a), np.cos(a)) for a in g], 48); a = np.repeat(g*.82, 48); w = np.tile(np.arange(48)*2*np.pi/48, len(g)); fas = .5+.5*np.sin(w*17+np.sin(w*5)*2); iris = np.array([.09, .20, .27])[None]*(.55+.75*fas[:, None])+np.array([.10, .075, .03])*np.exp(-((a-.27)/.08)**2)[:, None]; c = np.tile([.72, .68, .65], (len(a), 1)); k = sm(.60, .55, a)[:, None]; c = c*(1-k)+iris*k; k = np.exp(-((a-.57)/.05)**2)[:, None]*.85; c = c*(1-k)+np.array([.02, .03, .04])*k; k = sm(.235, .20, a)[:, None]; c = c*(1-k)+.003*k; c[a > 1.] *= [1, .86, .82]
dr = lambda s_: np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1.]])
for s_, n_ in ((1, '_L'), (-1, '_R')): baue('Auge'+n_, P_*AR*1.0+AM*[s_, 1, 1], F_, ['auge'], farbe=c)
GB = BVHTree.FromPolygons(S.tolist(), T[(z[T] > 1.5).all(1)].tolist())
def gesichtspunkt(px, pz): lo, no, i, d = GB.ray_cast(Vector((px, -.4, pz)), Vector((0, 1, 0))); return np.array(lo), np.array(no)
def haar(sa, pts, nn, r0, c, k=5):
    pts = np.array(pts); n = len(pts); ta = np.gradient(pts, axis=0); ta /= np.linalg.norm(ta, axis=1, keepdims=True); q = np.cross(ta, nn); q /= np.linalg.norm(q, axis=1, keepdims=True); m = np.cross(q, ta); r = r0*(1-np.linspace(0, 1, n)**2*.93); w = np.arange(k)*2*np.pi/k; P = (pts[:, None]+(q[:, None]*np.cos(w)[None, :, None]+m[:, None]*np.sin(w)[None, :, None])*r[:, None, None]).reshape(-1, 3); i = (np.arange(n-1)[:, None]*k+np.arange(k)).ravel(); j = (np.arange(n-1)[:, None]*k+(np.arange(k)+1) % k).ravel(); sa.dazu(P, np.r_[np.c_[i, j, j+k], np.c_[i, j+k, i+k]], np.tile(c, (len(P), 1)))
br = Sammler(); BX, BZ = AM[0], AM[2]
for i in range(330):
    u = rng.random()**.9; px = BX-.0185+.041*u; mitte = BZ+.0165+.0060*np.sin(u*2.0)-.0085*max(0, u-.55); dick = .0040*(1-u)**.6*min(1, .55+u*4)+.0007; pz = mitte+dick*rng.uniform(-1, 1); wi = np.interp(u, [0, .25, 1], [1.25, .55, -.25])+rng.normal(0, .12); lae = .0075*(1-.35*u); pts, nm = [], None
    for s_ in np.linspace(0, 1, 5): q, nm = gesichtspunkt(px+np.cos(wi)*lae*s_, pz+np.sin(wi)*lae*s_*(1-.35*s_)); pts.append(q+nm*(.0001+.0007*np.sin(s_*2.6)))
    haar(br, pts, nm, .00021, np.array([.040, .020, .012])*rng.uniform(.7, 1.4), 4)
br.fertig('Augenbrauen', 'haar', True, True); wi = Sammler()
for n_, lae, an, hoch in (('helper-l-eyelashes-2', .0070, 75, .55), ('helper-l-eyelashes-1', .0036, 45, -.45)):
    q = R[gruppe(n_)]; ea = np.linalg.norm(q-AM, axis=1); xs = np.linspace(q[:, 0].min()+.0015, q[:, 0].max()-.0015, an); wu = np.array([k_ for x_ in np.linspace(xs[0], xs[-1], 12) for k_ in [np.where(np.abs(q[:, 0]-x_) < .0022, ea, 9).argmin()] if abs(q[k_, 0]-x_) < .0022]); wu = np.unique(wu); kz, ky = np.polyfit(q[wu, 0]-AM[0], q[wu, 2], 3), np.polyfit(q[wu, 0]-AM[0], q[wu, 1], 3)
    for x_ in xs: k0 = np.array([x_, np.polyval(ky, x_-AM[0])+.0004, np.polyval(kz, x_-AM[0])]); v = (x_-AM[0])/.016; di = np.array([v*.6+rng.normal(0, .07), -1, .15*np.sign(hoch)]); di /= np.linalg.norm(di); l_ = lae*(.70+.40*max(0, v))*rng.uniform(.85, 1.1); haar(wi, [k0+di*l_*s_+np.array([0, 0, hoch*l_*max(0, s_)**1.8]) for s_ in np.linspace(-.1, 1, 6)], np.array([1., 0, .01]), .00017, (.008, .006, .005), 4)
wi.fertig('Wimpern', 'haar', True, True)
# ---------- Rumpf ----------
hals = np.hypot(ax, y+.022); GN = (GP, Ng2, T[(z[T] < 1.475).all(1)]); vorn = -(y+.016); hin = y+.034; torso = .178-ax; achsel = (.146-ax, 1.318-z)
def rumpf(name, felder, extra=0., basis=None, mitte=None, **k): B, N, T_ = basis or GN; return blech(name, B+N*(extra if np.isscalar(extra) else extra[:, None]), N, T_, felder, hinten=False, fuss=k.pop('fuss', -.004), uv=np.c_[x/.034, z/.0344], mitte=mitte, **k)
unten = 1.268-.62*ax; cup = np.hypot(ax-.0705, (z-1.295)*1.02)
rumpf('Brustpanzer', [torso, achsel, vorn, z-unten, hals-.079, ax+.02], .002, dicke=.0075, saum=.0058, wulst=.0020, rund=.002)
rumpf('Brustzier', [cup-.0655, .094-ax, hals-.0855, z-unten-.007, vorn, (z-1.300, .0125-ax), z-1.262], .0080, dicke=.0030, saum=.0030, wulst=.0016, mats=('altgold', 'gold'))
rumpf('Brustrippe', [cup-.0630, .0660-cup, 1.300-z, torso, vorn, z-unten-.005], .0088, mitte=cup-.0645, dicke=.0012, saum=0, rund=.0012, mats=('hell',))
rumpf('Brustraute', [.013-ax-np.abs(z-1.378)*.42, vorn], .0112, dicke=.0055, saum=0, rund=.006, mats=('gold',)); rumpf('Brustraute2', [.0105-ax-np.abs(z-1.262)*.42, vorn], .0105, dicke=.0045, saum=0, rund=.005, mats=('gold',))
rumpf('Halsberge', [.0865-hals, hals-.058, z-1.38, .012-y], .0025, dicke=.0095, saum=.0032, wulst=.0012, mats=('hell', 'stahl'))
rumpf('Bauchspitze', [z-1.128-1.02*ax, 1.262-.60*ax-z, vorn], .0015, dicke=.0040, saum=.0050, wulst=.0016); rumpf('Bauchspitze2', [z-1.150-1.02*ax, 1.262-.60*ax-z, vorn], .0045, dicke=.0040, saum=.0022, wulst=.0008, mats=('stahl', 'dunkel'))
for s_, n_ in ((-1, 'vorn'), (1, 'hinten')): g_ = np.where(s_*(y+.03) > 0, 1, -1)*.03; m_ = .052+.16*np.maximum(z-1.05, 0); rumpf('Bauchriemen_'+n_, [ax-m_+.0085, m_+.0085-ax, z-1.0, 1.255-z, g_], .001, dicke=.0035, saum=.0014, wulst=.0004, mats=('leder', 'lederd'))
rumpf('Rueckenpanzer', [torso, achsel, hin, z-1.236+.45*ax, hals-.064], .001, dicke=.0070, saum=.0058, wulst=.0020, rund=.002)
rumpf('Rueckengrat', [.0034-ax, z-1.247, 1.405-z, hin], .0082, mitte=x, dicke=.0022, saum=0, rund=.0034, mats=('hell',)); yo = 1.402+.32*ax; rumpf('Rueckenjoch', [z-yo+.0028, yo+.0028-z, hin, .135-ax, hals-.066], .0082, mitte=z-yo, dicke=.0018, saum=0, rund=.0028, mats=('gold',)); yo = 1.385-1.15*(ax-.004); rumpf('Rueckenrippe', [(z-yo+.0035), yo+.0035-z, hin, torso, z-1.27+.62*ax, ax-.02], .0082, mitte=z-yo, dicke=.0016, saum=0, rund=.003, mats=('hell',))
# Schulterriemen mit Goldscheiben
rie = .0975-.10*np.maximum(1.44-z, 0); rumpf('Schulterriemen', [ax-rie+.0105, rie+.0105-ax, z-1.392], .0105, dicke=.0038, saum=.0016, wulst=.0005, mats=('leder', 'lederd'))
sch = Sammler(); mu = lambda r, w: .0012*np.cos(6*w)*np.exp(-((r-.0085)/.004)**2)
for pt in ((.0955, -.13, 1.402), (.0975, .10, 1.405)): p_, n_ = naechst(pt); sch.dazu(*drehkoerper(p_, n_, [(.020, .006), (.0200, .0165), (.0185, .0195), (.0160, .0195), (.0148, .0175), (.0115, .0180), (.0085, .0190), (.0060, .0200), (.0045, .0225), (.002, .0232), (.0001, .0234)], 48, mu))
sch.fertig('Schulterscheiben', 'gold', True)
# Kragen aus Kettengeflecht
kr = S[(np.abs(x) < .09) & (z > 1.44) & (z < 1.53) & (y > -.085)]; HK = Huelle(kr, (0, -.028, 1.55), (0, 0, -1), (0, -1, 0), (1, 0, 0), 0, .115, .0050, halb=.008, gl=2); q = huellentafel(HK, (-np.pi, np.pi), (.0, .11), n=161, rm=.0596); oben = .043+.010*np.cos(q.u); blech('Kettenkragen', q.V, q.N, q.T, [q.t-oben, .088+.012*np.cos(q.u)-q.t], .0030, .0015, .0034, .0012, ('kette', 'leder'), hinten=False, fuss=-.010, uv=q.uv/[.034, .0344])
# ---------- Gürtel und Rock ----------
RB = S[(ax < .215) & (z > .60) & (z < 1.15)]; HR = Huelle(RB, (0, -.028, 1.10), (0, 0, -1), (0, -1, 0), (1, 0, 0), 0, .48, .0045, nt=60, halb=.010, gl=2, fall=1.0); rock = lambda ph, t, off=0., **k: huellentafel(HR, ph, t, off, rm=.17, **k)
HG = Huelle(RB, (0, -.028, 1.10), (0, 0, -1), (0, -1, 0), (1, 0, 0), 0, .20, .0045, nt=36, halb=.007, gl=2); q = huellentafel(HG, (-np.pi, np.pi), (.0, .12), .0035, rm=.17, n=181); gm = .066+.010*np.exp(-(q.u/.55)**2); blech('Guertel', q.V, q.N, q.T, [q.t-gm+.029, gm+.029-q.t], .0060, .002, .0042, .0012, ('leder', 'lederd', 'lederd')); rumpf('Guertelfutter', [z-.985, 1.0615-z, .20-ax], 0., dicke=.0120, rund=.004, saum=0, mats=('lederd',))
gu = Sammler(); mu = lambda r, w: .0016*np.cos(8*w)*np.exp(-((r-.019)/.006)**2)+.0010*np.cos(3*w+np.pi/2)*np.exp(-((r-.007)/.004)**2); p0 = HG.P(0., .070, .0165); gu.dazu(*drehkoerper(p0, (0, -1, .06), [(.0375, -.0110), (.0375, .0060), (.0355, .0085), (.0320, .0085), (.0305, .0062), (.0285, .0062), (.0250, .0085), (.0220, .0100), (.0190, .0110), (.0160, .0120), (.0130, .0128), (.0100, .0135), (.0070, .0145), (.0040, .0150), (.0001, .0152)], 64, mu)); gu.fertig('Guertelschnalle', 'gold')
oe = Sammler()
for ph in (.42, .80, 1.25, 1.75, 2.25, 2.75):
    for s_ in (1, -1): p_ = HG.P(ph*s_, .066+.010*np.exp(-(ph/.55)**2), .0116); n_ = p_-HR.o; n_[2] = 0; oe.dazu(*drehkoerper(p_, n_, [(.0085, -.001), (.0085, .0016), (.0070, .0026), (.0052, .0018), (.0045, -.0006), (.0001, -.0008)], 24))
oe.fertig('Guerteloesen', 'hell')
q = rock((-np.pi, np.pi), (.07, .335), .002, n=121, m=24); blech('Kettenrock', q.V, q.N, q.T, [.318-q.t+.0*q.w], .0022, .0011, .0030, .0010, ('kette', 'lederd'), uv=q.uv/[.17*2*np.pi/31, .0344], fein=.012)
ein = lambda b: sm(.082, .112, b)
soff = lambda a, b: .0020+.0075*ein(b)+.012*sm(.1, .4, b)
for n_, ph0, lang, br0 in (('vorn', 0, .436, .062), ('hinten', np.pi, .420, .070)):
    s_ = 1 if n_ == 'vorn' else -1; q = rock((ph0-.75, ph0+.75), (.08, .46), soff); aw = np.abs(q.V[:, 0]); bw_ = br0+.035*(q.t-.10); sp = lang-.62*aw
    blech('Schurz_'+n_, q.V, q.N, q.T, [bw_-aw, sp-q.t], .0030, .0015, .0050, .0014, ('kette', 'gold'), uv=np.c_[q.V[:, 0], -q.t]/[.034, .0344])
    blech('Schurzleder_'+n_, q.V+q.N*.0032, q.N, q.T, [bw_-.0002-aw, aw-bw_+.0145, sp-.0052-q.t], .0028, .0012, .0014, .0004, ('leder', 'lederd'))
    blech('Schurzspitze_'+n_, q.V+q.N*.0032, q.N, q.T, [bw_+.0012-aw, sp+.0012-q.t, q.t-sp+.0125], .0036, .0016, .0, .0, ('altgold',)); ni = Sammler()
    for t_ in np.arange(.16, .40, .055):
        for v_ in (1, -1): zx = br0+.035*(t_-.10)-.0073; u_ = np.linspace(0, .75, 200); X_ = np.abs(HR.P(ph0+v_*u_, np.full(200, t_), soff(0, t_))[:, 0]); ph = ph0+v_*np.interp(zx, X_, u_); p_ = HR.P(ph, np.array(t_), soff(0, t_)+.0055); d_ = p_-HR.o; d_[2] = 0; kugelniete(ni, p_, d_, .0040, .0030)
    ni.fertig('Schurznieten_'+n_, 'gold')
q = rock((-.95, .95), (.080, .21), lambda a, b: .003+.0175*ein(b)+.004*sm(.1, .2, b)); aw = np.abs(q.V[:, 0]); blech('Lederlatz', q.V, q.N, q.T, [.183-.55*aw-q.t, .112-aw], .0040, .0016, .0030, .0008, ('leder', 'lederd'))
q = rock((np.pi-.95, np.pi+.95), (.080, .24), lambda a, b: .003+.0175*ein(b)+.004*sm(.1, .2, b)); aw = np.abs(q.V[:, 0]); blech('Gesaessplatte', q.V, q.N, q.T, [.196-.55*aw-q.t, .105-aw], .0045, .0018, .0055, .0018, ('stahl', 'gold'))
# Lederstreifen mit Beschlag
be1, be2 = Sammler(), Sammler()
for i, (ph, br0, lang) in enumerate(((.62, .0190, .345), (.88, .0190, .335), (2.52, .0195, .345), (2.24, .0195, .335))):
    hh = lambda a, b, i=i: .0015+(.0055+.0045*(i % 2))*ein(b)+.010*sm(.12, .34, b); q = rock((ph-.2, ph+.2), (.08, .37), hh); w = q.w-ph*.17; blech('Lederstreifen%d' % (i+1), q.V, q.N, q.T, [br0*.82+w, br0*.82-w, lang-.55*np.abs(w)-q.t], .0036, .0014, .0026, .0006, ('leder', 'lederd'), paar=True)
    blech('Streifenbeschlag%d' % (i+1), q.V+q.N*.0036, q.N, q.T, [br0*.82+.0006+w, br0*.82+.0006-w, lang+.0008-.55*np.abs(w)-q.t, q.t-lang+.022+.55*np.abs(w)], .0030, .0014, .0026, .0010, ('stahl', 'gold'), paar=True)
    for t_ in (.215, .255, .295): p_ = HR.P(ph, t_, hh(ph, np.array(t_))+.0040); d_ = p_-HR.o; d_[2] = 0; kugelniete(be1, p_, d_, .0052, .0036)
be1.fertig('Streifennieten', 'hell', True)
# Hüftplatten: drei Lagen, obere über unterer
for i, (ta, tb, hw) in enumerate(((.080, .175, .118), (.140, .245, .124), (.210, .315, .130))):
    pc = 1.56; q = rock((pc-1.05, pc+1.05), (ta-.01, tb+.01), lambda a, b, ta=ta, i=i: .0030+.0100*(ein(b) if i == 0 else 1)+.010*sm(.05, .30, b)+.105*np.maximum(b-ta-.02, 0)); w = q.w-pc*.17; c_ = np.abs(w); blech('Hueftplatte%d' % (i+1), q.V, q.N, q.T, [tb-.30*c_-q.t, q.t-ta-(.45*np.maximum(c_-.05, 0) if i == 0 else 0*c_)*0, hw-.055+.42*(q.t-ta)+w if i == 0 else hw-.012+.1*(q.t-ta)+w, hw-.055+.42*(q.t-ta)-w if i == 0 else hw-.012+.1*(q.t-ta)-w], .0045, .002, .0062, .0020, ('stahl', 'gold'), paar=True)
# ---------- Beine ----------
def glied(n_a, n_b, P, t0, t1, luft, vor=0., vornri=(0, -1, 0), **k): a, b = kn[n_a][0], kn[n_b][0]; d = (b-a)/np.linalg.norm(b-a); return Huelle(P, a-d*vor, d, vornri, (1, 0, 0), t0, t1, luft, **k)
LI = (x > .004)
HO = glied('LeftUpLeg', 'LeftLeg', S[LI & (z < .92) & (z > .47)], .06, .44, .0035, halb=.010); q = huellentafel(HO, (-1.95, 2.35), (.10, .42), rm=.078, off=lambda a, b: .003+.006*sm(.30, .20, b)); w = q.w
blech('Diechling_unten', q.V, q.N, q.T, [q.t-.262-.42*w, q.t-.262+.42*w, .352+.0*w-q.t, w+.135, .165-w], .0040, .0018, .0040, .0012, ('dunkel', 'stahl'), paar=True)
q = huellentafel(HO, (-1.7, 2.35), (.10, .42), rm=.078, off=lambda a, b: .0085); w = q.w
blech('Diechling_oben', q.V, q.N, q.T, [q.t-.155-3.2*np.minimum(w+.01, 0)**2-1.2*np.maximum(w-.03, 0)**2, .300-.42*np.abs(w-.0)-q.t, w+.118, .150-w], .0042, .0018, .0042, .0014, ('dunkel', 'stahl'), paar=True)
for i, t_ in enumerate((.200, .262)): q = huellentafel(HO, (-np.pi, np.pi), (t_-.02, t_+.02), rm=.078, off=.0012); blech('Beinriemen%d' % (i+1), q.V, q.N, q.T, [q.t-t_+.012, t_+.012-q.t], .0030, .0014, .0020, .0006, ('leder', 'lederd'), hinten=False, fuss=-.003, paar=True)
a, b = kn['LeftLeg']; dk = (b-a)/np.linalg.norm(b-a); HN = Huelle(S[LI & (z < .64) & (z > .36)], a-dk*.12, dk, (0, -1, 0), (1, 0, 0), 0, .26, .0045, gl=3)
q = huellentafel(HN, (-1.75, 1.75), (0, .26), rm=.060, off=lambda a, b: .010+.012*np.clip(1-np.abs(a*.060)/.050, 0, 1)*sm(.0, .06, b)*sm(.25, .15, b)); w = q.w; c_ = np.abs(w)
blech('Kniekachel', q.V, q.N, q.T, [q.t-.046-.62*c_, .208-1.15*np.maximum(c_-.0, 0)-q.t, .066-c_], .0048, .002, .0072, .0022, ('stahl', 'gold'), paar=True)
q = huellentafel(HN, (-np.pi, np.pi), (.05, .16), rm=.060, off=.0015); blech('Knieriemen', q.V, q.N, q.T, [q.t-.090, .114-q.t], .0030, .0014, .0020, .0006, ('leder', 'lederd'), hinten=False, fuss=-.003, paar=True)
HB = Huelle(S[LI & (z < .47) & (z > .07)], a, dk, (0, -1, 0), (1, 0, 0), .06, .40, .0050, gl=3); of = lambda a, b: .010*sm(.36, .405, b)+.0035*np.clip(1-np.abs(a)/.16, 0, 1)*sm(.40, .33, b)+.004*sm(.115, .075, b)
q = huellentafel(HB, (-np.pi, np.pi), (.05, .402), off=of, rm=.052, n=109); c_ = np.abs(q.u); blech('Beinschiene', q.V, q.N, q.T, [q.t-.080, .398-q.t], .0045, .0018, .0045, .0014, ('stahl', 'gold'), paar=True)
q = huellentafel(HB, (-1.5, 1.5), (.03, .22), off=lambda a, b: of(a, b)+.0045, rm=.052); c_ = np.abs(q.w); blech('Schienenspitze', q.V, q.N, q.T, [.172-1.05*c_-q.t, q.t-.052-.0*c_, .062-c_], .0042, .0018, .0040, .0014, ('altgold', 'gold'), paar=True)
for s_ in (1, -1): q = huellentafel(HB, (s_*.45-.35, s_*.45+.35), (.08, .39), off=lambda a, b: of(a, b)+.0044, rm=.052); g_ = q.w-s_*(.040-.035*sm(.13, .36, q.t)); blech('Schienengrat_%s' % ('aussen' if s_ > 0 else 'innen'), q.V, q.N, q.T, [.0020+g_, .0020-g_, q.t-.150, .378-q.t], .0016, .0018, 0, 0, ('hell',), mitte=g_, hinten=False, fuss=-.0008, paar=True)
for i, t_ in enumerate((.165, .275)):
    q = huellentafel(HB, (np.pi*.42, np.pi*1.58), (t_-.02, t_+.02), off=.0050, rm=.052); w = np.abs(q.u-np.pi)*.052; blech('Wadenriemen%d' % (i+1), q.V, q.N, q.T, [q.t-t_+.0085, t_+.0085-q.t, .076-w], .0030, .0014, .0018, .0005, ('leder', 'lederd'), hinten=False, fuss=-.002, paar=True); ni = Sammler()
    for ph in (np.pi-1.38, np.pi+1.38): p_ = HB.P(np.array(ph), np.array(t_), .0078); d_ = p_-HB.o; d_ -= HB.d*(d_@HB.d); kugelniete(ni, p_, d_, .0045, .0032)
    ni.fertig('Wadennieten%d' % (i+1), 'gold', True)
# ---------- Schuhe ----------
k = (z[T] < .125).all(1) & (y[T] > -.115).all(1); be = np.unique(T[k]); zz = np.zeros(len(V), int); zz[be] = np.arange(len(be)); F0 = S[(x > 0) & (z < .115)]; HZ = Huelle(F0, (.171, .035, .030), (.0, -1, 0), (0, 0, 1), (1, 0, 0), .0, .245, .0075, halb=.009, gl=2); n_, m_ = 40, 36; tt = np.linspace(.06, .258, n_); ph = np.arange(m_)*2*np.pi/m_; ka = np.sqrt(np.clip(1-(np.clip(tt-.185, 0, 1)/.0735)**2, .0009, 1)); PZ = np.vstack([HZ.o+HZ.d*t_+(HZ.P(ph, np.full(m_, min(t_, .236)))-HZ.o-HZ.d*min(t_, .236))*k_ for t_, k_ in zip(tt, ka)]); i = (np.arange(n_-1)[:, None]*m_+np.arange(m_)).ravel(); j = (np.arange(n_-1)[:, None]*m_+(np.arange(m_)+1) % m_).ravel(); FZ = np.r_[np.c_[i, j, j+m_], np.c_[i, j+m_, i+m_], [[0, q+1, q] for q in range(1, m_-1)], [[(n_-1)*m_, (n_-1)*m_+q, (n_-1)*m_+q+1] for q in range(1, m_-1)]]
if (np.cross(PZ[FZ[:, 1]]-PZ[FZ[:, 0]], PZ[FZ[:, 2]]-PZ[FZ[:, 0]])*(PZ[FZ].mean(1)-PZ.mean(0))).sum() < 0: FZ = FZ[:, ::-1]
nb = len(be); fo = objekt('Schuhe', np.vstack([S[be]+NS[be]*.0060, PZ, PZ*[-1, 1, 1]]), np.vstack([zz[T[k]], FZ+nb, FZ[:, ::-1]+nb+len(PZ)]), [M['stahl'], M['lederd'], M['lederd']]); bpy.ops.object.select_all(action='DESELECT'); fo.select_set(True); bpy.context.view_layer.objects.active = fo
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.region_to_loop(); bpy.ops.mesh.edge_face_add(); bpy.ops.object.mode_set(mode='OBJECT'); r_ = fo.modifiers.new('r', 'REMESH'); r_.mode = 'VOXEL'; r_.voxel_size = .0035; bpy.ops.object.modifier_apply(modifier='r'); c_ = fo.modifiers.new('c', 'SMOOTH'); c_.factor = .5; c_.iterations = 26; bpy.ops.object.modifier_apply(modifier='c')
bm = bmesh.new(); bm.from_mesh(fo.data)
bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:], plane_co=(0, 0, .011), plane_no=(0, 0, 1))
for f in bm.faces: m_ = f.calc_center_median(); f.material_index = 2 if m_.z < .011 else 0; f.smooth = True
for v in bm.verts:
    if v.co.z < .0108: v.co.z = max(-.006, .011-(.011-v.co.z)*3.2)
bm.to_mesh(fo.data); bm.free(); FP = np.array([v.co for v in fo.data.vertices]); FP = FP[(FP[:, 0] > 0) & (FP[:, 2] < .115)]
HF = Huelle(FP, (.171, .035, .030), (.0, -1, 0), (0, 0, 1), (1, 0, 0), .0, .235, .0015, halb=.008, gl=2)
for i, (ta, tb, ma) in enumerate(((.142, .176, ('gold', 'altgold')), (.116, .152, ('stahl', 'hell')), (.090, .126, ('gold', 'altgold')), (.058, .100, ('stahl', 'gold')))):
    q = huellentafel(HF, (-2.2, 2.2), (ta-.005, tb+.008), off=lambda a, b, ta=ta, i=i: .0012+.0016*i+.07*np.maximum(b-ta, 0), rm=.045); blech('Schuhschiene%d' % (i+1), q.V, q.N, q.T, [q.t-ta, tb+.010*np.cos(q.u)-.006-q.t, q.V[:, 2]-.011], .0032, .0014, .0030, .0010, ma, paar=True)
# ---------- Schultern ----------
AS = np.array([.70, -.02, -.715]); os_ = kn['LeftArm'][0]-AS/np.linalg.norm(AS)*.075; PA = S[(x > .10) & (tA > -.09) & (rA < .098) & (z > 1.12)]; HA = Huelle(PA, os_, AS, (.715, 0, .70), (0, -1, 0), .0, .30, .013, halb=.012, gl=3, fall=.985)
HA.r[:14] = HA.r[14]*(1-.10*(1-np.arange(14)/14)[:, None]**2)
def sof(a, b): return .040*np.exp(-np.maximum(b-.012, 0)/.016)*sm(1.9, .9, np.abs(a))+.026*sm(2.0, .2, np.abs(a))*np.sin(np.pi*np.clip((b+.01)/.19, 0, 1))+.020*sm(.12, .165, b)*sm(1.7, .6, np.abs(a))
q = huellentafel(HA, (-2.1, 2.1), (.004, .182), off=sof, rm=.088); c_ = np.abs(q.w); blech('Schulterplatte', q.V, q.N, q.T, [q.t-.006-.55*c_**2, .172-.36*c_-q.t, .172-c_], .0052, .0022, .0078, .0026, ('stahl', 'gold'), paar=True)
so2 = lambda a, b: sof(a, b)+.0050
for i, (ta, tb) in enumerate(((.130, .200), (.172, .236), (.208, .272))):
    q = huellentafel(HA, (-1.85, 1.85), (ta-.004, tb+.006), off=lambda a, b, ta=ta, i=i: .0085-.0015*i+.27*np.maximum(b-ta, 0)*sm(1.8, .7, np.abs(a)), rm=.080); c_ = np.abs(q.w); blech('Schulterlage%d' % (i+1), q.V, q.N, q.T, [q.t-ta, tb-.20*c_-q.t, .138-.006*i-c_], .0042, .0018, .0058, .0020, ('stahl', 'gold'), paar=True)
q = huellentafel(HA, (-1.5, 1.5), (.03, .16), off=so2, rm=.088); g_ = np.hypot(q.w*1.0, (q.t-.095)*1.15)
blech('Schulterzier', q.V, q.N, q.T, [.0145-np.abs(q.w)*.75-np.abs(q.t-.108)*.55], .0040, .004, 0, 0, ('gold',), hinten=False, fuss=-.001, paar=True)
for s_ in (1, -1): g_ = np.hypot(q.w-s_*.030, (q.t-.092))-.022; blech('Schulterranke%d' % (1 if s_ > 0 else 2), q.V, q.N, q.T, [.0017-g_, .0017+g_, q.t-.090, .040-np.abs(q.w)*1.0+.012*(q.t>0)], .0020, .0016, 0, 0, ('gold',), mitte=g_, hinten=False, fuss=-.001, paar=True)
HR2 = Huelle(S[(x > .20) & (rA < .07) & (tA > .12) & (tA < .25)], kn['LeftArm'][0], dA, e1A, (0, -1, 0), .13, .24, .0025, halb=.006, gl=2, nt=24); q = huellentafel(HR2, (-np.pi, np.pi), (.175, .22), rm=.045); blech('Armriemen', q.V, q.N, q.T, [q.t-.186, .207-q.t], .0030, .0014, .0020, .0006, ('leder', 'lederd'), hinten=False, fuss=-.004, paar=True)
# ---------- Unterarme und Hände ----------
e1U = np.array([.80, .45, .40]); a, b = kn['LeftForeArm']; HU = Huelle(S[(x > .28) & (tU > .012) & (tU < LU+.03) & (rU < .075)], a, dU, e1U, (0, 0, 1), .02, .235, .0045, gl=3)
q = huellentafel(HU, (-np.pi, np.pi), (.03, .235), off=lambda a, b: .0, rm=.042); blech('Armschutz', q.V, q.N, q.T, [q.t-.042, .222-q.t], .0030, .0014, .0060, .0012, ('leder', 'lederd'), hinten=False, fuss=-.005, paar=True)
uof = lambda a, b: .0065+.034*sm(.075, -.055, b)+.006*sm(.18, .225, b); q = huellentafel(HU, (-1.75, 1.75), (-.065, .235), off=uof, rm=.050); w = q.w; c_ = np.abs(w)
rnd_ = np.interp(q.t, [-.062, -.05, -.02, .02, .06, .12, .20, .235], [.004, .015, .034, .052, .054, .047, .045, .048]); blech('Armschiene', q.V, q.N, q.T, [rnd_-c_, .226-q.t], .0045, .0020, .0060, .0022, ('hell', 'gold'), paar=True)
q2 = lambda h: (q.V+q.N*h, q.N, q.T); g_ = c_-(rnd_-.0165); blech('Armranke', *q2(.0044), [.0014-g_, .0014+g_, .200-q.t, q.t+.028], .0018, .0014, 0, 0, ('gold',), mitte=g_, hinten=False, fuss=-.001, paar=True); blech('Armraute', *q2(.0044), [.0135-c_-np.abs(q.t-.035)*.42], .0042, .0045, 0, 0, ('gold',), hinten=False, fuss=-.001, paar=True)
for i, (tm_, r_) in enumerate(((.105, .0135), (.150, .0110))): g_ = np.hypot(w, (q.t-tm_)*.62)-r_; blech('Armoval%d' % (i+1), *q2(.0044), [.0013-g_, .0013+g_], .0016, .0013, 0, 0, ('altgold',), mitte=g_, hinten=False, fuss=-.001, paar=True)
for i, t_ in enumerate((.075, .175)): qr = huellentafel(HU, (np.pi*.30, np.pi*1.70), (t_-.02, t_+.02), off=.0025, rm=.042); blech('Armschnalle%d' % (i+1), qr.V, qr.N, qr.T, [qr.t-t_+.0075, t_+.0075-qr.t], .0026, .0012, .0016, .0005, ('lederd', 'leder'), hinten=False, fuss=-.002, paar=True)
hp = S[(x > .44) & (tH > .012) & (tH < .075)]; hm_ = hp.mean(0); _, _, vt = np.linalg.svd(hp-hm_, full_matrices=False); hd = kn['LeftHand'][1]-kn['LeftHand'][0]; hd /= np.linalg.norm(hd); hn = min(vt, key=lambda v: abs(v@hd)*0+np.ptp((hp-hm_)@v)); hn = hn*np.sign(hn@e1U); vs_ = (tH < .080) & (x > .44); HD = Huelle(S[vs_ & (tH > -.02)], kn['LeftHand'][0]-hn*.002, hd, hn, (0, 0, 1), .0, .085, .0035, halb=.007, gl=2)
for i, (ta, tb, br_) in enumerate(((.040, .072, .030), (.004, .048, .031))): q = huellentafel(HD, (-1.1, 1.1), (ta-.004, tb+.004), off=.0015+.0030*i, rm=.034, n=33); c_ = np.abs(q.w); blech('Handplatte%d' % (i+1), q.V, q.N, q.T, [q.t-ta, tb-.25*c_-q.t, br_-c_], .0030, .0014, .0032, .0010, ('hell', 'gold'), paar=True)
# ---------- Helm ----------
hz, hy_, hzc = .0915, -.050, 1.662
def helm(ph, v, off=0.):  # v in [0,1]: Kuppel vom Scheitel; danach Wand abwärts in Metern
    ph, v = np.asarray(ph, float), np.asarray(v, float); th = np.clip(v, 0, 1)*np.pi/2; hoch_ = .112+off; zc = np.where(v <= 1, hzc+np.cos(th)*hoch_+.012*np.clip(1-th/.55, 0, 1)**2, hzc-(v-1)); f = np.where(v <= 1, np.sin(th)**.82, 1.); u = np.clip((hzc-zc)/.13, 0, 1); vo = np.cos(ph) > 0; bx = (hz+off)*f*(1-.13*u**1.5*np.where(vo, 1, .3)); bv = (.1075+off)*f*(1-.03*u); bh = (.1085+off)*f*(1-.12*u+.24*np.maximum(u-.50, 0)); by = np.where(vo, bv, bh); wellig = 1.
    return np.stack([np.sin(ph)*bx, hy_-np.cos(ph)*by, zc], -1)
def helmtafel(ph, v, off=0., n=0, m=0): q = Tafel(lambda a, b: helm(a, b, off(a, b) if callable(off) else off), np.linspace(*ph, n or int(abs(ph[1]-ph[0])*24) | 1), v if isinstance(v, np.ndarray) else np.linspace(*v, m or 40)).drehe(np.array([0, hy_, 1.64])); q.z = q.V[:, 2]; q.a = np.abs(q.u); return q
vv = np.r_[np.linspace(0, 1, 40), 1+np.linspace(.004, .150, 36)]
braue = lambda a: np.interp(a, [0, .10, .22, .36, .55, .75, .95, 1.2, 1.7, 3.2], [1.6460, 1.6545, 1.6665, 1.6715, 1.6730, 1.6705, 1.6655, 1.660, 1.656, 1.656])
def weich(f, a): return sum(f(np.abs(a+d_)) for d_ in np.linspace(-.06, .06, 7))/7
wang = lambda z_: np.interp(z_, [1.52, 1.535, 1.560, 1.602, 1.645, 1.70], [.50, .56, .66, .76, 1.02, 1.05]); rand_ = lambda a: np.interp(a, [0, .55, 1.0, 1.5, 1.9, 3.2], [1.524, 1.530, 1.550, 1.563, 1.560, 1.556])
q = helmtafel((-np.pi, np.pi), vv, n=181); oe_ = (q.z-weich(braue, q.a), (q.a-wang(q.z))*.09)
blech('Helm', q.V, q.N, q.T, [oe_, q.z-weich(rand_, q.a)], .0040, .0018, .0046, .0014, ('stahl', 'hell'))
q = helmtafel((-1.62, 1.62), np.r_[np.linspace(.5, 1, 40), 1+np.linspace(.002, .05, 16)], .0042, n=161); b_ = weich(braue, q.a); ob = b_+.019+.030*np.exp(-(q.a/.13)**1.6)+.004*np.cos(q.a*2); blech('Stirnband', q.V, q.N, q.T, [q.z-b_+.0012, ob-q.z, (1.56-q.a)*.09], .0032, .0016, .0036, .0016, ('altgold', 'gold'))
g_ = q.z-(b_+ob)/2; blech('Stirnranke', q.V+q.N*.0030, q.N, q.T, [.0011-g_, .0011+g_, q.a*.09-.012, (1.45-q.a)*.09], .0014, .0011, 0, 0, ('gold',), mitte=g_, hinten=False, fuss=-.0006); blech('Stirnraute', q.V+q.N*.0030, q.N, q.T, [.0085-np.abs(q.V[:, 0])-np.abs(q.z-1.680)*.40], .0042, .004, 0, 0, ('hell',), hinten=False, fuss=-.001)
for n_, br_, fa, ho in (('Helmkamm', .0085, 'hell', .0050),):  # Grat über den Scheitel
    P_, N_, F_ = [], [], []; w_ = np.r_[-np.linspace(.80, .02, 32), np.linspace(.02, 1.16, 46)]; qu = np.linspace(-1, 1, 9)
    for i, s_ in enumerate(w_):
        ph = 0. if s_ < 0 else np.pi; v = abs(s_) if abs(s_) < 1 else 1+(abs(s_)-1)*.12; c0 = helm(ph, v, .0036); b0 = br_*min(1, (1.17-abs(s_))/.35+.25)
        aus = c0-np.array([0, hy_, 1.64]); aus /= np.linalg.norm(aus)
        for u_ in qu: P_.append(c0+np.array([u_*b0, 0, 0])+aus*(ho*(1-abs(u_)**1.3)-(u_*b0)**2/.17-.0006*abs(u_)))
    i = (np.arange(len(w_)-1)[:, None]*9+np.arange(8)).ravel(); P_ = np.array(P_); F_ = np.r_[np.c_[i, i+1, i+10], np.c_[i, i+10, i+9]]
    if (np.cross(P_[F_[:, 1]]-P_[F_[:, 0]], P_[F_[:, 2]]-P_[F_[:, 0]])*(P_[F_].mean(1)-[0, hy_, 1.64])).sum() < 0: F_ = F_[:, ::-1]
    baue(n_, P_, F_, [fa])
for i, ph in enumerate((.62, 2.45)): q = helmtafel((ph-.22, ph+.22), np.linspace(.12, 1., 60), .0040, n=25); g_ = (q.u-ph)*np.sin(np.clip(q.v, 0, 1)*np.pi/2)*.095; blech('Helmrippe%d' % (i+1), q.V, q.N, q.T, [.0024-g_, .0024+g_, .84-q.v if i == 0 else .99-q.v, q.v-.20], .0020, .0020, 0, 0, ('hell',), mitte=g_, hinten=False, fuss=-.001, paar=True)
q = helmtafel((.42, 2*np.pi-.42), 1+np.linspace(.03, .15, 44), .0040, n=175); af = np.minimum(q.u, 2*np.pi-q.u); r_ = weich(rand_, af); blech('Nackenband', q.V, q.N, q.T, [q.z-r_+.0006, r_+.017-q.z, (af-wang(q.z))*.09+.0004], .0030, .0014, .0030, .0010, ('stahl', 'hell'))
P_, F_ = drehkoerper(helm(0., 0., 0.)+np.array([0, 0, .002]), (0, 0, 1), [(.013, -.004), (.013, .002), (.010, .0045), (.0065, .006), (.0062, .009), (.0072, .012), (.0060, .016), (.003, .021), (.0002, .026)], 32); baue('Helmspitze', P_, F_, ['gold'])
ni = Sammler()
for ph in (.70, .92, 1.14, 1.36, 1.7, 2.1, 2.5, 2.9): zn = rand_(ph)+.0085; p_ = helm(ph, 1+hzc-zn, .0072); p2 = helm(ph, 1+hzc-zn, .02)-p_; kugelniete(ni, p_, p2, .0030, .0022)
ni.fertig('Helmnieten', 'gold', True)
# ---------- Flügel: Federn in Lagen ----------
FA = np.array([.0985, -.028, 1.640]); FW = .52; raum = lambda b, u, h: FA+np.stack([(h+.003)*np.cos(FW)+np.sin(FW)*np.maximum(b+.010, -.004)+.034*np.sign(u)*np.abs(np.clip(u/.24, -.3, 1.2))**1.5, b*np.cos(FW)-(h+.003)*np.sin(FW), u], -1)
kante = lambda s_: np.array([np.interp(s_, [0, .2, .4, .6, .8, 1], [.004, -.010, -.008, .010, .040, .078]), np.interp(s_, [0, .2, .4, .6, .8, 1], [-.040, .010, .070, .130, .185, .238])]); fl = Sammler(); gk = Sammler()
def feder(sa, w0, wi, lae, br_, h0, bieg, c0, c1):
    n, m = 26, 9; u = np.linspace(0, 1, n); a = wi+bieg*u; mi_ = np.cumsum(np.c_[np.cos(a), np.sin(a)], 0)*lae/n+w0; q = np.c_[-np.sin(a), np.cos(a)]; form = np.minimum(1, .55+u*2.2)*np.sqrt(np.clip(1-np.clip((u-.62)/.38, 0, 1)**2.2, 0, 1)); v = np.linspace(-1, 1, m); P = []; C = []; UV_ = []
    for seite in (1, -1):
        for i in range(n):
            b = br_*form[i]+.0002; vv_ = v*np.where(v > 0, .8, 1.15); pt = mi_[i]+q[i]*(vv_*b)[:, None]; rip = .0016*np.exp(-(v/.16)**2)*(1-.7*u[i]); wo = (.0022*(1-v**2)+rip)*(.35+.65*form[i])
            P.append(raum(pt[:, 0], pt[:, 1], h0+seite*wo*(1 if seite > 0 else .4)+.010*u[i]*0-.0015*u[i])); f_ = u[i]*.75+.25*np.abs(v); C.append(np.array(c0)*(1-f_)[:, None]+np.array(c1)*f_[:, None]); UV_.append(np.c_[np.full(m, u[i]*lae*26)-np.abs(v)*br_*22, v*.0])
    P, C, UV_ = np.vstack(P), np.vstack(C), np.vstack(UV_); i = (np.arange(n-1)[:, None]*m+np.arange(m-1)).ravel(); F = np.r_[np.c_[i, i+m+1, i+1], np.c_[i, i+m, i+m+1]]
    if np.cross(P[F[60, 1]]-P[F[60, 0]], P[F[60, 2]]-P[F[60, 0]])[0] < 0: F = F[:, ::-1]
    k = n*m; ra = [i*m for i in range(n)]+[(n-1)*m+j for j in range(1, m)]+[i*m+m-1 for i in range(n-2, -1, -1)]+[j for j in range(m-2, 0, -1)]; ra = np.array(ra); rb = np.roll(ra, -1); sa.dazu(P, np.r_[F, F[:, ::-1]+k, np.c_[ra, rb, rb+k], np.c_[ra, rb+k, ra+k]], C, UV_)
SI, SD, GO, GD = (.86, .86, .87), (.62, .62, .64), (.80, .55, .24), (.50, .32, .12)
for i in range(10): s_ = .06+.082*i; feder(fl, kante(s_)+np.array([.004, 0]), np.interp(i, [0, 4, 9], [.22, .72, 1.12]), np.interp(i, [0, 3, 6, 9], [.082, .116, .130, .092]), np.interp(i, [0, 9], [.0112, .0095]), .0010+.0006*(i % 2)+.0004*i, .28, SD, SI)
for i in range(9): s_ = .05+.090*i; feder(fl, kante(s_)+np.array([.002, 0]), np.interp(i, [0, 4, 8], [.45, .90, 1.10]), np.interp(i, [0, 4, 8], [.050, .072, .056]), .0082, .0062+.0004*(i % 2), .22, SD, SI)
for i in range(9): s_ = .02+.085*i; feder(fl, kante(s_)+np.array([.000, 0]), np.interp(i, [0, 4, 9], [.65, 1.0, 1.15]), .031, .0068, .0095, .16, GD, GO)
fl.fertig('Fluegelfedern', 'feder', True, True)
n = 60; ss = np.linspace(-.02, 1.0, n); KM = np.array([kante(np.clip(s_, 0, 1)) for s_ in ss])
for _ in range(12): KM[1:-1] = (KM[:-2]+2*KM[1:-1]+KM[2:])/4
tg = np.gradient(KM, axis=0); tg /= np.linalg.norm(tg, axis=1, keepdims=True); qn = np.c_[-tg[:, 1], tg[:, 0]]; rr = np.interp(ss, [-.02, .04, .3, .8, 1.], [.004, .0085, .0080, .0050, .0008]); kk = 14; wq = np.arange(kk)*2*np.pi/kk; P_ = np.vstack([raum(KM[i, 0]+qn[i, 0]*np.cos(wq)*rr[i], KM[i, 1]+qn[i, 1]*np.cos(wq)*rr[i], .0045+np.sin(wq)*rr[i]*.95) for i in range(n)]); i = (np.arange(n-1)[:, None]*kk+np.arange(kk)).ravel(); j = (np.arange(n-1)[:, None]*kk+(np.arange(kk)+1) % kk).ravel(); F_ = np.r_[np.c_[i, j, j+kk], np.c_[i, j+kk, i+kk], [[0, q_+1, q_] for q_ in range(1, kk-1)], [[(n-1)*kk, (n-1)*kk+q_, (n-1)*kk+q_+1] for q_ in range(1, kk-1)]]
cm = P_.reshape(n, kk, 3).mean(1)[F_[:, 0]//kk]; 
if (np.cross(P_[F_[:, 1]]-P_[F_[:, 0]], P_[F_[:, 2]]-P_[F_[:, 0]])*(P_[F_].mean(1)-cm)).sum() < 0: F_ = F_[:, ::-1]
baue('Fluegelkante', P_, F_, ['gold'], paar=True)
P_, F_ = drehkoerper((.0935, -.026, 1.632), (1, -.10, .02), [(.0235, -.010), (.0235, .0040), (.0215, .0062), (.0185, .0062), (.0170, .0046), (.0130, .0052), (.0095, .0085), (.0050, .0105), (.0002, .0112)], 48, lambda r, w: .0010*np.cos(8*w)*np.exp(-((r-.0150)/.003)**2)); baue('Fluegelscheibe', P_, F_, ['gold'], paar=True)
# ---------- Haare: Zöpfe und Nackenhaar ----------
za = Sammler(); hf = np.array([.125, .058, .027]); bpy.context.view_layer.update(); hv, hp_ = [], []; nn_ = 0
for n_ in ('Brustpanzer', 'Brustzier', 'Halsberge', 'Kettenkragen', 'Schulterriemen_', 'Schulterscheiben_L'):
    o_ = bpy.data.objects.get(n_) or bpy.data.objects.get(n_.strip('_'))
    if o_: hv += [tuple(v.co) for v in o_.data.vertices]; hp_ += [tuple(i+nn_ for i in p.vertices) for p in o_.data.polygons]; nn_ = len(hv)
HV_ = BVHTree.FromPolygons(hv, hp_)
def bahn(pts, n, ab):
    pts = np.array(pts, float); s_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]; P = np.stack([np.interp(np.linspace(0, s_[-1], n), s_, pts[:, k]) for k in range(3)], 1)
    for r in range(30):
        P[1:-1] = (P[:-2]+2*P[1:-1]+P[2:])/4
        for i in range(n):
            lo, no, ix, d = HV_.find_nearest(Vector(P[i]))
            if lo is not None and d < .05:
                h_ = (Vector(P[i])-lo).dot(no)
                if h_ < ab: P[i] += np.array(no)*(ab-h_)*.8
    return P
B_ = bahn([(.060, -.060, 1.572), (.063, -.074, 1.545), (.066, -.088, 1.500), (.067, -.108, 1.455), (.066, -.128, 1.415), (.064, -.150, 1.378), (.062, -.165, 1.345)], 90, .0125); L_ = np.linalg.norm(np.diff(B_, axis=0), axis=1).sum(); ta = np.gradient(B_, axis=0); ta /= np.linalg.norm(ta, axis=1, keepdims=True); qv = np.cross(ta, [0, -1, 0.]); qv /= np.linalg.norm(qv, axis=1, keepdims=True); nv = np.cross(qv, ta); nv *= np.sign(-nv[:, 1:2]+1e-9)
for st in range(3):
    ph = np.linspace(0, L_/.050*2*np.pi, 90)+st*2*np.pi/3; dk_ = np.interp(np.linspace(0, 1, 90), [0, .15, .75, 1], [.85, 1, .85, .62]); C_ = B_+qv*(np.sin(ph)*.0088*dk_)[:, None]+nv*(np.sin(2*ph)*.0042*dk_)[:, None]
    for e_ in range(11):  # Haarbündel je Strang
        w_ = e_*2.4; r_ = .0056*np.sqrt((e_+.5)/11); of_ = qv*(np.cos(w_)*r_*dk_)[:, None]*1.15+nv*(np.sin(w_)*r_*dk_)[:, None]; pts = C_+of_; nn2 = nv[45]; kk = 6; r1 = .00225*dk_; t2 = np.gradient(pts, axis=0); t2 /= np.linalg.norm(t2, axis=1, keepdims=True); q2_ = np.cross(t2, nv); q2_ /= np.linalg.norm(q2_, axis=1, keepdims=True); m2 = np.cross(q2_, t2); w2 = np.arange(kk)*2*np.pi/kk; P = (pts[:, None]+(q2_[:, None]*np.cos(w2)[None, :, None]+m2[:, None]*np.sin(w2)[None, :, None])*r1[:, None, None]).reshape(-1, 3); i = (np.arange(89)[:, None]*kk+np.arange(kk)).ravel(); j = (np.arange(89)[:, None]*kk+(np.arange(kk)+1) % kk).ravel(); za.dazu(P, np.r_[np.c_[i, j, j+kk], np.c_[i, j+kk, i+kk]], np.tile(hf*rng.uniform(.65, 1.45), (len(P), 1)))
for e_ in range(60):  # Quaste
    w_, r_ = rng.uniform(0, 6.28), .0065*np.sqrt(rng.random()); a0 = B_[-3]+qv[-1]*np.cos(w_)*r_+nv[-1]*np.sin(w_)*r_*.7; di = ta[-1]+(qv[-1]*np.cos(w_)+nv[-1]*np.sin(w_)*.5)*.12; l_ = rng.uniform(.026, .040); haar(za, [a0+di*l_*s_+nv[-1]*.003*np.sin(s_*3) for s_ in np.linspace(0, 1, 8)], qv[-1], .0011, hf*rng.uniform(.7, 1.4), 6)
za.fertig('Zoepfe', 'haar', True, True); P_, F_ = drehkoerper(B_[-1]-ta[-1]*.008, ta[-1], [(.0085, 0), (.0102, .0008), (.0102, .0028), (.0092, .0036), (.0092, .0084), (.0102, .0092), (.0102, .0112), (.0085, .0120)], 32); baue('Zopfringe', P_, F_, ['gold'], paar=True)
na = Sammler(); KB = BVHTree.FromPolygons(S.tolist(), T[(z[T] > 1.44).all(1)].tolist())
for i in range(260):
    ph = rng.uniform(1.75, 4.53); p = np.array([np.sin(ph)*.060, -.018-np.cos(ph)*.042, 1.605+rng.uniform(-.01, .01)]); pts = []
    for s_ in np.linspace(0, 1, 12): c_ = p+np.array([-np.sin(ph)*.012*s_, .004*s_, -(.095+.0*i)*s_]); lo, no, ix, d = KB.find_nearest(Vector(c_)); pts.append(np.array(lo)+np.array(no)*(.0022+.0035*rng.random()*0+.0012*(i % 4)))
    haar(na, pts, np.array(no), .0019, hf*rng.uniform(.6, 1.3), 5)
na.fertig('Nackenhaar', 'haar', False, True)
# ---------- Licht, Bilder, Speichern ----------
ORDNER = '/Users/konsti/Claude-Projekte/BuildRoyale-Blender/' if MAC else '/tmp/valkyra/'
def licht():  # Verlauf und weiche Flächen, damit das Metall etwas zum Spiegeln hat
    s = bpy.context.scene; s.world = bpy.data.worlds.new('Studio'); s.world.use_nodes = True; n = s.world.node_tree.nodes; l = s.world.node_tree.links; g = n.new('ShaderNodeTexCoord'); sx = n.new('ShaderNodeSeparateXYZ'); l.new(g.outputs['Generated'], sx.inputs[0]); r = n.new('ShaderNodeValToRGB'); m = n.new('ShaderNodeMapRange'); m.inputs[1].default_value = -1; l.new(sx.outputs[2], m.inputs[0]); l.new(m.outputs[0], r.inputs[0]); el = r.color_ramp.elements; el[0].color = (.012, .014, .02, 1); el[1].color = (.55, .62, .75, 1); el.new(.46).color = (.05, .055, .07, 1); el.new(.62).color = (.12, .14, .18, 1); mi = n.new('ShaderNodeMixRGB'); lp = n.new('ShaderNodeLightPath'); l.new(lp.outputs['Is Camera Ray'], mi.inputs[0]); l.new(r.outputs[0], mi.inputs[1]); mi.inputs[2].default_value = (.030, .036, .052, 1); l.new(mi.outputs[0], n['Background'].inputs[0])
    for na, p, e, gr, f in (('Haupt', (-1.9, -3.0, 2.9), 170, 1.3, (1, .97, .93)), ('Kante', (2.3, 2.4, 2.6), 190, 1.1, (.85, .92, 1)), ('Fuell', (2.9, -2.4, 1.4), 75, 1.8, (.9, .95, 1)), ('Kante2', (-2.6, 2.2, 1.8), 130, 1.1, (.9, .95, 1)), ('Unten', (.3, -2.6, .25), 18, 1.4, (1, .95, .9))):
        q = bpy.data.lights.new(na, 'AREA'); q.energy = e; q.size = gr; q.color = f; o = bpy.data.objects.new(na, q); s.collection.objects.link(o); o.location = p; o.rotation_euler = (Vector((0, 0, 1.05))-Vector(p)).to_track_quat('-Z', 'Y').to_euler()
def ausgabe(name):
    licht(); d = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH' and not o.hide_render); print('Dreiecke', d); bpy.ops.wm.save_as_mainfile(filepath=ORDNER+name+'.blend', compress=True); B = os.environ.get('BILDER', 'v s h k').split(); gr = tuple(int(q) for q in os.environ.get('GR', '760x1300').split('x')); sp = int(os.environ.get('SP', 16))
    AN = dict(v=((0, -5, 1.15), (0, -.03, .92), 85, gr), s=((-3.4, -3.7, 1.25), (0, -.03, .92), 85, gr), h=((0, 5, 1.2), (0, -.03, .92), 85, gr), k=((-.55, -1.7, 1.66), (0, -.05, 1.52), 80, (gr[1]*10//13,)*2), g=((-.12, -1.2, 1.66), (0, -.08, 1.63), 120, (700, 700)), m=((-.7, -1.9, 1.15), (0, -.03, 1.02), 75, (800, 800)), b=((-.6, -1.9, .5), (0, -.03, .35), 75, (800, 800)), r=((.8, 1.8, 1.35), (0, -.03, 1.25), 70, (800, 800)), a=((1.5, -1.3, 1.3), (.33, -.08, 1.22), 90, (800, 800)))
    for b in B: o_, zi, br_, g_ = AN[b]; bild(f'{ORDNER}{b}.jpg', o_, zi, br_, g_, sp)
if __name__ == '__main__' or MAC: ausgabe('valkyra')
