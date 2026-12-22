#!/usr/bin/env python3
"""Baut Skins komplett neu: Form (sdf.c, neu.h, ruestung.h) -> Netz -> vereinfachen -> Texturen backen -> teile/*.dat + Bilder.
Aufruf im Ordner tools/figur:  python3 skins_bauen.py s08 s09 s19 s20      (braucht: gcc, pip install numpy pillow scikit-image bpy)
Texturgrenzen: Farbe 1024, Relief+Rauheit 1024 (Rüstungen) oder 512, Masken 512. Netz nah 13500 (Rüstungen) oder 6800, fern 1500 Dreiecke."""
import sys, os, subprocess, json, struct, zlib, numpy as np
from PIL import Image
from skimage import measure
HIER = os.path.dirname(os.path.abspath(__file__)); os.chdir(HIER); T = '/tmp/skins'; os.makedirs(T, exist_ok=True); ZIEL = os.path.join(HIER, '../../teile'); RUEST = {8, 9, 19, 20}
subprocess.run('gcc -O3 -march=native -ffast-math -fopenmp -DTEILE -o /tmp/sdf sdf.c -lm', shell=True, check=True, stderr=subprocess.DEVNULL)
# Hautgewichte und Netzformat aus den vorhandenen Werkzeugen übernehmen
quelle = open('packen2.py').read().replace("'/home/claude/gfig2'", repr(T)).replace("'/home/claude/gd/teile'", repr(ZIEL)); quelle = quelle[:quelle.index('def eins(n)')].replace('ROCK={6,', 'ROCK={6,8,')
quelle = quelle.replace("kopf=(y>1.575)&(np.abs(x)<.23)&(z<.34)", "kopf=(y>1.575)&(np.abs(x)<(np.where(y>1.72,.23,.13) if n in (8,9,19,20) else .23))&(z<.34)"); exec(quelle)
_alt = gewicht
def gewicht(p, n):  # Rüstungsteile starr an einen Knochen hängen, sonst ziehen Stacheln Häute
    o, w = _alt(p, n)
    if n not in RUEST: return o, w
    W = np.zeros((len(p), len(B))); np.put_along_axis(W, o, w, 1); x, y, z = p.T; ax = np.abs(x); r = np.hypot(y - 1.49, z - .068); ix = B.index
    def setz(maske, teile):
        for s, links in ((x > 0, x <= 0),):
            for m, seite in ((maske & s, 'Right'), (maske & links, 'Left')):
                W[m] = 0
                for name, a in teile: W[m, ix(name if name.startswith(('Sp', 'Hi')) else seite + name)] = a
    schulter = (ax > .160) & (ax < .43) & (y > 1.40) & ((r > .074) & (ax < .33) | (r > .105)) & ~((ax < .30) & (y < 1.44) & (z < .0)); setz(schulter, [('Spine2', .30), ('Shoulder', .45), ('Arm', .25)])
    setz((ax >= .39) & (ax < .60) & (r > .066), [('ForeArm', 1.)])
    d = np.hypot(ax - .100, z - .0); oben = .665 if n == 19 else .72; setz((y > .43) & (y < oben) & (d < .155) & ((d > .080) | (z < -.045)) & (z < .06), [('Leg', 1.)])
    o = np.argsort(-W, axis=1)[:, :4]; w = np.take_along_axis(W, o, 1); return o, w / (w.sum(1, keepdims=True) + 1e-9)
def grob(n, voxel):
    i = int(n[1:]); r = subprocess.run(['/tmp/sdf', 'gitter', str(100 + i), str(voxel), '/tmp/g.raw'], capture_output=True, text=True).stdout.split(); d = list(map(int, r[:3])); o = np.array(list(map(float, r[3:6])))
    v, t, _, _ = measure.marching_cubes(np.clip(np.fromfile('/tmp/g.raw', 'f4').reshape(d), -1, 1), 0, spacing=(voxel,) * 3); return v + o, t[:, ::-1]
def leicht(n, v, t, nah, fern):
    import bpy, bmesh
    bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new(n); me.from_pydata(v.tolist(), [], t.tolist()); me.update(); o = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); seen = set(); weg = []
    for a in bm.verts:
        if a in seen: continue
        st = [a]; seen.add(a); k = []
        while st:
            u = st.pop(); k.append(u)
            for e in u.link_edges:
                w = e.other_vert(u)
                if w not in seen: seen.add(w); st.append(w)
        if len(k) < 60: weg += k
    bmesh.ops.delete(bm, geom=weg, context='VERTS'); bm.to_mesh(me); bm.free()
    def schreib(name):
        me = o.data; me.calc_loop_triangles(); uv = np.zeros(len(me.loops) * 2, 'f4'); me.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 2); co = np.zeros(len(me.vertices) * 3, 'f4'); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); no = np.zeros(len(me.vertices) * 3, 'f4'); me.vertices.foreach_get('normal', no); no = no.reshape(-1, 3)
        k = len(me.loop_triangles); tv = np.zeros(k * 3, 'i4'); me.loop_triangles.foreach_get('vertices', tv); tl = np.zeros(k * 3, 'i4'); me.loop_triangles.foreach_get('loops', tl); np.savez_compressed(f'{T}/{name}.npz', d=np.c_[co[tv], no[tv], uv[tl]].astype('f4').reshape(k, 3, 8))
    def runter(ziel): m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, ziel / len(o.data.polygons)); bpy.ops.object.modifier_apply(modifier='d')
    def verdecktes_weg():  # Flächen, die man von keiner Seite sieht, kosten sonst Dreiecke und Textur
        from mathutils.bvhtree import BVHTree; from mathutils import Vector
        bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); bm.normal_update(); bv = BVHTree.FromBMesh(bm); weg = []; k = np.arange(48) + .5; ph = k * 2.399963; zz = 1 - 2 * k / 48; ri = [Vector((np.sqrt(1 - q * q) * np.cos(w), q, np.sqrt(1 - q * q) * np.sin(w))) for q, w in zip(zz, ph)]
        for f in bm.faces:
            c = f.calc_center_median() + f.normal * .0015; frei = 0
            for d in ri:
                if d.dot(f.normal) > .08 and bv.ray_cast(c, d, .9)[0] is None: frei += 1; break
            if not frei: weg.append(f)
        bmesh.ops.delete(bm, geom=weg, context='FACES'); lose = [v for v in bm.verts if not v.link_faces]; bmesh.ops.delete(bm, geom=lose, context='VERTS'); bm.to_mesh(o.data); bm.free(); return len(weg)
    runter(nah * 1.7); w = verdecktes_weg(); runter(nah); w += verdecktes_weg()
    for p in o.data.polygons: p.use_smooth = True
    import xatlas
    me = o.data; co = np.zeros(len(me.vertices) * 3, 'f4'); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); fi = np.zeros(len(me.polygons) * 3, 'i4'); me.polygons.foreach_get('vertices', fi); fi = fi.reshape(-1, 3)
    # Kopf größer in die Textur legen: Gesicht doppelt, übriger Kopf 1,4-fach
    m = np.array([0, 1.69, .03]); g = np.clip((co[:, 1] - 1.57) / .03, 0, 1) * np.clip((1.86 - co[:, 1]) / .05, 0, 1) * np.clip((.13 - np.abs(co[:, 0])) / .03, 0, 1); vo = g * np.clip((.02 - co[:, 2]) / .04, 0, 1); co2 = m + (co - m) * (1 + .4 * g + .7 * vo)[:, None]
    at = xatlas.Atlas(); at.add_mesh(co2.astype('f4'), fi.astype('u4')); ch = xatlas.ChartOptions(); ch.max_cost = 6.0; ch.normal_deviation_weight = 1.2; ch.normal_seam_weight = 1.0; ch.straightness_weight = 3.0; ch.max_iterations = 4; pk = xatlas.PackOptions(); pk.padding = 3; pk.resolution = 1024; pk.bilinear = True; at.generate(chart_options=ch, pack_options=pk); vm, ix, uv = at[0]
    if at.atlas_count > 1:  # passt nicht auf einen Bogen: alles gleichmäßig verkleinern
        for tpu in (300, 270, 240, 210, 185, 165, 145, 125):
            at = xatlas.Atlas(); at.add_mesh(co2.astype('f4'), fi.astype('u4')); pk.texels_per_unit = tpu; at.generate(chart_options=ch, pack_options=pk); vm, ix, uv = at[0]
            if at.atlas_count == 1: break
    print('  ', n, 'verdeckt entfernt', w, 'Inseln', at.chart_count, 'Bogen genutzt %.0f %%' % (at.utilization * 100), 'Punkte je Meter', round(at.texels_per_unit)); ul = me.uv_layers.new(name='uv').data; ul.foreach_set('uv', uv[ix.reshape(-1)].astype('f4').reshape(-1)); schreib(n); runter(fern); schreib(n + 'f')
def backen(n):
    i = int(n[1:]); d = np.load(f'{T}/{n}.npz')['d']; np.savetxt(f'{T}/{n}.txt', d.reshape(-1, 24), fmt='%.5f', header=str(len(d)), comments=''); subprocess.run(['/tmp/sdf', 'backen', str(100 + i), f'{T}/{n}.txt', '1024', f'{T}/{n}'], check=True)
    c, no, r = [np.asarray(Image.open(f'{T}/{n}_{k}.ppm')).astype('f4') for k in 'cnr']; em, ef = [np.asarray(Image.open(f'{T}/{n}_{k}.pgm')).astype('f4') for k in 'eb']; r /= 255; c = c * (1 - (1 - em[..., None] / 255) * (1 - (.35 + .65 * r[..., :1] ** .8)))
    ng = 1024 if i in RUEST else 512; Image.fromarray(c.clip(0, 255).astype('u1')).save(f'{ZIEL}/{n}_c.jpg', quality=93, subsampling=0)
    Image.fromarray(np.dstack([no[..., 0], no[..., 1], r[..., 1] * 255]).astype('u1')).resize((ng, ng), Image.BOX).save(f'{ZIEL}/{n}_n.jpg', quality=93, subsampling=0); Image.fromarray(np.dstack([r[..., 2] * 255, em, ef]).clip(0, 255).astype('u1')).resize((512, 512), Image.BOX).save(f'{ZIEL}/{n}_m.png')
for n in sys.argv[1:]:
    v, t = grob(n, .0054 if int(n[1:]) in RUEST else .0092); leicht(n, v, t, 13500 if int(n[1:]) in RUEST else 6800, 1500); backen(n); print(n, netz(n, n), netz(n + 'f', n + 'f'), flush=True)
