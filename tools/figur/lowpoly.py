import bpy, bmesh, numpy as np, sys
D = sys.argv[-2]; O = sys.argv[-1]
for n, name, tris in (('soldat', 'soldat', 11000), ('soldat', 'soldat_fern', 2600), ('gewehr', 'gewehr', 3600), ('flinte', 'flinte', 1800), ('hacke', 'hacke', 900), ('sack', 'sack', 260), ('rad', 'rad', 700)):
    bpy.ops.wm.read_factory_settings(use_empty=True); z = np.load(f'{D}/{n}.npz'); me = bpy.data.meshes.new(n); me.from_pydata(z['v'].astype(float).tolist(), [], z['t'].tolist()); me.update(); o = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # kleine Innenschalen entfernen
    seen = set(); isl = []
    for v in bm.verts:
        if v in seen: continue
        st = [v]; seen.add(v); k = []
        while st:
            u = st.pop(); k.append(u)
            for e in u.link_edges:
                w = e.other_vert(u)
                if w not in seen: seen.add(w); st.append(w)
        isl.append(k)
    big = max(map(len, isl)); bmesh.ops.delete(bm, geom=[v for k in isl if len(k) < 60 for v in k], context='VERTS')
    bm.to_mesh(me); bm.free()
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = tris / len(me.polygons); bpy.ops.object.modifier_apply(modifier='d')
    for p in me.polygons: p.use_smooth = True
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.0035, area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
    me.calc_loop_triangles(); uv = me.uv_layers.active.data; nn = [v.normal[:] for v in me.vertices]
    with open(f'{O}/{name}.txt', 'w') as f:
        f.write(f'{len(me.loop_triangles)}\n')
        for t in me.loop_triangles: f.write(' '.join('%.5f %.5f %.5f %.4f %.4f %.4f %.5f %.5f' % (*me.vertices[v].co, *nn[v], *uv[l].uv) for v, l in zip(t.vertices, t.loops)) + '\n')
    print('FERTIG', name, len(me.loop_triangles))
