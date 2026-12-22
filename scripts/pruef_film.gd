class_name PruefFilm
extends RefCounted
# Vorschaufilm: Profi-Bot mit Edit-Parcours. Reine Choreografie für die Aufnahme, im Spiel selbst nicht aktiv.
var p: Pruef; var m: Node3D; var s: Spiel; var I := -32; var J := 10; var Y := 0; var opfer: Soldat; var bot: Soldat; var t := -1.3; var bild := 0; var getan := {}; var ed_ := {}; var kam_alt := -1; var bot_v := Vector3.ZERO; var bot_alt := Vector3.INF; var gb := PI / 2; var nb := 0.0; var go := -PI / 2; var no_ := 0.0; var ruck := 0.0; var mark: Label3D
func _init(q: Pruef) -> void: p = q; m = q.m
func ort(u: float, v: float, y: float) -> Vector3: return Vector3((I + u) * G.T, Y * Bauten.S + y, (J + v) * G.T)
func boden(u: float, v: float) -> float: var o := ort(u, v, 0); return m.welt.hoch(o.x, o.z) - Y * Bauten.S
# [Zeit, u, v, Höhe in Etagen, Sprung]
const WEG := [[0.0, 6.5, .50, 0.0], [.95, 5.42, .66, 0.0], [1.32, 5.0, .83, 0.0], [1.5, 4.8, .74, .2], [2.15, 4.02, .80, .98], [2.35, 3.75, .76, 1.0], [2.85, 3.0, .5, 1.0], [3.6, 2.0, .5, 2.0], [4.0, 1.62, .5, 2.0], [4.3, 1.28, .5, 2.0], [4.85, 1.24, .5, 1.0], [5.45, 1.5, .5, 1.0], [5.62, 1.74, .5, 1.0], [6.15, 1.72, .5, 0.0], [6.5, 1.5, .24, 0.0], [7.05, 1.5, .24, 0.0], [7.36, 1.42, .86, 0.0], [8.7, 1.42, .86, 0.0], [9.3, 1.16, .83, 0.0], [12.0, 1.16, .83, 0.0]]
const FALLEN_ := [[4.3, 4.85], [5.62, 6.15]]
const SETZEN := [[.88, "w", 5, 0, 0, 1], [1.12, "r", 4, 0, 0, 1], [1.55, "w", 4, 0, 1, 1], [1.66, "b", 3, 0, 1, 0], [2.32, "r", 2, 0, 1, 1], [2.9, "w", 2, 0, 2, 1], [3.02, "b", 1, 0, 2, 0], [4.12, "b", 1, 0, 1, 0], [4.62, "w", 1, 0, 0, 1], [4.78, "w", 0, 0, 0, 0], [4.94, "w", 0, 1, 0, 0], [5.10, "w", 0, 0, 0, 1], [5.26, "b", 0, 0, 1, 0]]
# [Anfang, Ende, Teil, Felder in Reihenfolge, zurücksetzen]
const EDITS := [[.98, 1.24, ["w", 5, 0, 0, 1], [6, 3, 0]], [1.82, 2.08, ["w", 4, 0, 1, 1], [3, 0, 1]], [3.12, 3.42, ["w", 2, 0, 2, 1], [7, 4, 1]], [3.98, 4.24, ["b", 1, 0, 2, 0], [0, 2]], [5.34, 5.58, ["b", 1, 0, 1, 0], [1, 3]], [6.50, 6.74, ["w", 1, 0, 0, 1], [5]], [6.98, 7.06, ["w", 1, 0, 0, 1], []], [7.12, 7.36, ["w", 1, 0, 0, 1], [6, 3, 0]]]
const SALVE := [.75, .87, .99, 1.11, 1.23, 2.9, 3.02, 3.14, 3.26, 6.84, 6.96]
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
			s.edit = {k = k, mask = ma, r = 0, path = [], an = -1, sel = true}; s._edit_zeigen(e[3][maxi(0, z - 1)] if n else -1); s.geist.visible = false
		elif t >= e[1] and not getan.has("g%d" % i):
			getan["g%d" % i] = 1; s.edit = {}; for c in s.kacheln: c.visible = false
			var fm := 0; for j: int in e[3]: fm |= 1 << j
			s.bau.umbauen(k, fm); melde("offen" if fm else "zu")
	if not da and s.edit.size(): s.edit = {}; for c in s.kacheln: c.visible = false
func schuss(f: Soldat, von: Vector3, nach: Vector3, w: String) -> void: f.rueck = 1.0; s.blitz.global_position = von; s.blitz.light_energy = 3.0; s._spur(von, nach); s.staub(nach, .4); melde(w)
func lauf_(f: Soldat, n: float) -> Vector3: return f.waffe.global_position + f.global_basis * (Basis(Vector3.RIGHT, n) * Vector3(0, .06, -.62))
func kamera() -> void:
	var k := m.kam as Camera3D; var c := 0 if t < .93 else (1 if t < 4.62 else (2 if t < 6.30 else (3 if t < 7.10 else (4 if t < 8.55 else 5)))); var b := bot.global_position; var bu := b.x / G.T - I; var by := b.y - Y * Bauten.S; var o: Vector3; var z: Vector3; var fo := 60.0
	match c:
		0: o = ort(-.42, .86, 2.05); z = ort(4.6, .60, 1.25); fo = 34 - clampf((t + 1.3) * 3.5, 0, 7)
		1: o = ort(bu + 1.05, 1.72, by + 2.5); z = ort(bu - .55, .5, by + 1.0); fo = 58
		2: o = ort(-1.15 + (t - 4.6) * .10, 2.55, 7.6 - (t - 4.6) * .8); z = ort(.92, .5, 2.6 - (t - 4.6) * .5); fo = 43
		3: o = ort(.09, .91, 2.75); z = ort(1.0, .40, 1.45); fo = 82
		4: o = ort(2.10, .985, 2.62); z = ort(.35, .60, 1.35); fo = 42 - clampf((t - 7.36) * 14, 0, 11)
		5: o = ort(.50, .36, 1.05); z = ort(1.16, .80, 1.10); fo = 58 - clampf((t - 9.2) * 4, 0, 8)
	var neu := c != kam_alt; var g := 1.0 if neu else .28
	if c == 1 and not neu: o = k.global_position.lerp(o, g); z = (k.get_meta("z") as Vector3).lerp(z, g)
	k.global_position = o; k.set_meta("z", z); k.look_at(z); k.fov = fo; ruck = maxf(0, ruck - .10); k.rotate_object_local(Vector3.BACK, ruck * .03 * sin(bild * 2.4)); k.rotate_object_local(Vector3.RIGHT, ruck * .02)
	if neu: kam_alt = c; melde("schnitt%d" % c); p.gras()
	else: m.welt.gras_um(k.global_position)
func takt(dt: float) -> void:
	t += dt; for q: Array in SETZEN: if einmal("s%s" % q[0], q[0]): s.bau.setzen(q[1], [I + q[2], J + q[3], Y + 6 * q[4], q[5]], "holz" if q[4] < 2 else "ziegel"); melde("bau")
	edit_takt(); var b := pos(t); bot_v = bot_v.lerp((b - (bot_alt if bot_alt != Vector3.INF else b)) / dt, .45); bot_alt = b; bot.global_position = b; var o := opfer.global_position; var auge := b + Vector3(0, 1.6, 0); var zb := o + Vector3(0, 1.62, 0)
	for e: Array in EDITS: if t > e[0] - .12 and t < e[1] + .02: var n: Node3D = s.bau.teile[schl(e[2])].node if s.bau.teile.has(schl(e[2])) else null; if n: zb = n.global_position + Vector3(0, 1.7 if e[2][0] == "w" else 0.0, 0)
	if t > 4.5 and t < 5.3: zb = ort(.5, .5, 1.0)
	if t > 9.2: zb = ort(.2, .3, 1.55)
	var w := zu(auge, zb); if t < 7.3 and absf(w.y) > .9: w.x = PI / 2
	gb = lerp_angle(gb, w.x, .38); nb = lerpf(nb, clampf(w.y, -1.0, .6), .38); bot.rotation.y = gb; bot.neig = nb; bot.tempo = bot_v * Vector3(1, 0, 1); bot.zielen = 1.0 if t > 7.3 and t < 8.4 else 0.0; bot.sprung = lerpf(bot.sprung, 1.0 if faellt() else 0.0, .5); if einmal("land1", 4.85) or einmal("land2", 6.15): bot.landung = 1.0; s.staub(b, 1.0); melde("landung")
	bot.ducken = lerpf(bot.ducken, 1.0 if t > 6.6 and t < 7.04 else 0.0, .4)
	if t < 7.66:
		var z2 := b + Vector3(0, 1.2, 0); if t > 5.3: z2 = ort(1.0, .2, 1.7)
		var w2 := zu(o + Vector3(0, 1.6, 0), z2); go = lerp_angle(go, w2.x, .16); no_ = lerpf(no_, clampf(w2.y, -.6, .8), .16); opfer.rotation.y = go; opfer.neig = no_; opfer.zielen = 1.0
		for z: float in SALVE:
			if not einmal("v%s" % z, z): continue
			var a := lauf_(opfer, no_); var r := Basis(Vector3.UP, go) * (Basis(Vector3.RIGHT, no_) * Vector3.FORWARD); var h := opfer.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + r * 40, 1)); schuss(opfer, a, h.position if h else a + r * 40, "gewehr"); var tk := Fest.was(h) if h else ""; if s.bau.teile.has(tk) and s.bau.teile[tk].node.get_child(0).visible: s.bau.zeige(tk, maxf(40, s.bau.teile[tk].hp - 16), a)
	if einmal("licht", 6.2): var li := OmniLight3D.new(); li.light_color = Color(1, .93, .82); li.light_energy = 1.5; li.omni_range = 6.5; li.omni_attenuation = .7; li.shadow_enabled = false; m.add_child(li); li.global_position = ort(.55, .55, 2.9) # nur für die Aufnahme
	if einmal("pump", 7.62): bot.pump = 0; schuss(bot, lauf_(bot, nb), o + Vector3(0, 1.66, 0), "flinte"); melde("kopf"); ruck = 1.0; mark.visible = true; mark.set_meta("t", t)
	if einmal("durchladen", 7.95): bot.pump = 1.0; melde("laden")
	if mark.visible: var a: float = t - mark.get_meta("t"); mark.global_position = o + Vector3(0, 2.05 + a * .5, 0); mark.modulate.a = clampf(2.2 - a * 2.2, 0, 1); mark.outline_modulate.a = mark.modulate.a
	if t > 7.64: var f := clampf((t - 7.64) / .62, 0, 1); f = f * f; var ab := f if f < 1 else 1.0; var h := Basis(Vector3.UP, go); opfer.global_basis = h * Basis(Vector3.RIGHT, ab * 1.50); opfer.global_position = ort(.35, .55, boden(.35, .55) + .02 + ab * .20) + h.z * ab * .25; opfer.zielen = 0
	if einmal("tanz", 9.3): bot.tanze(Katalog.taenze()[2][0]); melde("tanz")
	for q in s.spuren: if q.visible: var z: float = q.get_meta("t") - dt; q.set_meta("t", z); if z < 0: q.visible = false
	s.blitz.light_energy = maxf(0, s.blitz.light_energy - dt * 40); for f: Soldat in [bot, opfer]: f._hist = 0; f._takt = 0; if f == bot or t < 7.7: f.schritt(dt)
	kamera()
func lauf() -> void:
	G.args["auto"] = "1"; m.beginnen("bau", 5); s = m.spiel; await p.phys(4); await p.warte(3); for n: int in s.fahrz: s.fahrz[n].queue_free()
	s.fahrz.clear(); s.set_process(false); s.set_physics_process(false); m.set_process(false); m.hud.visible = false; s.ich.visible = false; s.ich.global_position = Vector3(-150, 80, 120); m.get_viewport().scaling_3d_scale = float(G.args.get("fein", ".85")); Engine.max_fps = 0
	Y = 0; Y = roundi(m.welt.hoch(ort(.5, .5, 0).x, ort(.5, .5, 0).z) / Bauten.S); print("GRUND Y=", Y, " ", range(-2, 8).map(func(u: int) -> float: return snappedf(boden(u, .5), .01)))
	opfer = Soldat.new(Color.WHITE, "", ""); bot = Soldat.new(Color.WHITE, "s18", ""); m.add_child(opfer); m.add_child(bot); opfer.nimm("gewehr"); bot.nimm("flinte"); opfer.global_position = ort(.35, .55, boden(.35, .55) + .02)
	mark = Label3D.new(); mark.text = "KOPFTREFFER"; mark.font_size = 72; mark.pixel_size = .0052; mark.outline_size = 16; mark.modulate = Color(1, .82, .2); mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; mark.no_depth_test = true; mark.visible = false; m.add_child(mark)
	for n: String in s.ton.st: if s.ton.st[n] is AudioStreamWAV: (s.ton.st[n] as AudioStreamWAV).save_to_wav("%s/ton_%s.wav" % [aus_(), n])
	var nur: Array = []; for x: String in str(G.args.get("zeiten", "")).split(",", false): nur.append(float(x))
	DirAccess.make_dir_recursive_absolute("/tmp/film"); if nur.size(): RenderingServer.render_loop_enabled = false
	var ende: float = float(G.args.get("bis", "11.6"))
	while t < ende:
		var f := 1.0; if t > 7.44 and t < 8.15: f = .34 # Zeitlupe
		takt(f / 30.0); bild += 1
		if nur.size():
			if t >= nur[0]:
				var zz: float = nur.pop_front(); RenderingServer.render_loop_enabled = true; for i in 2: await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_png("%s/film_%04d.png" % [aus_(), int(zz * 100)]); print("BILD ", zz, " ", Time.get_ticks_msec() / 1000, " s"); RenderingServer.render_loop_enabled = false; if nur.is_empty(): break
			await m.get_tree().process_frame; continue
		await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_jpg("/tmp/film/%04d.jpg" % bild, .93); if bild % 60 == 0: print("FILM ", bild, " ", Time.get_ticks_msec() / 1000, " s")
	print("FILM ENDE ", bild)
func aus_() -> String: return p.aus
