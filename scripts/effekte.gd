class_name Effekte
extends Node3D
# Trümmer, Funken, Explosionen und Kamerawackeln. Alles kommt aus festen Vorräten: je Baustoff ein MultiMesh (ein Zeichenaufruf),
# dazu feste Zahl an Rauch- und Feuerknoten. Kommt mehr dazu, als hineinpasst, wird das Älteste überschrieben, nie etwas neu angelegt.
const ART := {holz = ["bauholz", Vector3(.10, .62, .04)], ziegel = ["ziegelwand", Vector3(.24, .12, .15)], metall = ["rostblech", Vector3(.34, .42, .02)], funke = ["", Vector3(.018, .018, .11)]}
const VORRAT := [36, 64, 96] # Stücke je Baustoff bei Performance, Balanced, Quality
const FALL := 13.0
class Haufen: # ein Vorrat gleicher Stücke
	var mm := MultiMesh.new(); var knoten := MultiMeshInstance3D.new(); var n := 0; var i := 0; var aktiv := 0; var puffer := PackedFloat32Array(); var funke := false; var hoch := .1
	var p: PackedVector3Array; var v: PackedVector3Array; var ax: PackedVector3Array; var wi: PackedFloat32Array; var om: PackedFloat32Array; var t: PackedFloat32Array; var y: PackedFloat32Array; var g: PackedFloat32Array
	func _init(zahl: int, m: Mesh, h: float) -> void:
		n = zahl; hoch = h; mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = n; puffer.resize(n * 12); mm.custom_aabb = AABB(Vector3(-900, -60, -900), Vector3(1800, 500, 1800)); knoten.multimesh = mm; knoten.visible = false; knoten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for a: String in ["p", "v", "ax"]: var x := PackedVector3Array(); x.resize(n); set(a, x)
		for a: String in ["wi", "om", "t", "y", "g"]: var x := PackedFloat32Array(); x.resize(n); set(a, x)
	func dazu(ort: Vector3, tempo: Vector3, boden: float, dauer: float, gr: float) -> void:
		if t[i] <= 0: aktiv += 1
		p[i] = ort; v[i] = tempo; y[i] = boden; t[i] = dauer; g[i] = gr; wi[i] = randf() * TAU; om[i] = randf_range(-11, 11); ax[i] = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1.01)).normalized(); i = (i + 1) % n
	func takt(dt: float) -> void:
		if aktiv <= 0:
			if knoten.visible: knoten.visible = false
			return
		knoten.visible = true
		for k in n:
			if t[k] <= 0: continue
			t[k] -= dt; var o := k * 12
			if t[k] <= 0:
				aktiv -= 1; for q in 12: puffer[o + q] = 0.0
				continue
			var w := v[k]; w.y -= FALL * dt * (.35 if funke else 1.0); var z := p[k] + w * dt; var b: Basis
			if funke:
				var l := w.length(); b = Basis.looking_at(w / l if l > .1 else Vector3.DOWN, Vector3.UP if absf(w.y) < l * .98 else Vector3.RIGHT)
				if z.y < y[k]: t[k] = minf(t[k], .02)
			else:
				if z.y < y[k] + hoch: # aufschlagen, einmal hüpfen, dann liegen bleiben
					z.y = y[k] + hoch; om[k] *= .35
					if w.y < -1.6: w = Vector3(w.x * .55, -w.y * .28, w.z * .55)
					else: w = Vector3.ZERO; om[k] = 0.0
				wi[k] += om[k] * dt; b = Basis(ax[k], wi[k])
			v[k] = w; p[k] = z; b = b.scaled_local(Vector3.ONE * g[k] * minf(1.0, t[k] * 2.6))
			puffer[o] = b.x.x; puffer[o + 1] = b.y.x; puffer[o + 2] = b.z.x; puffer[o + 3] = z.x; puffer[o + 4] = b.x.y; puffer[o + 5] = b.y.y; puffer[o + 6] = b.z.y; puffer[o + 7] = z.y; puffer[o + 8] = b.x.z; puffer[o + 9] = b.y.z; puffer[o + 10] = b.z.z; puffer[o + 11] = z.z
		mm.buffer = puffer
var sp: Spiel; var haufen := {}; var ballen: Array[MeshInstance3D] = []; var qualm: Array[CPUParticles3D] = []; var puffs: Array[CPUParticles3D] = []; var licht := OmniLight3D.new(); var _b := 0; var _q := 0; var _p := 0; var wackel := 0.0; var _zeit := 0.0; var _bild := -1; var _teile := 0
static var _weich: Texture2D
func _init(s: Spiel) -> void: sp = s
static func weich() -> Texture2D: # runder, weicher Fleck für Staub und Rauch
	if _weich: return _weich
	var im := Image.create(64, 64, true, Image.FORMAT_RGBA8); var n := FastNoiseLite.new(); n.seed = 7; n.frequency = .045
	for j in 64:
		for i in 64: var r := Vector2(i - 31.5, j - 31.5).length() / 32.0; var a := clampf((1.0 - r) * 1.25 + n.get_noise_2d(i, j) * .55 * (1.0 - r * .4), 0, 1); a = a * a * smoothstep(1.0, .8, r); im.set_pixel(i, j, Color(1, 1, 1, a))
	im.generate_mipmaps(); _weich = ImageTexture.create_from_image(im); return _weich
static func wolke(zahl: int, dauer: float, groesse: float, farbe: Color, leucht := false) -> CPUParticles3D: # weiche, dem Blick zugewandte Schwaden
	var c := CPUParticles3D.new(); c.emitting = false; c.one_shot = true; c.amount = zahl; c.lifetime = dauer; c.explosiveness = .92; c.direction = Vector3.UP; c.spread = 75; c.initial_velocity_min = .4; c.initial_velocity_max = 1.6; c.damping_min = 1.0; c.damping_max = 2.0; c.gravity = Vector3(0, .35, 0); c.angle_max = 360; c.angular_velocity_min = -30; c.angular_velocity_max = 30; c.scale_amount_min = .6; c.scale_amount_max = 1.2; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var k := Curve.new(); k.max_value = 2.0; k.add_point(Vector2(0, .35)); k.add_point(Vector2(.25, 1.0)); k.add_point(Vector2(1, 1.8)); c.scale_amount_curve = k; var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, .12, 1.0]); gr.colors = PackedColorArray([Color(farbe, 0), farbe, Color(farbe, 0)]); c.color_ramp = gr
	var q := QuadMesh.new(); q.size = Vector2.ONE * groesse; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.albedo_texture = weich(); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.disable_receive_shadows = true
	if leucht: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m; c.mesh = q; return c
func _ready() -> void:
	for a: String in ART:
		var bx: Mesh
		if a == "funke": bx = BoxMesh.new(); bx.size = ART[a][1]; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1, .72, .30); bx.material = m
		else: var b := Bauer.new(); b.ton = Color(1, 1, 1); b.box(ART[a][0], Vector3.ZERO, ART[a][1]); bx = b.netz() # über Bauer, damit der Baustoff-Shader seine Lage kennt
		var h := Haufen.new(VORRAT[G.qual], bx, ART[a][1].z * .5 + .015); h.funke = a == "funke"; haufen[a] = h; add_child(h.knoten)
	for i in 8: var c := wolke([5, 7, 9][G.qual], .95, .55, Color(.62, .57, .49, .42)); add_child(c); puffs.append(c)
	for i in 3: var c := wolke([8, 12, 16][G.qual], 2.6, 2.1, Color(.13, .12, .115, .62)); c.initial_velocity_max = 3.4; c.gravity = Vector3(0, 1.1, 0); c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = .7; add_child(c); qualm.append(c)
	var sh := Shader.new(); sh.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled, depth_draw_never;\nuniform float u = 0.; uniform sampler2D r : repeat_enable, filter_linear_mipmap;\nvarying vec3 o;\nvoid vertex(){ o = VERTEX; float n = textureLod(r, VERTEX.xz * .4 + VERTEX.yy * .3 + u * .5, 0.).r; VERTEX *= .72 + .55 * n; }\nvoid fragment(){ float n = texture(r, o.xy * .55 + u * .35).r * .6 + texture(r, o.zy * 1.3 - u * .5).g * .4; float h = clamp((1. - u) * 1.5 - n * .9, 0., 1.); vec3 c = mix(vec3(.10, .07, .06), vec3(1., .30, .05), smoothstep(.0, .35, h)); c = mix(c, vec3(1., .86, .50) * 1.7, smoothstep(.35, .85, h)); float rand = smoothstep(.02, .62 + .25 * n, clamp(dot(NORMAL, VIEW), 0., 1.)); ALBEDO = c; ALPHA = rand * (1. - smoothstep(.55, 1., u + n * .35)); }"
	for i in 2: var k := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1; s.height = 2; s.radial_segments = 24; s.rings = 12; k.mesh = s; var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("r", Mats.rausch()); k.material_override = m; k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; k.visible = false; k.set_meta("t", 9.0); add_child(k); ballen.append(k)
	licht.light_color = Color(1, .66, .30); licht.omni_range = 16; licht.light_energy = 0; licht.shadow_enabled = false; licht.visible = false; add_child(licht)
func _boden(p: Vector3) -> float: var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 14, 0), 1)); return h.position.y if h else p.y - 2.0
func bruch(p: Vector3, art: String, g: Vector3, wucht := 1.0) -> void: # ein Stück zerbricht: Brocken fliegen von der Mitte weg
	if Engine.get_process_frames() != _bild: _bild = Engine.get_process_frames(); _teile = 0
	_teile += 1; var h: Haufen = haufen[art]; var n := int(h.n * .24); var d := sp.kam.global_position.distance_to(p); if d > 35: n /= 2
	n = maxi(3, n / (1 if _teile < 4 else (2 if _teile < 8 else 4))) # stürzt ein ganzer Turm ein, teilen sich alle den Vorrat
	var y := _boden(p)
	for i in n: var o := Vector3(randf_range(-.5, .5) * g.x, randf_range(-.5, .5) * g.y, randf_range(-.5, .5) * g.z) * .85; h.dazu(p + o, (o.normalized() * randf_range(.4, 2.2) + Vector3(randf_range(-.8, .8), randf_range(.6, 3.2), randf_range(-.8, .8))) * wucht, minf(y, p.y + o.y - .02), randf_range(1.3, 2.6), randf_range(.55, 1.35))
func funken(p: Vector3, n: Vector3, zahl := 6) -> void:
	var h: Haufen = haufen.funke; var y := p.y - 3.0
	for i in zahl: h.dazu(p, (n + Vector3(randf_range(-.9, .9), randf_range(-.3, .9), randf_range(-.9, .9))).normalized() * randf_range(2.5, 6.5), y, randf_range(.15, .38), randf_range(.6, 1.2))
func staub(p: Vector3, g: float) -> void:
	var c := puffs[_p]; _p = (_p + 1) % puffs.size(); c.global_position = p; c.scale_amount_min = .5 * maxf(g, .4); c.scale_amount_max = 1.15 * maxf(g, .4); c.initial_velocity_max = .9 + g * .7; c.restart()
func knall(p: Vector3, g := 1.0) -> void: # Explosion: Blitz, Feuerball, Rauch, Funken, Druck auf die Kamera
	var k := ballen[_b]; _b = (_b + 1) % ballen.size(); k.global_position = p; k.set_meta("t", 0.0); k.set_meta("g", g); k.visible = true; k.rotation = Vector3(randf() * TAU, randf() * TAU, 0); licht.global_position = p + Vector3(0, .6, 0); licht.light_energy = 9.0; licht.visible = true
	var c := qualm[_q]; _q = (_q + 1) % qualm.size(); c.global_position = p + Vector3(0, .5, 0); c.restart(); funken(p, Vector3.UP, 26); beben(p, 1.0 * g, 45.0); sp.ton.da("knall", p, 9)
	for i in 4: staub(p + Vector3(cos(i * 1.57), -.3, sin(i * 1.57)) * 2.0, 2.2)
func beben(p: Vector3, stark: float, weit := 30.0) -> void: stoss(stark * (1.0 - clampf(sp.kam.global_position.distance_to(p) / weit, 0, 1)))
func stoss(x: float) -> void: wackel = minf(1.0, wackel + x) # Obergrenze: mehrere Treffer schaukeln sich nicht auf
func wackeln(k: Camera3D) -> void: # nach der Kamerarechnung: höchstens 1,4 Grad und 5 cm
	if wackel <= .01: return
	var a := wackel * wackel; k.global_basis = k.global_basis * Basis.from_euler(Vector3(_r(1.0) * .024, _r(7.3) * .020, _r(13.1) * .022) * a); k.global_position += k.global_basis * Vector3(_r(23.7), _r(31.9), 0) * .05 * a
func _r(o: float) -> float: return (sin(_zeit * 31.0 + o * 5.1) + sin(_zeit * 47.0 + o * 11.7) + sin(_zeit * 73.0 + o * 2.3)) / 3.0
func _process(dt: float) -> void:
	_zeit += dt; wackel = maxf(0, wackel - dt * 1.7)
	for a: String in haufen: (haufen[a] as Haufen).takt(minf(dt, .05))
	if licht.visible:
		licht.light_energy = maxf(0, licht.light_energy - dt * 26); if licht.light_energy <= 0: licht.visible = false
	for k in ballen:
		if not k.visible: continue
		var t: float = k.get_meta("t") + dt; k.set_meta("t", t); var u := t / .75; k.scale = Vector3.ONE * float(k.get_meta("g")) * (.5 + 2.4 * (1.0 - pow(1.0 - minf(u, 1), 3))); (k.material_override as ShaderMaterial).set_shader_parameter("u", u); k.position.y += dt * 1.1
		if u >= 1: k.visible = false
func zahl() -> int:
	var n := 0
	for a: String in haufen: n += haufen[a].aktiv
	return n
