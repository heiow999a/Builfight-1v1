class_name PruefFilm
extends RefCounted
# Vorschaufilm: Profi-Bot mit Edit-Parcours. Reine Choreografie für die Aufnahme, im Spiel selbst nicht aktiv.
var p: Pruef; var m: Node3D; var s: Spiel; var I := -32; var J := 10; var Y := 0; var opfer: Soldat; var bot: Soldat; var t := -.75; var bild := 0; var getan := {}; var ed_ := {}; var kam_alt := -1; var bot_v := Vector3.ZERO; var bot_alt := Vector3.INF; var gb := PI / 2; var nb := 0.0; var go := -PI / 2; var no_ := 0.0; var ruck := 0.0; var mark: Label3D
func _init(q: Pruef) -> void: p = q; m = q.m
func ort(u: float, v: float, y: float) -> Vector3: return Vector3((I + u) * G.T, Y * Bauten.S + y, (J + v) * G.T)
func boden(u: float, v: float) -> float: var o := ort(u, v, 0); return m.welt.hoch(o.x, o.z) - Y * Bauten.S
# [Zeit, u, v, Höhe in Etagen, Sprung]
const WEG := [[-1.00, 10.6, 0.5, 0.0], [0.00, 9.7, 0.55, 0.0], [1.00, 8, 0.83, 0.0], [1.72, 7, 0.5, 1.0], [2.35, 6, 0.83, 1.0], [2.97, 5, 0.17, 1.0], [3.60, 4, 0.5, 1.0], [4.22, 3, 0.85, 1.0], [4.87, 2, 0.5, 2.0], [5.08, 1.26, 0.5, 2.0], [5.50, 1.26, 0.5, 1.0], [5.92, 1.36, 0.5, 1.0], [6.08, 1.74, 0.5, 1.0], [6.50, 1.74, 0.5, 0.0], [6.78, 1.7, 0.62, 0.0], [7.02, 1.4, 0.9, 0.0], [8.50, 1.4, 0.9, 0.0], [8.90, 1.5, 0.9, 0.0], [14.00, 1.5, 0.9, 0.0]]
const FALLEN_ := [[5.08, 5.5], [6.08, 6.5]]
const SETZEN := [[0.35, "w", 8, 0, 0, 1], [0.92, "r", 7, 0, 0, 1], [1.05, "w", 7, 0, 1, 1], [1.30, "b", 6, 0, 1, 0], [1.44, "w", 6, 0, 1, 0], [1.50, "w", 6, 1, 1, 0], [1.56, "b", 6, 0, 2, 0], [1.62, "w", 6, 0, 1, 1], [1.68, "b", 5, 0, 1, 0], [1.74, "w", 5, 0, 1, 0], [1.80, "w", 5, 1, 1, 0], [1.86, "b", 5, 0, 2, 0], [2.00, "w", 5, 0, 1, 1], [2.06, "b", 4, 0, 1, 0], [2.12, "w", 4, 0, 1, 0], [2.18, "w", 4, 1, 1, 0], [2.24, "b", 4, 0, 2, 0], [2.62, "w", 4, 0, 1, 1], [2.68, "b", 3, 0, 1, 0], [2.74, "w", 3, 0, 1, 0], [2.80, "w", 3, 1, 1, 0], [2.86, "b", 3, 0, 2, 0], [3.44, "w", 3, 0, 1, 1], [3.86, "r", 2, 0, 1, 1], [4.30, "w", 2, 0, 2, 1], [4.40, "b", 1, 0, 2, 0], [4.98, "b", 1, 0, 1, 0], [5.12, "w", 1, 0, 0, 1], [5.20, "w", 0, 0, 0, 0], [5.28, "w", 0, 0, 0, 1], [5.36, "w", 0, 1, 0, 0], [5.44, "b", 0, 0, 1, 0], [5.74, "r", 0, 0, 0, 1]]
# [Anfang, Ende, Teil, Felder in Reihenfolge, zurücksetzen]
const EDITS := [[0.45, 0.58, ["w", 8, 0, 0, 1], [4], 0], [0.62, 0.68, ["w", 8, 0, 0, 1], [], 0], [0.72, 0.86, ["w", 8, 0, 0, 1], [6, 3, 0], 0], [1.10, 1.22, ["w", 7, 0, 1, 1], [3, 0, 1], 0], [1.24, 1.29, ["w", 7, 0, 1, 1], [], 0], [1.31, 1.43, ["w", 7, 0, 1, 1], [8, 5, 2], 0], [1.45, 1.50, ["w", 7, 0, 1, 1], [], 0], [1.52, 1.64, ["w", 7, 0, 1, 1], [7, 4, 1], 0], [1.80, 1.94, ["w", 6, 0, 1, 1], [6, 3, 0], 0], [2.56, 2.70, ["w", 5, 0, 1, 1], [8, 5, 2], 0], [2.74, 2.80, ["w", 6, 0, 1, 1], [], 1], [3.08, 3.17, ["w", 4, 0, 1, 1], [4], 0], [3.19, 3.24, ["w", 4, 0, 1, 1], [], 0], [3.26, 3.38, ["w", 4, 0, 1, 1], [7, 4, 1], 0], [3.42, 3.48, ["w", 5, 0, 1, 1], [], 1], [3.72, 3.86, ["w", 3, 0, 1, 1], [3, 0, 1], 0], [3.98, 4.04, ["w", 4, 0, 1, 1], [], 1], [4.36, 4.42, ["w", 3, 0, 1, 1], [], 1], [4.45, 4.55, ["w", 2, 0, 2, 1], [5], 0], [4.57, 4.62, ["w", 2, 0, 2, 1], [], 0], [4.64, 4.77, ["w", 2, 0, 2, 1], [7, 4, 1], 0], [4.90, 5.03, ["b", 1, 0, 2, 0], [0, 2], 0], [5.56, 5.68, ["b", 0, 0, 1, 0], [1, 3], 0], [5.82, 5.88, ["b", 0, 0, 1, 0], [], 0], [5.92, 6.04, ["b", 1, 0, 1, 0], [1, 3], 0], [6.46, 6.52, ["b", 1, 0, 1, 0], [], 1], [6.60, 6.71, ["w", 1, 0, 0, 1], [4], 0], [6.74, 6.80, ["w", 1, 0, 0, 1], [], 0], [6.96, 7.11, ["w", 1, 0, 0, 1], [7, 6, 3], 0], [7.18, 7.38, ["r", 0, 0, 0, 1], [8, 7, 6], 0]] # 30 Edits; letzter Wert 1: hinter ihm, ohne Hinsehen
const SALVE := [-0.3, -0.18, -0.06, 0.5, 0.62, 0.74, 0.86, 1.9, 2.02, 2.14, 2.26, 3.1, 3.22, 3.34, 4.5, 4.62, 4.74, 6.12, 6.24, 6.36]
func schl(d: Array) -> String: return Bauten.schl(d[0], I + d[1], J + d[2], Y + 6 * d[3], d[4])
func melde(n: String) -> void: print("EREIGNIS ", bild, " ", n)
func einmal(k: String, z: float) -> bool:
	if t < z or getan.has(k): return false
	getan[k] = 1; return true
func pos(z: float) -> Vector3:
	var i := 0
	while i < WEG.size() - 2 and WEG[i + 1][0] <= z: i += 1
	var a: Array = WEG[i]; var b: Array = WEG[i + 1]; var f := clampf((z - a[0]) / (b[0] - a[0]), 0, 1); var h := lerpf(a[3], b[3], f)
	for q: Array in FALLEN_: if a[0] == q[0]: h = lerpf(a[3], b[3], f * f)
	var u := lerpf(a[1], b[1], f); var v := lerpf(a[2], b[2], f); var y := h * G.H
	if h == 0.0: y = boden(u, v)
	elif h > .9: y += .06
	else: y = maxf(y, boden(u, v))
	return ort(u, v, y + .02)
func faellt() -> bool: return FALLEN_.any(func(q: Array) -> bool: return t > q[0] and t < q[1])
func zu(von: Vector3, nach: Vector3) -> Vector2: var d := nach - von; return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
func edit_takt() -> void:
	var da := false
	for i in EDITS.size():
		var e: Array = EDITS[i]; var k := schl(e[2]); if not s.bau.teile.has(k): continue
		if t >= e[0] and t < e[1]:
			da = true; var n: int = e[3].size(); var z := int(ceilf(clampf((t - e[0]) / (e[1] - e[0]) * 1.35, 0, 1) * n)); var ma := 0; for j in z: ma |= 1 << int(e[3][j])
			if einmal("e%d" % i, e[0]): melde("edit"); (s.bau.teile[k].node as Node3D).get_child(0).visible = false
			if n and einmal("f%d_%d" % [i, z], e[0]): melde("feld")
			var rp: bool = e[2][0] == "r"; s.edit = {k = k, mask = (3 if z == n else -1) if rp else ma, r = 1 if rp else 0, path = (e[3] as Array).slice(0, z) if rp else [], an = -1, sel = true}; s._edit_zeigen(e[3][maxi(0, z - 1)] if n else -1); s.geist.visible = false; if einmal("raster", -9): s.km[3].set_shader_parameter("farbe", Color(.42, .66, .88)); s.km[3].set_shader_parameter("fuell", .20)
		elif t >= e[1] and not getan.has("g%d" % i):
			getan["g%d" % i] = 1; s.edit = {}; for c in s.kacheln: c.visible = false
			var fm := 0; for j: int in e[3]: fm |= 1 << j
			s.bau.umbauen(k, 3 if e[2][0] == "r" else fm, 1 if e[2][0] == "r" else -1); melde("offen" if fm else "zu")
	if not da and s.edit.size(): s.edit = {}; for c in s.kacheln: c.visible = false
func schuss(f: Soldat, von: Vector3, nach: Vector3, w: String) -> void: f.rueck = 1.0; s.blitz.global_position = von; s.blitz.light_energy = 3.0; s._spur(von, nach); s.staub(nach, .4); melde(w)
func lauf_(f: Soldat, n: float) -> Vector3: return f.waffe.global_position + f.global_basis * (Basis(Vector3.RIGHT, n) * Vector3(0, .06, -.62))
var bl: OmniLight3D
func licht(q: Vector3, e: float) -> OmniLight3D: var li := OmniLight3D.new(); li.light_color = Color(1, .93, .82); li.light_energy = e; li.omni_range = 6.5; li.omni_attenuation = .7; li.shadow_enabled = false; m.add_child(li); li.global_position = q; return li # nur für die Aufnahme
func kamera() -> void:
	var k := m.kam as Camera3D; var c := 0 if t < .22 else (1 if t < 1.74 else (2 if t < 4.24 else (3 if t < 4.92 else (4 if t < 6.52 else (5 if t < 8.75 else 6))))); var b := bot.global_position; var bu := b.x / G.T - I; var by := b.y - Y * Bauten.S; var o: Vector3; var z: Vector3; var fo := 60.0
	match c:
		0: o = ort(-1.9, -.12, 2.15); z = ort(9.7, .60, 1.15); fo = 13
		1: o = ort(bu + 1.0, 1.42, by + 2.5); z = ort(bu - .6, .45, by + 1.25); fo = 60
		2:
			var h := pos(t - .22); var hy := h.y - Y * Bauten.S; o = h + Vector3(0, 2.35, 0); z = ort(bu - .9, .5, by + 1.55); fo = 84
			if hy < G.H * .98: o.y = Y * Bauten.S + maxf(hy, G.H * .8) + 2.35
		3: o = ort(bu + 1.0, 1.42, maxf(by + 2.5, G.H * 2 + .9)); z = ort(bu - .6, .45, by + 1.25); fo = 60
		4: o = ort(-1.10 + (t - 5.0) * .12, 2.2, 8.4 - (t - 5.0) * .9); z = ort(.95, .5, maxf(2.2, 5.6 - (t - 4.92) * 5.0)); fo = 50
		5: var g5 := smoothstep(6.7, 7.45, t); o = ort(2.55, .95, 2.5).lerp(ort(1.76, .99, 3.05), g5); z = ort(.9, .5, 1.7).lerp(ort(.62, .46, 1.35), g5); fo = lerpf(62, 50, g5) - clampf((t - 7.4) * 9, 0, 7)
		6: o = ort(2.25, 1.12, 1.75); z = ort(1.42, .84, 1.15); fo = 50 - clampf((t - 8.75) * 3, 0, 6)
	var neu := c != kam_alt; var g := 1.0 if neu else .28
	if c in [1, 3] and not neu: o = k.global_position.lerp(o, g); z = (k.get_meta("z") as Vector3).lerp(z, g)
	k.global_position = o; k.set_meta("z", z); k.look_at(z); k.fov = fo; ruck = maxf(0, ruck - .10); k.rotate_object_local(Vector3.BACK, ruck * .03 * sin(bild * 2.4)); k.rotate_object_local(Vector3.RIGHT, ruck * .02)
	if neu: kam_alt = c; melde("schnitt%d" % c); p.gras()
	else: m.welt.gras_um(k.global_position)
func takt(dt: float) -> void:
	t += dt; for q: Array in SETZEN: if einmal("s%s" % q[0], q[0]): s.bau.setzen(q[1], [I + q[2], J + q[3], Y + 6 * q[4], q[5]], "holz" if q[4] < 2 else "ziegel"); melde("bau")
	edit_takt(); var b := pos(t); bot_v = bot_v.lerp((b - (bot_alt if bot_alt != Vector3.INF else b)) / dt, .45); bot_alt = b; bot.global_position = b; var o := opfer.global_position; var auge := b + Vector3(0, 1.6, 0); var zb := o + Vector3(0, 1.62, 0)
	for e: Array in EDITS: if e[4] == 0 and t > e[0] - .12 and t < e[1] + .02: var n: Node3D = s.bau.teile[schl(e[2])].node if s.bau.teile.has(schl(e[2])) else null; if n: zb = n.global_position + Vector3(0, 1.7 if e[2][0] == "w" else 0.0, 0)
	if t > 1.0 and t < 4.4 and zb == o + Vector3(0, 1.62, 0): zb = ort(bot.global_position.x / G.T - I - 1.5, .5, b.y - Y * Bauten.S + 1.5)
	if t > 5.05 and t < 5.55 or t > 5.68 and t < 5.82: zb = ort(.5, .5, 1.6)
	if t > 8.6: zb = ort(2.6, 1.15, 1.7)
	var w := zu(auge, zb); if t < 7.1 and absf(w.y) > .9: w.x = PI / 2
	gb = lerp_angle(gb, w.x, .38); nb = lerpf(nb, clampf(w.y, -1.0, .6), .38); bot.rotation.y = gb; bot.neig = nb; bot.tempo = bot_v * Vector3(1, 0, 1); bot.zielen = 1.0 if t > 7.1 and t < 8.4 else 0.0; bot.sprung = lerpf(bot.sprung, 1.0 if faellt() else 0.0, .5); if einmal("land1", 5.5) or einmal("land2", 6.5): bot.landung = 1.0; s.staub(b, 1.0); melde("landung")
	bot.ducken = lerpf(bot.ducken, 0.0, .4)
	if t < 7.54:
		var z2 := b + Vector3(0, 1.2, 0); if t > 5.5: z2 = ort(1.0, .45, 1.7)
		var w2 := zu(o + Vector3(0, 1.6, 0), z2); go = lerp_angle(go, w2.x, .16); no_ = lerpf(no_, clampf(w2.y, -.6, .8), .16); opfer.rotation.y = go; opfer.neig = no_; opfer.zielen = 1.0
		for z: float in SALVE:
			if not einmal("v%s" % z, z): continue
			var a := lauf_(opfer, no_); var r := Basis(Vector3.UP, go) * (Basis(Vector3.RIGHT, no_) * Vector3.FORWARD); var h := opfer.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + r * 40, 1)); schuss(opfer, a, h.position if h else a + r * 40, "gewehr"); var tk := Fest.was(h) if h else ""; if s.bau.teile.has(tk) and s.bau.teile[tk].node.get_child(0).visible: s.bau.zeige(tk, maxf(40, s.bau.teile[tk].hp - 16), a)
	if einmal("licht", 5.0): for q: Array in [[.68, .42, 2.3, 2.8], [1.75, 1.0, 2.6, 1.1]]: licht(ort(q[0], q[1], q[2]), q[3])
	if einmal("licht2", 1.4): bl = licht(b, 1.3)
	if bl: bl.global_position = b + Vector3(.9, 2.6, 0); bl.visible = t < 4.3
	if einmal("pump", 7.50): bot.pump = 0; schuss(bot, lauf_(bot, nb), o + Vector3(0, 1.66, 0), "flinte"); melde("kopf"); ruck = 1.0; mark.visible = true; mark.set_meta("t", t)
	if einmal("durchladen", 7.82): bot.pump = 1.0; melde("laden")
	if mark.visible: var a: float = t - mark.get_meta("t"); mark.global_position = o + Vector3(0, 2.05 + a * .5, 0); mark.modulate.a = clampf(2.2 - a * 2.2, 0, 1); mark.outline_modulate.a = mark.modulate.a
	if t > 7.52: var f := clampf((t - 7.52) / .62, 0, 1); f = f * f; var ab := f if f < 1 else 1.0; var h := Basis(Vector3.UP, go); opfer.global_basis = h * Basis(Vector3.RIGHT, ab * 1.50); opfer.global_position = ort(.36, .27, boden(.36, .27) + .02 + ab * .20); opfer.zielen = 0
	if einmal("tanz", 9.1): bot.tanze(Katalog.taenze()[2][0]); melde("tanz")
	for q in s.spuren: if q.visible: var z: float = q.get_meta("t") - dt; q.set_meta("t", z); if z < 0: q.visible = false
	s.blitz.light_energy = maxf(0, s.blitz.light_energy - dt * 40); for f: Soldat in [bot, opfer]: f._hist = 0; f._takt = 119; if f == bot or t < 7.58: f.schritt(dt)
	kamera()
func lauf() -> void:
	G.args["auto"] = "1"; m.beginnen("bau", 5); s = m.spiel; await p.phys(4); await p.warte(3); for n: int in s.fahrz: s.fahrz[n].queue_free()
	s.fahrz.clear(); s.set_process(false); s.set_physics_process(false); m.set_process(false); m.hud.visible = false; s.ich.visible = false; s.ich.global_position = Vector3(-150, 80, 120); m.get_viewport().scaling_3d_scale = float(G.args.get("fein", ".85")); Engine.max_fps = 0
	Y = 0; Y = roundi(m.welt.hoch(ort(.5, .5, 0).x, ort(.5, .5, 0).z) / Bauten.S); print("GRUND Y=", Y, " ", range(-2, 12).map(func(u: int) -> float: return snappedf(boden(u, .5), .01)))
	opfer = Soldat.new(Color.WHITE, "s01", ""); bot = Soldat.new(Color.WHITE, str(G.args.get("skin", "s11")), ""); m.add_child(opfer); m.add_child(bot); opfer.nimm("gewehr"); bot.nimm("flinte"); opfer.global_position = ort(.36, .27, boden(.36, .27) + .02)
	mark = Label3D.new(); mark.text = "KOPFTREFFER"; mark.font_size = 72; mark.pixel_size = .0052; mark.outline_size = 16; mark.modulate = Color(1, .82, .2); mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; mark.no_depth_test = true; mark.visible = false; m.add_child(mark)
	for n: String in s.ton.st: if s.ton.st[n] is AudioStreamWAV: (s.ton.st[n] as AudioStreamWAV).save_to_wav("%s/ton_%s.wav" % [aus_(), n])
	var nur: Array = []; for x: String in str(G.args.get("zeiten", "")).split(",", false): nur.append(float(x))
	DirAccess.make_dir_recursive_absolute("/tmp/film"); if nur.size(): RenderingServer.render_loop_enabled = false
	var ende: float = float(G.args.get("bis", "11.2"))
	while t < ende:
		var f := 1.0; if t > 7.42 and t < 8.05: f = .34 # Zeitlupe
		takt(f / 30.0); bild += 1
		if nur.size():
			if t >= nur[0]:
				var zz: float = nur.pop_front(); RenderingServer.render_loop_enabled = true; for i in 2: await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_png("%s/film_%04d.png" % [aus_(), int(zz * 100)]); print("BILD ", zz, " ", Time.get_ticks_msec() / 1000, " s"); RenderingServer.render_loop_enabled = false; if nur.is_empty(): break
			await m.get_tree().process_frame; continue
		await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_jpg("/tmp/film/%04d.jpg" % bild, .93); if bild % 60 == 0: print("FILM ", bild, " ", Time.get_ticks_msec() / 1000, " s")
	print("FILM ENDE ", bild)
func aus_() -> String: return p.aus
