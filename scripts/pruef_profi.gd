class_name PruefProfi
extends RefCounted
# Lässt den Profi-Bot gegen einen Spieler antreten, der steht, läuft, baut oder oben sitzt
var p: Pruef; var m: Node3D; var s: Spiel
func _init(q: Pruef) -> void: p = q; m = q.m
func lauf() -> void:
	m.beginnen("bau", 5); s = m.spiel; await p.phys(10); var ges := 0; var gut := 0
	for f: Array in [["steht", Vector3(8, 0, 40)], ["steht auf Kante", Vector3(5.12 * 2, 0, 5.12 * 8)], ["läuft im Kreis", Vector3(8, 0, 40)], ["rennt weg", Vector3(-20, 0, 60)], ["rennt und baut", Vector3(-60, 0, 60)], ["baut sich ein", Vector3(8, 0, 40)], ["Turm 2 Etagen", Vector3(-20, 0, 60)], ["Turm 4 Etagen", Vector3(-20, 0, 60)], ["auf Rampe", Vector3(-60, 0, 60)], ["Hang", Vector3(-150, 0, -330)], ["im Haus", Vector3.INF], ["schlägt Wände ein", Vector3(8, 0, 40)], ["springt", Vector3(-20, 0, 60)]]:
		for n in 2: ges += 1; if await fall(f[0], f[1], n): gut += 1
	await runde()
	print("PROFI ERGEBNIS ", gut, " von ", ges)
func bilder() -> void: # was man von der Jagd sieht: von außen und aus den Augen des Spielers
	m.beginnen("bau", 5); s = m.spiel; await p.phys(10); m.hud.visible = false; for n: int in s.fahrz: s.fahrz[n].queue_free()
	s.fahrz.clear(); var i := s.ich; i.global_position = Vector3(8, .1, 38); i.gier = -2.2; i.hp = 100; i.sch = 50; var b := s._bot_neu(Profi.ID, "", 1777); b.global_position = Vector3(40, .1, 62); var c := Camera3D.new(); m.add_child(c); var t := 0.0; var nr := 0; var letzt := -9.0; var alt := -1; RenderingServer.render_loop_enabled = false
	while t < 25 and nr < 24:
		await p.phys(1); t += 1.0 / 60; var P := s.profi; if P == null: continue
		if t < 6 and P.lage == "jagd": i.gier = lerp_angle(i.gier, atan2(i.global_position.x - b.global_position.x, i.global_position.z - b.global_position.z), .1)
		var neu: bool = P.lage == "box" and P.akt != alt or s.rk_k != "" and P.lage == "box" and t - letzt > .10; alt = P.akt
		if not neu and t - letzt < (.7 if P.lage == "jagd" else .45): continue
		letzt = t; nr += 1; var bp := b.global_position; var op := i.global_position
		if P.lage == "jagd": var d := (op - bp).normalized(); c.global_position = bp - d * 5.5 + Vector3(d.z, 0, -d.x) * 4.5 + Vector3(0, 4.2, 0); c.look_at(bp + d * 3 + Vector3(0, 1.4, 0))
		elif P.da > 0 or not i.lebt: var d := (op - bp) * Vector3(1, 0, 1); d = d.normalized(); c.global_position = bp - d * 2.6 + Vector3(d.z, 0, -d.x) * .9 + Vector3(0, 2.5, 0); c.look_at(op + Vector3(0, 1.3, 0))
		else: c.global_position = op + Vector3(-9, 8, 9); c.look_at(op + Vector3(0, 1.5, 0))
		c.current = true; c.fov = 68; RenderingServer.render_loop_enabled = true; for q in 2: await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("%s/p_%02d_%s%d.png" % [p.aus, nr, P.lage, P.akt]); print("BILD ", nr, " t=%.2f %s akt=%d Edits=%d lebt=%s" % [t, P.lage, P.akt, P.edits, i.lebt]); RenderingServer.render_loop_enabled = false
		if not i.lebt and nr > 3: break
	RenderingServer.render_loop_enabled = true
func runde() -> void: # echte Runde: landet er allein am Funkturm?
	G.args["auftakt"] = "1"; m._raus() if m.has_method("_raus") else null; await p.warte(5); m.beginnen("br", 31); s = m.spiel; var ge := false; var t := 0.0; var land := {}
	while t < 110:
		await p.phys(1); t += 1.0 / 60
		for id: int in s.ferne: if s.ferne[id].has("erde") and not land.has(id): land[id] = s.ferne[id].p
		if s.auftakt.phase == "flug" and s.auftakt.fortschritt() > .93: break
	var nah := 0; for id: int in land: if id != Profi.ID and Vector2(land[id].x - Profi.ORT.x, land[id].z - Profi.ORT.z).length() < 80: nah += 1
	print("RUNDE t=%.0f Phase %s, abgesprungen %d, Profi landet bei %s, andere näher als 80 m am Funkturm: %d, Teilnehmer %d" % [t, s.auftakt.phase, land.size(), land.get(Profi.ID, "?"), nah, s.ferne.size() + s.akt.size()])
	if not s.auftakt.gesprungen: m.hud._tat("sprung", true)
	await p.phys(30); s.adm_ort(Profi.ORT.x + 40, Profi.ORT.z + 60); s.ich.sch = 50; t = 0.0; var ge2 := -1.0
	while t < 70 and s.ich.lebt:
		await p.phys(1); t += 1.0 / 60
		if ge2 < 0 and s.akt.has(Profi.ID) and s.akt[Profi.ID].modus == "boden": ge2 = t; print("RUNDE Profi am Boden bei ", s.akt[Profi.ID].global_position.snapped(Vector3.ONE), " t=%.1f" % t)
		if int(t * 60) % 600 == 0: print("   RUNDE t=%.0f hp=%.0f sch=%.0f gejagt=%s Edits=%d Bots nah=%d" % [t, s.ich.hp, s.ich.sch, s.profi.gejagt, s.profi.edits, s.akt.size() - 1])
	print("RUNDE Spieler ", "ausgeschaltet" if not s.ich.lebt else "lebt noch", " nach %.1f s, Edits %d, Boxen %d, Schüsse %d, Profi Abschüsse %s" % [t, s.profi.edits, s.profi.boxen, s.profi.schuesse, s.akt[Profi.ID].abschuesse if s.akt.has(Profi.ID) else "fern"])
func fall(name: String, ort: Vector3, nr: int) -> bool:
	for k: String in s.bau.teile.keys(): s.bau.entfernen(k)
	for id: int in s.akt.keys(): if s.akt[id].bot: s.akt[id].queue_free(); s.akt.erase(id)
	var i := s.ich; if ort == Vector3.INF: var h: Haus = s.welt.haeuser[4 + nr * 5]; ort = h.ort + Vector3(h.nx * G.T * .5, 0, h.nz * G.T * .5)
	i.global_position = ort + Vector3(0, s.welt.hoch(ort.x, ort.z) + .1, 0); i.velocity = Vector3.ZERO; i.lebt = true; i.hp = 100; i.sch = 50; i.modus = "boden"; i.collision_layer = 2; i.gier = 0; i.wunsch = Vector2.ZERO
	var c := Vector2i(floori(ort.x / G.T), floori(ort.z / G.T)); var y := roundi(s.welt.hoch(ort.x, ort.z) / Bauten.S); var et := 2 if name == "Turm 2 Etagen" else (4 if name == "Turm 4 Etagen" else 0)
	for e in et: for w: Array in [[c.x, c.y, y + e * 6, 0], [c.x, c.y + 1, y + e * 6, 0], [c.x, c.y, y + e * 6, 1], [c.x + 1, c.y, y + e * 6, 1]]: s.bau.setzen("w", w, "holz")
	if et: for e in et: s.bau.setzen("b", [c.x, c.y, y + 6 * e + 6, 0], "holz")
	if et: i.global_position = Vector3((c.x + .5) * G.T, (y + et * 6) * Bauten.S + .15, (c.y + .5) * G.T)
	if name == "auf Rampe": s.bau.setzen("r", [c.x, c.y, y, 0], "holz"); i.global_position = Vector3((c.x + .5) * G.T, y * Bauten.S + G.H * .6, (c.y + .4) * G.T)
	await p.phys(20); s.profi = null; var w0 := .6 + nr * 2.4; var bp := ort + Vector3(cos(w0), 0, sin(w0)) * (46 if nr == 0 else 30); bp.y = s.welt.hoch(bp.x, bp.z) + .1; var b := s._bot_neu(Profi.ID, "", 1777); b.global_position = bp
	var t := 0.0; var box := -1.0; var letzt := ""; var rng := RandomNumberGenerator.new(); rng.seed = nr; var nah := 1e9; var wech := 0
	while t < 40 and i.lebt:
		await p.phys(1); t += 1.0 / 60; var P := s.profi; if P == null: continue
		nah = minf(nah, b.global_position.distance_to(i.global_position)); if P.boxen and box < 0: box = t
		if P.lage != letzt: letzt = P.lage; wech += 1
		var f := int(t * 60)
		match name:
			"läuft im Kreis": i.gier += .02; i.wunsch = Vector2(0, -1); i.sprint = true
			"rennt weg", "rennt und baut", "springt", "Hang":
				if f % 90 == 0: i.gier = atan2(b.global_position.x - i.global_position.x, b.global_position.z - i.global_position.z) + rng.randf_range(-.9, .9)
				if name != "Hang" or f % 200 < 60: i.wunsch = Vector2(0, -1); i.sprint = true
				else: i.wunsch = Vector2.ZERO
				if name == "springt" and f % 50 == 0: i.spr = true
				if name == "rennt und baut" and f % 40 == 0: var z := s.bau.ziel("w", i.global_position, i.gier + PI, 0); if s.bau.geht("w", z) == "": s.tat_alle(["bau", "w", z, "ziegel"])
			"baut sich ein": if f % 12 == 0: var g := (f / 12 % 4) * PI / 2; var z := s.bau.ziel("w", i.global_position, g, 0); if s.bau.geht("w", z) == "": s.tat_alle(["bau", "w", z, "holz"])
			"schlägt Wände ein":
				if f % 35 == 0: var h := s.strahl(i.kopf(), Basis(Vector3.UP, i.gier) * Vector3.FORWARD, 3.2, i, 1); if h: s._teilschaden(Fest.was(h), 50, i.global_position)
				i.wunsch = Vector2(0, -1)
		if f % 240 == 0: print("   ", name, " t=%.0f %s akt=%d dist=%.1f dy=%.1f q=%d n=%s z=%s Teile=%d p=%s kl=%s" % [t, P.lage, P.akt, Vector2(b.global_position.x - i.global_position.x, b.global_position.z - i.global_position.z).length(), i.global_position.y - b.global_position.y, P.q.size(), P.n, P.zeit, s.bau.teile.size(), b.global_position.snapped(Vector3.ONE * .1), P.klettern if name == "auf Rampe" else {}])
	var P := s.profi; print("PROFI %s #%d: %s nach %.1f s, erste Box %.1f s, Edits %d, Boxen %d, Schüsse %d, Ansätze %d, nah %.1f, Teile %d" % [name, nr, "ERLEDIGT" if not i.lebt else "NICHT GESCHAFFT", t, box, P.edits, P.boxen, P.schuesse, P.neu_an, nah, s.bau.teile.size()])
	return not i.lebt
