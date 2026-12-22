# Rüstungsteile aus der Körperoberfläche: Bereich f>=0 wird entlang der Nulllinie sauber ausgeschnitten und mit rundem Rand angehoben
import numpy as np, bpy
class Nachbarn:  # Mittelwert der Nachbarecken, nur numpy (Blender bringt kein scipy mit)
    def __init__(s, n, T):
        i = np.r_[T[:,0],T[:,1],T[:,2],T[:,1],T[:,2],T[:,0]].astype(np.int64); j = np.r_[T[:,1],T[:,2],T[:,0],T[:,0],T[:,1],T[:,2]].astype(np.int64); k = np.unique(i*n+j); s.i, s.j, s.n = k//n, k % n, n; s.g = np.maximum(np.bincount(s.i, minlength=n), 1)
    def __matmul__(s, X):
        f = lambda c: np.bincount(s.i, c[s.j], s.n)/s.g
        return f(X) if X.ndim == 1 else np.stack([f(X[:, k]) for k in range(X.shape[1])], 1)
def nachbarn(n, T): return Nachbarn(n, T)
def normalen(V, T):
    a = np.cross(V[T[:,1]]-V[T[:,0]], V[T[:,2]]-V[T[:,0]]); N = np.zeros_like(V)
    for k in range(3): np.add.at(N, T[:,k], a)
    return N/(np.linalg.norm(N, axis=1, keepdims=True)+1e-12)
def glatt(V, T, mal, fest=None):  # Taubin: glättet ohne zu schrumpfen
    A = nachbarn(len(V), T); W = V.copy()
    for _ in range(mal):
        for l in (.55, -.565):
            D = (A @ W - W)*l
            if fest is not None: D *= (1-fest)[:, None]
            W += D
    return W
def schneide(V, T, F, s, nur_oben=False):  # teilt Dreiecke an F==s, V trägt beliebige Zusatzspalten
    d = F-s; d = np.where(np.abs(d) < 1e-7, 1e-7, d); p = d > 0; c = p[T].sum(1); ganz = T[(c == 3) | ((c == 0) & (not nur_oben))]; neu = [ganz]; VV = [V]; FF = [F]; n = len(V)
    for k in (1, 2):
        t = T[c == k]
        if not len(t): continue
        q = p[t] if k == 1 else ~p[t]; a = q.argmax(1); r = np.arange(len(t)); A, B, C = t[r, a], t[r, (a+1) % 3], t[r, (a+2) % 3]
        def mitte(X, Y):
            nonlocal n
            lo = np.minimum(X, Y); hi = np.maximum(X, Y); u = d[lo]/(d[lo]-d[hi]); VV.append(V[lo]+(V[hi]-V[lo])*u[:, None]); FF.append(np.full(len(u), s, float)); i = np.arange(n, n+len(u)); n += len(u); return i
        m1 = mitte(A, B); m2 = mitte(A, C); spitz = np.c_[A, m1, m2]; rest = np.r_[np.c_[m1, B, C], np.c_[m1, C, m2]]
        if k == 1: neu.append(spitz); (not nur_oben) and neu.append(rest)
        else: neu.append(rest); (not nur_oben) and neu.append(spitz)
    V, F, T = np.vstack(VV), np.concatenate(FF), np.vstack(neu); _, erst, inv = np.unique(np.round(V[:, :3]*2e5).astype(np.int64), axis=0, return_index=True, return_inverse=True); T = inv.reshape(-1)[T]; T = T[(T[:,0] != T[:,1]) & (T[:,1] != T[:,2]) & (T[:,2] != T[:,0])]; V, F = V[erst], F[erst]; be = np.unique(T); z = np.zeros(len(V), int); z[be] = np.arange(len(be)); return V[be], z[T], F[be]
def platte(V, N, T, F, dicke=.006, rund=.006, luft=.0015, extra=None, saum=0.):
    """gibt (Ecken, Dreiecke, Saum-Maske je Dreieck) zurück; extra = zusätzliche Verschiebung je Ecke (n,3)"""
    X = np.c_[V, N, np.zeros_like(V) if extra is None else extra]; m = F > -.03; k = m[T].any(1); t = T[k]; be = np.unique(t); z = np.zeros(len(V), int); z[be] = np.arange(len(be)); X, t, f = X[be], z[t], F[be]
    if not (f > 0).any(): raise ValueError('leere Platte')
    X, t, f = schneide(X, t, f, 0, True)
    for s in (rund*.12, rund*.4, rund) + ((saum,) if saum else ()): X, t, f = schneide(X, t, f, s)
    u = np.clip(f/rund, 0, 1); h = -.002+(dicke+luft+.002)*np.sqrt(1-(1-u)**2); P = X[:, :3]+X[:, 3:6]/(np.linalg.norm(X[:, 3:6], axis=1, keepdims=True)+1e-9)*h[:, None]+X[:, 6:9]; return P, t, (f[t].mean(1) < saum) if saum else np.zeros(len(t), bool)
def objekt(name, V, T, mats, mi=None, glatte=True, uv=None):
    me = bpy.data.meshes.new(name); me.from_pydata(V.tolist(), [], T.tolist()); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    for m in mats: me.materials.append(m)
    if mi is not None: me.polygons.foreach_set('material_index', np.asarray(mi, 'i4'))
    if glatte: me.shade_smooth()
    me.update(); return o

def polytop(Q, c, ebenen, rund=.004):  # schiebt Punkte strahlenförmig auf einen Kristallkörper aus Ebenen
    u = Q-c; r = np.linalg.norm(u, axis=1)+1e-9; u = u/r[:, None]; t = np.full(len(Q), 9.)
    for n, d in ebenen:
        n = np.array(n, float); n /= np.linalg.norm(n); q = u@n; t = np.minimum(t, np.where(q > .05, d/np.maximum(q, .05), 9.))
    return u*(np.maximum(np.minimum(t, .16), r+.002)-r)[:, None]
def kristall(name, ort, ri, lang, r, mats, drehung=0., n=6, kipp=.35):  # sechseckiger Kristall mit Schulter und Spitze
    d = np.array(ri, float); d /= np.linalg.norm(d); a = np.cross(d, [0, 1, 0]); a /= np.linalg.norm(a); b = np.cross(d, a); V, T, M_ = [], [], []
    for h, f in ((-.25, .75), (.28, 1.), ):
        for k in range(n): w = drehung+k*2*np.pi/n; V.append(np.array(ort)+d*lang*h+(a*np.cos(w)+b*np.sin(w)*.72)*r*f)
    V.append(np.array(ort)+d*lang)
    for k in range(n): q = (k+1) % n; T += [(k, q, n+q), (k, n+q, n+k), (n+k, n+q, 2*n)]
    return objekt(name, np.array(V), np.array(T), mats, None, False)
