"""Hilfslauf von ins_spiel.py: backt EIN Bild (farbe, normal, ao, rau, met, glut, eff) vom Hoch- aufs Tiefpoly"""
import bpy, sys, os, json, numpy as np
ID, TMP, art, g, samp = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5]); F = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'spiel_werte.json')))[ID]
bpy.ops.wm.open_mainfile(filepath=TMP+'.blend'); sc = bpy.context.scene; hi, lo = bpy.data.objects['Hoch'], bpy.data.objects['Spiel']; zm = bpy.data.materials['Ziel']; tn = zm.node_tree.nodes.new('ShaderNodeTexImage'); zm.node_tree.nodes.active = tn
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False; sc.cycles.samples = samp; sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; b = sc.render.bake; b.use_selected_to_active = True; b.cage_extrusion = .012; b.max_ray_distance = .030; b.margin = 8
bpy.ops.object.select_all(action='DESELECT'); hi.select_set(True); lo.select_set(True); bpy.context.view_layer.objects.active = lo; im = bpy.data.images.new(art, g, g, float_buffer=art in ('farbe', 'strahl')); im.colorspace_settings.name = 'Non-Color'; tn.image = im
if art not in ('normal', 'ao'):
    for m in bpy.data.materials:
        if m is zm or not m.use_nodes or 'Principled BSDF' not in m.node_tree.nodes: continue
        nt = m.node_tree; p = nt.nodes['Principled BSDF']; out = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'); em = nt.nodes.new('ShaderNodeEmission'); mn = m.name.split('.')[0]; em.inputs[1].default_value = 1
        if art == 'strahl':  # wirkliches Leuchten: Farbe mal Stärke
            mu = nt.nodes.new('ShaderNodeVectorMath'); mu.operation = 'SCALE'
            for s, z in ((p.inputs['Emission Color'], mu.inputs[0]), (p.inputs['Emission Strength'], mu.inputs['Scale'])):
                if s.links: nt.links.new(s.links[0].from_socket, z)
                else: z.default_value = tuple(s.default_value)[:3] if s.type == 'RGBA' else s.default_value
            nt.links.new(mu.outputs[0], em.inputs[0])
        elif art in ('eff', 'glut'): em.inputs[0].default_value = (F['effekt' if art == 'eff' else 'glut'].get(mn, 0),)*3+(1,)
        else:
            s = p.inputs[{'farbe': 'Base Color', 'rau': 'Roughness', 'met': 'Metallic'}[art]]
            if s.links: nt.links.new(s.links[0].from_socket, em.inputs[0])
            else: v = s.default_value; em.inputs[0].default_value = tuple(v) if art == 'farbe' else (v, v, v, 1)
        nt.links.new(em.outputs[0], out.inputs[0])
bpy.ops.object.bake(type={'normal': 'NORMAL', 'ao': 'AO'}.get(art, 'EMIT')); a = np.zeros(g*g*4, 'f4'); im.pixels.foreach_get(a); np.save(f'{TMP}_{art}.npy', a.reshape(g, g, 4)[::-1, :, :3].astype('f2'))
