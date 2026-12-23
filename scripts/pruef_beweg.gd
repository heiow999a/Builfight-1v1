class_name PruefBeweg
extends RefCounted
# Bewegungen: prüft JEDES Bild aller Übergänge auf T-Pose, Gelenksprünge und lose Hände. Mit Grafik zusätzlich Bildfolgen (Bogen je Ablauf).
var p: Pruef; var m: Node3D; var s: Spiel; var a: Akteur; var t := 0.0; var alt: Array[Quaternion] = []; var werte := {}; var tpose: Array[String] = []; var spruenge: Array[String] = []; var name_ := ""; var bogen: Image; var spalte := 0; var zeile := 0; var mitbild := false; var blickw := 2.5; var bo: MeshInstance3D
const DT := 1.0 / 60.0; const B := Vector2i(214, 300)
func _init(q: Pruef) -> void: p = q; m = q.m
static func ist_t(sol: Soldat) -> float: # wie nah an der T-Pose: 1 = Arme waagrecht zur Seite, Beine gerade
	var r := 1.0
	for S: String in ["Left", "Right"]:
		var x := -1.0 if S == "Left" else 1.0; var sch := sol.gp[Soldat.BI[S + "Arm"]]; var ha := sol.gp[Soldat.BI[S + "Hand"]]; var ru := sol.gq[0]; r = minf(r, (ru.inverse() * (ha - sch)).normalized().dot(Vector3(x, 0, 0)))
		var hue := sol.gp[Soldat.BI[S + "UpLeg"]]; var fu := sol.gp[Soldat.BI[S + "Foot"]]; r = minf(r, (ru.inverse() * (fu - hue)).normalized().dot(Vector3.DOWN))
	return r
static func ruhe_naehe(sol: Soldat) -> float: # mittlerer Winkel zur Ruhehaltung in Grad
	var su := 0.0; var n := 0
	for S: String in ["Left", "Right"]: for k: String in ["Arm", "ForeArm", "UpLeg", "Leg"]: var i: int = Soldat.BI[S + k]; su += rad_to_deg(sol.sk.get_bone_pose_rotation(i).angle_to(Soldat.RQ[i])); n += 1
	return su / n
func pruefe() -> void:
	var sol := a.sol; sol.fk() # Gelenkorte zur übernommenen Haltung
	var w: Array = werte.get(name_, [0.0, 0.0, 999.0, 0, ""]); var tp := ist_t(sol); w[0] = maxf(w[0], tp); w[2] = minf(w[2], ruhe_naehe(sol)); w[3] += 1
	if tp > .955 or ruhe_naehe(sol) < 4.0: if tpose.size() < 12: tpose.append("%s Bild %d (%.2f, %.0f Grad)" % [name_, w[3], tp, ruhe_naehe(sol)])
	if alt.size():
		for i in sol.gq.size():
			var g := rad_to_deg(alt[i].angle_to(sol.gq[i])); if g > w[1]: w[1] = g; w[4] = "%s, Bild %d" % [Soldat.SK.bones[i][0], w[3]]
			if g > 42.0 and not Soldat.SK.bones[i][0].contains("Toe") and spruenge.size() < 40: spruenge.append("%s Bild %d %s %.0f Grad" % [name_, w[3], Soldat.SK.bones[i][0], g]); break
	alt = sol.gq.duplicate(); werte[name_] = w
	for i in sol.gp.size(): if not sol.gp[i].is_finite(): tpose.append(name_ + " ungültige Zahl"); break
func schritt() -> void: # ein Bild von Hand: Bewegung, Haltung, Prüfung
	t += DT; s.t += DT; await m.get_tree().physics_frame
	if a.fz: s._fz_takt(DT)
	elif a.modus != "steht": a.laufen(DT, m.welt.hoch(a.global_position.x, a.global_position.z))
	a.merk(); a.g0 = a.g1; a.takt -= DT; if a.ladezeit > 0: a.ladezeit -= DT
	if s.hieb_t > 0: s.hieb_t -= DT
	if a.fz: a.fz.zeigen(DT)
	if not mitbild: s.kam.global_position = a.global_position + Vector3(2.5, 1.6, 2.5)
	a.sol._takt = 0; a.sol._hist = 0; a.zeigen(DT, 1.0); a.spr = false; pruefe()
func bild(dy := 1.0, weit := 4.2) -> void:
	if not mitbild: return
	bo.global_position = Vector3(a.global_position.x, m.welt.hoch(a.global_position.x, a.global_position.z), a.global_position.z); var z := a.global_position + Vector3(0, dy, 0); var k: Camera3D = m.kam; k.h_offset = 0; k.fov = 40; k.global_position = z + Vector3(sin(a.gier + blickw) * weit, .5, cos(a.gier + blickw) * weit); k.look_at(z); RenderingServer.render_loop_enabled = true; await m.get_tree().process_frame; await RenderingServer.frame_post_draw
	var im: Image = m.get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var q := Vector2i(im.get_size().y * B.x / B.y, im.get_size().y); var aus := im.get_region(Rect2i((im.get_size().x - q.x) / 2, 0, q.x, q.y)); aus.resize(B.x, B.y); bogen.blit_rect(aus, Rect2i(Vector2i.ZERO, B), Vector2i(spalte * B.x, zeile * B.y)); spalte += 1; RenderingServer.render_loop_enabled = false
func reihe(n: String, dauer: float, tu: Callable, dy := 1.0, weit := 4.2, bilder := 9) -> void: # tu(Zeit) steuert, über die Dauer verteilt entstehen die Bilder
	name_ = n; spalte = 0; var z := 0.0; var bi := 0
	while z < dauer:
		tu.call(z); await schritt(); z += DT
		if bi < bilder and z >= dauer * bi / bilder: bi += 1; await bild(dy, weit)
	zeile += 1
func auf(q: Vector3, h := 0.0) -> void: a.global_position = Vector3(q.x, m.welt.hoch(q.x, q.z) + .05 + h, q.z); a.velocity = Vector3.ZERO; a.g0 = Vector3.INF
func neu(n: int) -> void:
	if mitbild: bogen = Image.create(B.x * 9, B.y * n, false, Image.FORMAT_RGB8)
	zeile = 0; spalte = 0
func sichern(n: String) -> void: if mitbild: bogen.save_png("%s/%s.png" % [p.aus, n]); print("BILD ", n)
func lauf() -> void:
	mitbild = DisplayServer.get_name() != "headless"; m.beginnen("bau", 5); s = m.spiel; a = s.ich; await p.phys(5); await p.warte(3); s.set_process(false); s.set_physics_process(false); m.hud.visible = false; G.args["auto"] = "1"; var O := Vector3(-150, 0, 60); auf(O); a.gier = 0; a.neig = 0; s.waehlen(1, true); s.kam.global_position = a.global_position + Vector3(3, 1.6, 3)
	s.fahrz[902].queue_free(); s.fahrz.erase(902); G.E.fps_an = 0.0
	if mitbild: # nur Figur und schlichter Boden: die ganze Karte bräuchte hier ohne Grafikkarte zehn Sekunden je Bild
		m.welt.visible = false; bo = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); bo.mesh = pm; var bm := StandardMaterial3D.new(); bm.albedo_color = Color(.45, .47, .45); bm.roughness = 1; bo.material_override = bm; m.add_child(bo); bo.global_position = Vector3(-150, m.welt.hoch(-150, 60), 60); m.sonne.directional_shadow_max_distance = 20; m.leistung.set_process(false); RenderingServer.render_loop_enabled = false
	neu(8); var vor := func(v: float, spr := false) -> void: a.wunsch = Vector2(0, -v); a.sprint = spr
	await reihe("Stehen", .5, func(_z: float) -> void: vor.call(0.0)); alt = []
	await reihe("Anlaufen bis Sprint", 1.5, func(z: float) -> void: vor.call(1.0, z > .5))
	await reihe("Schießen im Sprint", .9, func(z: float) -> void: vor.call(1.0, true); if fmod(z, .15) < DT: a.sol.rueck = 1.0)
	await reihe("Sprung und Landung", 1.25, func(z: float) -> void: vor.call(1.0, true); a.spr = z > .1 and z < .1 + DT)
	await reihe("Anhalten und Ducken", .9, func(z: float) -> void: vor.call(0.0); a.ducken = z > .35)
	a.ducken = false; await reihe("Nachladen", 2.2, func(z: float) -> void: if z < DT: a.ladezeit = 2.1)
	await reihe("Waffe wechseln auf Pump", .8, func(z: float) -> void: if z < DT: s.waehlen(2, true))
	await reihe("Zielen und Schuss", .9, func(z: float) -> void: a.zielen = z > .1 and z < .7; if absf(z - .45) < DT * .6: a.sol.rueck = 1.0; a.sol.pump = 1.0)
	sichern("beweg_1"); neu(8); a.zielen = false
	await reihe("Wechsel auf Spitzhacke", .7, func(z: float) -> void: if z < DT: s.waehlen(0, true))
	await reihe("Spitzhacke Hieb", .86, func(z: float) -> void: if z < DT: a.sol.hieb())
	await reihe("Hiebe im Lauf", 1.3, func(z: float) -> void: vor.call(1.0, false); if fmod(z, .58) < DT: a.sol.hieb())
	vor.call(0.0); await reihe("Tanz und zurück", 2.0, func(z: float) -> void: if z < DT: a.sol.tanze("t09"); if absf(z - 1.4) < DT * .6: a.sol.tanze(""))
	s.waehlen(1, true)
	for i in 21: await reihe_kurz("Tanzwechsel t%02d" % i, .5, "t%02d" % i)
	await reihe("Tanz Ende in Lauf", .8, func(z: float) -> void: if z < DT: a.sol.tanze(""); vor.call(1.0, z > .3))
	auf(O); var q: Fahrzeug = s.fahrz[901]; q.global_position = Vector3(-148, m.welt.hoch(-148, 60) + .1, 60); q.g0 = q.global_transform; q.g1 = q.g0; vor.call(0.0); a.modus = "boden"
	await reihe("Aufsteigen Quad", 1.0, func(z: float) -> void: if absf(z - .15) < DT * .6: s.einsteigen(901))
	await reihe("Absteigen Quad", .9, func(z: float) -> void: if absf(z - .1) < DT * .6: s.aussteigen())
	sichern("beweg_2"); neu(6); auf(O, 130.0); a.modus = "fall"; a.luft_t = 0; a.neig = -.4; a.velocity = Vector3(0, -10, 0); a.spr = false
	await reihe("Freier Fall", 1.6, func(z: float) -> void: a.wunsch = Vector2(0, -1); a.neig = -.4 - .6 * smoothstep(.6, 1.3, z), .3, 6.0)
	await reihe("Gleiter öffnen", 1.4, func(z: float) -> void: if z < DT: a.global_position.y = m.welt.hoch(O.x, O.z) + Akteur.GLEITAB - 1.0; a.wunsch = Vector2(0, -1); a.neig = -.3, 2.6, 9.5)
	await reihe("Gleiter Kurven", 2.6, func(z: float) -> void: a.gier += DT * 1.5 * (1.0 if z < 1.3 else -1.0), 2.6, 9.5)
	a.global_position.y = m.welt.hoch(a.global_position.x, a.global_position.z) + 4.0
	await reihe("Landen am Gleiter", 1.6, func(_z: float) -> void: pass, 1.6, 7.0)
	a.wunsch = Vector2.ZERO; a.neig = 0; await reihe("Ausscheiden", 1.2, func(z: float) -> void: if absf(z - .15) < DT * .6: a.lebt = false, .7, 4.6)
	a.lebt = true; await reihe("Wiederbeleben", .6, func(_z: float) -> void: pass)
	sichern("beweg_3")
	for n: String in werte: if werte[n][3] > 0: print("BEWEGUNG %-26s T-Ähnlichkeit höchstens %.2f, schnellstes Gelenk %3.0f Grad je Bild (%s), Abstand zur Ruhehaltung mind. %3.0f Grad" % [n, werte[n][0], werte[n][1], werte[n][4], werte[n][2]])
	print("BEWEGUNG T-Pose gefunden: ", tpose); print("BEWEGUNG Gelenksprünge: ", spruenge)
	# Figuren, die weit weg oder mitten in der Luft auftauchen: schon das erste Bild muss eine Haltung haben
	var schlecht := 0; var nn := 0; s.kam.global_position = O + Vector3(0, 2, 0)
	for d: float in [12.0, 45.0, 80.0, 140.0, 250.0]:
		for mo: String in ["boden", "fall", "gleit"]:
			var b := s._bot_neu(-3000 - nn, "Neu", 900); b.global_position = O + Vector3(d, 30.0 if mo != "boden" else .1, 0); b.modus = mo; b.merk(); b.sol._takt = nn; b.zeigen(DT, 1.0); nn += 1
			var r := ruhe_naehe(b.sol); b.sol.fk(); if r < 6.0 or ist_t(b.sol) > .955 or not b.sol.sk.get_bone_pose_rotation(5).is_normalized(): schlecht += 1; print("  T-POSE beim Auftauchen: %d m, %s (%.0f Grad)" % [d, mo, r])
			b.queue_free(); s.akt.erase(b.id)
	print("BEWEGUNG Auftauchen: ", nn - schlecht, " von ", nn, " sofort in Haltung")
func reihe_kurz(n: String, dauer: float, tanz: String) -> void:
	name_ = n; a.sol.tanze(tanz); var z := 0.0; a.wunsch = Vector2.ZERO
	while z < dauer: await schritt(); z += DT
