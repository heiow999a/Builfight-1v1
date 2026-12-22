import bpy, bmesh, numpy as np, sys, glob, os
D, O = sys.argv[-2:]
def schreib(o, name):
    me = o.data; me.calc_loop_triangles(); uv = np.zeros(len(me.loops)*2, 'f4'); me.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 2); co = np.zeros(len(me.vertices)*3, 'f4'); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); no = np.zeros(len(me.vertices)*3, 'f4'); me.vertices.foreach_get('normal', no); no = no.reshape(-1, 3)
    n = len(me.loop_triangles); tv = np.zeros(n*3, 'i4'); me.loop_triangles.foreach_get('vertices', tv); tl = np.zeros(n*3, 'i4'); me.loop_triangles.foreach_get('loops', tl)
    np.savez_compressed(f'{O}/{name}.npz', d=np.c_[co[tv], no[tv], uv[tl]].astype('f4').reshape(n, 3, 8)); print('FERTIG', name, n, flush=True)
for f in sorted(glob.glob(f'{D}/*.npz')):
    n = os.path.basename(f)[:-4]; tris = 6800 if n[0] == 's' and n[1].isdigit() else 1100 if n[0] == 'h' else 2600 if n[0] == 'g' else 8000 if n in ('flieger','kopter') else 6500 if n == 'quad' else 1500 if n == 'qrad' else 3200
    bpy.ops.wm.read_factory_settings(use_empty=True); z = np.load(f); v = z['v'].astype('f4')/6500; t = np.cumsum(z['t'], axis=0); me = bpy.data.meshes.new(n); me.from_pydata(v.tolist(), [], t.tolist()); me.update(); o = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); seen = set(); isl = []
    for a in bm.verts:
        if a in seen: continue
        st = [a]; seen.add(a); k = []
        while st:
            u = st.pop(); k.append(u)
            for e in u.link_edges:
                w = e.other_vert(u)
                if w not in seen: seen.add(w); st.append(w)
        isl.append(k)
    bmesh.ops.delete(bm, geom=[a for k in isl if len(k) < 24 for a in k], context='VERTS'); bm.to_mesh(me); bm.free()
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, tris/len(me.polygons)); bpy.ops.object.modifier_apply(modifier='d')
    for p in me.polygons: p.use_smooth = True
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.004, area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT'); schreib(o, n)
    if n[0] == 's' and n[1].isdigit(): m = o.modifiers.new('d', 'DECIMATE'); m.ratio = 1500/len(me.polygons); bpy.ops.object.modifier_apply(modifier='d'); schreib(o, n+'f')
