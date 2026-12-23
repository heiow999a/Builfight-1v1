class_name Truhe
extends Node3D
# Große Holztruhe mit Goldbeschlägen. Vorn ist +Z, der Deckel klappt nach hinten auf.
const B := 1.44; const T := .86; const H := .54; const DH := .30
static var _rumpf: Mesh; static var _deckel: Mesh; static var _gold: ShaderMaterial; static var _licht: StandardMaterial3D
var deckel := MeshInstance3D.new(); var rumpf := MeshInstance3D.new(); var glanz: Array[Node] = []; var innen: Array[Node3D] = []; var kante: MeshInstance3D
enum {ZU, OEFFNEND, OFFEN} # Zustände: nur vorwärts, deshalb gibt es kein doppeltes Öffnen
var zustand := ZU; var zt := 0.0
const OFFENW := -1.95 # Deckelwinkel
const WURF := .34 # Sekunden vom Öffnen, bis das erste Stück herausfliegt
const DAUER := 2.4 # danach ist sie leer und wird nicht mehr bewegt
static var _saeule: Mesh; static var _funke: Mesh
static func bauen() -> void:
	if _rumpf: return
	var b := Bauer.new(); b.ton = Color(1, 1, 1); var w := .05
	for i in 3: # Bretter vorn und hinten, Fugen dazwischen
		var y := .06 + i * .16
		for s: float in [-1.0, 1.0]: b.box("holz", Vector3(0, y + .075, s * (T * .5 - w * .5)), Vector3(B - .02, .150, w), Basis.IDENTITY, 0); b.box("holz", Vector3(s * (B * .5 - w * .5), y + .075, 0), Vector3(w, .150, T - .02), Basis.IDENTITY, 2)
	b.box("holz", Vector3(0, .05, 0), Vector3(B - .06, .05, T - .06), Basis.IDENTITY, 0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]: b.box("gold", Vector3(sx * (B * .5 - .035), H * .5, sz * (T * .5 - .035)), Vector3(.105, H + .01, .105)); b.box("gold", Vector3(sx * (B * .5 - .05), .035, sz * (T * .5 - .05)), Vector3(.17, .07, .17))
	for x: float in [-.36, .36]: for sz: float in [-1.0, 1.0]: b.box("gold", Vector3(x, H * .5, sz * (T * .5 + .004)), Vector3(.10, H, .022))
	for sz: float in [-1.0, 1.0]: b.box("gold", Vector3(0, H - .03, sz * (T * .5 + .004)), Vector3(B - .08, .055, .026)); b.box("gold", Vector3(0, .055, sz * (T * .5 + .004)), Vector3(B - .08, .05, .026))
	for sx: float in [-1.0, 1.0]: b.box("gold", Vector3(sx * (B * .5 + .004), H - .03, 0), Vector3(.026, .055, T - .08)); b.box("gold", Vector3(sx * (B * .5 + .03), H * .55, 0), Vector3(.045, .05, .26)); for z: float in [-.13, .13]: b.box("gold", Vector3(sx * (B * .5 + .015), H * .60, z), Vector3(.05, .12, .05))
	b.box("gold", Vector3(0, H - .10, T * .5 + .03), Vector3(.20, .22, .05)); b.box("dunkel", Vector3(0, H - .115, T * .5 + .057), Vector3(.035, .08, .01)) # Schloss vorn
	_rumpf = b.netz(); var d := Bauer.new(); d.ton = Color(1, 1, 1); var N := 8; var pk: Array[Vector2] = [] # Deckel: gewölbt, Ursprung am Scharnier hinten oben
	for i in N + 1: var a := PI * i / N; pk.append(Vector2(T * .5 - cos(a) * T * .5, sin(a) * DH))
	for i in N:
		var p := pk[i]; var q := pk[i + 1]; var m := (p + q) * .5; var r := (q - p).normalized(); var bs := Basis(Vector3.RIGHT, Vector3(0, r.x, -r.y), Vector3(0, r.y, r.x)); var n := Vector3(0, r.x, -r.y); var l := p.distance_to(q); d.box("holz", Vector3(0, m.y, m.x) - n * .02, Vector3(B - .02, .045, l - .006), bs, 0)
		for x: float in [-B * .5 + .05, -.36, .36, B * .5 - .05]: d.box("gold", Vector3(x, m.y, m.x) + n * .006, Vector3(.10, .03, l + .012), bs)
	for sx: float in [-1.0, 1.0]:
		for i in N: d.tri("holz", Vector3(sx * (B * .5 - .012), 0, T * .5), Vector3(sx * (B * .5 - .012), pk[i].y, pk[i].x), Vector3(sx * (B * .5 - .012), pk[i + 1].y, pk[i + 1].x), Vector3(sx, 0, 0), Vector2(T * .5, 0), Vector2(pk[i].x, pk[i].y), Vector2(pk[i + 1].x, pk[i + 1].y))
	d.box("gold", Vector3(0, .02, T + .004), Vector3(B - .06, .05, .026)); d.box("gold", Vector3(0, .03, T + .03), Vector3(.12, .13, .045)); _deckel = d.netz()
	_gold = ShaderMaterial.new(); _gold.shader = load("res://shaders/gold.gdshader"); _licht = StandardMaterial3D.new(); _licht.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _licht.albedo_color = Color(1, .80, .34)
func _ready() -> void:
	bauen(); rumpf.mesh = _rumpf; deckel.mesh = _deckel; deckel.position = Vector3(0, H, -T * .5)
	for m: MeshInstance3D in [rumpf, deckel]: m.visibility_range_end = 90; m.material_overlay = _gold; add_child(m)
	var g := MeshInstance3D.new(); g.mesh = Spiel._ring(4); g.scale = Vector3(1.9, 1, 1.9); g.position.y = .02; g.visibility_range_end = 45; add_child(g); glanz.append(g)
	var k := StaticBody3D.new(); var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(B, H + DH * .7, T); c.shape = bx; c.position.y = bx.size.y * .5; k.add_child(c); add_child(k); set_process(false)
var funken: CPUParticles3D
func nah(an: bool) -> void: # Funken gibt es nur an Truhen in der Nähe: fast 300 auf der Karte rechneten sonst jedes Bild mit
	if an == (funken != null): return
	if not an: funken.queue_free(); funken = null; return
	if zustand == ZU: funken = CPUParticles3D.new(); var f := funken; f.amount = 9; f.lifetime = 1.8; f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; f.emission_box_extents = Vector3(.8, .4, .5); f.position.y = .5; f.direction = Vector3.UP; f.gravity = Vector3(0, .25, 0); f.initial_velocity_max = .35; f.scale_amount_min = .4; f.mesh = _funkennetz(); add_child(f)
static func _funkennetz() -> Mesh:
	if _funke == null: var fm := SphereMesh.new(); fm.radius = .016; fm.height = .032; fm.radial_segments = 5; fm.rings = 3; fm.material = _licht; _funke = fm
	return _funke
static func _lichtsaeule() -> Mesh: # weicher Lichtkegel aus dem Inneren, addiert sich zum Bild
	if _saeule: return _saeule
	var z := CylinderMesh.new(); z.top_radius = .95; z.bottom_radius = .5; z.height = 1.0; z.radial_segments = 20; z.rings = 1; z.cap_top = false; z.cap_bottom = false; var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\nuniform float st = 0.;\nvarying float ho;\nvoid vertex(){ ho = VERTEX.y + .5; }\nvoid fragment(){ float k = pow(abs(dot(NORMAL, VIEW)), 1.5); float r = .75 + .25 * sin(UV.x * 44. + TIME * 1.6) * sin(UV.x * 17. - TIME); ALBEDO = vec3(1., .74, .30) * st * r * k * pow(1. - ho, 1.7) * smoothstep(0., .04, ho); }"
	var m := ShaderMaterial.new(); m.shader = sh; z.material = m; _saeule = z; return z
func _nur_offen() -> void: # Schimmer, Ring und Funken gehören nur zur geschlossenen Truhe
	for n in glanz: n.queue_free()
	nah(false); glanz.clear(); rumpf.material_overlay = null; deckel.material_overlay = null
func leer() -> void: # jemand weit weg hat sie schon geplündert: ohne Schau gleich offen
	if zustand != ZU: return
	zustand = OFFEN; _nur_offen(); deckel.rotation.x = OFFENW

func auf() -> void: # Riegel klackt, Deckel schlägt auf, Licht und Funken steigen aus dem Inneren
	if zustand != ZU: return
	zustand = OEFFNEND; zt = 0; _nur_offen(); set_process(true)
	var l := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(B - .14, T - .14); l.mesh = pm; l.material_override = _licht.duplicate(); l.position.y = H - .16; add_child(l)
	kante = MeshInstance3D.new(); kante.mesh = _lichtsaeule(); kante.material_override = _saeule.surface_get_material(0).duplicate(); kante.scale = Vector3(1, .01, .62); kante.position.y = H - .1; kante.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(kante)
	var o := OmniLight3D.new(); o.light_color = Color(1, .78, .35); o.omni_range = 4.5; o.light_energy = 0; o.position = Vector3(0, .95, .35); o.shadow_enabled = false; add_child(o)
	var f := CPUParticles3D.new(); f.emitting = false; f.one_shot = true; f.amount = [14, 24, 34][G.qual]; f.lifetime = 1.1; f.explosiveness = .85; f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; f.emission_box_extents = Vector3(.55, .05, .28); f.position.y = H; f.direction = Vector3(0, 1, .25); f.spread = 24; f.initial_velocity_min = 1.8; f.initial_velocity_max = 4.2; f.gravity = Vector3(0, -5.5, 0); f.scale_amount_min = .5; f.scale_amount_max = 1.6; f.mesh = _funkennetz(); add_child(f)
	innen = [l, kante, o, f]
static func _deckelweg(z: float) -> float: # 0 zu, 1 offen: kurz am Riegel rucken, aufschlagen, überschwingen, ausfedern
	if z < .13: return sin(z / .13 * PI) * .05
	var u := z - .13; return 1.0 - exp(-u * 9.0) * cos(u * 13.0)
func _process(dt: float) -> void:
	zt += dt; deckel.rotation.x = OFFENW * _deckelweg(zt); rumpf.rotation.z = sin(zt * 52.0) * .014 * maxf(0.0, 1.0 - zt / .3)
	var an := smoothstep(.13, .34, zt) * (1.0 - smoothstep(1.1, DAUER, zt))
	if zt > .2 and innen.size() and not innen[3].has_meta("los"): innen[3].set_meta("los", 1); (innen[3] as CPUParticles3D).emitting = true
	(innen[2] as OmniLight3D).light_energy = an * 2.4; ((innen[0] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(.10, .07, .04).lerp(Color(1, .80, .34), an); (kante.material_override as ShaderMaterial).set_shader_parameter("st", an * 1.15); kante.scale.y = lerpf(.2, 1.9, smoothstep(.13, .5, zt)); kante.position.y = H - .1 + kante.scale.y * .5
	if zt >= DAUER: # leer: alles Leuchtende weg, Rechnen aus
		zustand = OFFEN; deckel.rotation.x = OFFENW; rumpf.rotation.z = 0
		for n in innen: n.queue_free()
		innen.clear(); kante = null; set_process(false)
