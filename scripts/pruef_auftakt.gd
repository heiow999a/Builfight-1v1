class_name PruefAuftakt
extends RefCounted
# Prüft den Zustandsautomaten des Rundenbeginns: Reihenfolge, Wege über die Rampe, Eingabesperre, Zeitlimit, Überspringen, Gleichlauf online (--test=auftakt, mit --bilder=1 auch Aufnahmen)
var p: Pruef; var m: Node3D; var gut := 0; var nein: Array[String] = []
func _init(q: Pruef) -> void: p = q; m = q.m
func ok(n: String, w: bool) -> void:
	if w: gut += 1
	else: nein.append(n)
func neu(saat: int) -> Auftakt: G.args["auftakt"] = "1"; m.beginnen("br", saat); await p.phys(3); return (m.spiel as Spiel).auftakt
func bild(n: String) -> void: if G.args.has("bilder"): await p.warte(2); await p.bild(n)
func lauf() -> void:
	G.touch = true; G.pad = false; G.E.fps_an = 0.0; m.get_viewport().scaling_3d_scale = float(G.args.get("fein", ".8")); var a := await neu(31); var s: Spiel = m.spiel; ok("beginnt auf der Insel", a.phase == "insel"); s.ich.global_position = Auftakt.ORT + Vector3(-3, .1, 21); s.ich.gier = -.25; s.kpos = s.ich.kopf(); p.gras(); await p.phys(4); await bild("au_insel"); a.t = Auftakt.WARTE - .1; await p.phys(12); ok("Countdown führt zum Einsteigen", a.phase == "einstieg"); s.feuer = true; s.tasten[KEY_W] = true; s.ich.wunsch = Vector2(0, -1); await p.phys(2); ok("Eingaben gesperrt", not s.feuer and s.tasten.is_empty() and s.ich.wunsch == Vector2.ZERO)
	var tief := 9.0; var sprung := 0.0; var vor := s.ich.global_position; var naechst_ := 1.5; var i := 0; var karte_zu := true
	while a.phase == "einstieg" and a.t < 40:
		await p.phys(1); var q := s.ich.global_position; if a.voll < 0: sprung = maxf(sprung, q.distance_to(vor)); tief = minf(tief, q.y)
		vor = q; if a.t > 2 and i == 0: i = 1; m.hud._tat("karte", true); await p.phys(2); karte_zu = not m.hud.gk.visible
		if a.t > naechst_ and G.args.has("bilder"): await bild("au_e%02d" % int(a.t * 10)); naechst_ += 2.0
		if a.voll > 0 and i == 1: i = 2; var l := a.flieger.to_local(q); ok("Spieler steht im Laderaum (%s)" % l.round(), absf(l.x) < 1.4 and l.z < Auftakt.SCH and absf(l.y - Auftakt.LADE) < .1); print("EINSTIEG alle drin nach %.1f s, %d Leute" % [a.t, a.start.size()])
	ok("Karte bleibt zu", karte_zu); ok("läuft gleichmäßig (größter Schritt %.2f m)" % sprung, sprung < .35); ok("nie unter dem Boden", tief > -.1); ok("danach Flug", a.phase == "flug" and s.ich.modus == "flug"); ok("Höhe", s.ich.global_position.y > 200); await p.phys(120); a.t = a.dauer * .3; await p.phys(5); await bild("au_flug"); a.t = a.dauer * .4; await p.phys(2); m.hud._tat("sprung", true); await p.phys(3); ok("Absprung", a.gesprungen and s.ich.modus == "fall"); s.ich.global_position.y = 130; await p.phys(60); await bild("au_fall"); a.t = a.dauer; await p.phys(2); ok("Match läuft", a.phase == "spiel"); ok("kein Rückschritt", not a._wechsel("insel") and a.phase == "spiel"); m._raus(); await p.warte(3)
	# Zeitlimit: ein Spieler steht am Ende der Insel vor der Nase der Maschine
	a = await neu(32); s = m.spiel; s.ich.global_position = Auftakt.ORT + Vector3(3, .1, -80); a.t = Auftakt.WARTE; await p.phys(2); var im_rumpf := 0
	while a.phase == "einstieg" and a.voll < 0 and a.t < 40: await p.phys(1); var l := a.flieger.to_local(s.ich.global_position); im_rumpf += int(absf(l.x) < 2.2 and l.z > -14 and l.z < Auftakt.SCH - .3 and l.y < -1.6)
	ok("Zeitlimit hält (%.1f s)" % a.t, a.t < Auftakt.GRENZE); ok("läuft um den Rumpf herum", im_rumpf == 0); while a.phase == "einstieg" and a.t < 40: await p.phys(1)
	ok("in der Luft vor %.0f s" % (Auftakt.GRENZE + 4), a.phase == "flug"); m._raus(); await p.warte(3)
	a = await neu(33); a.t = Auftakt.WARTE; await p.phys(30); a.ueberspringen(); await p.phys(2); ok("Überspringen allein sofort", a.phase == "flug"); m._raus(); await p.warte(3)
	# Mitspieler ohne eigene Entscheidung: der Gastgeber gibt den Takt vor
	a = await neu(34); Netz.an = true; Netz.host = false; Netz.mp = WebRTCMultiplayerPeer.new(); ok("Rolle Mitspieler", not Netz.meister()); a.netz(1, ["auftakt", "insel", 7.0]); ok("Uhr übernommen", absf(a.t - 7.0) < .01); a.netz(2, ["auftakt", "flug", 1.0]); ok("nur der Gastgeber zählt", a.phase == "insel"); a.netz(1, ["auftakt", "einstieg", .5]); ok("folgt ins Einsteigen", a.phase == "einstieg"); await p.phys(20); a.ueberspringen(); ok("Mitspieler überspringt nicht allein", a.phase == "einstieg"); a.netz(1, ["auftakt", "flug", .6]); ok("folgt in den Flug", a.phase == "flug" and absf(a.t - .6) < .01); Netz.an = false; Netz.mp = null
	a = null; m._raus(); await p.warte(3); G.args.erase("auftakt"); print("AUFTAKT ok=", gut, " Fehler=", nein)
