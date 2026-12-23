class_name PruefZiel
extends RefCounted
# Vergleichsbilder zu den Zielbildern (Karte, Spawninsel, Hubschrauber, Wald, Gebiete): --test=ziel --nur=insel,heli,...
var p: Pruef; var m: Node3D; var s: Spiel
func _init(q: Pruef) -> void: p = q; m = q.m
func steh(o: Vector3, zu: Vector3, neig := -.05) -> void: # Spieler an Ort o, Blick auf zu
	p.hin(o, atan2(-(zu.x - o.x), -(zu.z - o.z)), neig); s.kpos = s.ich.kopf(); await p.warte(5); p.gras(); await p.warte(5)
func frei(n: String, o: Vector3, zu: Vector3, fov := 62.0) -> void: # freie Kamera, Höhe über Grund
	s.set_process(false); m.hud.visible = false; s.ich.visible = false; s.ich.global_position = Vector3(o.x, m.welt.hoch(o.x, o.z), o.z); o.y += m.welt.hoch(o.x, o.z); zu.y += m.welt.hoch(zu.x, zu.z); m.kam.global_position = o; m.kam.look_at(zu); m.kam.fov = fov; await p.warte(3); p.gras(); await p.warte(3); await p.bild(n)
	s.set_process(true); m.hud.visible = true; s.ich.visible = true
func lauf() -> void:
	var nur: PackedStringArray = str(G.args.get("nur", "")).split(",", false); var w := func(n: String) -> bool: return nur.is_empty() or n in nur
	G.touch = true; G.E.fps_an = 0.0; m.get_viewport().scaling_3d_scale = float(G.args.get("fein", ".8"))
	if w.call("insel"):
		G.args["auftakt"] = "1"; m.beginnen("br", 77); s = m.spiel; await p.warte(4); s.auftakt.t = 6.0
		s.ich.global_position = Auftakt.ORT + Vector3(17, .1, 13); s.ich.gier = .72; s.ich.neig = .06; s.kpos = s.ich.kopf(); await p.warte(6); s.auftakt.t = 7.6; await p.warte(2); await p.bild("z_insel"); m._raus(); await p.warte(3); G.args.erase("auftakt")
	m.beginnen("bau", 5); s = m.spiel; s._voll(s.ich); s.waehlen(1, true)
	if w.call("karte"):
		p.hin(Vector3(-150, 0, 330), 0); s.modus = "br"; s.zone = Vector2(20, -20); s.zr = 700; s.ziel_z = Vector2(20, -90); s.ziel_r = 330; await p.warte(4); m.hud._tat("karte", true); await p.warte(4); await p.bild("z_karte"); m.hud.gk.sicht.zurueck(Vector2(20, -20), 3.0); s.marken[Netz.ich()] = Vector2(60, -40); await p.warte(3); await p.bild("z_karte2"); s.marken.clear(); m.hud.gk.zu(); m.hud._tat("pause", true); await p.warte(3); await p.bild("z_pause"); m.hud._tat("weiter", true); s.modus = "bau"
	if w.call("heli"):
		var lp := Welt.landeplatz("Seebrück"); var f: Fahrzeug = null; for q: Fahrzeug in s.fahrz.values(): if q.art == "kopter" and (f == null or q.global_position.distance_to(Vector3(lp.x, 0, lp.y)) < f.global_position.distance_to(Vector3(lp.x, 0, lp.y))): f = q
		f.global_position = Vector3(lp.x, m.welt.hoch(lp.x, lp.y) + .3, lp.y); f.gier = -1.75; f.velocity = Vector3.ZERO; f.ruhe = 0; await p.phys(60); await steh(Vector3(lp.x + 1.0, 0, lp.y + 9.5), Vector3(lp.x + .2, 0, lp.y), -.10); await p.bild("z_heli")
	if w.call("wald"): await steh(Vector3(-78, 0, 40), Vector3(-30, 0, 14)); await p.bild("z_wald"); await steh(Vector3(-190, 0, -178), Vector3(-172, 0, -140)); await p.bild("z_wald2")
	if w.call("wald3"): await steh(Vector3(-26, 0, -150), Vector3(-20, 0, -110)); await p.bild("z_wald3")
	if w.call("haus"): await steh(Vector3(-11, 0, -4.5), Vector3(-4, 0, -14), .02); await p.bild("z_haus")
	for o: Array in Welt.ORTE:
		if not (w.call("orte") or w.call(o[0])): continue
		await frei("o_" + o[0], Vector3(o[1] + o[3] * .75, 26, o[2] + o[4] + 34), Vector3(o[1], 0, o[2]))
	if w.call("luft"): # Blick aus dem Flugzeug und beim Gleiten
		for q: Array in [["l_flug", Vector3(60, 265, 260), Vector3(-40, 0, -120)], ["l_gleit", Vector3(-300, 75, -20), Vector3(-389, 0, -140)]]:
			s.set_process(false); m.hud.visible = false; s.ich.visible = false; m.kam.global_position = q[1]; m.kam.look_at(q[2]); m.kam.fov = 72; m.env.fog_density = .00026 if q[1].y > 200 else .0007; m.welt.gras_um(q[1]); await p.warte(4); await p.bild(q[0])
		m.env.fog_density = .0013; s.set_process(true); m.hud.visible = true; s.ich.visible = true
	for q: Array in [["Seebrueck", Vector3(45.5, 1.8, -398), Vector3(34, 1.5, -436)], ["Seebrueck2", Vector3(12, 2.6, -455), Vector3(30, 2, -410)], ["Hafen", Vector3(-16, 2.0, -257), Vector3(-48, 3.5, -276)], ["Hohenfels", Vector3(-389, 1.8, -99), Vector3(-368, 6, -84)], ["Altmarkt", Vector3(-276, 1.9, 243), Vector3(-250, 2, 262)], ["Suedstadt", Vector3(-24, 1.9, 233), Vector3(20, 2.5, 228)], ["Eisenau", Vector3(394, 1.9, -172), Vector3(416, 6, -224)], ["Stahlwerk", Vector3(128, 1.9, -150), Vector3(110, 9, -190)], ["Kiesgrube", Vector3(-262, 1.9, 14), Vector3(-238, 2, 26)], ["Kornhof", Vector3(-164, 1.9, 104), Vector3(-126, 4, 112)], ["Goldacker", Vector3(372, 1.9, 145), Vector3(410, 6, 176)], ["Waldkirch", Vector3(-538, 1.9, -455), Vector3(-492, 8, -486)], ["Moosbach", Vector3(-550, 1.9, 326), Vector3(-580, 2, 340)], ["Kaltenbrunn", Vector3(256, 1.9, 540), Vector3(282, 2, 552)], ["Silberried", Vector3(545, 1.9, 462), Vector3(568, 5, 480)], ["Birkenau", Vector3(500, 1.9, -468), Vector3(540, 3, -480)], ["Funkturm", Vector3(-250, 1.9, -248), Vector3(-262, 16, -296)], ["Bergwacht", Vector3(262, 1.9, 266), Vector3(286, 6, 286)], ["Tannberg", Vector3(262, 1.9, 24), Vector3(240, 2.5, 10)], ["Wolfsruh", Vector3(-172, 1.9, -118), Vector3(-190, 1.5, -132)], ["Falkenhain", Vector3(-152, 1.9, -540), Vector3(-126, 3, -526)], ["Flussheim", Vector3(-128, 1.9, 402), Vector3(-104, 3, 416)]]:
		if w.call("boden") or w.call("b_" + q[0]): await frei("b_" + q[0], q[1], q[2], 68)
