class_name Truhe
extends Node3D
# Große Holztruhe mit Goldbeschlägen. Vorn ist +Z, der Deckel klappt nach hinten auf.
const B := 1.44; const T := .86; const H := .54; const DH := .30
static var _rumpf: Mesh; static var _deckel: Mesh; static var _gold: ShaderMaterial; static var _licht: StandardMaterial3D
var deckel := MeshInstance3D.new(); var rumpf := MeshInstance3D.new(); var glanz: Array[Node] = []; var strahl: MeshInstance3D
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
	var f := CPUParticles3D.new(); f.amount = 9; f.lifetime = 1.8; f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; f.emission_box_extents = Vector3(.8, .4, .5); f.position.y = .5; f.direction = Vector3.UP; f.gravity = Vector3(0, .25, 0); f.initial_velocity_max = .35; f.scale_amount_min = .4; var fm := SphereMesh.new(); fm.radius = .016; fm.height = .032; fm.radial_segments = 5; fm.rings = 3; fm.material = _licht; f.mesh = fm; f.visibility_range_end = 30; add_child(f); glanz.append(f)
	var k := StaticBody3D.new(); var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(B, H + DH * .7, T); c.shape = bx; c.position.y = bx.size.y * .5; k.add_child(c); add_child(k)
func auf() -> void: # Deckel schlägt auf, Licht aus dem Inneren
	for n in glanz: n.queue_free()
	glanz.clear(); rumpf.material_overlay = null; deckel.material_overlay = null; var tw := deckel.create_tween(); tw.tween_property(deckel, "rotation:x", -1.95, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var l := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(B - .14, T - .14); l.mesh = pm; l.material_override = _licht; l.position.y = H - .16; add_child(l); var o := OmniLight3D.new(); o.light_color = Color(1, .78, .35); o.omni_range = 4; o.light_energy = 2.2; o.position = Vector3(0, .9, .3); o.shadow_enabled = false; add_child(o); var t2 := create_tween(); t2.tween_property(o, "light_energy", 0.0, 1.6); t2.tween_callback(func() -> void: o.queue_free(); l.queue_free())
