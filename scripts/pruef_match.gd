class_name PruefMatch
extends RefCounted
# Spielt ganze Runden von der Lobby bis zum Abspann und zurück: Sieg, Niederlage, Duell. Zählt dabei Knoten, Objekte und Speicher.
# --runden=3 --tempo=6 --nur=sieg,tod,duell
var p: Pruef; var m: Node3D; var s: Spiel; var fehler: Array[String] = []; var stand: Array = []
func _init(q: Pruef) -> void: p = q; m = q.m
func soll(n: String, w: bool) -> void:
	if not w: fehler.append(n); print("  MATCH FEHLER ", n)
func lenken() -> void: # einfacher Spieler: springt ab, läuft in die Zone, plündert, schießt auf Gegner in Sicht
	var a := s.ich; if not a.lebt: return
	if a.modus in ["fall", "gleit"]: a.neig = -1.0; a.wunsch = Vector2(0, -1); return
	if s.auftakt and s.auftakt.phase == "flug" and not s.auftakt.gesprungen: if s.auftakt.fortschritt() > .45: a.spr = true
	if a.modus != "boden" or s.auftakt and s.auftakt.phase in ["insel", "einstieg"]: a.wunsch = Vector2.ZERO; return
	s.feuer = false; var b := 60.0; var o: Akteur = null
	for q in s.gegner(): var d := q.global_position.distance_to(a.global_position); if d < b and s.frei_sicht(q.kopf()): b = d; o = q
	var w := -1; for i in 5: if a.slots[i].size() and Waffen.ist_waffe(a.slots[i].art) and (a.slots[i].mag > 0 or a.vorrat[Waffen.W[a.slots[i].art].mun] > 0): w = i + 1; break
	if o and w > 0:
		if a.platz != w: s.waehlen(w)
		var d := o.global_position + Vector3(0, 1.2, 0) - s.kam.global_position; a.gier = atan2(-d.x, -d.z); a.neig = atan2(d.y, Vector2(d.x, d.z).length()); a.wunsch = Vector2(sin(s.t * 2.0), 0); s.feuer = Engine.get_physics_frames() % 24 < 16; return
	var z := Vector3(s.ziel_z.x, 0, s.ziel_z.y) - a.global_position; z.y = 0
	if s.modus == "duell": z = Vector3(-150, 0, 60) - a.global_position if s.gegner().is_empty() else s.gegner()[0].global_position - a.global_position
	elif z.length() < maxf(4.0, s.ziel_r * .5): z = Vector3(sin(s.t * .21), 0, cos(s.t * .17))
	a.gier = lerp_angle(a.gier, atan2(-z.x, -z.z) + sin(s.t * .9) * .5, .08); a.neig = 0; a.wunsch = Vector2(0, -1); a.sprint = true; a.spr = Engine.get_physics_frames() % 90 == 0
	if Engine.get_physics_frames() % 30 == 0 and s.naechstes().size() and s.naechstes()[0] in ["b", "k", "t"]: s.nehmen()
func zaehle(n: String) -> void:
	for i in 12: await m.get_tree().process_frame
	await m.get_tree().create_timer(.5).timeout; var x := [n, m.get_tree().get_node_count(), int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), OS.get_static_memory_usage() / 1048576]; stand.append(x)
	print("MATCH ZÄHLER %-14s Knoten %d, Objekte %d, Ressourcen %d, verwaist %d, Speicher %d MB" % x)
func runde(art: String, saat: int) -> void:
	var tempo := float(G.args.get("tempo", "6")); G.args["auftakt"] = "1"; G.args["auto"] = "1"; m.modus = "duell" if art.begins_with("duell") else "br"; m.beginnen(m.modus, saat); s = m.spiel; soll("Lobby ist im Spiel unsichtbar", not m.lobby.visible); Engine.time_scale = tempo; Engine.max_physics_steps_per_frame = 60
	var gott := not art.ends_with("tod"); G.adm.unl = gott; G.adm.god = gott; G.adm.time = tempo * 100; var vor := 0; var t0 := Time.get_ticks_msec(); var tot := -1.0; var ph := ""
	while not s.fertig and s.t < 900:
		await m.get_tree().physics_frame; Engine.time_scale = tempo
		if s.auftakt and s.auftakt.phase != ph: ph = s.auftakt.phase; print("  MATCH %s %s bei %.0f s" % [art, ph, s.t])
		if art != "duelltod": lenken()
		if art == "duell" and s.pause <= 0: for q in s.gegner(): if s.frei_sicht(q.kopf()): s.waehlen(1)
		if int(s.t) / 60 != vor:
			vor = int(s.t) / 60; var nb := 0
			for id: int in s.akt: nb += int(s.akt[id].bot)
			print("  MATCH %s t=%d lebend=%d nah=%d fern=%d Phase=%d Zone=%.0f Beute=%d Teile=%d Leben=%.0f Knoten=%d Siege=%s" % [art, s.t, s.lebend, nb, s.ferne.size(), s.phase, s.zr, s.beute.size(), s.bau.teile.size(), s.ich.hp, m.get_tree().get_node_count(), s.siege])
		if art == "tod" and not s.ich.lebt and tot < 0: tot = s.t; print("  MATCH eigener Tod bei %.0f s, Anzeige Platz %s" % [s.t, m.hud.ende_.get("platz")]); soll("Platz stimmt", m.hud.ende_.get("platz") == s.lebend + 1)
	Engine.time_scale = 1.0; s.feuer = false; s.ich.wunsch = Vector2.ZERO; G.adm.time = 100; soll(art + " endet", s.fertig); var e: Dictionary = m.hud.ende_; print("  MATCH %s zu Ende nach %.0f s Spielzeit (%.0f s echt): Sieg=%s Platz=%s Abschüsse=%s lebend=%d Lohn=%s" % [art, s.t, (Time.get_ticks_msec() - t0) / 1000.0, e.get("sieg"), e.get("platz"), e.get("ab"), s.lebend, e.get("lohn", {}).get("royals")])
	soll(art + " Ergebnis", e.get("sieg", null) == gott); if art == "sieg": soll("Platz 1", e.get("platz") == 1)
	await p.warte(30); await p.bild("match_%s_a" % art); await m.get_tree().create_timer(3.0).timeout; await p.bild("match_%s_b" % art); m.hud._layout(); soll("Knopf zur Lobby", m.hud.knoepfe.has("ende")); m.hud._tat("ende", true); await p.warte(5)
	soll("Lobby wieder da", m.lobby.visible and m.puppe.visible and m.spiel == null and not m.hud.visible); soll("Zeit läuft normal", Engine.time_scale == 1.0); G.adm.unl = false; G.adm.god = false; await zaehle(art); await p.bild("match_%s_c" % art)
func lauf() -> void:
	var nur: PackedStringArray = str(G.args.get("nur", "sieg,tod,duell,duelltod")).split(","); await zaehle("Lobby vorher")
	for i in int(G.args.get("runden", "3")): for n in nur: await runde(n, 100 + i)
	print("MATCH FERTIG Fehler=", fehler)
	for n in nur: var l := stand.filter(func(x: Array) -> bool: return x[0] == n); print("MATCH WACHSTUM ", n, " Knoten ", l.map(func(x: Array) -> int: return x[1]), " Objekte ", l.map(func(x: Array) -> int: return x[2]), " Speicher MB ", l.map(func(x: Array) -> int: return x[5]))
