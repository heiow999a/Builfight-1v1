import bpy, sys, os, json
SRC, OUT = sys.argv[-2:]; os.makedirs(OUT, exist_ok=True)
T = dict(concrete_road_barrier_02=900, wooden_military_crate=1800, old_military_crate=1500, ammo_box=1200, metal_jerrycan_green=1300, barrel_03=1000, Barrel_01=1000, barrel_stove=1800, wooden_crate_02=1500, cement_bag=844, covered_car=4500, old_tyre=900, old_bed_frame=3500, cardboard_box_01=900, namaqualand_boulder_05=1100, boulder_01=1300, dead_tree_trunk=1000, bolt_action_rifle_7_62=5000, service_pistol=3500, utility_box_01=1200)
S = dict(bolt_action_rifle_7_62=1024, covered_car=1024, boulder_01=1024, concrete_road_barrier_02=1024)
info = {}
for a in sorted(os.listdir(SRC)):
    p = f'{SRC}/{a}/{a}.gltf'
    if not os.path.exists(p): continue
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=p)
    ms = [o for o in bpy.data.objects if o.type == 'MESH']
    for o in bpy.data.objects: o.select_set(o.type == 'MESH')
    bpy.context.view_layer.objects.active = ms[0]
    if len(ms) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    n = sum(len(f.vertices) - 2 for f in o.data.polygons)
    if a in T and n > T[a] * 1.1:
        m = o.modifiers.new('d', 'DECIMATE'); m.ratio = T[a] / n; bpy.ops.object.modifier_apply(modifier='d')
    vs = [v.co for v in o.data.vertices]; lo = [min(v[i] for v in vs) for i in range(3)]; hi = [max(v[i] for v in vs) for i in range(3)]
    cx, cy = (lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2
    for v in o.data.vertices: v.co.x -= cx; v.co.y -= cy; v.co.z -= lo[2]
    s = S.get(a, 512)
    for im in bpy.data.images:
        if im.size[0] > s: im.scale(s, s)
    o.name = a
    for x in list(bpy.data.objects):
        if x != o: bpy.data.objects.remove(x)
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{a}.glb', export_format='GLB', export_image_format='JPEG', export_jpeg_quality=85, export_animations=False)
    info[a] = dict(tris=n, out=sum(len(f.vertices) - 2 for f in o.data.polygons), dim=[round(hi[i] - lo[i], 3) for i in range(3)])
json.dump(info, open(f'{OUT}/info.json', 'w'), indent=1)
