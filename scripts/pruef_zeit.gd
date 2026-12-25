class_name PruefZeit
extends RefCounted
# Rechenzeit im vollen Match: wie lange brauchen die einzelnen Teile je Bild und je Rechenschritt (nur mit --test=zeit)
var p: Pruef; var m: Node3D; var s: Spiel; var su := {}; var mx := {}; var n := {}
func _init(q: Pruef) -> void: p = q; m = q.m
func mess(k: String, f: Callable) -> void:
	var a := Time.get_ticks_usec(); f.call(); var d := (Time.get_ticks_usec() - a) / 1000.0; su[k] = su.get(k, 0.0) + d; mx[k] = maxf(mx.get(k, 0.0), d); n[k] = n.get(k, 0) + 1
func aus(t: String) -> void:
	print("ZEIT --- ", t); var ks := su.keys(); ks.sort_custom(func(a: String, b: String) -> bool: return su[a] > su[b])
	for k: String in ks: print("ZEIT %-22s Mittel %6.3f ms   höchstens %6.2f ms   (%d)" % [k, su[k] / n[k], mx[k], n[k]])
	su = {}; mx = {}; n = {}
func flug() -> void: # Hubschrauberflug quer über die Karte: wo entstehen Aussetzer?
	var a := s.ich; var dt := 1.0 / 60.0; s.set_process(false); s.set_physics_process(false); m.hud.set_process(false); a.modus = "gleit"
	for i in 1500:
		await m.get_tree().process_frame; a.hp = 100; a.lebt = true; var w := i * .004; var o := Vector3(cos(w * 1.7) * 260 * sin(w), 0, sin(w * 2.3) * 260); o.y = m.welt.hoch(o.x, o.z) + 30 + 22 * sin(i * .02); a.global_position = o; a.velocity = Vector3.ZERO; a.merk(); a.gier += .01
		mess("Bots", func() -> void: s._bots(dt)); mess("Türen", func() -> void: s._tueren(dt)); mess("Sturm", func() -> void: s._sturm(dt)); mess("Fahrzeuge", func() -> void: s._fz_takt(dt)); mess("Hud", func() -> void: m.hud._process(dt)); mess("Gras", func() -> void: m.welt.gras_um(s.kam.global_position)); mess("Bild ohne Gras", func() -> void: s._process(dt))
	aus("Flug"); s.set_process(true); s.set_physics_process(true); m.hud.set_process(true)
func lauf() -> void:
	G.mobil = true; G.touch = true; G.qual = int(G.args.get("qual", "1")); G.args["auto"] = "1"; m.modus = "br"; m.beginnen("br", 31); s = m.spiel; await p.phys(5)
	if s.auftakt: s.auftakt.queue_free() if s.auftakt is Node else null; s.auftakt = null
	for id: int in s.ferne: s.ferne[id].erase("ab"); s.ferne[id].erase("erde"); s.ferne[id].erase("aus")
	var a := s.ich; a.modus = "boden"; a.visible = true; a.sol.schirm_auf(false); a.global_position = Vector3(18, m.welt.hoch(18, 2.5) + .1, 2.5); a.velocity = Vector3.ZERO; s._voll(a); s.waehlen(1, true); var k := 0
	for id: int in s.ferne.keys(): # zwanzig Bots in die Nähe
		if id == Profi.ID: continue
		k += 1; if k < 20: s.ferne[id].p = Vector3(18 + cos(k * 1.7) * (20 + k * 3), 0, 2.5 + sin(k * 1.7) * (20 + k * 3))
	for i in 240: a.hp = 100; await m.get_tree().physics_frame
	if G.args.has("flug"): await flug(); return
	if G.args.has("fall"): # vier Figuren fallen gleichzeitig: Kosten der Gliederketten
		await frei("ohne Fallen"); var l: Array = s.akt.values().filter(func(x: Akteur) -> bool: return x.bot and x.id != Profi.ID); l.sort_custom(func(x: Akteur, y: Akteur) -> bool: return x.global_position.distance_to(a.global_position) < y.global_position.distance_to(a.global_position))
		for x: Akteur in l.slice(0, 8): s._tot(x.id, a.id, "Test")
		await p.warte(3); print("ZEIT Gliederketten aktiv: ", Ragdoll.aktiv); await frei("beim Fallen"); await p.warte(200); print("ZEIT danach aktiv: ", Ragdoll.aktiv); await frei("danach"); return
	var nah := 0; for id: int in s.akt: if s.akt[id].bot: nah += 1
	print("ZEIT Bots in der Nähe: ", nah, "  Knoten ", m.get_tree().get_node_count()); s.set_process(false); s.set_physics_process(false); m.hud.set_process(false)
	for durch in 2:
		for i in 360:
			await m.get_tree().physics_frame; a.hp = 100; a.lebt = true; a.wunsch = Vector2(0, -1); a.sprint = true; a.gier += .01; var dt := 1.0 / 60.0
			if durch == 0: mess("Rechenschritt ganz", func() -> void: s._physics_process(dt)); for z in 2: mess("Bild ganz", func() -> void: s._process(dt / 2)); mess("HUD", func() -> void: m.hud._process(dt / 2))
			else:
				s.ld_takt += 1; mess("eigene Bewegung", func() -> void: a.laufen(dt, m.welt.hoch(a.global_position.x, a.global_position.z))); mess("Bots", func() -> void: s._bots(dt)); mess("Türen", func() -> void: s._tueren(dt)); mess("Sturm", func() -> void: s._sturm(dt)); mess("Fahrzeuge", func() -> void: s._fz_takt(dt)); mess("Bau", func() -> void: s._bau_takt(dt)); for id: int in s.akt: (s.akt[id] as Akteur).merk()
				for z in 2:
					mess("eigene Figur", func() -> void: a.zeigen(dt / 2, 1.0)); mess("andere Figuren", func() -> void: for id: int in s.akt: if id != a.id: s.akt[id].zeigen(dt / 2, 1.0)); mess("Schritte", func() -> void: for id: int in s.akt: s._schritte(s.akt[id])); mess("Kamera", func() -> void: s.kamera(dt / 2)); mess("Geist", s._geist); mess("Aufsammeln", s._selbst_sammeln); mess("Gras", func() -> void: m.welt.gras_um(s.kam.global_position)); mess("Umrisse", s._chams); mess("Luft", s._luftwirkung); mess("Haus-Licht", func() -> void: m.welt.haus_an(a.global_position))
		aus("ganz" if durch == 0 else "Teile")
	for i in 200:
		await m.get_tree().physics_frame; a.velocity = Basis(Vector3.UP, a.gier) * Vector3(0, -.3, -6); a.gier += .01; mess("nur gleiten", a.move_and_slide); mess("passt", func() -> void: a._passt(a.global_position, 1.8)); mess("stufe", func() -> void: a._stufe(a.global_position, Vector3(0, 0, -.1))); mess("hoch", func() -> void: m.welt.hoch(a.global_position.x, a.global_position.z)); mess("strahl", func() -> void: s.strahl(a.kopf(), Vector3(1, 0, 0), 60, a, 1))
	aus("Bewegung"); var sp := m.get_world_3d().space; print("ZEIT Physik: aktive ", Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), " Paare ", Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), " statische Körper ", m.find_children("*", "StaticBody3D", true, false).size(), " Flächen ", m.find_children("*", "Area3D", true, false).size(), " lose ", m.find_children("*", "RigidBody3D", true, false).size())
	for x in m.find_children("*", "RigidBody3D", true, false).slice(0, 5): print("ZEIT lose ", x.get_path(), x.sleeping, x.freeze)
	Engine.max_fps = 0; var za := {}; for q: Node in m.find_children("*", "", true, false): if q.is_processing() or q.is_physics_processing() or q.is_processing_internal(): var kl: String = (q.get_script() as Script).get_global_name() if q.get_script() else q.get_class(); za[kl] = za.get(kl, 0) + 1
	print("ZEIT laufende Knoten: ", za); await funken(false); await funken(true); for k2: int in s.kisten: (s.kisten[k2].node as Node).call("nah", false) if s.kisten[k2].node is Truhe else null
	await frei("alles aus"); s.set_process(true); await frei("+ Bild"); s.set_physics_process(true); await frei("+ Rechenschritt"); m.hud.set_process(true); await frei("+ HUD")
func frei(t: String) -> void: # ganze Bilder ohne Begrenzung, wie sie wirklich ablaufen
	var z: Array[float] = []; var v := Time.get_ticks_usec(); var t0 := v
	while v - t0 < 3000000: s.ich.hp = 100; s.ich.lebt = true; await m.get_tree().process_frame; var j := Time.get_ticks_usec(); z.append((j - v) / 1000.0); v = j
	var mi := (v - t0) / 1000.0 / z.size(); z.sort(); print("ZEIT Bild %-16s Mittel %5.2f ms, schlechteste 5 Prozent %5.2f ms, 1 Prozent %5.2f ms" % [t, mi, z[int(z.size() * .95)], z[int(z.size() * .99)]])
func funken(an: bool) -> void: # was die Funken aller Truhen kosten würden, wenn sie immer liefen
	for k: int in s.kisten: if s.kisten[k].node is Truhe: (s.kisten[k].node as Truhe).nah(an)
	await p.warte(200); var x := 0.0; for i in 400: await m.get_tree().process_frame; x += Performance.get_monitor(Performance.TIME_PROCESS) * 1000
	print("ZEIT Funken überall ", an, ": %.2f ms je Bild" % (x / 400))
