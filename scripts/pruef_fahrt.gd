class_name PruefFahrt
extends RefCounted
# Misst Fahrverhalten, Flug, Zusammenstöße, Ein- und Aussteigen und fotografiert die große Karte
var p: Pruef; var m: Node3D; var s: Spiel
func _init(q: Pruef) -> void: p = q; m = q.m
func start() -> void:
	m.beginnen("bau", 5); s = m.spiel; await p.phys(5)
func rein(n: int) -> Fahrzeug: var f: Fahrzeug = s.fahrz[n]; s.ich.modus = "boden"; s.ich.global_position = f.global_position + Vector3(1.6, .2, 0); await p.phys(3); s.einsteigen(n); await p.phys(2); return f
func fahr(w: Vector2, sek: float, sp_ := false, ru := false) -> void:
	G.args["auto"] = "1"; for i in int(sek * 60): s.ich.wunsch = w; s.ich.hoch_ = sp_; s.ich.runter_ = ru; await p.phys(1)
func km(f: Fahrzeug) -> float: return f.velocity.length() * 3.6
func lauf() -> void:
	await start(); var w: Welt = m.welt; print("WELT Häuser=", w.haeuser.size(), " Brücken=", w.bruecken.size(), " Bäume=", w.fest.st.keys().filter(func(k: String) -> bool: return k[0] == "T").size(), " Stücke=", w.fest.st.size(), " Kisten=", w.kisten.size(), " Fahrzeuge=", s.fahrz.size())
	for n: String in Welt.STADT: print("STADT ", n, " Gebäude=", (Welt.STADT[n][2] as String).split(" ").size() - (Welt.STADT[n][2] as String).count("-")); 
	print("ZIEGELHAUSEN Gebäude=", Welt.HS.filter(func(h: Array) -> bool: return absf(h[1]) < 16 and absf(h[2]) < 14).size()); var eng := 0
	for a in w.haeuser.size():
		var A: Haus = w.haeuser[a]; for b in range(a + 1, w.haeuser.size()): var B: Haus = w.haeuser[b]; if Rect2(A.ort.x, A.ort.z, A.nx * G.T, A.nz * G.T).intersects(Rect2(B.ort.x, B.ort.z, B.nx * G.T, B.nz * G.T)): eng += 1; print("  ÜBERLAPPT ", A.typ, A.ort, B.typ, B.ort)
		if Welt.fluss(A.ort.x + A.nx * 2.5, A.ort.z + A.nz * 2.5) < 16: print("  HAUS IM FLUSS ", A.typ, A.ort)
	print("ÜBERLAPPUNGEN ", eng)
	for b: Vector2 in w.bruecken: # über jede Brücke laufen
		var best := Vector2.RIGHT; for l: Array in Welt.strassen(): for k in (l[2] as Array).size() - 1: var A := Vector2(l[2][k][0], l[2][k][1]); var B := Vector2(l[2][k + 1][0], l[2][k + 1][1]); if b.distance_to(Geometry2D.get_closest_point_to_segment(b, A, B)) < .2: best = (B - A).normalized()
		var o := b - best * 22; var a := s.ich; a.modus = "boden"; a.global_position = Vector3(o.x, w.hoch(o.x, o.y) + .3, o.y); a.gier = atan2(-best.x, -best.y); a.velocity = Vector3.ZERO; a.sprint = true; var tief := 9.0; for i in 480: a.wunsch = Vector2(0, -1); G.args["auto"] = "1"; await p.phys(1); tief = minf(tief, a.global_position.y); if Vector2(a.global_position.x, a.global_position.z).distance_to(o) > 44: break
		print("BRÜCKE ", b.round(), " geschafft=", Vector2(a.global_position.x, a.global_position.z).distance_to(o) > 43, " tiefster Punkt %.2f" % tief)
	# Quad
	var f := await rein(901); print("QUAD drin=", s.ich.fz == f, " modus=", s.ich.modus); f.global_position = Vector3(-60, .2, 0); f.gier = -PI / 2; f.velocity = Vector3.ZERO; await fahr(Vector2.ZERO, 1.0); print("QUAD steht: y=%.3f über Grund, Räder am Boden=%d, Neigung %.1f Grad" % [f.hoehe(), f.am_grund, rad_to_deg(f.hoch.angle_to(Vector3.UP))]); s.ich.zeigen(.016, 1); for S: String in ["Left", "Right"]: print("  Faust am Lenker ", S, " %.3f m" % s.ich.sol._faust(S, s.ich.sol.fasst[S][0], s.ich.sol.fasst[S][1]))
	var ort0 := Vector3(-250, w.hoch(-250, 12) + .3, 12); f.global_position = ort0; f.gier = -PI / 2; f.velocity = Vector3.ZERO; for sek in 4: await fahr(Vector2(0, -1), .5); print("  nach %.1f s: %.0f km/h, y über Grund %.2f" % [(sek + 1) * .5, km(f), f.hoehe()])
	var sx := f.global_position; var v0 := km(f); var t0 := s.t; await fahr(Vector2(0, 1), .1); while f.velocity.length() > 1 and s.t - t0 < 5: await fahr(Vector2(0, 1), .05)
	print("  Bremsen aus %.0f km/h: %.1f m, %.1f s" % [v0, sx.distance_to(f.global_position), s.t - t0]); f.global_position = Vector3(-150, w.hoch(-150, 56) + .3, 56); f.velocity = Vector3.ZERO; await fahr(Vector2(0, -1), 1.2); var g0 := f.gier; await fahr(Vector2(1, -.6), 1.0); print("  Kurve rechts: %.0f Grad in 1 s bei %.0f km/h, Querneigung %.1f Grad" % [rad_to_deg(angle_difference(f.gier, g0)), km(f), rad_to_deg(asin(clampf(-f.global_basis.x.y, -1, 1)))]); f.velocity *= 1.0; g0 = f.gier; var ri := f.velocity.normalized(); s.ich.hoch_ = true; await fahr(Vector2(1, 0), .6, true); print("  Handbremse: Driftwinkel %.0f Grad" % rad_to_deg((-f.global_basis.z).angle_to(f.velocity.normalized() if f.velocity.length() > 1 else ri)))
	var dw := func() -> float: return rad_to_deg((-f.global_basis.z * Vector3(1, 0, 1)).angle_to(f.velocity * Vector3(1, 0, 1))) if f.velocity.length() > 1.5 else 0.0
	for li: float in [1.0, -1.0]:
		f.global_position = Vector3(-250, w.hoch(-250, 12) + .3, 12); f.gier = -PI / 2; f.velocity = Vector3.ZERO; await fahr(Vector2(0, -1), 1.8); var mxd := 0.0; for i in 72: await fahr(Vector2(li, -.4), 1.0 / 60, true); mxd = maxf(mxd, dw.call())
		var tf := 0.0
		while dw.call() > 9.0 and tf < 4.0: await fahr(Vector2(-li * .4, -1), 1.0 / 60); tf += 1.0 / 60
		print("  Drift %s: Winkel höchstens %.0f Grad, danach in %.1f s wieder gerade, noch %.0f km/h" % ["rechts" if li > 0 else "links", mxd, tf, km(f)])
	for art: String in ["holz", "metall"]: # frontal in eine Wand
		p.leer(s); s.bau.setzen("w", [-29, 11, 0, 1], art); s.bau.setzen("w", [-29, 12, 0, 1], art); f.hp = 400; f.global_position = Vector3(-29 * G.T - 26, w.hoch(-174, 61) + .2, 11.8 * G.T); f.gier = -PI / 2; f.velocity = Vector3.ZERO; s.fx.wackel = 0; var vm := 0.0; var wk := 0.0; var hm := 0.0; var weit := -99.0
		for i in 190: await fahr(Vector2(0, -1 if f.hp >= 400 and s.fx.wackel <= 0 else 0), 1.0 / 60); vm = maxf(vm, km(f)); wk = maxf(wk, s.fx.wackel); hm = maxf(hm, rad_to_deg(f.hoch.angle_to(Vector3.UP))); weit = maxf(weit, f.global_position.x + 29 * G.T)
		print("  Aufprall %s mit %.0f km/h: Schaden %.0f, Wand steht noch=%s, Fahrzeug %.1f m hinter der Wandlinie, Kamerastoß %.2f, Aufbau schaukelt bis %.0f Grad, Tempo danach %.0f" % [art, vm, 400 - f.hp, s.bau.teile.size() > 1, weit, wk, hm, km(f)])
	p.leer(s); f.hp = 400
	var hoechst := 0.0; var luftz := 0; f.global_position = Vector3(200, w.hoch(200, -260) + .3, -260); f.gier = .8; f.velocity = Vector3.ZERO; var kipp := 0.0; for i in 420: await fahr(Vector2(sin(i * .02) * .3, -1), 1.0 / 60); hoechst = maxf(hoechst, f.velocity.length() * 3.6); luftz += int(f.am_grund == 0); kipp = maxf(kipp, rad_to_deg(f.hoch.angle_to(Vector3.UP)))
	print("  Gelände 7 s: Spitze %.0f km/h, %d Schritte in der Luft, größte Neigung %.0f Grad, Schaden %.0f" % [hoechst, luftz, kipp, 400 - f.hp]); s.aussteigen(); await p.phys(20); print("QUAD raus: modus=", s.ich.modus, " über Grund %.2f" % (s.ich.global_position.y - w.hoch(s.ich.global_position.x, s.ich.global_position.z)), " Platz frei=", f.fahrer() == 0); await p.phys(240); print("  steht danach still: %.2f m/s" % f.velocity.length())
	# Umfahren und Schaden
	var e := s._bot_neu(-500, "Ziel", 900); e.global_position = Vector3(-140, w.hoch(-140, 56) + .1, 56); e.set_meta("fest", 1); f = await rein(901); f.global_position = Vector3(-165, w.hoch(-165, 56) + .3, 56); f.gier = -PI / 2; f.velocity = Vector3.ZERO; s.ich.team = 0; for i in 230: e.global_position = Vector3(-140, w.hoch(-140, 56) + .1, 56); e.velocity = Vector3.ZERO; await fahr(Vector2(0, -1), 1.0 / 60); if e.hp < 100: break
	print("  Gegner angefahren: Leben %.0f, Tempo %.0f km/h" % [e.hp, km(f)]); s._fz_schaden(901, 9999); await p.phys(5); print("  Quad zerstört: weg=", not s.fahrz.has(901), " Spieler modus=", s.ich.modus, " Leben=%.0f" % s.ich.hp); s.ich.hp = 100; s.ich.lebt = true
	# Hubschrauber
	f = await rein(902); print("KOPTER drin=", s.ich.fz == f); s.ich.gier = f.gier; await fahr(Vector2.ZERO, 2.2); print("  Drehzahl %.2f am Boden=%d Neigung %.1f" % [f.dreh, f.am_grund, rad_to_deg(f.global_basis.y.angle_to(Vector3.UP))]); s.ich.zeigen(.016, 1); for S: String in ["Left", "Right"]: print("  Faust am Hebel ", S, " %.3f m" % s.ich.sol._faust(S, s.ich.sol.fasst[S][0], s.ich.sol.fasst[S][1]))
	await fahr(Vector2.ZERO, 4.0, true); print("  Steigen 4 s: %.1f m hoch, %.1f m/s" % [f.hoehe(), f.velocity.y]); await fahr(Vector2(0, -1), 1.0); print("  Vorwärts 1 s: %.0f km/h, Nase %.0f Grad" % [km(f), rad_to_deg(asin(clampf(-f.global_basis.z.y, -1, 1)))]); await fahr(Vector2(0, -1), 3.0); print("  Vorwärts 4 s: %.0f km/h, Nase %.0f Grad, Höhe %.1f" % [km(f), rad_to_deg(asin(clampf(-f.global_basis.z.y, -1, 1))), f.hoehe()]); s.ich.gier += 1.2; g0 = f.gier; await fahr(Vector2(0, -1), 1.0); print("  Drehen: %.0f Grad in 1 s" % rad_to_deg(angle_difference(g0, f.gier)))
	await fahr(Vector2.ZERO, 5.0); print("  Schweben: %.1f km/h" % km(f)); await fahr(Vector2.ZERO, 22.0, false, true); print("  Sinken bis Boden: Höhe %.2f, am Boden=%d, Zustand %.0f" % [f.hoehe(), f.am_grund, f.hp]); await fahr(Vector2.ZERO, 5.0, true); s.aussteigen(); await p.phys(3); print("  Absprung aus %.0f m: modus=%s" % [f.hoehe(), s.ich.modus]); await p.phys(600); print("  Hubschrauber ohne Pilot: Höhe %.1f, Zustand %.0f" % [f.hoehe(), f.hp])
	f = await rein(902); s.ich.gier = f.gier; await fahr(Vector2.ZERO, 6.0, true); var r := RandomNumberGenerator.new(); r.seed = 3; var nm := 0.0; var gm := 0.0; var schl := 0 # wildes Steuern: bleibt er beherrschbar?
	for i in 60:
		var st := Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)); s.ich.gier += r.randf_range(-1.2, 1.2)
		for q in 20: await fahr(st, 1.0 / 60, i % 5 == 0, i % 7 == 0); nm = maxf(nm, rad_to_deg(f.global_basis.y.angle_to(Vector3.UP))); gm = maxf(gm, absf(f.gier_v)); schl += int(not f.global_position.is_finite())
	print("  Wildes Steuern 20 s: größte Neigung %.0f Grad, Drehen höchstens %.1f rad/s, ungültig %d" % [nm, gm, schl]); var ts := s.t
	while f.velocity.length() > .3 and s.t - ts < 8: await fahr(Vector2.ZERO, 1.0 / 60)
	print("  Knüppel los: steht nach %.1f s, Neigung %.1f Grad" % [s.t - ts, rad_to_deg(f.global_basis.y.angle_to(Vector3.UP))]); s.aussteigen(); await p.phys(3)
	print("SPEICHER ", OS.get_static_memory_usage() / 1048576, " MB, Knoten ", m.get_tree().get_node_count())
func bilder() -> void:
	var nur: PackedStringArray = str(G.args.get("nur", "")).split(",", false); var will := func(n: String) -> bool: return nur.is_empty() or n in nur
	m.get_viewport().scaling_3d_scale = float(G.args.get("fein", ".7")); await start(); s.set_physics_process(false); var w: Welt = m.welt
	for q: Array in [["k_luft", Vector3(-389, 95, 60), Vector3(-389, 0, -107)], ["k_strasse", Vector3(-440, 2.2, -103), Vector3(-389, 3, -110)], ["k_platz", Vector3(84, 6, -364), Vector3(112, 1, -384)], ["k_fluss", Vector3(-188, 3.0, 62), Vector3(-206, -.5, 10)], ["k_bruecke", Vector3(372, 3.6, -36), Vector3(395, 0, -62)], ["k_weit", Vector3(250, 60, 330), Vector3(330, 0, 120)]]:
		if not will.call(q[0]): continue
		m.hud.visible = false; s.ich.visible = false; s.set_process(false); m.kam.global_position = q[1]; m.kam.look_at(q[2]); m.kam.fov = 65; p.gras(); await p.warte(3); await p.bild(q[0])
	s.set_process(true); m.hud.visible = true; s.ich.visible = true; s.set_physics_process(true)
	if will.call("f_quad"):
		var f := await rein(901); f.global_position = Vector3(-404, .1, -104); f.gier = -PI / 2; s.ich.gier = -PI / 2 + .5; s.ich.neig = -.1; await fahr(Vector2(.2, -1), .4); G.touch = true; p.gras(); await p.warte(3); await p.bild("f_quad"); s.ich.gier = -PI / 2 + 2.5; await p.warte(3); await p.bild("f_quad2"); s.aussteigen(); await p.phys(3)
	if will.call("f_kopter"):
		var f := await rein(902); s.ich.gier = f.gier + .7; await p.warte(3); await p.bild("f_kopter0"); await fahr(Vector2.ZERO, 2.0); f.global_position = Vector3(-160, 30, 30); f.gier = 1.9; f.velocity = Vector3(-18, 0, 6); s.ich.gier = 2.5; s.ich.neig = -.15; await fahr(Vector2(0, -1), .5); await p.warte(3); await p.bild("f_kopter")
	if will.call("k_karte"): s.ich.global_position = Vector3(-200, 1, 0); m.hud._tat("karte", true); await p.warte(4); await p.bild("k_karte")
