class_name PruefFernbild
extends RefCounted
# Fotografiert alle Baumarten ohne Licht vor durchsichtigem Grund (--test=fernbild). tools/fernbild.py setzt daraus tex/fern.png zusammen. Danach eine Reihe im Tageslicht zum Anschauen.
static func lauf(p: Pruef) -> void:
	var m := p.m; var sv := SubViewport.new(); sv.own_world_3d = true; sv.transparent_bg = true; sv.size = Vector2i(960, 960); sv.msaa_3d = Viewport.MSAA_8X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; m.add_child(sv); m.get_viewport().disable_3d = true
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; sv.add_child(c); c.make_current(); var sh := Shader.new(); sh.code = (load("res://shaders/laub.gdshader") as Shader).code.replace("render_mode cull_disabled, specular_disabled;", "render_mode cull_disabled, unshaded, fog_disabled;"); var i0 := sh.code.rfind("	ALBEDO"); sh.code = sh.code.substr(0, i0) + "	ALBEDO = a.rgb * COLOR.rgb * ton * mix(.45, 1., ao);\n}\n"; var i := 0
	for a: Array in Natur.arten():
		var h: float = (a[0] as Mesh).get_aabb().end.y; var mi := MeshInstance3D.new(); mi.mesh = a[0]; var q := ((a[0] as Mesh).surface_get_material(0) as ShaderMaterial).duplicate() as ShaderMaterial; q.shader = sh; q.set_shader_parameter("wind", 0.0); mi.material_override = q; sv.add_child(mi); c.size = a[3]; c.position = Vector3(0, float(a[3]) * .5 - float(a[3]) * .01, 60); c.far = 200; await p.warte(4); await RenderingServer.frame_post_draw
		var b := sv.get_texture().get_image(); b.convert(Image.FORMAT_RGBA8); var br := int(960.0 * float(a[2]) / float(a[3])); b = b.get_region(Rect2i(480 - br / 2, 0, br, 960)); b.save_png("%s/fb_%d.png" % [p.aus, i]); print("FERNBILD ", a[1], " Höhe %.1f von %.1f, %d Dreiecke" % [h, a[3], (a[0] as Mesh).get_faces().size() / 3]); mi.queue_free(); i += 1
	sv.queue_free(); m.get_viewport().disable_3d = false
