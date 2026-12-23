class_name PruefTruhe
extends RefCounted
# Truhen: Zustände, Flugbahnen, Landung am Boden und nicht in Wänden, Sperre, Sog, kein Doppelöffnen, Aufräumen. Mit Bild eine Folge der Phasen.
var p: Pruef; var m: Node3D; var s: Spiel
func _init(q: Pruef) -> void: p = q; m = q.m
func lauf() -> void:
	m.beginnen("br", 4711); s = m.spiel; await p.phys(6); G.args["auto"] = "1"; var a := s.ich
	for id: int in s.akt.keys(): if s.akt[id].bot: s.akt[id].queue_free(); s.akt.erase(id)
	s.ferne.clear(); s.fertig = true; a.modus = "boden"; var raum := s.get_world_3d().direct_space_state; var n := 0; var wand := 0; var luft := 0; var tief := 0; var bahnw := 0; var stueck := 0
	for nr: int in s.kisten.keys():
		var k: Dictionary = s.kisten[nr]; if k.auf: continue
		var vor := s.beute.keys(); s.tat_alle(["kiste", nr, nr * 13]); n += 1
		for b: int in s.beute.keys():
			if b in vor: continue
			stueck += 1; var q: Vector3 = s.beute[b].p; var o: Vector3 = k.p + Vector3(0, .62, 0)
			var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, .25, 0), q - Vector3(0, .3, 0), 1)); if h.is_empty(): luft += 1
			if q.y < k.p.y - 1.5: tief += 1
			var kb := SphereShape3D.new(); kb.radius = .12; var x := PhysicsShapeQueryParameters3D.new(); x.shape = kb; x.transform.origin = q + Vector3(0, .3, 0); x.collision_mask = 1; if raum.intersect_shape(x, 1).size(): wand += 1
			var T := Beutewurf.dauer(o, q); var alt := Beutewurf.bahn(o, q, T, .12); var stoss := false
			for i in 12:
				var z := Beutewurf.bahn(o, q, T, .12 + (T - .2) * (i + 1) / 12.0); if raum.intersect_ray(PhysicsRayQueryParameters3D.create(alt, z, 1)): stoss = true
				alt = z
			if stoss: bahnw += 1
	print("TRUHE geöffnet ", n, ", Stücke ", stueck, ": schwebend ", luft, ", in Wand oder Möbel ", wand, ", Etage tiefer ", tief, ", Flugbahn durch etwas hindurch ", bahnw)
	await m.get_tree().create_timer(3.2).timeout; var zust := {}; var rest := 0
	for nr: int in s.kisten: if s.kisten[nr].node is Truhe: var tr: Truhe = s.kisten[nr].node; zust[tr.zustand] = zust.get(tr.zustand, 0) + 1; rest += tr.innen.size() + tr.glanz.size() + int(tr.is_processing())
	for q in 5: print("  Flug ", s.wurf.flug.size()); await p.warte(1)
	print("TRUHE Zustände danach ", zust, " (2 = offen), übrige Leuchtteile ", rest, ", fliegend ", s.wurf.flug.size(), " ", s.wurf.flug.slice(0, 1), " ", s.wurf.is_processing())
	# frische Runde: Ablauf einer Truhe mit Sperre, Sog, Doppelöffnen
	m._raus(); await p.warte(3); m.beginnen("br", 4712); s = m.spiel; a = s.ich; await p.phys(4); s.ferne.clear(); s.fertig = true
	for id: int in s.akt.keys(): if s.akt[id].bot: s.akt[id].queue_free(); s.akt.erase(id)
	var nr0 := 0
	for nr: int in s.kisten: if s.kisten[nr].node is Truhe and absf(s.kisten[nr].p.y - m.welt.hoch(s.kisten[nr].p.x, s.kisten[nr].p.z)) < .6: nr0 = nr; break
	var k: Dictionary = s.kisten[nr0]; var vorn := Vector3(sin(k.w), 0, cos(k.w)); a.modus = "boden"; a.global_position = k.p + vorn * 2.0 + Vector3(0, .1, 0); a.velocity = Vector3.ZERO; a.gier = atan2(vorn.x, vorn.z); a.neig = -.25; a.sol.schirm_auf(false); s.kpos = a.kopf(); await p.phys(4); await p.warte(8)
	await p.bild("truhe_0zu"); print("TRUHE Hinweis: ", m.hud.naechst, " Zustand ", (k.node as Truhe).zustand); var b0 := s.beute.size(); s.nehmen(); var b1 := s.beute.size(); s.nehmen(); s.tat_alle(["kiste", nr0, 99]); print("TRUHE Beute +", b1 - b0, ", zweites Öffnen +", s.beute.size() - b1, ", Zustand ", (k.node as Truhe).zustand)
	var holz: int = a.mat.holz; var mun: int = a.vorrat.values().reduce(func(x: int, y: int) -> int: return x + y); var t0 := s.t; var hoch := 0.0; var fb := 0
	while s.t - t0 < 2.6:
		await m.get_tree().process_frame
		for f in s.wurf.flug: if f.t > 0: hoch = maxf(hoch, (f.n as Node3D).position.y - k.p.y)
		if DisplayServer.get_name() != "headless" and fb < 6 and s.t - t0 > [.10, .30, .55, .85, 1.3, 2.3][fb]: await p.bild("truhe_%d" % (fb + 1)); fb += 1
		if s.t - t0 < .5 and s.naechstes().size() and s.naechstes()[0] == "b": print("  SPERRE verletzt nach %.2f s" % (s.t - t0))
	print("TRUHE höchster Punkt %.2f m, Sog aktiv oder fertig: Munition +%d Holz +%d, Zustand %d" % [hoch, a.vorrat.values().reduce(func(x: int, y: int) -> int: return x + y) - mun, a.mat.holz - holz, (k.node as Truhe).zustand])
	var w := 0
	for b in s.im_umkreis(s.beute_f, s.beute, k.p, 4.0): if Waffen.ist_waffe(s.beute[b].art): a.global_position = s.beute[b].p + Vector3(0, .1, 0); await p.phys(2); s.nehmen(); s.nehmen(); w += 1
	await m.get_tree().create_timer(.6).timeout; print("TRUHE Waffe genommen: ", a.slots.filter(func(x: Dictionary) -> bool: return x.size() > 0), " (", w, " lag da), Sog übrig ", s.wurf.sog.size())
	# Altern: weit weg und alt verschwindet, der Rest bleibt
	s.leg_alle(Vector3(300, 5, 300), ["holz", 10, 0]); var nn := s.beute.size(); for b: int in s.beute: s.beute[b].seit = s.t - 500.0
	s._alt_n = 19; s._beute_altern(); print("TRUHE Aufräumen: ", nn, " -> ", s.beute.size(), " Stücke")
