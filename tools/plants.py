# Rendert Fotoscan-Pflanzen als freigestellte Karten (Farbe x Umgebungsverdeckung), je Objekt eine Seitenansicht
import bpy, sys, os, json, math
from mathutils import Vector
SRC, OUT, a = sys.argv[-3:]; os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=f'{SRC}/{a}/{a}.blend'); sc = bpy.context.scene; log = {'objs': []}
bpy.ops.file.find_missing_files(directory=f'{SRC}/{a}')
for m in bpy.data.materials:
    if not m.use_nodes: continue
    nt = m.node_tree; out = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL' and n.is_active_output), None); b = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if not out: continue
    em = nt.nodes.new('ShaderNodeEmission'); tr = nt.nodes.new('ShaderNodeBsdfTransparent'); mx = nt.nodes.new('ShaderNodeMixShader'); ao = nt.nodes.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = .35; ao.samples = 6
    imgs = [n for n in nt.nodes if n.type == 'TEX_IMAGE' and n.image]; log.setdefault('mats', {})[m.name] = [n.image.name for n in imgs]
    src = b.inputs['Base Color'].links[0].from_socket if b and b.inputs['Base Color'].links else next((n.outputs['Color'] for n in imgs if 'diff' in n.image.name.lower() or 'col' in n.image.name.lower()), None)
    if src: nt.links.new(src, ao.inputs['Color'])
    nt.links.new(ao.outputs['Color'], em.inputs['Color'])
    al = b.inputs['Alpha'].links[0].from_socket if b and b.inputs['Alpha'].links else next((n.outputs['Color'] for n in imgs if 'alpha' in n.image.name.lower()), None)
    if al: nt.links.new(al, mx.inputs[0])
    else: mx.inputs[0].default_value = 1
    nt.links.new(tr.outputs[0], mx.inputs[1]); nt.links.new(em.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], out.inputs['Surface'])
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = False; sc.cycles.device = 'CPU'; sc.cycles.transparent_max_bounces = 48; sc.cycles.max_bounces = 0
sc.render.film_transparent = True; sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'; sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; sc.render.use_compositing = False; sc.render.use_sequencer = False
def alls(lc, r):
    r.append(lc)
    for c in lc.children: alls(c, r)
    return r
for lc in alls(bpy.context.view_layer.layer_collection, []): lc.exclude = False; lc.hide_viewport = False; lc.collection.hide_render = False; lc.collection.hide_viewport = False
obs = [o for o in bpy.data.objects if o.type in ('MESH', 'CURVE') and o.name in bpy.context.view_layer.objects]
for o in bpy.data.objects: o.hide_render = True
dg = bpy.context.evaluated_depsgraph_get(); c = []
for o in obs:
    d = o.dimensions; log['objs'].append([o.name, [round(x, 2) for x in d], len(o.data.vertices) if o.type == 'MESH' else 0, [m.type for m in o.modifiers]])
    if 'LOD' in o.name and 'LOD0' not in o.name: continue
    c.append(o)
c.sort(key=lambda o: -o.dimensions.z); c = c[:6]
cam = bpy.data.objects.new('K', bpy.data.cameras.new('K')); sc.collection.objects.link(cam); cam.data.type = 'ORTHO'; sc.camera = cam; cam.hide_render = False; cam.data.clip_end = 1000
tree = a in ('fir_tree_01', 'pine_sapling_medium', 'tree_small_02', 'jacaranda_tree'); log['out'] = []
for i, o in enumerate(c):
    o.hide_render = False
    bb = [o.matrix_world @ Vector(v) for v in o.bound_box]; lo = Vector([min(v[k] for v in bb) for k in range(3)]); hi = Vector([max(v[k] for v in bb) for k in range(3)]); m = (lo + hi) / 2; h = hi.z - lo.z; w = max(hi.x - lo.x, hi.y - lo.y)
    if h < .02 or w < .02: o.hide_render = True; continue
    for v, yaw in enumerate((0, 90) if tree else (0,)):
        s = max(w, h) * 1.02; cam.data.ortho_scale = s; r = 1024 if tree else 768; k = min(w * 1.02, s) / s
        sc.render.resolution_x = max(64, int(r * k)) if h >= w else r; sc.render.resolution_y = r if h >= w else max(64, int(r * h * 1.02 / s))
        y = math.radians(yaw); cam.location = m + Vector((math.sin(y), -math.cos(y), 0)) * 60; cam.rotation_euler = (math.pi / 2, 0, y)
        f = f'{a}_{i}_{v}.png'; sc.render.filepath = f'{OUT}/{f}'; bpy.ops.render.render(write_still=True); log['out'].append([f, o.name, round(w, 3), round(h, 3)])
    o.hide_render = True
json.dump(log, open(f'{OUT}/{a}.json', 'w'), indent=1)
