"""Werkzeug für harte Modelle (Flugzeug, Hubschrauber): Flächen mit Abwicklung in Metern sammeln, packen, Texturen je Bildpunkt
aus Ort und Normale malen (Blechstöße, Nieten, Tarnmuster), Himmelsverdeckung mit Blender (Cycles) backen, teile/<name>.dat schreiben.
Achsen wie im Spiel: Front -z, oben y. Spiegelbar: die rechte Hälfte (x>=0) bekommt Textur, die linke benutzt sie mit."""
import numpy as np, struct, zlib, os, cv2
ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'teile')
def nrm(a): return a/np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)
import fcntl, functools
def schwer(f):  # nur die Blender-Läufe brauchen die Maschine für sich
    @functools.wraps(f)
    def g(*a, **k):
        with open('/tmp/schwer.lock', 'a') as q: fcntl.flock(q, fcntl.LOCK_EX); return f(*a, **k)
    return g
class Teil:
    """Ein Bogen: Gitter oder freie Dreiecke mit UV in Metern (v nach oben)"""
    def __init__(s, V, T, U, stoff, dichte=1.0, spiegel=True, knick=35, name='', gruppe='', wie=None): s.gruppe = gruppe; s.wie = wie; s.V = np.asarray(V, float); s.T = np.asarray(T, int); s.U = np.asarray(U, float); s.stoff = stoff; s.dichte = dichte; s.spiegel = spiegel; s.knick = knick; s.name = name
def gitter(P, stoff, zu=False, um=False, uv=None, weg=None, **k):
    """P[i, j, 3]: Punktgitter -> Flächen. zu: j geschlossen, um: Wicklung umdrehen, weg(i, j): Feld auslassen"""
    P = np.asarray(P, float)
    if zu: P = np.concatenate([P, P[:, :1]], 1)
    n, m = P.shape[:2]
    if uv is None:
        du = np.linalg.norm(np.diff(P, axis=1), axis=2); u = np.concatenate([np.zeros((n, 1)), np.cumsum(du, 1)], 1); u -= u[:, -1:]*.5; dv = np.linalg.norm(np.diff(P, axis=0), axis=2).mean(1); v = np.concatenate([[0], np.cumsum(dv)]); uv = np.stack([u, np.repeat(v[:, None], m, 1)], 2)
    T = []
    for i in range(n-1):
        for j in range(m-1):
            if weg is not None and weg(i, j): continue
            a, b, c, d = i*m+j, i*m+j+1, (i+1)*m+j, (i+1)*m+j+1
            for t in ((a, b, d), (a, d, c)):
                p = P.reshape(-1, 3)[list(t)]
                if np.linalg.norm(np.cross(p[1]-p[0], p[2]-p[0])) > 1e-9: T.append(t[::-1] if um else t)
    return Teil(P.reshape(-1, 3), T, uv.reshape(-1, 2), stoff, **k)
def kasten(c, g, stoff, R=np.eye(3), fase=.0, **k):
    """Quader mit gebrochenen Kanten (fase in Metern): je Seite ein Bogen"""
    c = np.asarray(c, float); h = np.asarray(g, float)/2; T = []; f = min(fase, h.min()*.6)
    for a in range(3):
        for s in (1, -1):
            b, d = (a+1) % 3, (a+2) % 3; n = np.zeros(3); n[a] = s; X = np.zeros(3); X[b] = 1; Y = np.zeros(3); Y[d] = 1
            if f > 0: ks = [(-h[b], f), (-h[b]+f, 0), (h[b]-f, 0), (h[b], f)]; ls = [(-h[d], f), (-h[d]+f, 0), (h[d]-f, 0), (h[d], f)]
            else: ks = [(-h[b], 0), (h[b], 0)]; ls = [(-h[d], 0), (h[d], 0)]
            P = np.array([[n*(h[a]-max(q, r)*(1 if f else 0))+X*x*(1 if not (f and r) else 1)+Y*y for x, q in ks] for y, r in ls])
            if f:  # Rand auf halbe Fase: Nachbarseiten treffen sich
                for i, (y, r) in enumerate(ls):
                    for j, (x, q) in enumerate(ks): P[i, j] = n*(h[a]-(f*.5 if (q or r) else 0))+X*(np.sign(x)*(h[b]-(f*.5 if q else f)))+Y*(np.sign(y)*(h[d]-(f*.5 if r else f)))
            T.append(gitter((P@R.T)+c, stoff, um=s < 0, knick=50, **k))
    return T
def rohr(a, b, r1, r2, stoff, n=10, deckel=(0, 1), **k):
    a, b = np.asarray(a, float), np.asarray(b, float); z = nrm(b-a); x = nrm(np.cross(z, [0, 1, 0]) if abs(z[1]) < .95 else np.array([1., 0, 0])); y = np.cross(z, x); w = np.linspace(0, 2*np.pi, n+1); K = np.cos(w)[:, None]*x+np.sin(w)[:, None]*y; T = [gitter(np.stack([a+K*r1, b+K*r2]), stoff, um=False, **k)]
    for q, (o, r, um) in enumerate(((a, r1, True), (b, r2, False))):
        if q in deckel and r > .003: T.append(scheibe(o, x, y, r, stoff, n, um, **k))
    return T
def scheibe(o, x, y, r, stoff, n=12, um=False, **k):
    o, x, y = (np.asarray(q, float) for q in (o, x, y)); w = np.arange(n)/n*2*np.pi; V = [o]+[o+x*np.cos(q)*r+y*np.sin(q)*r for q in w]; U = [[0, 0]]+[[np.cos(q)*r, np.sin(q)*r] for q in w]; T = [(0, 1+i, 1+(i+1) % n) for i in range(n)]
    return Teil(V, [t[::-1] for t in T] if um else T, U, stoff, **k)
def dreh(prof, o, achse, stoff, n=16, **k):
    """Drehkörper: prof = [(Weg entlang der Achse, Radius)], Außenseite nach außen"""
    o = np.asarray(o, float); z = nrm(np.asarray(achse, float)); x = nrm(np.cross(z, [0, 1, 0]) if abs(z[1]) < .95 else np.array([1., 0, 0])); y = np.cross(z, x); w = np.linspace(0, 2*np.pi, n+1); K = np.cos(w)[:, None]*x+np.sin(w)[:, None]*y; P = np.array([o+z*h+K*r for h, r in prof]); return gitter(P, stoff, um=False, **k)
def rot(achse, w): a = nrm(np.asarray(achse, float)); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3)+np.sin(w)*K+(1-np.cos(w))*K@K
def zeige(t, p, hin=True):
    """Bogen so drehen, dass seine Vorderseite zum Punkt p zeigt (hin) oder von ihm weg"""
    a = t.V[t.T]; n = np.cross(a[:, 1]-a[:, 0], a[:, 2]-a[:, 0]); d = (n*(np.asarray(p, float)-a.mean(1))).sum(); 
    if (d < 0) == hin: t.T = t.T[:, ::-1]
    return t
def deckel(P, stoff, p, hin=True, **k):
    """Fläche über einem Rand aus Punkten (Fächer um den Schwerpunkt)"""
    P = np.asarray(P, float); V = np.concatenate([P, P.mean(0)[None]]); n = len(P); X = nrm(P[len(P)//3]-P[0]); N = nrm(np.cross(X, P[2*len(P)//3]-P[0])); Y = np.cross(N, X); return zeige(Teil(V, [(n, i, i+1) for i in range(n-1)], np.stack([V@X, V@Y], 1), stoff, **k), p, hin)
def flach(L):
    o = []
    for t in L: o += flach(t) if isinstance(t, (list, tuple)) else [t]
    return o
# ---------- Netz: Normalen mit Knickwinkel, Packen
def normalen(V, T, knick):
    f = np.cross(V[T[:, 1]]-V[T[:, 0]], V[T[:, 2]]-V[T[:, 0]]); fn = nrm(f); key = np.round(V*2000).astype(np.int64); _, w = np.unique(key, axis=0, return_inverse=True); w = w.reshape(-1); N = np.zeros((len(T), 3, 3)); wo = [[] for _ in range(w.max()+1)]
    for i, t in enumerate(T):
        for q in t: wo[w[q]].append(i)
    c = np.cos(np.radians(knick))
    for i, t in enumerate(T):
        for q in range(3): li = np.array(wo[w[t[q]]]); m = fn[li]@fn[i] > c[i]; N[i, q] = f[li[m]].sum(0)
    return nrm(N)
def packen(teile, B, rand=4):
    """Regalpacken der Bögen auf B Bildpunkte; findet die größte passende Dichte (Bildpunkte je Meter)"""
    alle = teile; teile = [t for t in alle if t.wie is None]; ma = []
    for t in teile: a, b = t.U.min(0), t.U.max(0); ma.append(((b-a)*t.dichte, a))
    def versuch(D):
        q = [(int(np.ceil(m[1]*D))+2*rand, int(np.ceil(m[0]*D))+2*rand, i) for i, (m, _) in enumerate(ma)]; pl = {}; dr = {}
        q = [((h, w, i) if w >= h else (w, h, i)) + (w < h,) for h, w, i in q]; q.sort(reverse=True); sk = [(0, 0, B)]  # Horizontlinie: (x, y, Breite)
        for h, w, i, d in q:
            if w > B: return None
            best = None
            for k in range(len(sk)):
                x = sk[k][0]
                if x+w > B: break
                y = 0; m = k; r = w
                while r > 0: y = max(y, sk[m][1]); r -= sk[m][2]; m += 1
                if y+h <= B and (best is None or (y+h, x) < best[:2]): best = (y+h, x, y)
            if best is None: return None
            _, x, y = best; pl[i] = (x, y); dr[i] = d; neu = []
            for sx, sy, sw in sk:
                if sx+sw <= x or sx >= x+w: neu.append((sx, sy, sw)); continue
                if sx < x: neu.append((sx, sy, x-sx))
                if sx+sw > x+w: neu.append((x+w, sy, sx+sw-x-w))
            neu.append((x, y+h, w)); neu.sort(); sk = []
            for n in neu:
                if sk and sk[-1][1] == n[1]: sk[-1] = (sk[-1][0], n[1], sk[-1][2]+n[2])
                else: sk.append(n)
        return pl, dr
    lo, hi = 1., 4000.
    for _ in range(40):
        D = (lo+hi)/2
        if versuch(D): lo = D
        else: hi = D
    pl, dr = versuch(lo); UV = []
    for i, t in enumerate(teile):
        u = (t.U-ma[i][1])*t.dichte*lo
        if dr[i]: u = np.stack([u[:, 1], ma[i][0][0]*lo-u[:, 0]], 1)
        UV.append((u+rand+np.array(pl[i]))/B)
    da = {id(t): u for t, u in zip(teile, UV)}; return [da[id(t.wie or t)] for t in alle], lo
def raster(uv, T, att, G):
    """Eigenschaften je Bildpunkt (att[Dreieck, Ecke, k]); uv v nach oben, Bild oben = v 1. Ränder werden gefüllt"""
    k = att.shape[2]; A = np.zeros((G, G, k), 'f4'); M = np.zeros((G, G), bool); P = np.stack([uv[..., 0]*G, (1-uv[..., 1])*G], -1)
    for i in range(len(T)):
        p = P[T[i]]; x0, y0 = np.maximum(np.floor(p.min(0)-1).astype(int), 0); x1, y1 = np.minimum(np.ceil(p.max(0)+1).astype(int), G); X, Y = np.meshgrid(np.arange(x0, x1)+.5, np.arange(y0, y1)+.5); e = (p[1, 0]-p[0, 0])*(p[2, 1]-p[0, 1])-(p[2, 0]-p[0, 0])*(p[1, 1]-p[0, 1])
        if abs(e) < 1e-9: continue
        b = ((X-p[0, 0])*(p[2, 1]-p[0, 1])-(p[2, 0]-p[0, 0])*(Y-p[0, 1]))/e; c = ((p[1, 0]-p[0, 0])*(Y-p[0, 1])-(X-p[0, 0])*(p[1, 1]-p[0, 1]))/e; a = 1-b-c; m = (a > -1e-4) & (b > -1e-4) & (c > -1e-4)
        if m.any(): A[y0:y1, x0:x1][m] = (a[m][:, None]*att[i, 0]+b[m][:, None]*att[i, 1]+c[m][:, None]*att[i, 2]); M[y0:y1, x0:x1] |= m
    return A, M
def fuellen(I, M, n=8):
    """Bogenränder nach außen ziehen, damit Mipmaps nicht ausbluten"""
    I = I.copy(); M = M.copy(); K = np.ones((3, 3), 'f4')
    for _ in range(n):
        s = cv2.filter2D(np.where(M[..., None] if I.ndim == 3 else M, I, 0).astype('f4'), -1, K, borderType=0); z = cv2.filter2D(M.astype('f4'), -1, K, borderType=0); neu = (~M) & (z > .5); d = s[neu]/(z[neu][:, None] if I.ndim == 3 else z[neu]); I[neu] = d; M |= neu
    I[~M] = I[M].mean(0) if M.any() else 0; return I
def tangenten(v, uv, t, n):
    e1, e2 = v[t[:, 1]]-v[t[:, 0]], v[t[:, 2]]-v[t[:, 0]]; d1, d2 = uv[t[:, 1]]-uv[t[:, 0]], uv[t[:, 2]]-uv[t[:, 0]]; r = d1[:, 0]*d2[:, 1]-d2[:, 0]*d1[:, 1]; r = np.where(np.abs(r) < 1e-14, 1e-14, r); T = (e1*d2[:, 1:]-e2*d1[:, 1:])/r[:, None]; B = (e2*d1[:, :1]-e1*d2[:, :1])/r[:, None]; a = np.zeros_like(v); b = np.zeros_like(v)
    for k in range(3): np.add.at(a, t[:, k], nrm(T)); np.add.at(b, t[:, k], nrm(B))
    a = nrm(a-n*(a*n).sum(1, keepdims=True)); return np.concatenate([a, np.where((np.cross(n, a)*b).sum(1) < 0, -1., 1.)[:, None]], 1)
class Bild:
    """Alles zusammen: Teile packen, rastern, malen lassen, schreiben"""
    def __init__(s, teile, G):
        s.G = G; s.teile = teile; UV, s.D = packen(teile, G); V, T, U, S, K, SP = [], [], [], [], [], []; o = 0; s.gr = np.concatenate([np.full(len(t.T), t.gruppe, dtype=object) for t in teile]); s.erst = np.concatenate([np.full(len(t.T), t.wie is None) for t in teile])
        for t, u in zip(teile, UV): V.append(t.V); U.append(u); T.append(t.T+o); S.append(np.full(len(t.T), t.stoff)); K.append(np.full(len(t.T), t.knick)); SP.append(np.full(len(t.T), t.spiegel)); o += len(t.V)
        s.V = np.concatenate(V); s.U = np.concatenate(U); s.T = np.concatenate(T); s.S = np.concatenate(S); s.SP = np.concatenate(SP); s.N = normalen(s.V, s.T, np.concatenate(K)); D = s.D; dt = np.concatenate([np.full(len(t.T), t.dichte) for t in teile]); met = np.concatenate([t.U for t in teile])
        att = np.concatenate([s.V[s.T], s.N, np.repeat(s.S[:, None, None], 3, 1).astype(float), np.repeat(dt[:, None, None], 3, 1), met[s.T]], 2); A, s.M = raster(s.U, s.T[s.erst], att[s.erst], G); s.P = A[..., :3]; s.NO = nrm(A[..., 3:6]); s.stoff = np.round(A[..., 6]).astype(int); s.stoff[~s.M] = -1; s.mm = 1/(D*np.maximum(A[..., 7], .01)); s.met = A[..., 8:10]; print('Dreiecke', len(s.T), 'Dichte', round(D, 1), 'px/m, belegt', round(s.M.mean(), 2), flush=True)
    def relief(s, h, kraft=1.0):
        """Höhenbild in Metern -> Normalenbild (x rechts, y oben)"""
        h = fuellen(h.astype('f4'), s.M, 3); gx = (np.roll(h, -1, 1)-np.roll(h, 1, 1))/(2*s.mm); gy = (np.roll(h, 1, 0)-np.roll(h, -1, 0))/(2*s.mm); n = nrm(np.stack([-gx*kraft, -gy*kraft, np.ones_like(gx)], 2)); n[~s.M] = (0, 0, 1); return n
    @schwer
    def ao(s, dist=3.0, proben=48, g=512, boden=None):
        """Himmelsverdeckung mit Cycles; das gespiegelte Gegenstück steht als Verdecker daneben"""
        import bpy; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = proben; sc.cycles.use_denoising = False; sc.render.threads_mode = 'FIXED'; sc.render.threads = 2
        def netz(n, V, T): m = bpy.data.meshes.new(n); m.from_pydata(V.tolist(), [], T.tolist()); o = bpy.data.objects.new(n, m); sc.collection.objects.link(o); return o
        V = s.V.copy()
        for i, g_ in enumerate(sorted(set(s.gr))):  # Gruppen (Rampe, Propeller) einzeln, damit sie sich nicht verdecken
            if g_: V[np.unique(s.T[s.gr == g_])] += [0, 0, 80*(i+1)]
        E = s.T[s.erst]; o = netz('a', V, E); u = o.data.uv_layers.new(); u.data.foreach_set('uv', s.U[E].reshape(-1).astype('f4')); sp = s.T[s.SP]
        if len(sp): netz('b', V*[-1, 1, 1], sp[:, ::-1])
        if (~s.erst).any(): netz('d', V, s.T[~s.erst])
        if boden is not None: netz('c', np.array([[-60, boden, -60], [60, boden, -60], [60, boden, 60], [-60, boden, 60]]), np.array([[0, 2, 1], [0, 3, 2]]))
        w = bpy.data.worlds.new('w'); sc.world = w; w.light_settings.distance = dist; ma = bpy.data.materials.new('m'); ma.use_nodes = True; im = bpy.data.images.new('ao', g, g, float_buffer=True); im.colorspace_settings.name = 'Non-Color'; tn = ma.node_tree.nodes.new('ShaderNodeTexImage'); tn.image = im; ma.node_tree.nodes.active = tn; o.data.materials.append(ma)
        bpy.context.view_layer.objects.active = o; o.select_set(True); sc.render.bake.margin = 4; bpy.ops.object.bake(type='AO'); a = np.zeros(g*g*4, 'f4'); im.pixels.foreach_get(a); a = a.reshape(g, g, 4)[::-1, :, 0]; a = cv2.GaussianBlur(a, (0, 0), .7); return np.clip(cv2.resize(a, (s.G, s.G), interpolation=cv2.INTER_LINEAR), 0, 1)
    def schreib(s, name, farbe, norm, rau, met, ao, gn=None, gm=None, q=88):
        """farbe in sRGB 0..1; n: Relief rg, Rauheit b; m: Metall r, Verdeckung g"""
        gn = gn or s.G; gm = gm or s.G//4; F = fuellen(farbe.astype('f4'), s.M, 10); N = np.concatenate([norm[..., :2]*.5+.5, rau[..., None]], 2).astype('f4'); N = fuellen(N, s.M, 10); X = fuellen(np.stack([met, ao, np.zeros_like(ao)], 2).astype('f4'), s.M, 10); kl = lambda I, g: cv2.resize(I, (g, g), interpolation=cv2.INTER_AREA) if g != s.G else I
        w = lambda e, I, *o: cv2.imwrite(f'{ZIEL}/{name}_{e}', np.round(np.clip(I[..., ::-1], 0, 1)*255).astype('u1'), list(o)); w('c.jpg', F, cv2.IMWRITE_JPEG_QUALITY, q); w('n.jpg', kl(N, gn), cv2.IMWRITE_JPEG_QUALITY, q+3, cv2.IMWRITE_JPEG_SAMPLING_FACTOR, cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444); w('m.png', kl(X, gm)); [s.netz(name+g_, g_) for g_ in sorted(set(s.gr))]
    def netz(s, name, g_=''):
        w = s.gr == g_; c = np.concatenate([s.V[s.T[w]], s.N[w], s.U[s.T[w]]], 2).reshape(-1, 8); sp = np.repeat(s.SP[w], 3); li = c[sp].copy().reshape(-1, 3, 8)[:, ::-1].reshape(-1, 8); li[:, 0] *= -1; li[:, 3] *= -1; hd = np.concatenate([np.zeros(len(c)), np.ones(len(li))]); c = np.concatenate([c, li]); key = np.round(np.concatenate([c*np.array([4096]*3+[64]*3+[8192]*2), hd[:, None]], 1)).astype(np.int64); _, erst, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); v = c[erst]; t = inv.reshape(-1, 3); g = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2]); t = t[g]
        # Reihenfolge für den Eckenpuffer beruhigen
        o = np.full(len(v), -1); f = t.reshape(-1); _, e = np.unique(f, return_index=True); r = f[np.sort(e)]; o[r] = np.arange(len(r)); v = v[r]; t = o[t]
        p, n, uv = v[:, :3], nrm(v[:, 3:6]), v[:, 6:8].copy(); tg = tangenten(p, uv, t, n); uv[:, 1] = 1-uv[:, 1]; r = lambda q, k: (np.round(q*k)/k).astype('<f4').tobytes(); b = struct.pack('<iii', len(p), len(t)*3, 0)+r(p, 4096)+r(n, 64)+r(tg, 64)+r(uv, 8192)+t[:, [0, 2, 1]].astype('<i4').tobytes(); open(f'{ZIEL}/{name}.dat', 'wb').write(struct.pack('<i', len(b))+zlib.compress(b, 9)); print(name, len(p), 'Ecken', len(t), 'Dreiecke', len(zlib.compress(b, 9))//1024, 'KB', 'Größe', np.round(p.min(0), 2), np.round(p.max(0), 2), flush=True)
# ---------- Malhilfen (Abstände in Metern)
def linie(d, b, w): return np.clip(1-(np.abs(d)-b*.5)/np.maximum(w, 1e-5), 0, 1)  # 1 auf der Linie, weicher Rand von einem Bildpunkt
def kachel(x, t): return (x+t*.5) % t-t*.5  # Abstand zur nächsten Rasterlinie
def rausch(P, f, saat=0, okt=3):
    """glattes 3D-Rauschen 0..1 (Wertrauschen, nur aus numpy)"""
    r = np.random.default_rng(saat); L = r.random((32, 32, 32)).astype('f4'); s = 0; g = 0; a = 1.
    for o in range(okt):
        q = P*f*2**o+saat*7.3+o*11.1; i = np.floor(q).astype(int); w = q-i; w = w*w*(3-2*w); i &= 31; j = (i+1) & 31; z = 0
        for x in (0, 1):
            for y in (0, 1):
                for k in (0, 1): z = z+L[(j if x else i)[..., 0], (j if y else i)[..., 1], (j if k else i)[..., 2]]*np.where(x, w[..., 0], 1-w[..., 0])*np.where(y, w[..., 1], 1-w[..., 1])*np.where(k, w[..., 2], 1-w[..., 2])
        s = s+z*a; g += a; a *= .5
    return s/g
def runde_box(x, y, cx, cy, hx, hy, r): q = np.maximum(np.stack([np.abs(x-cx)-hx+r, np.abs(y-cy)-hy+r]), -9); return np.minimum(np.maximum(q[0], q[1]), 0)+np.hypot(np.maximum(q[0], 0), np.maximum(q[1], 0))-r
def mix(a, b, t): t = np.asarray(t); return a*(1-t[..., None])+np.asarray(b)*t[..., None] if np.ndim(a) == t.ndim+1 or np.ndim(b) == 1 else a*(1-t)+b*t
def kopie(L, f=lambda V: V, **k):
    """dieselben Bögen an anderer Stelle, gleiche Texturfläche"""
    o = []
    for t in flach(L): n = Teil(f(t.V), t.T, t.U, t.stoff, t.dichte, k.get('spiegel', t.spiegel), t.knick, t.name, k.get('gruppe', t.gruppe), t.wie or t); o.append(n)
    return o
@schwer
def schau(name, ziel, blicke, G=900, extra=()):
    """schnelles Vorschaubild mit Cycles aus der fertigen .dat samt Texturen; blicke = [(Ort, Ziel, Brennweite)]"""
    import bpy, mathutils; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = False; sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; um = lambda V: np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1)
    ma = bpy.data.materials.new('m'); ma.use_nodes = True; nt = ma.node_tree; p = nt.nodes['Principled BSDF']; T = {}
    for e in ('c.jpg', 'n.jpg', 'm.png'): T[e] = nt.nodes.new('ShaderNodeTexImage'); T[e].image = bpy.data.images.load(f'{ZIEL}/{name}_{e}'); T[e].image.colorspace_settings.name = 'sRGB' if e == 'c.jpg' else 'Non-Color'
    nt.links.new(T['c.jpg'].outputs[0], p.inputs['Base Color']); sx = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(T['n.jpg'].outputs[0], sx.inputs[0]); nt.links.new(sx.outputs[2], p.inputs['Roughness']); cb = nt.nodes.new('ShaderNodeCombineColor'); nt.links.new(sx.outputs[0], cb.inputs[0]); nt.links.new(sx.outputs[1], cb.inputs[1]); cb.inputs[2].default_value = 1; nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(cb.outputs[0], nm.inputs['Color']); nt.links.new(nm.outputs[0], p.inputs['Normal']); sm = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(T['m.png'].outputs[0], sm.inputs[0]); nt.links.new(sm.outputs[0], p.inputs['Metallic'])
    ge = nt.nodes.new('ShaderNodeNewGeometry'); em = nt.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value = (1, 0, .6, 1); mi = nt.nodes.new('ShaderNodeMixShader'); nt.links.new(ge.outputs['Backfacing'], mi.inputs[0]); nt.links.new(p.outputs[0], mi.inputs[1]); nt.links.new(em.outputs[0], mi.inputs[2]); nt.links.new(mi.outputs[0], next(q for q in nt.nodes if q.type == 'OUTPUT_MATERIAL').inputs[0])
    for g_, mats in [('', [np.eye(4)])]+list(extra):
        b = open(f'{ZIEL}/{name}{g_}.dat', 'rb').read(); d = zlib.decompress(b[4:]); nv, ni, _ = struct.unpack('<iii', d[:12]); a = np.frombuffer(d, '<f4', nv*12, 12); v = a[:nv*3].reshape(-1, 3); n = a[nv*3:nv*6].reshape(-1, 3); uv = a[nv*10:nv*12].reshape(-1, 2); t = np.frombuffer(d, '<i4', ni, 12+nv*48).reshape(-1, 3)[:, ::-1]
        for M in mats:
            M = np.asarray(M); m = bpy.data.meshes.new(g_ or 'x'); m.from_pydata(um(v@M[:3, :3].T+M[:3, 3]).tolist(), [], t.tolist()); u = m.uv_layers.new(); w = uv[t].reshape(-1, 2).copy(); w[:, 1] = 1-w[:, 1]; u.data.foreach_set('uv', w.reshape(-1)); m.shade_smooth(); m.normals_split_custom_set_from_vertices(um(n@M[:3, :3].T).tolist()); m.materials.append(ma); o = bpy.data.objects.new('o', m); sc.collection.objects.link(o)
    w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.55, .68, .9, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8; sc.world = w; l = bpy.data.lights.new('s', 'SUN'); l.energy = 3.2; l.angle = .02; lo = bpy.data.objects.new('s', l); lo.rotation_euler = (.75, .25, .9); sc.collection.objects.link(lo)
    bpy.ops.mesh.primitive_plane_add(size=300, location=(0, 0, ziel[1])); gm = bpy.data.materials.new('g'); gm.use_nodes = True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.13, .15, .08, 1); bpy.context.object.data.materials.append(gm); c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; sc.render.resolution_x = G; sc.render.resolution_y = int(G*.6); sc.view_settings.view_transform = 'Standard'; L = []
    for i, (o, z, f) in enumerate(blicke): o, z = um(np.array([o, z], float)); c.location = o; c.rotation_euler = (mathutils.Vector(z)-mathutils.Vector(o)).to_track_quat('-Z', 'Y').to_euler(); c.data.lens = f; sc.render.filepath = f'/tmp/schau_{i}.png'; bpy.ops.render.render(write_still=True); L.append(cv2.imread(f'/tmp/schau_{i}.png'))
    while len(L) % 2: L.append(np.zeros_like(L[0]))
    cv2.imwrite(ziel[0], np.vstack([np.hstack(L[i:i+2]) for i in range(0, len(L), 2)]), [1, 88])
def schale(R, art, dicke, stoff, stoff_innen, glas, n_innen=None, **k):
    """Hülle mit Dicke aus einem Punktgitter: art[i, j] 0 Wand, 1 Glas, 2 offen. Ränder der Öffnungen werden geschlossen. -> (Wand, Glas, offene Felder)"""
    n, m = R.shape[:2]; I = np.asarray(n_innen); T = [gitter(R, stoff, um=True, weg=lambda i, j: art[i, j] != 0, **k), gitter(I, stoff_innen, um=False, weg=lambda i, j: art[i, j] != 0, dichte=.35)]; r = []
    for i in range(n-1):
        for j in range(m-1):
            if art[i, j] == 0: continue
            for (di, dj), a, b in (((-1, 0), (i, j), (i, j+1)), ((1, 0), (i+1, j+1), (i+1, j)), ((0, -1), (i+1, j), (i, j)), ((0, 1), (i, j+1), (i+1, j+1))):
                p, q = i+di, j+dj
                if not (0 <= p < n-1 and 0 <= q < m-1) or art[p, q] == art[i, j]: continue
                if art[p, q] == 0: r.append(gitter(np.array([[R[a], R[b]], [I[a], I[b]]]), stoff, um=True, dichte=.5))
    g = gitter(R*.45+I*.55, glas, um=True, weg=lambda i, j: art[i, j] != 1, dichte=.12, gruppe='_g'); return T+r, g
