class_name Modelle
# Harte Modelle laden. Liegt ein fertiges CC0-Modell als modelle/cc0/<name>.glb bereit, wird es benutzt, sonst das eingebaute aus teile/.
# Welche Dateien wohin gehören, wie groß und wie gedreht sie sein müssen: docs/ASSETS.md
static var _m := {}
static var _s := {}
const CC0 := "res://modelle/cc0/%s.glb"
static func fremd(id: String) -> bool: return ResourceLoader.exists(CC0 % id)
static func netz(id: String) -> Mesh: # id mit Zusatz: kopter_r, flieger_p …
	if _m.has(id): return _m[id]
	var m: Mesh = _aus_glb(id) if fremd(id) else null
	if m == null: m = _roh(id); m.surface_set_material(0, scheibe() if id.ends_with("_g") else stoff(id.get_slice("_", 0)))
	_m[id] = m; return m
static func _roh(id: String) -> ArrayMesh: # Format wie in tools/modelle/werk.py: Anzahl, Ort, Normale, Tangente, UV, Index
	var roh := FileAccess.get_file_as_bytes("res://teile/%s.dat" % id); var d := roh.slice(4).decompress(roh.decode_s32(0), FileAccess.COMPRESSION_DEFLATE); var nv := d.decode_s32(0); var ni := d.decode_s32(4); var o := 12; var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_NORMAL] = d.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_TANGENT] = d.slice(o, o + nv * 16).to_float32_array(); o += nv * 16; a[Mesh.ARRAY_TEX_UV] = d.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8; a[Mesh.ARRAY_INDEX] = d.slice(o, o + ni * 4).to_int32_array()
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return am
static func stoff(id: String) -> Material:
	if _s.has(id): return _s[id]
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/modell.gdshader"); for k: String in ["c.jpg", "n.jpg", "m.png"]: s.set_shader_parameter(k[0], load("res://teile/%s_%s" % [id, k]))
	s.set_shader_parameter("rausch", Mats.rausch()); s.set_shader_parameter("korn", {flieger = .12, kopter = .03}.get(id, .08)); s.set_shader_parameter("klar", 1.0 if id == "kopter" else 0.0); _s[id] = s; return s
static func scheibe() -> Material: # getöntes, spiegelndes Glas
	if not _s.has("scheibe"): var g := StandardMaterial3D.new(); g.albedo_color = Color(.045, .06, .075, .42); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.roughness = .05; g.metallic = .1; g.metallic_specular = 1.0; _s.scheibe = g
	return _s.scheibe
static func _aus_glb(id: String) -> Mesh: # alle Teilnetze der Datei zu einem Netz zusammenlegen, Lage und Größe aus der Datei
	var p := load(CC0 % id) as PackedScene; if p == null: return null
	var w := p.instantiate(); var am := ArrayMesh.new()
	for n: Node in ([w] as Array[Node]) + w.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D; if mi == null or mi.mesh == null: continue
		var t := Transform3D.IDENTITY; var q: Node = mi; while q is Node3D: t = (q as Node3D).transform * t; q = q.get_parent()
		for i in mi.mesh.get_surface_count(): var st := SurfaceTool.new(); st.append_from(mi.mesh, i, t); st.commit(am); am.surface_set_material(am.get_surface_count() - 1, mi.get_active_material(i))
	w.free(); return am if am.get_surface_count() else null
static func knoten(id: String, weit := 0.0, schatten := true) -> MeshInstance3D:
	var k := MeshInstance3D.new(); k.mesh = netz(id); k.visibility_range_end = weit; if not schatten: k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return k
static func rotorscheibe(r: float, blaetter: float, spitze: Color, tempo := 31.0) -> MeshInstance3D: # verwischter Kreis bei hoher Drehzahl, liegt in der xz-Ebene; Stärke über "st"
	if not _s.has("wisch"): var sh := Shader.new(); sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;\nuniform float st=0.; uniform float n=3.; uniform float tempo=31.; uniform vec3 spitze : source_color=vec3(.75,.58,.2);\nvoid fragment(){ vec2 p=(UV-.5)*2.; float r=length(p); float w=atan(p.y,p.x); float s=.5+.5*sin(w*n+TIME*tempo); ALBEDO=mix(vec3(.035),spitze,smoothstep(.90,.92,r)*step(r,.98)); ALPHA=st*(.10+.16*s*s)*smoothstep(1.,.97,r)*smoothstep(.02,.12,r); }"; _s.wisch = sh
	var m := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(r, r) * 2.0; m.mesh = pm; var sm := ShaderMaterial.new(); sm.shader = _s.wisch; sm.set_shader_parameter("n", blaetter); sm.set_shader_parameter("spitze", spitze); sm.set_shader_parameter("tempo", tempo); m.material_override = sm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visible = false; return m
