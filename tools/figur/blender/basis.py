# Gemeinsame Grundlage: MPFB laden, Mensch erzeugen, Bild machen
import bpy, sys, importlib, math, os
import addon_utils
MAC = sys.platform == 'darwin'
def start():
    if MAC:  # laufendes Blender des Nutzers: nur die offene Szene leeren, keine Einstellungen anfassen
        for d in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.lights, bpy.data.cameras, bpy.data.armatures):
            for q in list(d): d.remove(q)
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if 'user_default' not in [r.module for r in bpy.context.preferences.extensions.repos]:
        r = bpy.context.preferences.extensions.repos.new(name='user_default', module='user_default')
    addon_utils.enable('bl_ext.user_default.mpfb', default_set=True)
def hol(pfad, name):
    for m in list(sys.modules):
        if m.endswith(pfad): return getattr(importlib.import_module(m), name)
    raise ValueError(pfad)
def mensch(werte, ziele=()):
    HS = hol('mpfb.services.humanservice', 'HumanService'); TS = hol('mpfb.services.targetservice', 'TargetService'); HP = hol('mpfb.entities.objectproperties', 'HumanObjectProperties'); LS = hol('mpfb.services.locationservice', 'LocationService')
    o = HS.create_human()
    for k, v in werte.items(): HP.set_value(k, v, entity_reference=o)
    TS.reapply_macro_details(o)
    for z, w in ziele: TS.load_target(o, os.path.join(LS.get_mpfb_data('targets'), z + '.target.gz'), weight=w)
    return o
def bild(datei, ort, ziel, brenn=70, gr=(900, 1200), samples=24):
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = samples; s.cycles.device = 'GPU' if MAC else 'CPU'; s.cycles.use_denoising = True; s.render.resolution_x, s.render.resolution_y = gr; s.view_settings.view_transform = 'AgX'; s.view_settings.look = 'AgX - Medium High Contrast'
    if not s.world: s.world = bpy.data.worlds.new('w')
    s.world.use_nodes = True; s.world.node_tree.nodes['Background'].inputs[0].default_value = (.06, .07, .12, 1); s.world.node_tree.nodes['Background'].inputs[1].default_value = .8
    if 'Haupt' not in bpy.data.objects:
        for n, p, e, g in (('Haupt', (-2.2, -3, 3.4), 260, 1.4), ('Kante', (2.4, 2.4, 2.6), 300, 1), ('Fuell', (3, -2.5, 1.2), 70, 2)):
            l = bpy.data.lights.new(n, 'AREA'); l.energy = e; l.size = g; ob = bpy.data.objects.new(n, l); s.collection.objects.link(ob); ob.location = p; from mathutils import Vector; ob.rotation_euler = (Vector((0, 0, 1.1)) - Vector(p)).to_track_quat('-Z', 'Y').to_euler()
    from mathutils import Vector
    k = bpy.data.objects.get('Kam') or bpy.data.objects.new('Kam', bpy.data.cameras.new('Kam'))
    if k.name not in s.collection.objects: s.collection.objects.link(k)
    k.data.lens = brenn; k.location = ort; k.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat('-Z', 'Y').to_euler(); s.camera = k; s.render.filepath = datei; s.render.image_settings.file_format = 'JPEG'; bpy.ops.render.render(write_still=True)
