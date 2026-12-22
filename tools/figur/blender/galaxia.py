from basis import *
from platten import *
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
import random
start(); rnd = random.Random(7)
W = dict(gender=0.0, age=.5, muscle=.72, weight=.42, proportions=.9, height=.62, cupsize=.55, firmness=.85)
mo = mensch(W); HS = hol('mpfb.services.humanservice', 'HumanService'); rig = HS.add_builtin_rig(mo, 'mixamo')
gi = {g.name: g.index for g in mo.vertex_groups}
def gruppe(n): return np.array([i for i, v in enumerate(mo.data.vertices) if any(g.group == gi[n] for g in v.groups)])
kopf_haut = gruppe('scalp'); augen = [gruppe('helper-l-eye'), gruppe('helper-r-eye')]
dg = bpy.context.evaluated_depsgraph_get()
def roh():  # alle Ecken mit eingerechneten Formen, ohne Maske
    kb = mo.data.shape_keys.key_blocks; n = len(mo.data.vertices); a = np.zeros(n*3); kb[0].data.foreach_get('co', a); s = a.copy()
    for k in kb[1:]:
        b = np.zeros(n*3); k.data.foreach_get('co', b); s += (b-a)*k.value
    return s.reshape(-1, 3)
R = roh(); koerper = set(gruppe('body').tolist())
kn = {b.name.split(':')[1]: (np.array(b.head_local), np.array(b.tail_local)) for b in rig.data.bones}
# ---------- Körper fein auflösen ----------
fl = [list(p.vertices) for p in mo.data.polygons if all(i in koerper for i in p.vertices)]; me = bpy.data.meshes.new('k'); me.from_pydata(R.tolist(), [], fl); ko = bpy.data.objects.new('k', me); bpy.context.scene.collection.objects.link(ko)
bpy.context.view_layer.objects.active = ko; import bmesh; bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(me); bm.free()
su = ko.modifiers.new('s', 'SUBSURF'); su.levels = 2; tr = ko.modifiers.new('t', 'TRIANGULATE'); e = ko.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); V = np.zeros(len(e.vertices)*3); e.vertices.foreach_get('co', V); V = V.reshape(-1, 3); T = np.zeros(len(e.polygons)*3, 'i4'); e.polygons.foreach_get('vertices', T); T = T.reshape(-1, 3); print('Körper', len(V), len(T))
bpy.data.objects.remove(ko); mo.hide_render = True; mo.hide_viewport = True; rig.hide_render = True
sm = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def knoten(name, P):  # Abstand entlang, Achsenabstand, Winkel um einen Knochen der linken Körperseite (x gespiegelt)
    a, b = kn[name]; d = b-a; L = np.linalg.norm(d); d = d/L; Q = np.c_[np.abs(P[:, 0]), P[:, 1:]]-a; t = Q@d; r = Q-t[:, None]*d; return t, L, np.linalg.norm(r, axis=1), r, d
# Anzug: Brustwarzen, Bauchnabel, Zehen usw. glätten, Gesicht und Finger bleiben
x, y, z = V.T; ax = np.abs(x); tH, LH, *_ = knoten('LeftHand', V); hand = (tH > -.005) & (ax > .38); kopf = z > 1.50
fest = np.where(hand | kopf, 1., 0.); fest = np.maximum(fest, sm(1.46, 1.50, z)); A_ = nachbarn(len(V), T)
for _ in range(6): fest = A_@fest
bw = R[gruppe('nipple')]; dn = np.min([np.linalg.norm(V-bw[bw[:, 0]*s_ > 0].mean(0), axis=1) for s_ in (1, -1)], axis=0); wb = np.maximum(sm(.080, .035, dn), sm(.050, .020, np.linalg.norm(V-V[np.argmin(np.where((ax < .02) & (np.abs(z-1.065) < .004), y, 9))], axis=1))); V0 = V.copy()
for _ in range(750): V0 += (A_@V0-V0)*(.6*wb)[:, None]
V = V0; x, y, z = V.T; ax = np.abs(x)
S = glatt(V, T, 60, fest); NS = normalen(S, T); Ng = NS.copy()
for _ in range(60): Ng = A_@Ng
Ng /= np.linalg.norm(Ng, axis=1, keepdims=True)
G = glatt(S, T, 260, fest); hub = np.maximum(((S-G)*Ng).sum(1), 0)
for _ in range(40): hub = np.maximum(A_@hub, hub*.985)
G = G+Ng*hub[:, None]; Ng2 = normalen(G, T)
for _ in range(25): Ng2 = A_@Ng2
Ng2 /= np.linalg.norm(Ng2, axis=1, keepdims=True)
# ---------- Material ----------
def mat(name, art):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b = n['Principled BSDF']; geo = n.new('ShaderNodeTexCoord')
    def neu(t, **k):
        q = n.new(t)
        for a, v in k.items(): setattr(q, a, v)
        return q
    def rampe(q, punkte):
        r = neu('ShaderNodeValToRGB'); el = r.color_ramp.elements
        while len(el) < len(punkte): el.new(.5)
        for e_, (p, c) in zip(el, punkte): e_.position = p; e_.color = (*c, 1)
        l.new(q, r.inputs[0]); return r.outputs[0]
    if art in ('anzug', 'platte', 'haut'):
        no = neu('ShaderNodeTexNoise'); no.inputs['Scale'].default_value = 3.4; no.inputs['Detail'].default_value = 7; no.inputs['Distortion'].default_value = .9; l.new(geo.outputs['Object'], no.inputs['Vector'])
        f = rampe(no.outputs[0], [(.36, (.006, .004, .022)), (.50, (.035, .012, .11)), (.60, (.16, .025, .30)), (.70, (.55, .06, .48))] if art == 'anzug' else [(.40, (.010, .006, .030)), (.54, (.030, .014, .11)), (.66, (.085, .022, .21)), (.78, (.26, .045, .36))] if art == 'haut' else [(.34, (.035, .05, .20)), (.50, (.10, .05, .34)), (.62, (.26, .06, .50)), (.72, (.60, .10, .55))])
        ste = None
        for sk, gr in ((55, .055), (130, .07)):
            v = neu('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value = sk; l.new(geo.outputs['Object'], v.inputs['Vector']); w = neu('ShaderNodeSeparateColor'); l.new(v.outputs['Color'], w.inputs[0]); g1 = neu('ShaderNodeMath', operation='GREATER_THAN'); g1.inputs[1].default_value = .62; l.new(w.outputs[0], g1.inputs[0]); mr = neu('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = gr*1.5; mr.inputs['From Max'].default_value = gr*.4; l.new(v.outputs['Distance'], mr.inputs['Value']); mu = neu('ShaderNodeMath', operation='MULTIPLY'); l.new(g1.outputs[0], mu.inputs[0]); l.new(mr.outputs[0], mu.inputs[1])
            if ste: ad = neu('ShaderNodeMath', operation='ADD'); l.new(ste, ad.inputs[0]); l.new(mu.outputs[0], ad.inputs[1]); ste = ad.outputs[0]
            else: ste = mu.outputs[0]
        l.new(f, b.inputs['Base Color']); b.inputs['Roughness'].default_value = {'anzug': .42, 'platte': .24, 'haut': .40}[art]; b.inputs['Metallic'].default_value = {'anzug': .15, 'platte': .72, 'haut': .1}[art]; b.inputs['Coat Weight'].default_value = .5 if art == 'platte' else .15
        ge = neu('ShaderNodeMix', data_type='RGBA'); ge.blend_type = 'ADD'; ge.inputs[0].default_value = 1; l.new(f, ge.inputs[6]); st = neu('ShaderNodeMix', data_type='RGBA'); l.new(ste, st.inputs[0]); st.inputs[6].default_value = (0, 0, 0, 1); st.inputs[7].default_value = (5, 4.4, 6, 1); l.new(st.outputs[2], ge.inputs[7]); l.new(ge.outputs[2], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .30 if art == 'platte' else .24 if art == 'anzug' else .16
        if art == 'anzug':
            wa = neu('ShaderNodeTexVoronoi'); wa.inputs['Scale'].default_value = 420; l.new(geo.outputs['Object'], wa.inputs['Vector']); bu = neu('ShaderNodeBump'); bu.inputs['Strength'].default_value = .12; bu.inputs['Distance'].default_value = .001; l.new(wa.outputs['Distance'], bu.inputs['Height']); l.new(bu.outputs[0], b.inputs['Normal'])
    if art == 'kristall':
        gz = neu('ShaderNodeTexCoord'); lw = neu('ShaderNodeLayerWeight'); lw.inputs['Blend'].default_value = .35; f = rampe(lw.outputs['Facing'], [(.0, (.05, .10, .55)), (.45, (.22, .09, .75)), (.85, (.95, .25, .85))]); l.new(f, b.inputs['Base Color']); l.new(f, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .55; b.inputs['Roughness'].default_value = .08; b.inputs['Metallic'].default_value = .35; b.inputs['Coat Weight'].default_value = 1
    if art == 'dunkel': b.inputs['Base Color'].default_value = (.012, .012, .02, 1); b.inputs['Roughness'].default_value = .5; b.inputs['Metallic'].default_value = .4
    if art == 'glut': b.inputs['Base Color'].default_value = (.8, .2, .9, 1); b.inputs['Emission Color'].default_value = (1, .07, .55, 1); b.inputs['Emission Strength'].default_value = 2.6
    if art == 'auge': b.inputs['Emission Color'].default_value = (1, .45, .95, 1); b.inputs['Emission Strength'].default_value = 7
    if art == 'kern': b.inputs['Base Color'].default_value = (.12, .4, 1, 1); b.inputs['Emission Color'].default_value = (.03, .22, 1, 1); b.inputs['Emission Strength'].default_value = 1.3; b.inputs['Roughness'].default_value = .1
    if art == 'haar':
        at = neu('ShaderNodeVertexColor', layer_name='farbe'); l.new(at.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .38; l.new(at.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .38
    return m
M = {a: mat(a, a) for a in ('kristall', 'anzug', 'platte', 'haut', 'dunkel', 'glut', 'auge', 'kern', 'haar')}
# ---------- Anzug und Gesicht ----------
tm = np.where(z[T].mean(1) > 1.505, 1, 0); objekt('Anzug', S, T, [M['anzug'], M['haut']], tm)
for a in augen:
    s = set(a.tolist()); f_ = [[int(np.where(a == i)[0][0]) for i in p.vertices] for p in mo.data.polygons if all(i in s for i in p.vertices)]; me = bpy.data.meshes.new('Auge'); me.from_pydata(R[a].tolist(), [], f_); me.materials.append(M['auge']); me.shade_smooth(); bpy.context.scene.collection.objects.link(bpy.data.objects.new('Auge', me))
# ---------- Platten ----------
def bau(name, f, dicke=.006, rund=.007, luft=.002, extra=None, saum=.0032, mats=('platte', 'glut'), basis=None):
    B, N = (G, Ng2) if basis is None else basis; P, t, sa = platte(B, N, T, np.minimum(f, .03), dicke, rund, luft, extra, saum); o = objekt(name, P, t, [M[q] for q in mats], sa.astype(int)); return o
def linie(name, g, bereich, breite=.0017, hoch=.0016):  # erst an der Mittellinie und den Rändern teilen, damit schmale Linien nicht reissen
    k = (np.abs(g) < .03)[T].any(1) & (bereich[T] > -.02).any(1); t_ = T[k]; be = np.unique(t_); zz = np.zeros(len(V), int); zz[be] = np.arange(len(be)); X, q, f = np.c_[S, NS, bereich][be], zz[t_], g[be]
    for s in (-breite, -breite*.5, 0, breite*.5, breite): X, q, f = schneide(X, q, f, s)
    X, q, f = (lambda Y, q_, h: (Y, q_, Y[:, 7]))(*schneide(np.c_[X, f], q, X[:, 6], 0, True)) if (X[:, 6] > 0).any() else (X, q, f)
    q = q[np.abs(f[q].mean(1)) < breite]; h = -.0008+(hoch+.0008)*np.sqrt(np.clip(1-(f/breite)**2, 0, 1)); return objekt(name, X[:, :3]+X[:, 3:6]*h[:, None], q, [M['glut']])
mn = lambda *a: np.minimum.reduce(a); mx = lambda *a: np.maximum.reduce(a)
vorn = -(y+.035); rumpf = (ax < .205) & ~((ax > .150) & (z < 1.34) & (y > -.2) & (tH > -.4) & (ax > .19)); tA, LA, rA, vA, dA = knoten('LeftArm', V); tU, LU, rU, vU, dU = knoten('LeftForeArm', V); tO, LO, rO, vO, dO = knoten('LeftUpLeg', V); tB, LB, rB, vB, dB = knoten('LeftLeg', V)
nicht_arm = np.where((tA > .035) & (rA < .075), -.01, .02)
# Brust: zwei Schalen, V-Ausschnitt oben, Raute unten
brust = mn(.148-ax, 1.425-.55*np.maximum(.06-ax, 0)-z, z-(1.205-.30*ax+0*z), vorn+.012, nicht_arm); bau('Brust', mn(brust, ax-.0055-.35*np.maximum(z-1.36, 0)-.55*np.maximum(1.245-z, 0)), .008, .011)
bau('Brust2', mn(brust-.016, ax-.024-.35*np.maximum(z-1.36, 0)-.95*np.maximum(1.275-z, 0), z-1.255+.25*ax), .0135, .008, saum=.0028)
bau('Kragen', mn(z-1.462+.30*np.abs(y+.02), 1.496-z+.12*(y+.03), .10-ax), .008, .006, saum=.0028)
bau('Kern', (mn(.030-ax*.95-np.abs(z-1.205)*.62, vorn)), .010, .012, saum=.003, mats=('kern', 'glut'))
bau('Stern', (mn(.0135-ax*.8-np.abs(z-1.372)*.75, vorn)), .007, .008, saum=0, mats=('auge',))
# Bauch: Mittelplatte und Flanken, unten spitz
bau('Bauch', mn(.052+.25*(z-1.10)-ax, 1.170-.9*ax-z, z-.965-1.15*ax, vorn), .004, .008)
bau('Flanke', mn(ax-.066-.25*(z-1.10), 1.182+.10*(ax-.06)-z, z-1.035-.55*(ax-.06), .135-ax, vorn+.035), .004, .008)
# Rücken
hin = y+.02; bau('Ruecken', mn(.150-ax, 1.43-z, z-1.235-.5*np.maximum(.09-ax, 0), hin, nicht_arm, ax-.010), .007, .010); bau('Wirbel', mn(.0085-ax, 1.45-z, z-1.03, hin), .009, .006, saum=0, mats=('kern',))
# Gürtel: hinten breit, vorn spitz zur Mitte
gm = 1.005-.16*np.maximum(-(y+.02), 0)*0-.35*np.maximum(-(y+.05), 0); arme = np.where(ax < .185, .02, -.01)
bau('Guertel', mn(.026-np.abs(z-gm-.04*sm(0, -.1, y)), arme, ax-.045*sm(.0, -.05, y)), .010, .009); bau('Hueftplatte', mn(.044-np.abs((z-.965)*.75+.0*y), .050-np.abs(y+.030), ax-.10, arme), .012, .012)
# Schultern: Schale, aussen hochgezogen, darunter zweite Lage
aussen = np.array([.72, 0, .69]); o_ = (vA@aussen); schale = mn(.108-tA, tA+.045, o_+.030, .10-np.abs(vA[:, 1])*1.05)
def nach(k, d): d = np.array(d, float); d /= np.linalg.norm(d); return np.sign(x)[:, None]*np.array([1, 0, 0])*(k*d[0])[:, None]+np.array([0, d[1], d[2]])*k[:, None]
bau('Schulter2', mn(.150-tA, tA-.055, o_+.020, .085-np.abs(vA[:, 1])), .010, .010, .006)
sc = kn['LeftArm'][0]; Qa = np.c_[ax, y, z]; spiegel = lambda E: E*np.c_[np.where(x < 0, -1, 1), np.ones(len(x)), np.ones(len(x))]
EB = [((.72, 0, .69), .087), ((.97, 0, .22), .083), ((.28, 0, .96), .086), ((.62, .62, .48), .080), ((.62, -.62, .48), .080), ((.35, .93, -.05), .070), ((.35, -.93, -.05), .070), ((.85, .45, -.30), .088), ((.85, -.45, -.30), .088), ((.10, .70, .70), .082), ((.10, -.70, .70), .082)]
so = bau('Schulter', schale, .010, .008, .003, spiegel(polytop(Qa, sc, EB)))
for s_ in (1, -1):
    for i, (dx, dy, dz, la, ra) in enumerate(((.036, -.004, .062, .120, .027), (.056, -.038, .042, .066, .018), (.056, .034, .042, .078, .019))): kristall('Zacke', (s_*(sc[0]+dx), sc[1]+dy, sc[2]+dz), (s_*(.42+.25*(i > 0)), dy*4, .95-.25*(i == 3)), la, ra, [M['kristall']], .3*i)
# Unterarm: Stulpe, zum Ellbogen hin aufgeweitet mit Flügel aussen
au = vU@np.array([.80, .45, .40]); n_ = np.linalg.norm(rU); st = mn(LU*.97-tU, tU-.045+.075*sm(-.005, .045, au), np.where(ax > .24, .03, -.01)); e1 = np.array([.80, .45, .40]); e1 -= dU*(e1@dU); e1 /= np.linalg.norm(e1); e2 = np.cross(dU, e1); ph = np.arctan2(vU@e2, vU@e1); sek = np.pi/3; w_ = (ph+sek/2) % sek-sek/2
apo = np.interp(tU, [0, LU*.25, LU*.55, LU*.97], [.066, .056, .049, .037]); zi = np.maximum(apo/np.cos(sek/2-np.abs(w_)), rU+.003); dz_ = zi-rU
for _ in range(5): dz_ = A_@dz_
rad_ = vU/(rU[:, None]+1e-6)
bau('Stulpe', st, .007, .008, .002, spiegel(rad_*dz_[:, None]), basis=(G, spiegel(rad_)))
bau('Stulpe2', mn(st-.018, .050-np.abs(ph)*.045), .013, .008, .002, spiegel(rad_*dz_[:, None]), saum=0, mats=('platte',), basis=(G, spiegel(rad_)))
for s_ in (1, -1):
    for i, (tt, la, ra, qu) in enumerate(((.045, .115, .017, 0), (.075, .070, .012, .9), (.075, .070, .012, -.9))):
        ra_ = e1*np.cos(qu)+e2*np.sin(qu); P_ = kn['LeftForeArm'][0]+dU*tt+ra_*.060; D_ = -dU*.90+ra_*.42; kristall('Armzacke', P_*[s_, 1, 1], D_*[s_, 1, 1], la, ra, [M['kristall']])
# Handrücken
# Oberschenkel: leuchtende Nähte
bein = np.where(z < .93, .03, -.01); aO = np.arctan2(vO@np.array([1., 0, 0]), -(vO@np.array([0, 1., 0])))
linie('Naht1', (aO-.75-1.1*sm(.10, .30, tO)+.8*sm(.26, .38, tO))*.075, mn(tO-.055, .375-tO, bein)); linie('Naht2', (aO+.55+.9*sm(.12, .34, tO))*.075, mn(tO-.075, .36-tO, bein)); linie('Naht3', tO-.372-.03*np.cos(aO), bein)
bau('Schenkel', mn(.105-np.abs(tO-.215)*.80, (.62-np.abs(aO-1.55))*.075, bein), .005, .009)
# Knie
kv = -(vB[:, 1]); kx = ax-kn['LeftLeg'][0][0]; bau('Knie', mn(.046-np.abs(tB+.012)*.86, .040-np.abs(kx), .058-np.abs(kx)-np.abs(tB+.012)*.75, kv-.0), .013, .010, .004, saum=.0035, extra=nach(.010*np.clip(1-np.abs(kx)/.034, 0, 1), (0, -1, .1)))
# Schienbein und Wade
aB = np.arctan2(vB@np.array([1., 0, 0]), kv); bau('Schiene', mn(LB*.86-tB, tB-.055-.075*sm(.0, 1.5, np.abs(aB)), (1.75-np.abs(aB))*.06, bein), .009, .010, .003, nach(.012*sm(.13, .05, tB)+.011*np.clip(1-np.abs(aB)/.62, 0, 1), (0, -1, .3))); bau('Wade', mn(LB*.80-tB, tB-.085, (np.abs(aB)-1.92)*.06, bein), .006, .009, .002)
linie('Naht4', aB*.05, mn(tB-.11, LB*.78-tB, bein), .0016, .013)
linie('ArmNaht', (np.arctan2(vA@np.array([.7, 0, .7]), -vA[:, 1])-.75)*.045, mn(tA-.165, LA*.93-tA, np.where(ax > .2, .03, -.01)))
# ---------- Stiefel: Fuss aufblasen, neu vernetzen, glätten ----------
k = (z[T] < .135).all(1); be = np.unique(T[k]); zz = np.zeros(len(V), int); zz[be] = np.arange(len(be)); fo = objekt('Stiefel', S[be]+NS[be]*.0075, zz[T[k]], [M['platte'], M['glut'], M['dunkel']]); bpy.ops.object.select_all(action='DESELECT'); fo.select_set(True); bpy.context.view_layer.objects.active = fo
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.region_to_loop(); bpy.ops.mesh.edge_face_add(); bpy.ops.object.mode_set(mode='OBJECT'); r_ = fo.modifiers.new('r', 'REMESH'); r_.mode = 'VOXEL'; r_.voxel_size = .0035; bpy.ops.object.modifier_apply(modifier='r'); c_ = fo.modifiers.new('c', 'SMOOTH'); c_.factor = .5; c_.iterations = 22; bpy.ops.object.modifier_apply(modifier='c')
bm = bmesh.new(); bm.from_mesh(fo.data)
for v in bm.verts:
    if v.co.z < .012: v.co.z = -.006
for f in bm.faces:
    h_ = f.calc_center_median().z; f.material_index = 2 if h_ < .010 else 1 if h_ < .017 else 0; f.smooth = True
bm.to_mesh(fo.data); bm.free()
# ---------- Haare: Strähnen vom Scheitel, fallen über Kopf und Schultern ----------
bv = BVHTree.FromPolygons(S.tolist(), T[(z[T] > 1.15).all(1) & (ax[T] < .30).all(1)].tolist()); hc = Vector((0, -.052, 1.635)); RS = R[kopf_haut]; wurzeln = [p for p in RS if p[2] > 1.585 or p[1] > -.05]; HV, HT, HF = [], [], []
scheitel = .022
def straehne(p, lage, breit):
    p = Vector(p); s = 1 if p.x > scheitel else -1; aus = (p-hc).normalized(); q = p+aus*(.001+.005*lage); hinten = min(1, max(0, (p.y+.085)/.075)); r = Vector((s*(1.0-.80*hinten)+rnd.uniform(-.08, .08), -.12+1.1*hinten, .28-.25*hinten)); r = (r-aus*r.dot(aus)).normalized(); ende = (1.355 if p.y > -.05 else 1.40)+rnd.uniform(-.035, .035)-.015*lage; pts = [q.copy()]; ph = s*1.2+p.y*9+rnd.uniform(-.7, .7); am = rnd.uniform(.007, .011); la = rnd.uniform(.105, .130); weg = 0.
    for i in range(110):
        tief = min(1, weg/.12); r = r.lerp(Vector((0, 0, -1)), .08+.14*tief); g_ = .100 if q.z < 1.56 else .108; r.x -= 8*math.copysign(max(0, abs(q.x)-g_), q.x); r.y -= 6*max(0, q.y-.085); r.normalize(); q = q+r*.009; weg += .009; lo, nm, _, d = bv.find_nearest(q); ab = .008+.007*lage+.004*tief
        if lo is not None:
            hoehe = (q-lo).dot(nm); oben_ = ab+(.004 if q.z > 1.58 else .035 if q.z > 1.46 else .012)
            if hoehe < ab: q = q+nm*(ab-hoehe)
            elif hoehe > oben_ and d < .09: q = q-nm*(hoehe-oben_)*.5
        pts.append(q.copy())
        if q.z < ende: break
    for _ in range(3): pts = [pts[0]]+[(pts[i-1]+pts[i]*2+pts[i+1])/4 for i in range(1, len(pts)-1)]+[pts[-1]]
    n = len(pts); aussen_ = [(p_-hc).normalized().lerp(Vector((p_.x, p_.y+.04, 0)).normalized(), min(1, max(0, (1.63-p_.z)/.06))).normalized() for p_ in pts]; roh_ = []
    for i, p_ in enumerate(pts):
        u = i/(n-1); w = am*sm(.10, .55, u); a = ph+i*.009/la*6.283; ta = (pts[min(i+1, n-1)]-pts[max(i-1, 0)]).normalized(); qu = ta.cross(aussen_[i]).normalized(); roh_.append((p_+qu*math.sin(a)*w+aussen_[i]*(math.cos(a)+1)*w*.55, qu))
    br = breit*rnd.uniform(.85, 1.2); hell = rnd.uniform(.86, 1.10); b0 = len(HV); K = 26; ri_ = [rnd.uniform(-1, 1) for _ in range(K)]
    for i in range(n):
        u = i/(n-1); c, qu = roh_[i]; ta = (roh_[min(i+1, n-1)][0]-roh_[max(i-1, 0)][0]).normalized(); nn = ta.cross(qu).normalized()
        if nn.dot(aussen_[i]) < 0: nn = -nn
        qu2 = nn.cross(ta); b = br*min(1, .25+u*7)*(1-max(0, (u-.45)/.55)**1.8)+.0004; d_ = b*.34+.0006
        for j in range(K):
            a = j/K*6.283; ri2 = ri_[j]*.16*min(1, u*8); co, si = math.cos(a), math.sin(a); HV.append(c+qu2*co*b*(1+ri2*.3)+nn*(si*d_*(1+ri2)-abs(co)**2*b*.18)); oben = max(0, 1-u*1.6); g = .82+.22*ri_[j]*.8+.10*si; HF.append(tuple(min(1, max(0, k_*g*hell)) for k_ in (.80-.36*oben, .12+.07*oben, .54+.14*oben)))
    for i in range(n-1):
        for j in range(K): a = b0+i*K+j; b_ = b0+i*K+(j+1) % K; HT.append((a, b_, b_+K, a+K))
rnd.shuffle(wurzeln); print('Wurzeln', len(wurzeln))
# Kappe unter den Strähnen, damit die Kopfhaut nirgends durchscheint
fk = np.array([p for p in RS]); dk = np.full(len(S), 9.)
kn_ = np.where(z > 1.50)[0]
for i0 in range(0, len(kn_), 4000): j_ = kn_[i0:i0+4000]; dk[j_] = np.linalg.norm(S[j_][:, None]-fk[None], axis=2).min(1)
kap = objekt('Haarkappe', *platte(S, NS, T, np.minimum(.010-dk, .03), .0045, .006, .001)[:2], [M['haar']]); ka = kap.data.color_attributes.new('farbe', 'FLOAT_COLOR', 'POINT'); ka.data.foreach_set('color', np.tile(np.array([.30, .10, .42, 1], 'f4'), len(kap.data.vertices)))
for lage, anz, breit in ((0, 120, .017), (1, 120, .015), (2, 90, .0095)):
    for p in wurzeln[lage*120:lage*120+anz]: straehne(p, lage, breit)
hm = bpy.data.meshes.new('Haare'); hm.from_pydata([tuple(v) for v in HV], [], HT); hm.materials.append(M['haar']); hm.shade_smooth(); ca = hm.color_attributes.new('farbe', 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set('color', np.c_[np.array(HF), np.ones(len(HF))].astype('f4').ravel()); bpy.context.scene.collection.objects.link(bpy.data.objects.new('Haare', hm))

ORDNER = '/Users/konsti/Claude-Projekte/BuildRoyale-Blender/' if MAC else '/tmp/r/'
def ausgabe(name):
    bpy.ops.wm.save_as_mainfile(filepath=ORDNER+name+'.blend', compress=True)
    for n, o_r in (('v', (0, -5, 1.15)), ('s', (-3.4, -3.7, 1.25)), ('h', (0, 5, 1.2))): bild(f'{ORDNER}{n}.jpg', o_r, (0, -.03, .90), 88, (760, 1300), 64 if MAC else 14)
    bild(ORDNER+'k.jpg', (-.55, -1.7, 1.62), (0, -.05, 1.45), 80, (1000, 1000), 96 if MAC else 18)
if __name__ == '__main__' or MAC: ausgabe('Galaxia_Entwurf2')
