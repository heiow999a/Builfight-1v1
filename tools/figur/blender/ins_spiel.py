#!/usr/bin/env python3
"""Blender-Figur -> Spiel: Haltung auf das Spielskelett umrechnen, verdeckte Flächen weg, verkleinern, abwickeln, Texturen backen, teile/<id>.dat schreiben.
Aufruf: python3 ins_spiel.py s20 /pfad/galaxia.blend [nur_netz]"""
import bpy, sys, os, json, struct, zlib, numpy as np, time
from mathutils.bvhtree import BVHTree
from mathutils import Vector
from PIL import Image
ID, BLEND = sys.argv[1:3]; ZIEL = '/home/claude/godotspiel/teile/'; S = json.load(open('/home/claude/godotspiel/modelle/skelett.json')); B = [b[0] for b in S['bones']]; GP = {b[0]: np.array(b[4]) for b in S['bones']}; T0 = time.time()
sag = lambda *a: print('[%4.0fs]' % (time.time()-T0), *a, flush=True)
# je Figur: Budget (Dreiecke), Texturgröße, Effektstärke je Material, starre Teile -> Knochen
F = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'spiel_werte.json')))[ID]
bpy.ops.wm.open_mainfile(filepath=BLEND); sc = bpy.context.scene
rig = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); mo = next(o for o in bpy.data.objects if o.type == 'MESH' and 'mixamorig:Hips' in o.vertex_groups)
um = lambda P: np.stack([-P[..., 0], P[..., 2], P[..., 1]], -1)  # Blender (Front -y, oben z) -> Spiel (Front -z, oben y)
KB = {b.name.split(':')[1]: (um(np.array(b.head_local)), um(np.array(b.tail_local))) for b in rig.data.bones}; ELT = {b.name.split(':')[1]: b.parent.name.split(':')[1] if b.parent else None for b in rig.data.bones}; NA = list(KB)
# ---- Knochenabbildung ----
def dreh(a, b):
    a = a/np.linalg.norm(a); b = b/np.linalg.norm(b); v = np.cross(a, b); c = a@b; K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3)+K+K@K/(1+c+1e-9)
def achse(w, a): a = a/np.linalg.norm(a); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3)+np.sin(w)*K+(1-np.cos(w))*K@K
KIND = {'Hips': 'Spine', 'Spine': 'Spine1', 'Spine1': 'Spine2', 'Spine2': 'Neck', 'Neck': 'Head'}
for q in ('Left', 'Right'): KIND.update({q+'Shoulder': q+'Arm', q+'Arm': q+'ForeArm', q+'ForeArm': q+'Hand', q+'UpLeg': q+'Leg', q+'Leg': q+'Foot'})
gr = (GP['HeadTop_End'][1])/max(KB['HeadTop_End'][0][1] if 'HeadTop_End' in KB else 0, KB['Head'][1][1]); BP = {k: v[0].copy() for k, v in KB.items()}; sag('Größe', round(gr, 3))
for k_, v_ in F.get('breiter', {}).items(): pass
for q in ('Left', 'Right'):  # Knöchelgelenk des Spiels sitzt höher
    a, b = BP[q+'Leg'], BP[q+'Foot']; h = GP[q+'Foot'][1]/gr; BP[q+'Foot'] = a+(b-a)*(a[1]-h)/(a[1]-b[1])
BR = F.get('breite', 1.0); M_ = {}
for k in NA:  # M_: Punkt -> A@(p-b)+g
    if k not in GP: continue
    b, g = BP[k], GP[k]
    if k in KIND:
        d, e = BP[KIND[k]]-b, GP[KIND[k]]-g; Rv = M_[ELT[k]][3] if ('Arm' in k) else np.eye(3); Rm = dreh(Rv@d, e)@Rv if ('Arm' in k or 'Leg' in k) and 'Shoulder' not in k else np.eye(3); u = d/np.linalg.norm(d); s = np.linalg.norm(e)/np.linalg.norm(d) if ('Arm' in k or 'Leg' in k) else gr; w = gr*BR; A = Rm@(np.eye(3)*w+np.outer(u, u)*(s-w))
    elif k.endswith('Hand'): Rm = M_[ELT[k]][3]; d = KB[q_ := k][1]-KB[k][0]; Rm = dreh(Rm@d, GP[k]-GP[ELT[k]])@Rm; A = Rm*gr*1.04
    elif k == 'Head': Rm = np.eye(3); A = Rm*gr*F.get('kopf', 1.0)
    else: Rm = np.eye(3); A = Rm*gr
    M_[k] = (A, b, g, Rm)
# Handfläche nach unten drehen, Finger zum Griff krümmen
for q in ('Left', 'Right'):
    H = q+'Hand'; A, b, g, Rm = M_[H]; ax_ = GP[H]-GP[q+'ForeArm']; ax_ /= np.linalg.norm(ax_); fi = [n for n in NA if n.startswith(H) and n != H]
    quer = KB[H+'Pinky1'][0]-KB[H+'Index1'][0]; laengs = KB[H+'Middle1'][0]-KB[H][0]; nor = np.cross(quer, laengs); nor /= np.linalg.norm(nor); krumm = KB[H+'Middle3'][0]-KB[H+'Middle1'][0]; nor *= -1 if nor@(krumm-laengs*(krumm@laengs)/(laengs@laengs)) < 0 else 1
    p = Rm@nor; p -= ax_*(p@ax_); p /= np.linalg.norm(p); ziel = np.array([0, -1., 0]); w = np.arctan2(np.cross(p, ziel)@ax_, p@ziel); Rz = achse(w, ax_); sag(q, 'Hand gedreht um', round(np.degrees(w)))
    A = Rz@A; Rm = Rz@Rm; M_[H] = (A, b, g, Rm); vor = {H: (np.eye(3), np.zeros(3))}  # Fingerkette noch in Blender-Haltung
    for n in sorted(fi, key=lambda n: (n[len(H):-1], n[-1])):
        if n[-1] == '4': vor[n] = vor[n[:-1]+'3']; M_[n] = M_[n[:-1]+'3']; continue
        art = n[len(H):-1]; i = int(n[-1])-1; R0, t0 = vor[ELT[n]] if ELT[n] in vor else vor[H]; d = R0@(KB[n][1]-KB[n][0]); nn = R0@nor if art != 'Thumb' else nor; wi = np.radians(([48, 62, 40] if art != 'Thumb' else [12, 26, 30])[min(i, 2)]); Ri = achse(wi, np.cross(d, nn if art != 'Thumb' else (nor*.55+quer/np.linalg.norm(quer)*.85))); pv = R0@KB[n][0]+t0; R1 = Ri@R0; t1 = pv-Ri@pv+Ri@t0; vor[n] = (R1, t1); M_[n] = (A@R1, -np.linalg.solve(R1, t1-b), g, Rm)
AM = np.stack([M_[k][0] if k in M_ else np.eye(3) for k in NA]); TM = np.stack([M_[k][2]-M_[k][0]@M_[k][1] if k in M_ else np.zeros(3) for k in NA])
def ziel_knochen(k):
    while k not in B: k = ELT[k]
    return B.index(k)
ZK = np.array([ziel_knochen(k) for k in NA])
# ---- Grundkörper mit Gewichten ----
kb = mo.data.shape_keys.key_blocks if mo.data.shape_keys else None; nv = len(mo.data.vertices); a = np.zeros(nv*3); mo.data.vertices.foreach_get('co', a); G = a.copy()
if kb:
    kb[0].data.foreach_get('co', a); G = a.copy()
    for k in kb[1:]: b_ = np.zeros(nv*3); k.data.foreach_get('co', b_); G += (b_-a)*k.value
G = G.reshape(-1, 3); gn = {g.index: g.name for g in mo.vertex_groups}; WG = np.zeros((nv, len(NA))); koe = np.zeros(nv, bool); ib = mo.vertex_groups['body'].index
for v in mo.data.vertices:
    for g in v.groups:
        n = gn[g.group]
        if n.startswith('mixamorig:'): WG[v.index, NA.index(n[10:])] = g.weight
        if g.group == ib: koe[v.index] = True
WG /= WG.sum(1, keepdims=True)+1e-9; pg = [list(p.vertices) for p in mo.data.polygons if all(koe[i] for i in p.vertices)]; bv = BVHTree.FromPolygons(G.tolist(), pg)
def gewichte(P):
    W = np.zeros((len(P), len(NA)))
    for i, p in enumerate(P):
        lo, no, fi, d = bv.find_nearest(Vector(p)); ii = pg[fi]; q = 1/(np.linalg.norm(G[ii]-np.array(lo), axis=1)+1e-4)**2; W[i] = (WG[ii]*q[:, None]).sum(0)/q.sum()
    return W
def starr(W, P, regel):
    for s, m in (('Left', P[:, 0] > 0), ('Right', P[:, 0] <= 0)):
        W[m] = 0
        for k, w in regel.items(): W[m, NA.index(k if k in NA else s+k)] = w
    return W
# ---- alle Teile einsammeln, in Spielhaltung bringen ----
for m in bpy.data.materials:
    if not m.use_nodes: continue
    for n in list(m.node_tree.nodes):
        if n.type == 'TEX_COORD':
            at = m.node_tree.nodes.new('ShaderNodeAttribute'); at.attribute_name = 'ruhe'
            for l in list(n.outputs['Object'].links)+list(n.outputs['Generated'].links): m.node_tree.links.new(at.outputs['Vector'], l.to_socket)
teile = []; HP, HW, HS = [], [], []; dg = bpy.context.evaluated_depsgraph_get()
for o in [o for o in bpy.data.objects if o.type == 'MESH' and o != mo and not o.hide_render and not any(o.name.lower().startswith(q) for q in F.get('weglassen', []))]:
    e = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); mw = np.array(o.matrix_world); P = np.zeros(len(e.vertices)*3); e.vertices.foreach_get('co', P); P = P.reshape(-1, 3)@mw[:3, :3].T+mw[:3, 3]; name = o.name.split('.')[0]; e.attributes.new('ruhe', 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', P.astype('f4').ravel())
    schritt = max(1, len(P)//60000); W = gewichte(P[::schritt]) if schritt == 1 else None
    if W is None:  # dichte Netze: Gewichte an Stützpunkten, Rest über die nächsten vier
        from scipy.spatial import cKDTree
        idx = np.arange(0, len(P), schritt); Wi = gewichte(P[idx]); d, j = cKDTree(P[idx]).query(P, 4); q = 1/(d+1e-4)**2; W = (Wi[j]*q[..., None]).sum(1)/q.sum(1)[:, None]
    for k, r in F['starr'].items():
        if name.lower().startswith(k.lower()): W = starr(W, P, r); break
    if any(name.lower().startswith(k) for k in F.get('haare', ['haar'])):
        h = np.clip((P[:, 2]-F.get('haar_unten', 1.42))/.12, 0, 1); W[:] = 0; W[:, NA.index('Head')] = .25+.75*h; W[:, NA.index('Spine2')] = .75-.75*h
    if any(name.lower().startswith(k) for k in F.get('rock', [])):
        t = np.clip((F['rock_oben']-P[:, 2])/.45, 0, 1); s = np.clip(P[:, 0]/.20+.5, 0, 1); s = s*s*(3-2*s); W[:] = 0; W[:, NA.index('Hips')] = 1-.62*t; W[:, NA.index('LeftUpLeg')] = .62*t*s; W[:, NA.index('RightUpLeg')] = .62*t*(1-s)
    Q = um(P); X = np.zeros_like(Q)
    for k in np.where(W.max(0) > 1e-4)[0]: X += W[:, k:k+1]*(Q@AM[k].T+TM[k])
    e.vertices.foreach_set('co', X.astype('f4').ravel()); e.update(); no = bpy.data.objects.new('H_'+o.name, e); teile.append((no, name)); HP.append(X); HS.append(P[:, 0] <= 0); Wz = np.zeros((len(P), len(B)), 'f4'); np.add.at(Wz.T, ZK, W.T.astype('f4')); HW.append(Wz)
for o in list(sc.collection.all_objects): bpy.data.objects.remove(o)
for c in list(sc.collection.children): sc.collection.children.unlink(c)
for o, n in teile: sc.collection.objects.link(o)
for q in list(bpy.data.meshes):
    if q.users == 0: bpy.data.meshes.remove(q)
for q in list(bpy.data.armatures): bpy.data.armatures.remove(q)
HP, HW, HS = np.vstack(HP), np.vstack(HW), np.concatenate(HS); sag('Teile', len(teile), 'Ecken', len(HP), 'Dreiecke', sum(len(o.data.polygons) for o, _ in teile), 'Höhe', HP[:, 1].min().round(3), HP[:, 1].max().round(3))
unten = HP[:, 1].min()
# ---- Tiefpoly ----
def fertig(o, zahl):
    m = o.modifiers.new('t', 'TRIANGULATE'); n = sum(len(p.vertices)-2 for p in o.data.polygons)
    if n > zahl: m = o.modifiers.new('d', 'DECIMATE'); m.ratio = zahl/n
    e = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = e; return len(e.polygons)
def gruppe(n):
    for k in F['budget']:
        if any(n.lower().startswith(x) for x in k.split('|')): return k
    return '*'
import bmesh
from scipy import ndimage
from scipy.spatial import cKDTree
from skimage import measure
def huelle(obs, vox, schlitz=False):
    """geschlossene Aussenhülle: Oberfläche in Zellen füllen, Aussenraum fluten, Rest ist Körper. Nichts kann reissen oder sich durchstossen"""
    pk, no = [], []; z = np.random.default_rng(1)
    for o in obs:
        m = o.data; m.calc_loop_triangles(); T_ = np.zeros(len(m.loop_triangles)*3, 'i4'); m.loop_triangles.foreach_get('vertices', T_); T_ = T_.reshape(-1, 3); V_ = np.zeros(len(m.vertices)*3, 'f4'); m.vertices.foreach_get('co', V_); V_ = V_.reshape(-1, 3); A_, B_, C_ = (V_[T_[:, i]] for i in range(3)); n_ = np.cross(B_-A_, C_-A_); fl = np.linalg.norm(n_, axis=1)/2; anz = np.maximum(1, np.ceil(fl/(vox*.42)**2)).astype(int); r_ = np.repeat(np.arange(len(T_)), anz); u = z.random((len(r_), 2), 'f4'); q = u.sum(1) > 1; u[q] = 1-u[q]; pk.append(A_[r_]+(B_-A_)[r_]*u[:, :1]+(C_-A_)[r_]*u[:, 1:]); no.append((n_/(2*fl[:, None]+1e-12))[r_].astype('f4'))
    pk = np.vstack(pk); no = np.vstack(no); mi = pk.min(0)-vox*4; g = np.ceil((pk.max(0)-mi)/vox).astype(int)+5; voll = np.zeros(g, bool); i = ((pk-mi)/vox).astype(int); voll[i[:, 0], i[:, 1], i[:, 2]] = True
    dick = ndimage.binary_dilation(voll, np.ones((3, 3, 3)), 1); la, k = ndimage.label(~dick); aus = la == la[0, 0, 0]; del la, dick; solide = ~ndimage.binary_dilation(aus, np.ones((3, 3, 3)), 1) | voll; del aus; la, k = ndimage.label(~solide); solide = la != la[0, 0, 0]; del la; solide = ndimage.binary_dilation(solide, None, 1)
    if schlitz: ix = int(round((0-mi[0])/vox)); iy = int((F.get('schritt', .94)-mi[1])/vox); solide[ix-1:ix+1, :iy] = False
    feld = ndimage.gaussian_filter(solide.astype('f4'), .85); v, f, n, _ = measure.marching_cubes(feld, .5); v = v*vox+mi+vox/2; del feld, solide
    kd = cKDTree(pk); d, j = kd.query(v); gut = d < vox*2.6; ziel = pk[j]; me = bpy.data.meshes.new('huelle'); s = np.zeros_like(v); A_ = [];
    from platten import nachbarn; N_ = nachbarn(len(v), f); dv = np.where(gut[:, None], (ziel-v)*.86, 0)
    for _ in range(2): dv = N_@dv
    v = v+dv
    for _ in range(3): v = v+(N_@v-v)*.5; v = v+(N_@v-v)*-.52
    me.from_pydata(v.tolist(), [], f[:, ::-1].tolist()); me.update(); vol = sum(np.dot(v[q[0]], np.cross(v[q[1]], v[q[2]])) for q in f[::50, ::-1]); 
    if vol < 0: me.flip_normals()
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); ges = np.zeros(len(bm.verts), bool); weg = []  # Krümel weg
    for s_ in bm.verts:
        if ges[s_.index]: continue
        st = [s_]; ges[s_.index] = True; k = []
        while st:
            c = st.pop(); k.append(c)
            for e in c.link_edges:
                w = e.other_vert(c)
                if not ges[w.index]: ges[w.index] = True; st.append(w)
        if len(k) < 150: weg += k
    bmesh.ops.delete(bm, geom=weg, context='VERTS'); bm.to_mesh(me); bm.free(); return me
gr_ = {}
for o, n in teile:
    if not any(n.lower().startswith(x) for x in F.get('nur_backen', [])): gr_.setdefault(gruppe(n), []).append(o)
low = {}; bud = dict(F['budget'])
for k, os_ in gr_.items():
    if k in F.get('roh', []):
        bm = bmesh.new()
        for o in os_: bm.from_mesh(o.data)
        m2 = bpy.data.meshes.new(k); bm.to_mesh(m2); bm.free(); low[k] = m2
    else: low[k] = huelle(os_, F.get('zelle', {}).get(k, .0042), k == '*'); sag('Hülle', k, len(low[k].polygons)); assert len(low[k].polygons) < 900000, 'Hülle hohl'
fern = bmesh.new(); bm = bmesh.new()
for k, m2 in low.items():
    o = bpy.data.objects.new('L_'+k, m2); sc.collection.objects.link(o)
    if k == '*':  # Gesicht und Hände behalten mehr Dreiecke
        g = o.vertex_groups.new(name='fein'); hy = GP['Head'][1]
        for v in m2.vertices: c = v.co; g.add([v.index], .30 if (c[1] > hy-.02 and abs(c[0]) < .12 and c[2] < .05) else .60 if abs(c[0]) > .66 else .42 if (abs(c[0]) < .30 and .98 < c[1] < 1.56) else 1., 'REPLACE')
        m = o.modifiers.new('d', 'DECIMATE'); m.vertex_group = 'fein'; m.vertex_group_factor = F.get('fein', 1.); m.ratio = bud[k]/len(m2.polygons)
        for _ in range(4):
            e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); n = len(e.data.polygons); sag('   Versuch', n)
            if abs(n-bud[k]) < bud[k]*.06: break
            m.ratio *= bud[k]/n
        e = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = e
    else: fertig(o, bud.get(k, 1000))
    sag(k, '->', len(o.data.polygons)); bm.from_mesh(o.data); bpy.data.objects.remove(o)
bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5); bmesh.ops.triangulate(bm, faces=bm.faces); lm = bpy.data.meshes.new('Spiel'); bm.to_mesh(lm); bm.free()
lm.materials.clear(); lo = bpy.data.objects.new('Spiel', lm); sc.collection.objects.link(lo); lm.polygons.foreach_set('material_index', np.zeros(len(lm.polygons), 'i4')); lm.shade_smooth()
# ---- Abwicklung ----
import xatlas
co = np.zeros(len(lm.vertices)*3, 'f4'); lm.vertices.foreach_get('co', co); co = co.reshape(-1, 3); fi = np.zeros(len(lm.polygons)*3, 'i4'); lm.polygons.foreach_get('vertices', fi); fi = fi.reshape(-1, 3); hy = GP['Head'][1]
gg = np.clip((co[:, 1]-hy+.03)/.03, 0, 1)*np.clip((.14-np.abs(co[:, 0]))/.03, 0, 1); vo = gg*np.clip((.0-co[:, 2])/.04, 0, 1)*(co[:, 1] < hy+.20); m_ = np.array([0, hy+.10, .0]); co2 = m_+(co-m_)*(1+.25*gg+F.get('gesicht_groesser', .8)*vo)[:, None]; TG = F.get('textur', 2048)
for tpu in [0]+[int(TG*x) for x in (.36, .32, .29, .26, .23, .20, .18, .16, .14, .12)]:
    at = xatlas.Atlas(); at.add_mesh(co2.astype('f4'), fi.astype('u4')); ch = xatlas.ChartOptions(); ch.max_cost = 6.; ch.normal_deviation_weight = 1.2; ch.normal_seam_weight = 1.; ch.straightness_weight = 3.; ch.max_iterations = 3; pk = xatlas.PackOptions(); pk.padding = 5; pk.resolution = TG; pk.bilinear = True
    if tpu: pk.texels_per_unit = tpu
    at.generate(chart_options=ch, pack_options=pk); _, ix, uv = at[0]
    if at.atlas_count == 1: break
sag('Inseln', at.chart_count, 'Bogen %.0f %%' % (at.utilization*100), 'Punkte/m', round(at.texels_per_unit)); U = uv[ix.reshape(-1)].astype('f4'); lm.uv_layers.new(name='uv').data.foreach_set('uv', U.ravel())
# ---- Netzdatei ----
def schreibe(ob, ziel):
    me = ob.data; me.calc_loop_triangles(); k = len(me.loop_triangles); tv = np.zeros(k*3, 'i4'); me.loop_triangles.foreach_get('vertices', tv); tl = np.zeros(k*3, 'i4'); me.loop_triangles.foreach_get('loops', tl); c = np.zeros(len(me.vertices)*3, 'f4'); me.vertices.foreach_get('co', c); n = np.zeros(len(me.vertices)*3, 'f4'); me.vertices.foreach_get('normal', n); u = np.zeros(len(me.loops)*2, 'f4'); me.uv_layers.active.data.foreach_get('uv', u); d = np.c_[c.reshape(-1, 3)[tv], n.reshape(-1, 3)[tv], u.reshape(-1, 2)[tl]].reshape(k, 3, 8).astype(float)
    src = open('/home/claude/godotspiel/tools/figur/packen.py').read(); a_ = src.index('def tang('); ns = {'np': np}; exec(src[a_:src.index('for f, n, size in')], ns)
    a = d.reshape(-1, 8).copy(); a[:, :3] = np.round(a[:, :3]*8192)/8192; a[:, 3:6] = np.round(a[:, 3:6]*64)/64; a[:, 6:] = np.round(a[:, 6:]*8192)/8192; q, inv = np.unique(a, axis=0, return_inverse=True); t = inv.reshape(-1, 3); v, nn, uv_ = q[:, :3], q[:, 3:6], q[:, 6:8].copy(); nn = nn/(np.linalg.norm(nn, axis=1, keepdims=True)+1e-9)
    e = d[:, 1:, 6:8]-d[:, :1, 6:8]; hd = e[:, 0, 0]*e[:, 1, 1]-e[:, 1, 0]*e[:, 0, 1] < 0; key = t*2+hd[:, None]; uk, ti = np.unique(key, return_inverse=True); t = ti.reshape(-1, 3); v, nn, uv_ = v[uk//2], nn[uk//2], uv_[uk//2]; tg = ns['tang'](v, uv_, t, nn); uv_[:, 1] = 1-uv_[:, 1]
    from scipy.spatial import cKDTree
    _, j = KD.query(v, 3); W = HW[j].mean(1); bein = v[:, 1] < .92
    for s_, kd_ in ((True, KR), (False, KL)): q_ = bein & ((v[:, 0] > 0) == s_); W[q_] = HW[kd_[1][kd_[0].query(v[q_], 3)[1]]].mean(1)
    _, e_, i_ = np.unique(np.round(v*4e4).astype(int), axis=0, return_index=True, return_inverse=True); i_ = i_.reshape(-1); from platten import nachbarn; N_ = nachbarn(len(e_), i_[t]); w_ = W[e_].astype(float)
    for _ in range(F.get('weich', 4)): w_ = w_*.4+(N_@w_)*.6  # Übergänge zwischen Knochen glätten, sonst reissen Nähte
    W = w_[i_]; o = np.argsort(-W, axis=1)[:, :4]; w = np.take_along_axis(W, o, 1); w = w/(w.sum(1, keepdims=True)+1e-9); wq = np.round(w*256); wq[:, 0] += 256-wq.sum(1); wq /= 256; v = v.copy(); v[:, 1] -= unten  # Summe exakt 1, sonst wandern Punkte
    r = lambda q, k: (np.round(q*k)/k).astype('<f4').tobytes(); b = struct.pack('<iii', len(v), len(t)*3, 1)+r(v, 8192)+r(nn, 64)+r(tg, 64)+r(uv_, 8192)+t[:, [0, 2, 1]].astype('<i4').tobytes()+o.astype('<i4').tobytes()+wq.astype('<f4').tobytes(); open(ZIEL+ziel+'.dat', 'wb').write(struct.pack('<i', len(b))+zlib.compress(b, 9)); sag(ziel, len(v), 'Ecken', len(t), 'Dreiecke', os.path.getsize(ZIEL+ziel+'.dat')//1024, 'KB')
from scipy.spatial import cKDTree
KD = cKDTree(HP); KR, KL = [(cKDTree(HP[i_]), i_) for i_ in (np.where(HS)[0], np.where(~HS)[0])]; schreibe(lo, ID); fo = bpy.data.objects.new('Fern', lm.copy()); sc.collection.objects.link(fo); fertig(fo, 1800); schreibe(fo, ID+'f'); bpy.data.objects.remove(fo)
if len(sys.argv) > 3: sys.exit()
# ---- Texturen backen: je Bild ein eigener Prozess, damit der Speicher reicht ----
import subprocess
zm = bpy.data.materials.new('Ziel'); zm.use_nodes = True; lm.materials.append(zm)
bpy.ops.object.select_all(action='DESELECT')
for o, _ in teile: o.select_set(True)
bpy.context.view_layer.objects.active = teile[0][0]; bpy.ops.object.join(); bpy.context.view_layer.objects.active.name = 'Hoch'
for q in list(bpy.data.meshes)+list(bpy.data.armatures)+list(bpy.data.lights):
    if q.users == 0: bpy.data.batch_remove([q])
TMP = f'/tmp/backen_{ID}'; bpy.ops.wm.save_as_mainfile(filepath=TMP+'.blend', compress=False); bpy.ops.wm.read_factory_settings(use_empty=True); HP = HW = HS = KD = KR = KL = G = WG = bv = teile = low = gr_ = None; import gc; gc.collect()
def backe(art, g, samp=1):
    for versuch in range(8):
        if int(open('/proc/meminfo').read().split('MemAvailable:')[1].split()[0]) < 2600000 and versuch < 7: time.sleep(12); continue
        if subprocess.run([sys.executable, '-W', 'ignore', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'backen.py'), ID, TMP, art, str(g), str(samp)], stdout=subprocess.DEVNULL).returncode == 0: break
        time.sleep(8)
    else: raise RuntimeError('Backen '+art)
    sag('gebacken', art); return np.load(TMP+'_'+art+'.npy').astype('f4')
c = backe('farbe', TG); ao = backe('ao', TG//2, 10); no = backe('normal', TG, 2); ra = backe('rau', TG//2); me_ = backe('met', TG//2); gl = backe('glut', TG//2, 2); ef = backe('eff', TG//2)
lin = lambda c: np.where(c <= .0031308, c*12.92, 1.055*np.power(np.maximum(c, 1e-9), 1/2.4)-.055)
if F.get('strahl'):
    st = np.clip(backe('strahl', TG), 0, 60)/F['strahl']; l_ = st.max(-1, keepdims=True); k_ = np.clip(l_, 0, 1); c = c*(1-k_)+st/(l_+1e-6)*k_*np.clip(l_, 1, 1.0); gl = np.asarray(Image.fromarray((k_[..., 0]*255).astype('u1')).resize((TG//2, TG//2), Image.BOX)).astype('f4')[..., None]/255*np.ones(3)
bild = lambda a: Image.fromarray((np.clip(a, 0, 1)*255+.5).astype('u1')); gross = lambda a, g: np.asarray(bild(a).resize((g, g), Image.BICUBIC)).astype('f4')/255
A_ = gross(ao, TG)[..., :1]; g_ = gross(gl, TG)[..., :1]; c = c*(1-(1-g_)*(1-A_)*F.get('ao', .75)); bild(lin(c)).save(ZIEL+ID+'_c.jpg', quality=90, subsampling=0); NG = F.get('relief', TG//2); n_ = np.asarray(bild(no).resize((NG, NG), Image.BOX)).astype('f4')/255; r_ = gross(ra, NG); bild(np.dstack([n_[..., 0], n_[..., 1], r_[..., 0]])).save(ZIEL+ID+'_n.jpg', quality=91, subsampling=0)
bild(np.dstack([me_[..., 0], gl[..., 0], ef[..., 0]])).resize((512, 512), Image.BOX).save(ZIEL+ID+'_m.png'); sag('fertig', [os.path.getsize(ZIEL+ID+x)//1024 for x in ('_c.jpg', '_n.jpg', '_m.png')], 'KB')
