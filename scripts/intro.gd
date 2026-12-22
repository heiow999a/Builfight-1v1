class_name Intro
extends Node3D
# Einstieg: tief über das Feld fliegen, die Buchstaben schlagen nacheinander ein, dann Lobby. Antippen überspringt.
signal fertig
const O := Vector3(-150, 0, 44); const DAUER := 6.6
var m: Node; var t := 0.0; var bu: Array = []; var ende := false; var stoss := 0.0; var weiss: ColorRect; var cl := CanvasLayer.new(); var rauch: Array[CPUParticles3D] = []; var h0 := 0.0
func _init(main: Node) -> void: m = main
func _ready() -> void:
	h0 = m.welt.hoch(O.x, O.z); var fo: Font = load("res://bilder/titel.ttf"); var gold := StandardMaterial3D.new(); gold.albedo_color = Color(1, .66, .16); gold.metallic = .85; gold.roughness = .28; gold.emission_enabled = true; gold.emission = Color(.9, .45, .05); gold.emission_energy_multiplier = .22
	var ziegel := StandardMaterial3D.new(); ziegel.albedo_texture = Mats.tex("ziegel_c"); ziegel.albedo_color = Color(1.0, .90, .84); ziegel.uv1_triplanar = true; ziegel.uv1_scale = Vector3.ONE * .42; ziegel.roughness = .85
	for z in 2:
		var wort: String = ["ROYALE", "BUILD"][z]; var fs := 96; var ps := .034 if z == 0 else .040; var x := 0.0; var teile := []
		for i in wort.length():
			var tm := TextMesh.new(); tm.font = fo; tm.font_size = fs; tm.pixel_size = ps; tm.depth = .85; tm.text = wort[i]; tm.curve_step = 1.0; var mi := MeshInstance3D.new(); mi.mesh = tm; mi.material_override = gold if z == 0 else ziegel; var ab := tm.get_aabb(); x += ab.size.x * .5 + (.16 if i else 0.0); teile.append([mi, x, ab]); x += ab.size.x * .5
		for i in teile.size():
			var mi: MeshInstance3D = teile[i][0]; var ab: AABB = teile[i][2]; add_child(mi); mi.visible = false; var hoehe: float = (bu[0][1].y - h0 + bu[0][3] + .12) if z else 0.0; bu.append([mi, O + Vector3(teile[i][1] - x * .5 - ab.get_center().x, h0 + hoehe + (0.0 if z else .1) - (0.0 if z else 0.0), 0), (.9 + i * .26) if z == 0 else (2.75 + i * .24), ab.size.y, -ab.position.y, false])
	for i in 4: var c := CPUParticles3D.new(); c.emitting = false; c.one_shot = true; c.amount = 26; c.lifetime = 1.1; c.explosiveness = 1; c.direction = Vector3.UP; c.spread = 80; c.initial_velocity_min = 1.5; c.initial_velocity_max = 5.5; c.gravity = Vector3(0, -9, 0); c.angular_velocity_max = 300; c.scale_amount_min = .4; c.scale_amount_max = 1.4; var q := BoxMesh.new(); q.size = Vector3(.11, .11, .11); q.material = Mats.hol("ziegelwand"); c.mesh = q; add_child(c); rauch.append(c)
	add_child(cl); weiss = ColorRect.new(); weiss.color = Color(1, .97, .9, 0); weiss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); weiss.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(weiss); m.ton.wind(.35)
func _input(e: InputEvent) -> void: if t > .3 and (e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed or e is InputEventKey and e.pressed or e is InputEventJoypadButton and e.pressed): t = maxf(t, DAUER - .35)
func takt(dt: float) -> void:
	t += minf(dt, .05); stoss = maxf(0, stoss - dt * 3.2)
	for i in bu.size():
		var b: Array = bu[i]; var mi: MeshInstance3D = b[0]; var u: float = (t - b[2]) / .24; mi.visible = u > 0; if u <= 0: continue
		var f := clampf(u, 0, 1); var nach := maxf(0, u - 1) * .24; mi.position = b[1] + Vector3(0, b[4] + (1 - f * f) * 16 + absf(sin(nach * 13)) * .30 * exp(-nach * 9), 0); mi.rotation = Vector3((1 - f) * 1.1, 0, (1 - f) * .5 * (1 if i % 2 else -1) + sin(nach * 22) * .05 * exp(-nach * 6))
		if u >= 1 and not b[5]: b[5] = true; stoss = 1.0; m.ton.hier("bruch", 0); m.ton.hier("bau", 0); var c := rauch[i % 4]; c.global_position = b[1] + Vector3(0, .2, .6); c.restart()
	var k: Camera3D = m.kam; var f2 := smoothstep(0, DAUER - .8, t); var w := lerpf(-1.15, .16, f2); var r := lerpf(24, 14.5, f2); var z := O + Vector3(0, h0 + lerpf(1.6, 3.1, f2), 0); var o := O + Vector3(sin(w) * r, 0, cos(w) * r); o.y = maxf(h0 + lerpf(.9, 2.2, f2), m.welt.hoch(o.x, o.z) + .7); var zi := stoss * stoss * .22; k.h_offset = 0; k.position = o + Vector3(sin(t * 71) * zi, sin(t * 83) * zi, 0); k.look_at(z); k.fov = lerpf(58, 50, f2); m.welt.gras_um(k.position)
	weiss.color.a = clampf((t - DAUER + .35) / .35, 0, 1)
	if t >= DAUER and not ende: ende = true; m.ton.wind(0); fertig.emit()
