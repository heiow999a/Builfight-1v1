class_name Pruef
extends RefCounted
# Automatische Prüfläufe (nur mit --test=...)
var m: Node3D; var aus: String
func _init(main: Node3D, was: String) -> void: m = main; aus = str(G.args.get("aus", "user://")); merken(); _lauf(was)
func merken() -> void: Engine.set_meta("pruef", self)
func bild(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [aus, n]); print("BILD ", n, " t=", Time.get_ticks_msec() / 1000, " s ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Aufrufe")
func warte(n: int) -> void: for i in n: await m.get_tree().process_frame
func gras() -> void: for i in 160: m.welt.gras_um(m.kam.global_position, true)
func hin(p: Vector3, g: float, n := -.04) -> void: var a: Akteur = m.spiel.ich; a.global_position = p + Vector3(0, maxf(m.welt.hoch(p.x, p.z), .06) + .05, 0); a.velocity = Vector3.ZERO; a.gier = g; a.neig = n; a.modus = "boden"; a.sol.schirm_auf(false)
func _lauf(was: String) -> void:
	await warte(4)
	if was == "bilder": await bilder()
	elif was == "portraet": await portraet()
	elif was == "schau": await schau()
	elif was == "luft": await luft()
	elif was == "spiel": await spielen()
	elif was == "edit": await editieren()
	elif was == "bau": await bau_pruefen()
	elif was == "steuer": await steuern(); return
	elif was == "skins": await skins()
	elif was == "karten": await karten()
	elif was == "haeuser": await haeuser()
	elif was == "skala": await PruefSkala.lauf(self)
	elif was == "ziel": await PruefZiel.new(self).lauf()
	elif was == "karte": await PruefKarte.new(self).lauf()
	elif was == "auftakt": await PruefAuftakt.new(self).lauf()
	elif was == "fernbild": await PruefFernbild.lauf(self)
	elif was == "last": await PruefLast.new(self).lauf()
	elif was == "fahrt": await PruefFahrt.new(self).lauf()
	elif was == "profi": await PruefProfi.new(self).lauf()
	elif was == "profibild": await PruefProfi.new(self).bilder()
	elif was == "karte6": await PruefFahrt.new(self).bilder()
	elif was == "eingabe": await PruefEingabe.new(self).lauf()
	elif was == "laden": await laden()
	elif was == "treffer": await PruefTreffer.new(self).lauf()
	elif was == "truhe": await PruefTruhe.new(self).lauf()
	elif was == "match": await PruefMatch.new(self).lauf()
	elif was == "beweg": await PruefBeweg.new(self).lauf()
	elif was == "lauf": await PruefLauf.new(self).lauf()
	elif was == "rohr": await PruefRohr.new(self).lauf()
	elif was == "tipp": await PruefTipp.new(self).lauf()
	elif was == "zeit": await PruefZeit.new(self).lauf()
	elif was == "takt": await PruefTakt.new(self).lauf()
	elif was == "effekt": await PruefEffekt.new(self).lauf()
	elif was == "anzeige": await PruefAnzeige.new(self).lauf()
	elif was == "vulkan": await PruefVulkan.lauf(self)
	elif was == "netz": await PruefNetz.new(self).lauf()
	elif was == "host" or was == "gast": await netz(was)
	print("PRUEFUNG FERTIG")
	if OS.has_feature("web") and was == "gast": # läuft das Spiel weiter, wenn der Gastgeber geht?
		for i in 14: await m.get_tree().create_timer(5).timeout; print("WEITER ", i, " Bild ", Engine.get_frames_drawn(), " im Raum=", Netz.aktiv())
	if not OS.has_feature("web"): m.get_tree().quit()
func bilder() -> void:
	var nur: PackedStringArray = str(G.args.get("nur", "")).split(",", false); var w := func(n: String) -> bool: return nur.is_empty() or n in nur
	m.get_viewport().scaling_3d_scale = float(G.args.get("fein", ".6")); await warte(4); gras(); await warte(3); if w.call("lobby"): await bild("lobby")
	m.beginnen("bau", 5); var s: Spiel = m.spiel; s._voll(s.ich); s.waehlen(1, true)
	for q: Array in [["strasse", Vector3(133.5, 0, -88), 0.0], ["dorf", Vector3(18, 0, 2.5), 1.45], ["innen", Vector3(23.2, 0, -11.9), -.42], ["treppe", Vector3(26.0, 0, -14.4), -.62], ["ziel2", Vector3(136.5, 0, -72), .28], ["ziel3", Vector3(20.2, 0, -14.6), -.98], ["haus", Vector3(-22, 0, 9), .62], ["baum", Vector3(-72, 0, -60), 2.2], ["innen2", Vector3(17.6, 0, -11.6), .2], ["halle", Vector3(150, 0, -121), .5], ["wald", Vector3(-70, 0, -90), 1.0], ["dorf2", Vector3(-60, 0, 0), -1.75], ["werk2", Vector3(134, 0, -150), 3.0]]:
		if not w.call(q[0]): continue
		hin(q[1], q[2]); s.kpos = s.ich.kopf(); await warte(8); gras(); await warte(12); await bild(q[0])
	if w.call("bauen"): # Rampe, Wände, Boden an der Dorfstraße wie im Zielbild
		hin(Vector3(28, 0, 2.6), 1.45); await warte(3); s.modus = "bau"; for z: Array in [["w", [4, 0, 0, 0], "holz"], ["r", [3, 0, 0, 0], "holz"], ["w", [4, -1, 0, 0], "holz"]]: print("BAU ", z[0], " ", s.bau.geht(z[0], z[1]), " ", s.bau.setzen(z[0], z[1], z[2]))
		hin(Vector3(25, 0, 9), .35); s.baut = true; s.bau_t = "b"; await warte(8); gras(); await warte(14); await bild("bauen"); s.baut = false
	if w.call("edit"): # Raster und fertige Formen
		hin(Vector3(-150, 0, 61), 0); G.edit_auto = false; await warte(3)
		for z: Array in [["w", [-31, 11, 0, 0], 18], ["w", [-30, 11, 0, 0], 0], ["w", [-29, 11, 0, 0], 11], ["w", [-32, 11, 0, 0], 16], ["r", [-28, 10, 0, 0], 17], ["w", [-31, 11, 6, 0], 455], ["b", [-32, 11, 6, 0], 9], ["d", [-29, 10, 0, 0], 3]]:
			s.bau.setzen(z[0], z[1], "holz" if z[1][0] != -32 else "ziegel", 0); s.bau.umbauen(s.bau.teile.keys()[-1], z[2], Formen.zu_r(Formen.treppe(z[2]).exit) if z[0] == "r" else -1)
		hin(Vector3(-151, 0, 65.5), 0, .08); s.ich.global_position.x = -29.5 * G.T; await warte(8); gras(); await warte(6); s.editieren(); if s.edit.size(): s._edit_druck(1); s._edit_druck(4)
		await warte(4); await bild("edit"); s.edit_zu(); s.waehlen(2); s.ich.sol.wechsel = .72; s.ich.gier = .5
		for i in 4: s.ich.sol.wechsel = .72; await warte(1)
		s.ich.sol.wechsel = .62; await warte(1); await bild("wechsel"); G.adm.unl = true; m.adm.tab = 0; m.adm.auf(); await warte(5); await bild("admin"); m.adm.zu(); G.adm.unl = false; m.adm.auf(); await warte(5); await bild("code"); m.adm.zu(); m.hud.pausiert = true; await warte(3); await bild("pause"); m.hud.pausiert = false
		G.adm.unl = true; G.adm.esp = true; s.adm_bots(3); var bi := 0; for id: int in s.akt: if s.akt[id].bot: s.akt[id].global_position = s._frei(s.ich.global_position + Basis(Vector3.UP, s.ich.gier) * Vector3(-6 + bi * 6, 0, -14 - bi * 5)); bi += 1
		await warte(12); await bild("esp"); G.adm.unl = false; G.adm.esp = false; s.waehlen(1, true)
	if w.call("zug"): # Waffenwechsel in vier Schritten nebeneinander, von vorn rechts
		hin(Vector3(8, 0, 40), 0); s.ich.sol.visible = false; var q := []
		for i in 5:
			var f := Soldat.new(); m.add_child(f); f.position = Vector3(5 + i * 1.5, m.welt.hoch(5 + i * 1.5, 34) + .02, 34); f.rotation.y = PI - .75; f.nimm("gewehr"); f.ruecken_art = "flinte"; f.nimm("flinte"); q.append(f)
		await warte(4)
		for i in 5: var f: Soldat = q[i]; f.wechsel = [.98, .76, .58, .34, .12][i]; if i > 2: f.w_art = "flinte"; f.waffe.mesh = Soldat.waffennetz("flinte"); f.ruecken_art = "gewehr"
		m.spiel.set_process(false); m.kam.global_position = Vector3(8, m.welt.hoch(8, 38) + 1.45, 39.2); m.kam.look_at(Vector3(8, m.welt.hoch(8, 34) + 1.1, 34)); m.kam.fov = 50; m.hud.visible = false
		for i in 5: for z in 3: q[i]._hist = 0; q[i]._takt = 0; q[i].schritt(.0001)
		await warte(2); await bild("zug"); m.hud.visible = true; m.spiel.set_process(true)
	if w.call("bruch"): # Schadensstufen, offenes Haus, Lücke am Treppenauge, Bauen im Haus
		leer(s); hin(Vector3(-150, 0, 62), 0, .02); var c := Vector2i(-30, 11); await phys(3); var ii := 0
		for q: Array in [["holz", 1.0], ["holz", .5], ["holz", .2], ["ziegel", .5], ["ziegel", .2], ["metall", .2]]: var z := [c.x - 2 + ii % 3 * 1 + (ii / 3) * 0, c.y - 1, (ii / 3) * 6, 0]; s.bau.setzen("w", z, q[0]); var k: String = s.bau.teile.keys()[-1]; if q[1] < 1: s.bau.zeige(k, s.bau.teile[k].max * q[1], s.ich.global_position); ii += 1
		s.ich.global_position.x = (c.x - .5) * G.T; s.ich.global_position.z = 66; await warte(16); gras(); await warte(4); s.teil_getroffen(s.bau.teile.keys()[2]); await warte(2); await bild("stufen"); leer(s)
		var hs: Haus = m.welt.haeuser[2]; hin(hs.ort + Vector3(6, 0, hs.nz * G.T + 9), 0, .1); await warte(6); gras()
		var n2 := "H2:"; for q: Array in [[0, 0, 1.0], [1, 6, 1.0], [2, 6, .6], [0, 6, .25]]: s._teilschaden(n2 + Bauten.schl("w", hs.gi + q[0], hs.gj + hs.nz, q[1], 0), 300 * q[2])
		print("  Haus getroffen ", Time.get_ticks_msec() / 1000); s._teilschaden("H2:D11", 999); await warte(24); await bild("hausloch"); m.welt.fest.heil(); s.ich.global_position = hs.ort + Vector3(hs.loch.position.x + .62, .2, hs.loch.position.y + 5.0); s.ich.gier = 0; s.ich.neig = .45; s.ich.velocity = Vector3.ZERO; await warte(14); await bild("treppenhaus")
		s.ich.global_position = hs.ort + Vector3(7.5, .2, 8.6); s.ich.gier = .1; s.ich.neig = -.1; await phys(4); s.bau_an("r"); s.bau_druck("r"); s.bau_druck("d"); await warte(20); await bild("imhaus"); s.baut = false; leer(s)
	if w.call("figur"): var f := Soldat.new(); m.add_child(f); f.position = Vector3(12, m.welt.hoch(12, 0) + .05, 0); f.nimm("flinte"); f.rotation.y = 2.3; hin(Vector3(14.6, 0, 1.2), 1.1); for i in 14: f.schritt(.05); await warte(1)
	if w.call("figur"): await bild("figur"); s.ich.ducken = true; s.ich.zielen = true; await warte(14); await bild("zielen"); s.ich.ducken = false; s.ich.zielen = false
	if w.call("flug"): s.ich.modus = "gleit"; s.ich.global_position = Vector3(24, 48, 52); s.ich.gier = .35; s.ich.neig = -.24; await warte(3); s.ich.global_position = Vector3(24, 44, 52); await warte(8); await bild("flug")
func skins() -> void: # Drehansicht je Skin mit Spiel-Shader, dazu: trägt die Spielfigur exakt dasselbe wie die Lobbyfigur?
	m.set_process(false); m.lobby.visible = false; m.puppe.visible = true; var fehl := 0
	for i in 21:
		var id := "s%02d" % i if i else ""; m.puppe.kleide(id); var a := Akteur.new(Color.WHITE, [id, "", ""]); var g := Skins.gleich(m.puppe, a.sol); if g != "": fehl += 1; print("SKIN ", id, " weicht ab: ", g)
		a.free()
	print("SKINS 21 geprüft, Lobby und Spiel verschieden: ", fehl); if DisplayServer.get_name() == "headless": return
	m.get_viewport().disable_3d = true; var nur: PackedStringArray = str(G.args.get("nur", "s20,s08,s19,s09")).split(","); var nah := G.args.has("nah"); var sv := SubViewport.new(); sv.own_world_3d = true; sv.size = Vector2i(960, 640); sv.msaa_3d = Viewport.MSAA_8X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; m.add_child(sv); var we := WorldEnvironment.new(); var e: Environment = m.env.duplicate(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.055, .065, .085); e.fog_enabled = false; e.ambient_light_energy = 1.2; we.environment = e; sv.add_child(we)
	for q: Array in [[Vector3(-35, 30, 0), 1.3, Color(1, .96, .9)], [Vector3(-12, 205, 0), 1.0, Color(.6, .75, 1)]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; sv.add_child(l)
	var c := Camera3D.new(); c.fov = 24; sv.add_child(c); c.position = Vector3(0, 1.12, 5.4); c.look_at(Vector3(0, .98, 0)); if nah: c.fov = 11; c.position = Vector3(0, 1.62, 5.4); c.look_at(Vector3(0, 1.42, 0))
	c.make_current()
	for id: String in nur:
		var fs := []
		for k in 3: var f := Soldat.new(Color.WHITE, id if id != "s00" else ""); sv.add_child(f); f.nimm(""); f.position.x = (k - 1) * (1.08 if not nah else .56); f.rotation.y = PI + [0.0, .75, PI][k]; fs.append(f)
		for z in 10: for f: Soldat in fs: f._hist = 0; f._takt = 0; f.schritt(.05); f.waffe.visible = false
		await warte(4); await RenderingServer.frame_post_draw; sv.get_texture().get_image().save_png("%s/skin_%s.png" % [aus, id]); for f: Soldat in fs: f.queue_free()
		await warte(1)
func karten() -> void: # Bilder für die Modus-Auswahl
	m.get_viewport().scaling_3d_scale = 1.0; m.beginnen("bau", 5); var s: Spiel = m.spiel; s._voll(s.ich); s.waehlen(1, true); m.hud.visible = false; var a := s.ich
	hin(Vector3(28, 0, 2.6), 1.45); await warte(3); s.modus = "bau"; for k: String in m.welt.fest.in_der_naehe(Vector3(25, 0, 5)): if m.welt.fest.st[k].netz and Vector2(m.welt.fest.st[k].p.x - 25, m.welt.fest.st[k].p.z - 5).length() < 12: m.welt.fest.brich(k, false)
	for z: Array in [["w", [4, 0, 0, 0], "holz"], ["r", [3, 0, 0, 0], "holz"], ["w", [4, -1, 0, 0], "holz"], ["r", [3, -1, 6, 0], "holz"], ["w", [4, 0, 6, 0], "ziegel"]]: s.bau.setzen(z[0], z[1], z[2])
	hin(Vector3(25, 0, 9), .35); s.kpos = a.kopf(); await warte(8); gras(); await warte(14); m.hud.visible = false; await bild("m_bau")
	hin(Vector3(-389, 0, -80), 0.0); s.kpos = a.kopf(); await warte(8); gras(); await warte(12); m.hud.visible = false; await bild("m_duell")
	a.sol.geraet("", "g02"); a.modus = "gleit"; a.global_position = Vector3(24, 48, 52); a.gier = .35; a.neig = -.18; a.sol.schirm_auf(true); await warte(4); a.global_position = Vector3(24, 46, 52); await warte(20); m.hud.visible = false; await bild("m_br")
func haeuser() -> void: # die vier Bauweisen von vorn, seitlich und innen
	m.get_viewport().scaling_3d_scale = 1.0; m.beginnen("bau", 5); var s: Spiel = m.spiel; s._voll(s.ich); s.waehlen(1, true); var da := {}; var nur: PackedStringArray = str(G.args.get("nur", "")).split(",", false)
	for h: Haus in m.welt.haeuser:
		if da.has(h.typ) or nur.size() and not h.typ in nur: continue
		da[h.typ] = 1; var v: Vector3 = {n = Vector3.FORWARD, s = Vector3.BACK, w = Vector3.LEFT, o = Vector3.RIGHT}[h.vorn]; var W := Vector3(h.nx * G.T, 0, h.nz * G.T); var mi := h.ort + W * .5; var q := v.cross(Vector3.UP)
		m.spiel.set_process(false); m.hud.visible = false; s.ich.global_position = mi + v * 30 + q * 20; m.kam.fov = 62
		for i in 2:
			m.kam.global_position = mi + v * ((W * v).length() * .5 + 10.5) + q * [8.5, -9.0][i] + Vector3(0, 2.2, 0); m.kam.look_at(mi + Vector3(0, h.et * 1.7 + .3, 0)); await warte(6); gras(); await warte(4); await bild("h_%s%d" % [h.typ, i])
		var l := h.ort + Vector3(W.x - 1.2, .06 + 1.7, W.z - 1.0); m.kam.global_position = l; m.kam.look_at(h.ort + Vector3(W.x * .25, 1.2, W.z * .2)); await warte(6); await bild("h_%s2" % h.typ)
func editieren() -> void: # alle Formen bauen, Wege über Felder ziehen, Türen, Waffenwechsel, Admin
	m.beginnen("bau", 5); var s: Spiel = m.spiel; hin(Vector3(-150, 0, 60), 0); await warte(3); var n := 0; var t0 := Time.get_ticks_msec()
	for t: String in ["w", "b", "r", "d"]: for f in (512 if t == "w" else (25 if t == "r" else 15)): if Formen.name(t, f) != "": n += 1; for art: String in Bauten.ARTEN: s.bau.netz(t, art, f)
	print("FORMEN ", n, " je 3 Materialien in ", Time.get_ticks_msec() - t0, " ms, Wandformen ", Formen.wand().size())
	var wege := {[0, 3, 6]: "Halbe", [6, 3, 0]: "Halbe", [0, 2, 8]: "L", [6, 0, 2, 8]: "U", [7, 4, 1]: "Ganz", [3, 4, 5]: "Ganz"}
	for w: Array in wege:
		var L := []
		for i: int in w: if i != 4: Formen.schritt(L, i)
		var p := Formen.pfad(L); print("  Treppe ", w, " = ", Formen.name("r", p[0]) if p.size() else "ungültig", " ", p)
	# Wand setzen und durch die Tür gehen
	var z := s.bau.ziel("w", s.ich.global_position, 0, 0); s.tat_alle(["bau", "w", z, "holz"]); await phys(4); s.ich.gier = 0; s.ich.neig = 0; await warte(6); s.editieren(); print("EDIT offen=", s.edit.size() > 0)
	if s.edit.size():
		G.edit_auto = false; for i: int in [1, 4]: s._edit_druck(i)
		s.edit.an = -1; await phys(2); s.edit_fertig(); print("  Form: ", Formen.name("w", s.bau.teile.values()[0].form)); await phys(2)
	G.edit_auto = true; s.editieren(); if s.edit.size(): s.edit_reset() # Schnell-Edit: zurücksetzen, dann ein Feld halten und loslassen
	print("RESET Form=", Formen.name("w", s.bau.teile.values()[0].form), " offen=", s.edit.size() > 0); s.editieren(); print("  offen=", s.edit.size() > 0, " Feld=", s.edit_feld() if s.edit.size() else -2)
	for quelle: String in ["knopf", "finger"]:
		if s.edit.is_empty(): s.editieren()
		if s.edit.is_empty(): print("  öffnet nicht"); break
		if quelle == "knopf": s.edit_an_aus(true)
		else: s.edit.mask = 0; s.edit_zeiger = m.get_viewport().get_visible_rect().size * Vector2(.5, .5)
		await phys(5); s.edit_an_aus(false); s.edit_finger(Vector2(-1, -1)); await warte(3); print("LOSLASSEN ", quelle, " offen=", s.edit.size() > 0, " Form=", Formen.name("w", s.bau.teile.values()[0].form))
	s.bau.umbauen(s.bau.teile.keys()[0], 18); await phys(2)
	G.args["auto"] = "1"; var zw: float = z[1] * G.T; s.ich.global_position.x = (z[0] + .5) * G.T
	for i in 140: s.ich.wunsch = Vector2(0, -1); await m.get_tree().physics_frame
	print("TUER durchgangen=", s.ich.global_position.z < zw - .6, " z=%.2f Wand=%.2f auf=%s" % [s.ich.global_position.z, zw, s.bau.teile.values()[0].auf]); s.ich.wunsch = Vector2.ZERO
	# Begehbarkeit der Treppenformen
	for f: int in [1, 9, 17]:
		for k: String in s.bau.teile.keys(): s.bau.entfernen(k)
		s.bau.setzen("r", [-30, 11, 0, 0], "holz", 0); var kk: String = s.bau.teile.keys()[0]; s.bau.umbauen(kk, f, Formen.zu_r(Formen.treppe(f).exit)); await phys(3); var q := Formen.weg(f); var o := Vector3(-30 * G.T, 0, 11 * G.T); var pk := []
		for i: int in q: pk.append(o + Vector3(((i & 1) + .5) * G.T * .5, 0, ((i >> 1) + .5) * G.T * .5))
		var d0: Vector3 = (pk[0] - pk[1]) as Vector3; s.ich.global_position = pk[0] + d0 * .85 + Vector3(0, .1, 0); s.ich.velocity = Vector3.ZERO; var d1: Vector3 = (pk[-1] - pk[-2]) as Vector3; pk.append(pk[-1] + d1 * .42); var hoch_ := 0.0
		for p: Vector3 in pk:
			for i in 90:
				var d := p - s.ich.global_position; if Vector2(d.x, d.z).length() < .2: break
				s.ich.gier = atan2(-d.x, -d.z); s.ich.wunsch = Vector2(0, -1); await m.get_tree().physics_frame; hoch_ = maxf(hoch_, s.ich.global_position.y)
		print("TREPPENFORM ", Formen.name("r", f), " Höhe=%.2f (soll über 3.2)" % hoch_)
	# Waffenwechsel
	s.ich.wunsch = Vector2.ZERO; s.ich.gier = 0; s.waehlen(2); var mx := 0.0; var fr := 0
	while s.ich.sol.wechsel > 0 or fr < 2: await warte(1); s.ich.sol.schritt(.016); mx = maxf(mx, s.ich.sol._zug()); fr += 1; if fr > 300: break
	print("WECHSEL zu ", s.ich.sol.w_art, " Zug=%.2f" % mx)
	# Admin
	G.adm.unl = true; G.adm.god = true; s._schaden(1, 50, 0); print("ADMIN Gott hp=", s.ich.hp, " bots vorher=", s.akt.size()); s.adm_bots(5); print("  +5 Bots: ", s.akt.size()); G.adm.speed = 200.0; G.adm.fly = true; await phys(3); s.ich.hoch_ = true; await phys(60); print("  Fliegen Höhe=%.1f" % s.ich.global_position.y); G.adm.fly = false; G.adm.unl = false; s.ich.hoch_ = false; await phys(3); print("  gesperrt: Tempo=", s.ich.tempo_f); m._raus()
	for c: String in ["1", "2", "3", "4"]: m.adm._ziffer(c)
	print("CODE falsch frei=", G.adm.unl); for c: String in ["0", "0", "0", "1"]: m.adm._ziffer(c)
	print("CODE 0001 frei=", G.adm.unl); m.adm.auf(); for i in 6: m.adm._reiter(i); await warte(2)
	m.adm.zu()
func leer(s: Spiel) -> void: for k: String in s.bau.teile.keys(): s.bau.entfernen(k)
func lose(s: Spiel) -> int: # Bauteile ohne Weg zum Boden
	var n := 0
	for k: String in s.bau.teile:
		var ges := {k: 1}; var offen := [k]; var ok := false
		while offen.size():
			var q: String = offen.pop_back()
			if s.bau.teile.has(q): var t: Dictionary = s.bau.teile[q]; if s.bau._stuetze(t.typ, t.i, t.j, t.y, t.r, {}, t.form) != "": ok = true; break
			if s.welt.fest.lebt(q): ok = true; break
			for z: String in s.bau._nachbarn(q): if not ges.has(z): ges[z] = 1; offen.append(z)
		if not ok: n += 1
	return n
func bau_pruefen() -> void:
	m.beginnen("bau", 5); var s: Spiel = m.spiel; var a := s.ich; G.args["auto"] = "1"; var f: Fest = m.welt.fest; print("STUECKE ", f.st.size(), " Hausteile ", f.raster.size())
	# 1 Wand und sofort danach Treppe: gleiche Zelle, Blickrichtung
	var gut := 0; var ges := 0
	for g: float in [0.0, .4, .7, PI / 2, 2.0, PI, -PI / 2, -2.6]:
		leer(s); hin(Vector3(-150, 0, 60), g); s.bau.achse.clear(); await phys(3); s.bau_an("w"); s.bau_druck("w"); s.bau_druck("r"); ges += 1; var w: Dictionary = {}; var r: Dictionary = {}
		for t: Dictionary in s.bau.teile.values(): if t.typ == "w": w = t
		for t: Dictionary in s.bau.teile.values(): if t.typ == "r": r = t
		if w.is_empty() or r.is_empty(): print("  FEHLT ", g, " ", s.bau.teile.keys()); continue
		var h: Vector2i = Bauten.HOCH[r.r]; var v := Vector2(-sin(g), -cos(g)); var vorn: float = h.x * v.x + h.y * v.y; var gleich: bool = r.i == floori(a.global_position.x / G.T) and r.j == floori(a.global_position.z / G.T)
		if vorn > .69 and gleich: gut += 1
		else: print("  FALSCH gier=", g, " ", s.bau.teile.keys(), " vorn=", vorn)
	print("WAND+TREPPE richtig=", gut, " von ", ges)
	# 2 alles im selben Augenblick
	leer(s); hin(Vector3(-150, 0, 60), 0); await phys(3); for t: String in ["w", "b", "d"]: s.bau_druck(t)
	print("GLEICHZEITIG teile=", s.bau.teile.size(), " (soll 3) ", s.bau.teile.keys())
	# Kasten: vier Wände drehen
	leer(s); hin(Vector3(-150, 0, 60), 0); await phys(2); var t0 := s.t
	for i in 4: a.gier = i * PI / 2; await phys(1); s.bau_druck("w")
	await phys(1); s.bau_druck("r"); print("KASTEN teile=", s.bau.teile.size(), " (soll 5) in %.2f s" % (s.t - t0))
	# 3 Rampen, Böden und Wände halten und losrennen, in vier Richtungen auch am Hang
	for q: Array in [[Vector3(-150, 0, 60), 0.0], [Vector3(-60, 0, -90), 1.2], [Vector3(60, 0, 120), 2.6], [Vector3(-200, 0, 0), -1.7]]:
		leer(s); hin(q[0], q[1]); await phys(4); s.baut = true; s.bau_t = "r"; s.bau_halt = {"r": 1, "w": 1, "b": 1}; var y0 := a.global_position.y; var steht := 0; var alt := a.global_position; a.sprint = true
		for i in 240:
			a.wunsch = Vector2(0, -1); await phys(1)
			if i > 10 and Vector2(a.global_position.x - alt.x, a.global_position.z - alt.z).length() < .03: steht += 1
			alt = a.global_position
		s.bau_halt.clear(); a.wunsch = Vector2.ZERO
		if steht > 20: print("   ", s.bau.teile.keys(), " bei ", a.global_position)
		print("RENNEN teile=", s.bau.teile.size(), " Höhe=+%.1f hängen=%d/240 lose=%d" % [a.global_position.y - y0, steht, lose(s)])
	leer(s); var tk := ""; for q: String in f.st: if q[0] == "T" and f.lebt(q) and absf(f.st[q].p.x) < 200: tk = q; break
	var tp: Vector3 = f.st[tk].p; s.tat_alle(["bau", "r", [floori(tp.x / G.T), floori(tp.z / G.T), roundi((tp.y - 3.5) / .64), 0], "holz"]); print("BAUM im Weg entfernt=", not f.lebt(tk)); f.heil()
	# 4 Zufallsplätze: nichts schwebt, Fuß der Rampe nahe am Boden
	leer(s); var rn := RandomNumberGenerator.new(); rn.seed = 3; var schl := 0; var ma := 0.0; var na := 0; var rueck := 0
	for i in 160:
		s.bau_puffer.clear(); leer(s); hin(Vector3(rn.randf_range(-220, 220), 0, rn.randf_range(-220, 220)), rn.randf() * TAU, rn.randf_range(-.6, .6)); await phys(2); var vor := s.bau.teile.size()
		for t: String in ["r", "w", "b", "d"]:
			s.bau_druck(t)
		if s.bau.teile.size() == vor: schl += 1
		na += lose(s)
		for t: Dictionary in s.bau.teile.values(): if t.typ == "r": ma = maxf(ma, t.y * .64 - a.global_position.y); var h: Vector2i = Bauten.HOCH[t.r]; if h.x * -sin(a.gier) + h.y * -cos(a.gier) < .55: rueck += 1
	print("ZUFALL ohne Bau=", schl, " schwebend=", na, " falsche Richtung=", rueck, " größte Stufe=%.2f" % ma); s.bau_puffer.clear()
	# 5 Pyramide aufmachen, dann Wand editieren
	leer(s); hin(Vector3(-150, 0, 60), 0); await phys(3); var c := Vector2i(floori(-150 / G.T), floori(60 / G.T)); s.bau.setzen("d", [c.x, c.y - 1, 0, 0], "holz"); s.bau.setzen("w", [c.x, c.y - 1, 0, 0], "holz"); s.bau.umbauen(s.bau.teile.keys()[0], 1); s.bau.teile[s.bau.teile.keys()[0]].edt = s.t; s.letzt_k = s.bau.teile.keys()[0]; s.letzt_t = s.t; a.neig = .05; a.global_position.x = c.x * G.T + 3.9; await phys(3); await warte(8); s.editieren(); print("EDIT nach Pyramide wählt ", s.edit.get("k", "nichts"), " (soll w)"); s.edit_zu(); a.neig = 0
	# Edit dreht die untere Treppe: was daran hing, muss fallen. Schnelles Editieren in einem Bild
	leer(s); hin(Vector3(-150, 0, 66), 0); await phys(2); s.tat_alle(["bau", "r", [c.x, c.y, 0, 0], "holz"]); s.tat_alle(["bau", "r", [c.x, c.y - 1, 6, 0], "holz"]); s.tat_alle(["form", s.bau.teile.keys()[0], 0, 2]); print("TREPPE GEDREHT übrig=", s.bau.teile.size(), " (soll 1) lose=", lose(s))
	leer(s); hin(Vector3(-150, 0, 60), 0); a.global_position.x = (c.x + .5) * G.T; await phys(3); s.bau.setzen("w", [c.x, c.y, 0, 0], "holz"); await warte(6); G.edit_auto = true; var fgut := 0
	for i in 20: # Tür: unteres Mittelfeld bis Mitte in einem einzigen Bild gezogen, dann zurücksetzen
		s.editieren(); if s.edit.is_empty(): continue
		var wn: Node3D = s.bau.teile[s.edit.k].node; var p1: Vector2 = m.kam.unproject_position(wn.global_transform * Vector3(0, .5, 0)); var p2: Vector2 = m.kam.unproject_position(wn.global_transform * Vector3(0, 1.9, 0)); s.edit_finger(p1); s.edit_finger(p2); s.edit_finger(Vector2(-1, -1)); if Formen.name("w", s.bau.teile.values()[0].form) == "Tür" and s.edit.is_empty(): fgut += 1
		s.editieren(); if s.edit.size(): s.edit_reset()
	print("SCHNELL EDITIERT Türen=", fgut, " von 20 ohne Wartezeit")
	# Wand steht nur unten auf; Edit nimmt unten alles weg: sie muss fallen. Türwand bleibt stehen
	for ff: int in [18, 11, 38, 7, 200, 23]:
		if Formen.name("w", ff) == "": continue
		leer(s); hin(Vector3(-150, 0, 72), 0); await phys(1); s.tat_alle(["bau", "b", [c.x, c.y, 0, 0], "holz"]); s.tat_alle(["bau", "w", [c.x, c.y, 0, 0], "holz"]); s.tat_alle(["bau", "b", [c.x, c.y, 6, 0], "holz"]); s.tat_alle(["bau", "w", [c.x, c.y, 6, 0], "holz"]); s.tat_alle(["form", Bauten.schl("w", c.x, c.y, 6, 0), ff]); print("WANDFORM ", Formen.name("w", ff), " ", ff, " steht=", s.bau.teile.has(Bauten.schl("w", c.x, c.y, 6, 0)), " lose=", lose(s))
	# Hochlaufen unter einer halb geöffneten Decke
	for ff: int in [3, 7]:
		leer(s); hin(Vector3((c.x + (.5 if ff == 3 else .75)) * G.T, 0, (c.y + 1.6) * G.T), 0); await phys(2); s.bau.setzen("r", [c.x, c.y, 0, 0], "holz"); s.bau.setzen("b", [c.x, c.y, 6, 0], "holz"); s.bau.umbauen(Bauten.schl("b", c.x, c.y, 6, 0), ff); s.bau.setzen("b", [c.x, c.y - 1, 6, 0], "holz"); var hg := 0; var hm := 0.0
		for i in 150: a.wunsch = Vector2(0, -1); await phys(1); hg += int(Vector2(a.velocity.x, a.velocity.z).length() < .5); hm = maxf(hm, a.global_position.y)
		a.wunsch = Vector2.ZERO; print("DECKE halb offen Form ", ff, " Höhe=%.2f (soll über 3.7) hängen=%d" % [hm, hg])
	# 6 Bauen im Haus
	leer(s); var hn := 0; var hr := 0; var hw := 0; var hd := 0
	for h: Haus in m.welt.haeuser:
		for i in h.nx:
			for j in h.nz: hn += 1; hr += int(s.bau.geht("r", [h.gi + i, h.gj + j, 0, 0]) == ""); hd += int(s.bau.geht("d", [h.gi + i, h.gj + j, 0, 0]) == ""); hw += int(s.bau.geht("w", [h.gi + i, h.gj + j, 0, 0]) == "")
	print("IM HAUS Zellen=", hn, " Treppe erlaubt=", hr, " Dach=", hd, " Wand=", hw)
	# 7 Zerstörung: Wand mit der Hacke, Nachbarn bleiben
	var hs: Haus = m.welt.haeuser[0]; var k := "H0:" + Bauten.schl("w", hs.gi, hs.gj, 0, 0); var li := []; var u0 := Time.get_ticks_usec(); s._teilschaden(k, 50); var u1 := Time.get_ticks_usec(); li.append(f.st[k].hp); while f.lebt(k): s._teilschaden(k, 50); li.append(f.st[k].hp)
	print("HAUSWAND ", li, " erster Treffer %.1f ms, zerstört nur=%d" % [(u1 - u0) / 1000.0, f.kaputt.size()]); await phys(2)
	var st := s.strahl(hs.ort + Vector3(2.5, 1.2, -3), Vector3(0, 0, 1), 4.5, a, 1); print("  Loch frei=", st.is_empty() or st.position.z > hs.ort.z + .5); u0 = Time.get_ticks_usec()
	for q: String in f.st.keys(): if q.begins_with("H0:") and f.st[q].bod and f.lebt(q): s._teilschaden(q, 99999)
	var rest := 0; for q: String in f.st: if q.begins_with("H0:") and f.lebt(q): rest += 1
	print("HAUS komplett: übrig=", rest, " (soll 0) in %.0f ms" % ((Time.get_ticks_usec() - u0) / 1000.0)); await phys(3); var art := {}
	for q: String in f.st: if not art.has(q[0]): art[q[0]] = q
	for q: String in art: if q != "H": s._teilschaden(art[q], 99999); print("  ", art[q], " zerstört=", not f.lebt(art[q]))
	var stark := 0; for q: String in f.st: stark += int(f.st[q].stark)
	print("GROSSE STEINE unzerstörbar=", stark); f.heil(); await phys(2); st = s.strahl(hs.ort + Vector3(2.5, .6, -3), Vector3(0, 0, 1), 4.5, a, 1); rest = 0
	for q: String in f.st: rest += int(f.st[q].weg)
	print("GEHEILT weg=", rest, " Treffer=", Fest.was(st), " ", st.get("position"), " Wand z=", hs.ort.z, " raster=", f.raster.size())
	# 8 eigene Wand: Stufen
	s.bau.setzen("w", [c.x, c.y, 0, 0], "holz"); k = s.bau.teile.keys()[-1]; li = []; while s.bau.teile.has(k): li.append([s.bau.teile[k].hp, s.bau.teile[k].stufe]); s._teilschaden(k, 50)
	print("EIGENE WAND ", li); u0 = Time.get_ticks_usec(); for i in 200: s._loesung("r"); s._loesung("w")
	print("ZIELSUCHE %.3f ms" % ((Time.get_ticks_usec() - u0) / 400000.0))
func phys(n: int) -> void: for i in n: await m.get_tree().physics_frame
func steuern() -> void: # Browser: die Prüfseite schickt echte Touch- und Controller-Ereignisse
	m.beginnen("bau", 5); var s: Spiel = m.spiel; hin(Vector3(-150, 0, 60), 0)
	while true: await m.get_tree().create_timer(1.0).timeout; if m.spiel: print("LAGE x=%.1f z=%.1f gier=%.2f waffe=%s baut=%s teile=%d edit=%s pad=%s touch=%s stick=%s karte=%s marken=%d" % [s.ich.global_position.x, s.ich.global_position.z, s.ich.gier, s.ich.waffe, s.baut, s.bau.teile.size(), s.edit.size() > 0, G.pad, G.touch, m.hud.stick_an, m.hud.gk.visible, s.marken.size()])
func laden() -> void: # Browser: Pakete ohne 3D-Bild nachladen (ohne Grafikkarte sonst Sekunden je Bild), danach den letzten Skin in der Lobby zeigen
	m.get_viewport().disable_3d = true; var t := 0.0
	while t < 600 and (Nachlader.ich.jetzt != "" or Nachlader.ich.reihe.size()): await m.get_tree().create_timer(.25).timeout; t += .25
	m.get_viewport().disable_3d = false; m.puppe.kleide("s20"); print("LADEN fertig nach %.0f s, s20 echt=%s" % [t, m.puppe.ersatz == ""]); await m.get_tree().create_timer(20).timeout
func spielen() -> void: # Battle Royale im Zeitraffer, Bauen, Duell, Neustarts
	G.args["auftakt"] = "1"; Engine.time_scale = 4.0; Engine.max_physics_steps_per_frame = 40; m.beginnen("br", 31); var pr: Spiel = m.spiel; var ph := ""
	while pr.auftakt.phase != "spiel" and pr.t < 90:
		if pr.auftakt.phase == "einstieg" and pr.auftakt.voll > 0 and ph != "voll": ph = "voll"; print("EINSTIEG alle drin t=%.1f, Spieler im Laderaum=%s, Teilnehmer=%d" % [pr.auftakt.t, pr.ich.global_position.distance_to(pr.auftakt.flieger.global_position) < 9.0, pr.auftakt.start.size()])
		if pr.auftakt.phase != ph and ph != "voll" and not pr.auftakt.gesprungen or ph == "voll" and pr.auftakt.phase == "flug": ph = pr.auftakt.phase; print("AUFTAKT ", ph, " t=%.1f modus=%s y=%.1f" % [pr.t, pr.ich.modus, pr.ich.global_position.y])
		if ph == "flug" and pr.auftakt.fortschritt() > .4 and not pr.auftakt.gesprungen: m.hud._tat("sprung", true)
		if pr.ich.modus != ph and pr.auftakt.gesprungen and pr.ich.modus != "fall" and ph != "x": print("  Modus ", pr.ich.modus, " t=%.1f y=%.1f über Grund %.1f" % [pr.t, pr.ich.global_position.y, pr.ich.global_position.y - m.welt.hoch(pr.ich.global_position.x, pr.ich.global_position.z)]); ph = pr.ich.modus
		pass
		if pr.ich.modus == "boden" and pr.auftakt.gesprungen: break
		await phys(1)
	var luftb := 0; var gel := 0; for bi: int in pr.akt: if pr.akt[bi].bot: luftb += int(pr.akt[bi].modus != "boden"); gel += 1
	print("BOTS sichtbar=", gel, " davon in der Luft=", luftb, " fern=", pr.ferne.size(), " abgesprungen=", pr.ferne.values().filter(func(x: Dictionary) -> bool: return x.has("aus")).size())
	Engine.time_scale = 1.0; pr.ich.global_position = Vector3(0, m.welt.hoch(0, 2) + .2, 2); pr.ich.modus = "boden"; pr.ich.hp = 100; G.adm.unl = true; G.adm.god = true; var vk := pr.kisten.values().filter(func(x: Dictionary) -> bool: return x.auf).size()
	for bi in 6: var bz := pr._bot_neu(-900 - bi, "Test%d" % bi, 900 + bi, false); bz.global_position = Vector3(-34 + bi * 13, m.welt.hoch(-34 + bi * 13, 4) + .2, 4); bz.team = 77
	pr.ich.team = 77; for bi in 60 * 32: await phys(1)
	for bi in 6: if pr.akt.has(-900 - bi): var bz: Akteur = pr.akt[-900 - bi]; print("LOOT ", bz.anzeige, " waffe=", bz.waffe, " Stufe=", bz.stufe, " Kisten=", bz.ki.get("satt", 0), " lebt=", bz.lebt)
	print("LOOT Kisten offen ", vk, " -> ", pr.kisten.values().filter(func(x: Dictionary) -> bool: return x.auf).size()); pr.ich.team = 0; G.adm.unl = false; G.adm.god = false; Engine.time_scale = 4.0
	print("AUFTAKT fertig ", pr.auftakt.phase, " ", pr.ich.modus, " t=%.1f" % pr.t); var kn := 0; var wn := 0
	for kk: int in pr.kisten.keys().filter(func(x: int) -> bool: return not pr.kisten[x].auf and not pr.kisten[x].get("klein", false)).slice(0, 6):
		pr.ich.global_position = pr.kisten[kk].p + Vector3(0, .1, 0); pr.ich.modus = "boden"; await phys(2); pr.nehmen(); kn += int(pr.kisten[kk].auf); await m.get_tree().create_timer(2.0).timeout
		for bb: int in pr.beute.keys(): if pr.beute.has(bb) and Waffen.ist_waffe(pr.beute[bb].art) and pr.beute[bb].p.distance_to(pr.kisten[kk].p) < 1.5: pr.ich.global_position = pr.beute[bb].p; pr.nehmen()
	for sl: Dictionary in pr.ich.slots: wn += int(sl.size() > 0)
	print("KISTEN geöffnet=", kn, " von 6, Plätze belegt=", wn, " ", pr.ich.slots); G.args.erase("auftakt")
	pr.waehlen(1, true); G.adm.unl = true; G.adm.aim = true; G.adm.infAmmo = true; G.adm.aimFov = 40.0; Engine.time_scale = 1.0; var vor := pr.lebend; var gz := 0; pr.ich.takt = 0
	for zi in 6: # über die ganze Karte: auf den fernsten Gegner drehen, ziehen lassen, schießen
		var li := pr._ziele(); if li.is_empty(): break
		li.sort_custom(func(x: Array, y: Array) -> bool: return (x[1] as Vector3).distance_to(pr.ich.global_position) > (y[1] as Vector3).distance_to(pr.ich.global_position)); var z: Array = li[0]; var dz: Vector3 = z[1] - pr.kam.global_position; pr.ich.gier = atan2(-dz.x, -dz.z) + .15; pr.ich.neig = 0; pr.adm_nr = 0; await phys(3); await warte(3); await phys(30); await warte(2)
		var w0 := 99.0; for x: Array in pr._ziele(): if x[0] == pr.adm_nr: w0 = pr._winkel(x[1])
		print("AIM Ziel %d m entfernt, Restwinkel %.2f Grad, dran=%s" % [int(dz.length()), w0, pr.adm_nr != 0]); for sch in 40: pr.ich.takt = 0; pr.ich.ladezeit = 0; pr.ich.sl().mag = 30; pr.schiessen(); await phys(1)
	pr.ich.slots = [{art = "pistole", st = 1, mag = 16}, {art = "smg", st = 2, mag = 30}, {}, {}, {}]; pr.waehlen(1, true); pr.tauschen(1, 2); print("TAUSCH ", pr.ich.slots[0].art, " Platz=", pr.ich.platz); pr.tat_alle(["tasche", 555, pr.ich.global_position + Vector3(1, 0, 0), [["gewehr", 30, 3], ["m:mittel", 60, 0], ["holz", 50, 0], ["verband", 2, 0]]]); var hv: int = pr.ich.mat.holz; for q in 40: pr._process(.016); await phys(1)
	print("TASCHE übrig=", pr.taschen[555].li.size() if pr.taschen.has(555) else -1, " Holz +", pr.ich.mat.holz - hv); pr.tasche_nehmen(0); pr.tasche_nehmen(0); print("  leer=", not pr.taschen.has(555), " Plätze=", pr.ich.slots.map(func(x: Dictionary) -> String: return x.get("art", "-"))); pr.wegwerfen_platz(3); print("  abgelegt: ", pr.ich.slots[2].is_empty())
	print("AIM Abschüsse=", pr.ich.abschuesse, " lebend ", vor, " -> ", pr.lebend); var bl := pr.beute.size(); for bi: int in pr.akt.keys(): if pr.akt[bi].bot and pr.akt[bi].lebt: pr.akt[bi].waffe = pr.akt[bi].get_meta("w"); pr._schaden(bi, 999, 1); break
	print("BEUTE bei Tod: +", pr.beute.size() - bl); G.adm.unl = false; G.adm.aim = false; Engine.time_scale = 4.0; m._raus(); await warte(3); m.beginnen("br", 77); var s: Spiel = m.spiel; var a := s.ich; var t0 := Time.get_ticks_msec(); print("START lebend=", s.lebend, " beute=", s.beute.size(), " kisten=", s.kisten.size()); var letzte := 0.0
	while s.t < float(G.args.get("dauer", "150")) and not s.fertig:
		await m.get_tree().process_frame; a.wunsch = Vector2(sin(s.t * .3) * .5, -1); a.gier += .002; a.hp = 100; if a.modus != "boden": a.neig = -1.0
		if s.t - letzte > 15:
			letzte = s.t; var nb := 0
			for id: int in s.akt: nb += 1 if s.akt[id].bot else 0
			print("t=%d lebend=%d nah=%d fern=%d modus=%s y=%.1f hp=%.0f teile=%d zone=%.0f" % [s.t, s.lebend, nb, s.ferne.size(), a.modus, a.global_position.y, a.hp, s.bau.teile.size(), s.zr]); if a.modus == "boden": s.nehmen(); a.hp = 100
	print("BR ok ", Time.get_ticks_msec() - t0, " ms, lebend=", s.lebend, " fertig=", s.fertig); await bild("br"); m._raus(); await warte(3); Engine.time_scale = 1.0
	# Bausystem: Rampentürme, Überlappung, Einsturz
	m.beginnen("bau", 5); s = m.spiel; hin(Vector3(-150, 0, 60), 0); await warte(3); var n := 0; var y0 := s.ich.global_position.y
	for i in 5:
		var z := s.bau.ziel("r", s.ich.global_position, 0, 0)
		if s.bau.geht("r", z) == "" and s.bau.setzen("r", z, "holz"): n += 1; s._anheben("r", z)
		for k in 95: s.ich.wunsch = Vector2(0, -1); G.args["auto"] = "1"; await m.get_tree().physics_frame
	print("RAMPEN gebaut=", n, " Höhe gewonnen=%.2f" % (s.ich.global_position.y - y0)); s.ich.wunsch = Vector2.ZERO
	var erste: String = s.bau.teile.keys()[0]; s._teilschaden(erste, 9999); print("EINSTURZ übrig=", s.bau.teile.size(), " (soll 0)")
	var frei := 0; var zu := 0
	for h: Haus in m.welt.haeuser:
		for i in h.nx:
			for j in h.nz:
				if s.bau.geht("b", [roundi(h.ort.x / G.T) + i, roundi(h.ort.z / G.T) + j, 0, 0]) == "": frei += 1
				else: zu += 1
	print("Böden auf Hausböden erlaubt=", frei, " (soll 0) abgelehnt=", zu)
	# Haustüren und Treppen begehen
	var ok := 0; var ges := 0
	for h: Haus in m.welt.haeuser:
		if not h.hat_treppe: continue
		ges += 1; var o: Vector3 = h.ort + Vector3(h.loch.position.x, .1, h.loch.position.y); var weg := [o + Vector3(.62, 0, 5.2), o + Vector3(.62, 0, 3), o + Vector3(.62, 0, .7), o + Vector3(1.96, 0, .7), o + Vector3(1.96, 0, 3), o + Vector3(1.96, 0, 5.3)]; s.ich.global_position = weg[0]; s.ich.velocity = Vector3.ZERO
		for p: Vector3 in weg.slice(1):
			for k in 90:
				var d := p - s.ich.global_position
				if Vector2(d.x, d.z).length() < .25: break
				s.ich.gier = atan2(-d.x, -d.z); s.ich.wunsch = Vector2(0, -1); await m.get_tree().physics_frame
		if s.ich.global_position.y > 3.6: ok += 1
		else: print("  Treppe klemmt: ", h.typ, " ", s.ich.global_position - o)
	print("TREPPEN ok=", ok, " von ", ges); m._raus(); await warte(3)
	m.beginnen("duell", 9); s = m.spiel; Engine.time_scale = 4; for i in 900: await m.get_tree().process_frame; if s.fertig: break
	print("DUELL runde=", s.runde, " siege=", s.siege, " fertig=", s.fertig, " hp=", s.ich.hp); Engine.time_scale = 1; m._raus()
	for i in 6: m.beginnen(["br", "duell", "bau"][i % 3], i); await warte(4); m._raus(); await warte(3)
	print("SPEICHER ", OS.get_static_memory_usage() / 1048576, " MB, Knoten ", m.get_tree().get_node_count(), ", verwaist ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
func netz(was: String) -> void:
	var code := str(G.args.get("code", "TEST7")); m.modus = str(G.args.get("modus", "br"))
	if was == "host": Netz.hosten(code)
	else: await m.get_tree().create_timer(4).timeout; Netz.beitreten(code)
	var t := 0.0; while t < float(G.args.get("geduld", "60")) and Netz.namen.size() < 2: await m.get_tree().create_timer(.5).timeout; t += .5
	print(was, " namen=", Netz.namen, " nach ", t, " s"); if Netz.namen.size() < 2: print("NETZ FEHLER"); return
	await m.get_tree().create_timer(1).timeout; if was == "host": m._start()
	while m.spiel == null: await m.get_tree().create_timer(.2).timeout
	var s: Spiel = m.spiel; G.args["auto"] = "1"
	for i in 40:
		await m.get_tree().create_timer(.5).timeout; if not is_instance_valid(s): break
		if s.ich.modus != "boden" and i > 4: s.ich.modus = "boden"; s.ich.global_position = Vector3(6 if was == "host" else 9, .3, 3); s.ich.gier = 0.0
		if i > 8: s.ich.wunsch = Vector2(.6 * sin(i * .8), 0)
		if i == 14 and was == "gast": s.ich.mat.holz = 100; s.tat_alle(["bau", "w", s.bau.ziel("w", s.ich.global_position, 0, 0), "holz"])
		if i == 20 and was == "host": Netz.alle(["schuss", Vector3(0, 1, -20), "gewehr"]); s.lebend = 42
		if i == 24 and was == "gast": Netz.chef(["schaden", 1, 0.0]); s.ich.slots[4] = {art = "verband", n = 1}; s.waehlen(5); s.heilen("verband")
	if not is_instance_valid(s): print(was, " SPIEL schon beendet"); return
	var fq: Fahrzeug = s.fahrz[16] # Gastgeber fährt, Gast sieht zu und steigt danach hinten auf
	if was == "host": s.ich.global_position = fq.global_position + Vector3(1.5, .2, 0); s.ich.modus = "boden"; await phys(3); s.einsteigen(16)
	for i in 6:
		await m.get_tree().create_timer(.5).timeout; if not is_instance_valid(s): print(was, " SPIEL schon beendet"); return
		if was == "host": s.ich.wunsch = Vector2(0, -1)
	print(was, " FAHRT Quad bei ", fq.global_position.snapped(Vector3.ONE * .1), " Fahrer=", fq.fahrer(), " Tempo %.1f" % fq.velocity.length(), " Mitspieler sitzt=", s.akt[1].fz == fq); if was == "host": s.ich.wunsch = Vector2.ZERO; s.aussteigen(); await phys(5)
	else: await m.get_tree().create_timer(.6).timeout
	if not is_instance_valid(s): print(was, " SPIEL schon beendet"); return
	if was == "host" and float(G.args.get("geduld", "60")) > 100: # für den langsamen Browser-Gast eine Weile Runden drehen
		s.ich.modus = "boden"; s.ich.global_position = fq.global_position + Vector3(1.5, .3, 0); await phys(3); s.einsteigen(16); for i in 110: s.ich.wunsch = Vector2(.8, -.7); s.ich.hp = 100; await m.get_tree().create_timer(.5).timeout
		s.aussteigen(); await phys(5)
	print(was, " FAHRT danach Fahrer=", fq.fahrer(), " modus=", s.akt[1].modus)
	for id: int in s.akt: if not s.akt[id].bot: print(was, " sieht ", s.akt[id].anzeige, " bei ", s.akt[id].global_position.snapped(Vector3.ONE * .1), " hp=", s.akt[id].hp)
	print(was, " teile=", s.bau.teile.keys(), " lebend=", s.lebend, " akteure=", s.akt.size()); if DisplayServer.get_name() != "headless": await bild("netz_" + was)
	await m.get_tree().create_timer(3 if was == "gast" else (6 if float(G.args.get("geduld", "60")) > 100 else 1)).timeout

func portraet() -> void: # Bilder der Skins und Tänze mit durchsichtigem Grund
	m.set_process(false); m.lobby.visible = false; m.get_viewport().disable_3d = true; var sv := SubViewport.new(); sv.own_world_3d = true; sv.transparent_bg = true; sv.size = Vector2i(384, 384); sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; m.add_child(sv); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.78, .84, .95); e.ambient_light_energy = 1.0; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 6; we.environment = e; sv.add_child(we)
	for q: Array in [[Vector3(-32, 28, 0), 1.7, Color(1, .95, .86)], [Vector3(-10, 200, 0), 1.3, Color(.55, .75, 1)]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; sv.add_child(l)
	var c := Camera3D.new(); c.fov = 28; sv.add_child(c); c.make_current()
	var nur: PackedStringArray = str(G.args.get("nur", "")).split(",", false)
	for i in 25:
		if nur.size() and not "s%02d" % i in nur: continue
		var f := Soldat.new(Color.WHITE, "s%02d" % i if i else ""); sv.add_child(f); f.nimm(""); f.waffe.visible = false; f.rotation.y = PI - .42; f.tanze("t04")
		for z in 8: f._hist = 0; f._takt = 0; f.schritt(.05)
		f.waffe.visible = false; c.position = Vector3(0, 1.50, 2.05); c.look_at(Vector3(0, 1.44, 0)); await warte(3); await RenderingServer.frame_post_draw; sv.get_texture().get_image().save_webp("%s/ps%02d.webp" % [aus, i]); f.queue_free(); await warte(1)
	sv.size = Vector2i(320, 300); var zeit := [0.9, 1.4, 2.0, 1.1, .5, .8, 1.0, 1.3, .7, 1.6, 1.1, 1.0, 1.5, .9, 1.2, .8, 1.4, 1.0, 1.2, .6, 1.3]
	for i in 21:
		if nur.size() and not "s%02d" % (i % 20 + 1) in nur: continue
		var fi := Image.create(320 * 4, 300, false, Image.FORMAT_RGBA8); var f := Soldat.new(Color.WHITE, "s%02d" % (i % 20 + 1)); sv.add_child(f); f.nimm(""); f.rotation.y = PI - .3; f.tanze("t%02d" % i); var tl := 0.0; c.position = Vector3(0, 1.25, 5.3); c.look_at(Vector3(0, 1.02, 0)); var T: Array = Tanz.D["t%02d" % i]; var lang: float = 60.0 / T[1] * T[2]
		for k in 5:
			var zz: float = zeit[i] if k == 4 else lang * (k + .5) / 4.0
			if k == 4: f.queue_free(); f = Soldat.new(Color.WHITE, "s%02d" % (i % 20 + 1)); sv.add_child(f); f.nimm(""); f.rotation.y = PI - .3; f.tanze("t%02d" % i); tl = 0
			while tl < zz: f._hist = 0; f._takt = 0; f.schritt(.05); tl += .05
			f.waffe.visible = false; await warte(3); await RenderingServer.frame_post_draw; var im := sv.get_texture().get_image()
			if k == 4: im.save_webp("%s/pt%02d.webp" % [aus, i])
			else: im.convert(Image.FORMAT_RGBA8); fi.blit_rect(im, Rect2i(0, 0, 320, 300), Vector2i(320 * k, 0))
		fi.save_webp("%s/film%02d.webp" % [aus, i]); f.queue_free(); await warte(1)
	print("PORTRAETS fertig")
func schau() -> void: # Lobby, Intro, Auftakt, Sieg
	var nur: PackedStringArray = str(G.args.get("nur", "")).split(",", false); var w := func(n: String) -> bool: return nur.is_empty() or n in nur
	m.get_viewport().scaling_3d_scale = float(G.args.get("fein", ".6")); await warte(3); var L: Lobby = m.lobby
	if w.call("lobby"):
		gras(); await warte(4); await bild("l_spiel"); Profil.royals = 5200; for x: String in ["s06", "s15"]: Profil.kaufen("skin", x)
		L.art = "skin"; L.zeige("shop"); await warte(9); await bild("l_shop"); L._waehle(str(G.args.get("skin", "s22"))); await warte(3); await bild("l_shop2"); L.art = "gleiter"; L.zeige("shop"); await warte(12); await bild("l_gleiter"); L.art = "tanz"; L.zeige("spind"); await warte(8); await bild("l_spind"); L.zeige("spiel"); L._modi(); await warte(6); await bild("l_modi"); L._profil(); await warte(6); await bild("l_profil"); L._freunde(); await warte(6); await bild("l_freunde"); L.zu(); G.E.fps_an = 2.0; m.optionen(); for i in 5: m.opt.zeige(i); await warte(5); await bild("l_opt%d" % i)
		m.opt.hud_an(); await warte(3); await bild("l_hud"); m.opt.zu(); G.E.fps_an = 0.0
	if w.call("sieg"):
		G.touch = true
		m.beginnen("br", 78); var s: Spiel = m.spiel; s.ich.modus = "boden"; hin(Vector3(18, 0, 2.5), 1.45); await warte(4); s.ich.slots = [{art = "gewehr", st = 4, mag = 24}, {art = "flinte", st = 1, mag = 5}, {art = "smg", st = 2, mag = 30}, {art = "praezision", st = 3, mag = 1}, {art = "verband", n = 3}]; s.waehlen(1, true); var k: Dictionary = s.kisten.values()[0]; for x: Dictionary in s.kisten.values(): if (x.p as Vector3).distance_to(Vector3(20, 0, -10)) < (k.p as Vector3).distance_to(Vector3(20, 0, -10)): k = x
		var kn: Node3D = k.node; s.ich.global_position = k.p + kn.global_basis.z * 2.2 + Vector3(0, .1, 0); s.ich.gier = kn.rotation.y; s.ich.neig = -.3; s.ich.velocity = Vector3.ZERO; await warte(8); await bild("s_kiste"); s.nehmen(); print("KISTE auf=", k.auf); await warte(3); await phys(40); await warte(3); await bild("s_beute"); s.tat_alle(["tasche", 777, s.ich.global_position + s.ich.blick() * Vector3(1, 0, 1) * 1.2, [["gewehr", 30, 3], ["flinte", 5, 1], ["pistole", 16, 0], ["verband", 2, 0], ["platte", 1, 0]]]); await warte(10); await bild("s_tasche"); s.taschen[777].node.queue_free(); s.taschen.erase(777); await warte(2); m.hud._tat("tanz", true); await warte(3); await bild("s_tanzrad"); m.hud._tat("tzu", true); m.hud._tat("karte", true); await warte(3); await bild("s_karte"); m.hud.gk.zu(); hin(Vector3(18, 0, 2.5), 1.45)
		s.ich.abschuesse = 7; s.lebend = 1; s._ende(1); m.hud.ende_.t = .75; await warte(1); await bild("s_sieg1"); m.hud.ende_.t = 3.4; s.sieg_t = 2.5; await warte(3); await bild("s_sieg2"); m.hud.ende_ = {sieg = false, platz = 12, ab = 3, lohn = s.lohn, t = 2.0, tot = true}; await warte(2); await bild("s_tot"); m._raus()

	if w.call("modus"): await modusbilder()
	if w.call("intro"):
		m.intro_an(); m.set_process(false); var it: Intro = m.intro
		for z: float in [1.2, 2.4, 3.6, 4.9, 6.0, 8.3]:
			while it.t < z: it.takt(.05)
			gras(); await warte(2); await bild("i_%d" % int(z * 10))
		it.queue_free(); m.intro = null; m.set_process(true); m.lobby.visible = true
	if w.call("auftakt"):
		G.args["auftakt"] = "1"; m.beginnen("br", 77); var s: Spiel = m.spiel; var a: Auftakt = s.auftakt; await warte(6); await bild("a_insel"); a.t = 9.9; await warte(3)
		for z: float in [2.2, 4.4, 6.6, 8.2, 10.2]:
			while a.phase == "einstieg" and a.t < z: await phys(1)
			await warte(2); await bild("a_%d" % int(z * 10))
		while a.phase != "flug": await phys(1)
		a.t = a.dauer * .3; s.ich.gier += .5; await warte(3); await bild("a_flug"); m.hud._tat("sprung", true); await phys(3); s.ich.neig = -.7; await warte(4); s.ich.global_position.y = 110; await warte(3); await bild("a_fall"); s.ich.neig = -.35; s.ich.global_position.y = 60 + m.welt.hoch(s.ich.global_position.x, s.ich.global_position.z); await warte(3); await phys(24); await warte(6); await bild("a_gleit"); m._raus(); await warte(3); G.args.erase("auftakt")
func figur(id: String, p: Vector3, g: float, waffe: String, h := "", gl := "") -> Soldat: var f := Soldat.new(Color.WHITE, id, h, gl); m.add_child(f); f.position = p; f.rotation.y = g; f.nimm(waffe); return f
func modusbilder() -> void: # Vorschaubilder der Modi, echte Szenen ohne Anzeige
	m.beginnen("bau", 5); var s: Spiel = m.spiel; s.set_process(false); s.set_physics_process(false); s.ich.visible = false; m.hud.visible = false; m.set_process(false); var k: Camera3D = m.kam; k.h_offset = 0; k.fov = 50; await warte(2); m.get_viewport().scaling_3d_scale = 1.0
	var a := figur("s22", Vector3(8, 62, 78), PI - .45, "gewehr", "", "g02"); var b := figur("s21", Vector3(-7, 54, 58), -.3, "smg", "", "g05"); for f: Soldat in [a, b]: f.am_boden = false; f.schirm_auf(true); f.tempo = Vector3(0, -6, -8)
	var fl := MeshInstance3D.new(); fl.mesh = Modelle.netz("flieger"); fl.position = Vector3(-52, 92, -40); fl.rotation = Vector3(0, 1.1, -.08); m.add_child(fl); m.env.fog_density = .0007; k.position = Vector3(5.2, 61.6, 85.6); k.look_at(Vector3(6.9, 62.5, 78)); await warte(20)
	for f: Soldat in [a, b]: for i in 6: f._hist = 0; f._takt = 0; f.schritt(.05)
	await warte(2); await bild("m_br"); a.queue_free(); b.queue_free(); fl.queue_free()
	var c := Vector2i(-30, 11); var o := Vector3(c.x * G.T, 0, c.y * G.T); var h0: float = m.welt.hoch(o.x + 5, o.z + 6)
	for z: Array in [["w", [c.x - 1, c.y, 0, 0], "holz"], ["r", [c.x - 1, c.y, 0, 0], "holz"], ["w", [c.x + 1, c.y, 0, 0], "ziegel"], ["w", [c.x + 2, c.y, 0, 0], "ziegel"], ["w", [c.x + 1, c.y, 6, 0], "ziegel"], ["r", [c.x + 2, c.y, 0, 2], "metall"]]: s.bau.setzen(z[0], z[1], z[2])
	a = figur("", o + Vector3(1.1, h0, 8.6), -PI / 2 - .35, "gewehr"); b = figur("s23", o + Vector3(5.4, h0, 7.6), PI / 2 + .1, "flinte"); a.position.y = m.welt.hoch(a.position.x, a.position.z); b.position.y = m.welt.hoch(b.position.x, b.position.z)
	k.position = o + Vector3(2.0, h0 + 1.3, 12.3); k.fov = 46; k.look_at(o + Vector3(3.2, h0 + 1.3, 6)); gras(); await warte(20)
	for f: Soldat in [a, b]: for i in 6: f._hist = 0; f._takt = 0; f.schritt(.05)
	await warte(2); await bild("m_duell"); a.queue_free(); b.queue_free(); leer(s)
	var li := []; for y in 3: li.append(["r", [c.x, c.y - y, y * 6, 0], ["holz", "ziegel", "metall"][y]]); li.append(["w", [c.x, c.y - y, y * 6, 0], ["holz", "ziegel", "metall"][y]]); li.append(["w", [c.x, c.y - y, y * 6, 1], "holz"]); li.append(["b", [c.x + 1, c.y - y, y * 6 + 6, 0], "holz"]); li.append(["w", [c.x + 2, c.y - y, y * 6, 1], "holz"]); li.append(["w", [c.x + 1, c.y - y, y * 6, 0], ["ziegel", "holz", "holz"][y]])
	li.append(["d", [c.x + 1, c.y - 2, 18, 0], "ziegel"]); for z: Array in li: s.bau.setzen(z[0], z[1], z[2])
	a = figur("s22", o + Vector3(2.5, 6.0, -3.6), .0, "hacke"); k.position = o + Vector3(-7.0, h0 + 2.6, 13); k.fov = 56; k.look_at(o + Vector3(4.4, h0 + 5.4, -1)); gras(); await warte(20); for i in 6: a._hist = 0; a._takt = 0; a.schritt(.05)
	await warte(2); await bild("m_bau"); a.queue_free(); m.set_process(true); m._raus()

func pistolenbild(_sv: SubViewport, _c: Camera3D) -> void: # fehlendes Bild für den Platz
	var sv := SubViewport.new(); sv.own_world_3d = true; sv.transparent_bg = true; sv.size = Vector2i(720, 300); sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; m.add_child(sv); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.9, .94, 1); e.ambient_light_energy = 1.4; we.environment = e; sv.add_child(we); var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 60, 0); l.light_energy = 2.4; sv.add_child(l); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; sv.add_child(c); c.make_current()
	var mi := MeshInstance3D.new(); mi.mesh = Soldat.waffennetz("pistole"); sv.add_child(mi); var bb := mi.mesh.get_aabb(); print("PISTOLE ", bb); var lang := bb.size.z > bb.size.x; var mitte := bb.get_center(); c.size = maxf(maxf(bb.size.z, bb.size.x) * 300.0 / 720.0, bb.size.y) * 1.08; c.position = mitte + (Vector3(2, 0, 0) if lang else Vector3(0, 0, 2)); c.look_at(mitte); await warte(4); await RenderingServer.frame_post_draw; sv.get_texture().get_image().save_webp("%s/w_pistole.webp" % aus); sv.queue_free()
func luft() -> void: # Filmstreifen der Flughaltungen: Seite, vorn, hinten
	if DisplayServer.get_name() == "headless": print("LUFT braucht ein Bild, bitte mit xvfb starten"); return
	m.set_process(false); m.lobby.visible = false; m.get_viewport().disable_3d = true; var sv := SubViewport.new(); sv.own_world_3d = true; sv.size = Vector2i(300, 300); sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; m.add_child(sv); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.45, .58, .72); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.8, .85, .95); we.environment = e; sv.add_child(we); var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 30, 0); l.light_energy = 1.6; sv.add_child(l); var c := Camera3D.new(); c.fov = 34; sv.add_child(c); c.make_current()
	var reihen := [["absprung", 0.0, 0.0, .12], ["bauchlage", 0.0, 0.0, 2.0], ["kurve", .9, 0.0, 2.0], ["sturz", 0.0, 1.0, 2.0], ["sturzkurve", -.8, .6, 2.0], ["gleit", 0.0, 0.0, 3.0], ["gleitkurve", .9, 0.0, 1.2], ["gleitsturz", 0.0, 1.0, 2.0]]; var im := Image.create(300 * 3, 300 * reihen.size(), false, Image.FORMAT_RGBA8)
	for z in reihen.size():
		var q: Array = reihen[z]; var g: bool = (q[0] as String).begins_with("gleit"); var a := Akteur.new(Color.WHITE, ["s02", "g01", ""]); a.modus = "gleit" if g else "fall"; sv.add_child(a); a.set_physics_process(false); a.waffe = "hacke"; var tt := 0.0; a.neig = -1.2 if q[2] > .9 else (-.8 if q[2] > 0 else -.3)
		while tt < q[3]: a.velocity = Vector3(-q[1] * 13.0, -8 if g else -30, -14); a.sol._hist = 0; a.sol._takt = 0; a.zeigen(.04, 1.0); tt += .04
		for k in 3: c.position = [Vector3(6.2, 1.6, 0), Vector3(1.5, 1.2, -6.0), Vector3(0, 2.8, 6.6)][k] * (1.5 if g else .82); c.look_at(Vector3(0, 1.9 if g else 1.0, 0)); await warte(3); await RenderingServer.frame_post_draw; var b := sv.get_texture().get_image(); b.convert(Image.FORMAT_RGBA8); im.blit_rect(b, Rect2i(0, 0, 300, 300), Vector2i(k * 300, z * 300))
		a.queue_free(); await warte(1)
	im.save_webp("%s/luft.webp" % aus); await pistolenbild(sv, c)
	im = Image.create(2100, 1200, false, Image.FORMAT_RGBA8); var gi := 0
	for gid: Array in Katalog.GLEITER: # alle Gleiter: hält die Hand wirklich die Stange?
		var a := Akteur.new(Color.WHITE, ["s02", gid[0], ""]); a.modus = "gleit"; sv.add_child(a); a.set_physics_process(false); a.neig = -.4; var gr := 0.0
		for k in 70:
			a.velocity = Vector3(sin(k * .1) * 9, -6, -12); a.sol._hist = 0; a.sol._takt = 0; a.zeigen(.04, 1.0)
			if k > 20: for sn: String in ["Left", "Right"]: gr = maxf(gr, a.sol._faust(sn, Transform3D.IDENTITY, a.sol.fasst[sn][1]))
		await m.get_tree().create_timer(.75).timeout; a.sol._hist = 0; a.sol._takt = 0; a.zeigen(.001, 1.0); var nh := absf(Soldat.STANGE * a.sol.schirm.scale.y + a.sol.schirm.position.y - a.sol.fasst["Left"][1].y)
		print("GRIFF ", gid[0] if gid[0] != "" else "Standard", " Stange zum Griffpunkt %.3f m, Faust daneben höchstens %.3f m" % [nh, gr]); c.fov = 34; c.position = Vector3(2.0, 1.6, -4.2); c.look_at(Vector3(0, 1.65, 0)); await warte(3); await RenderingServer.frame_post_draw; var b := sv.get_texture().get_image(); b.convert(Image.FORMAT_RGBA8); im.blit_rect(b, Rect2i(0, 0, 300, 300), Vector2i(gi % 7 * 300, gi / 7 * 300)); gi += 1; a.queue_free(); await warte(1)
	im.save_webp("%s/gleiter.webp" % aus); im = Image.create(2100, 1800, false, Image.FORMAT_RGBA8); gi = 0; c.fov = 24
	for hid: Array in Katalog.HACKEN: # alle Hacken: Stand, Rennen, Hieb
		var f := Soldat.new(Color.WHITE, "s02", hid[0]); sv.add_child(f); f.nimm("hacke"); var gm := [0.0, 0.0, 0.0]
		for z in 3:
			f.tempo = Vector3(0, 0, -6.5 if z == 1 else 0.0); if z == 2: f.hieb()
			for k in 34: f._hist = 0; f._takt = 0; f.schritt(.03); for sn: String in ["Left", "Right"]: gm[z] = maxf(gm[z], f._faust(sn, f.fasst[sn][0], f.fasst[sn][1]))
		f.tempo = Vector3.ZERO; for k in 30: f._hist = 0; f._takt = 0; f.schritt(.04)
		print("HACKE ", hid[1], "  Faust neben dem Griff höchstens: Stand %.3f, Rennen %.3f, Hieb %.3f m" % gm); c.position = Vector3(1.6, 1.25, -3.4); c.look_at(Vector3(0, 1.05, -.1)); await warte(3); await RenderingServer.frame_post_draw; var b := sv.get_texture().get_image(); b.convert(Image.FORMAT_RGBA8); im.blit_rect(b, Rect2i(0, 0, 300, 300), Vector2i(gi % 7 * 300, gi / 7 * 600))
		c.position = Vector3(-.5, 1.3, -2.2); c.look_at(Vector3(.05, 1.0, -.3)); c.fov = 15; await warte(3); await RenderingServer.frame_post_draw; b = sv.get_texture().get_image(); b.convert(Image.FORMAT_RGBA8); im.blit_rect(b, Rect2i(0, 0, 300, 300), Vector2i(gi % 7 * 300, gi / 7 * 600 + 300)); c.fov = 24; gi += 1; f.queue_free(); await warte(1)
	im.save_webp("%s/hacken.webp" % aus)
	for wn: String in ["gewehr", "flinte", "smg", "praezision", "pistole"]:
		var f := Soldat.new(Color.WHITE, "s02"); sv.add_child(f); f.nimm(wn); var gm := [0.0, 0.0, 0.0]
		for z in 3:
			f.tempo = Vector3(0, 0, -6.5 if z == 1 else 0.0); f.zielen = 1.0 if z == 2 else 0.0; for k in 30: f._hist = 0; f._takt = 0; f.schritt(.03); if k > 12: for sn: String in ["Left", "Right"]: gm[z] = maxf(gm[z], f._faust(sn, f.fasst[sn][0], f.fasst[sn][1]))
		print("WAFFE ", wn, "  Faust daneben: Stand %.3f, Rennen %.3f, Zielen %.3f m" % gm); f.queue_free(); await warte(1)
	im = Image.create(2400, 600, false, Image.FORMAT_RGBA8); c.fov = 30; var hf := Soldat.new(Color.WHITE, "s20", "h06"); sv.add_child(hf); hf.nimm("hacke"); hf.waffe.visible = true
	for k in 40: hf._hist = 0; hf._takt = 0; hf.schritt(.05)
	for reihe in 2:
		hf.hieb()
		for k in 8:
			var zp: float = [.05, .12, .18, .225, .255, .29, .42, .62][k] / Soldat.HDAUER; hf.schlag = 1 - zp; hf._hist = 0; hf._takt = 0; hf.schritt(.0001); c.position = Vector3(3.4, 1.7, -3.6) if reihe == 0 else Vector3(-1.4, 2.2, 4.6); c.look_at(Vector3(0, 1.05, -.2)); await warte(3); await RenderingServer.frame_post_draw; var b := sv.get_texture().get_image(); b.convert(Image.FORMAT_RGBA8); im.blit_rect(b, Rect2i(0, 0, 300, 300), Vector2i(k * 300, reihe * 300))
		hf.schlag = 0
	hf.queue_free(); im.save_webp("%s/hieb.webp" % aus)
	var tr := Truhe.new(); sv.add_child(tr); im = Image.create(1200, 300, false, Image.FORMAT_RGBA8); c.fov = 30
	for k in 4:
		if k == 2: tr.auf(); await m.get_tree().create_timer(.7).timeout
		c.position = [Vector3(1.6, 1.7, 3.4), Vector3(-2.2, 1.5, -3.0), Vector3(1.6, 1.9, 3.4), Vector3(3.6, 1.5, .6)][k]; c.look_at(Vector3(0, .42, 0)); await warte(3); await RenderingServer.frame_post_draw; var b := sv.get_texture().get_image(); b.convert(Image.FORMAT_RGBA8); im.blit_rect(b, Rect2i(0, 0, 300, 300), Vector2i(k * 300, 0))
	im.save_webp("%s/truhe.webp" % aus); tr.queue_free(); im = Image.create(1800, 600, false, Image.FORMAT_RGBA8); hf = Soldat.new(Color.WHITE, "s04"); sv.add_child(hf); hf.nimm("gewehr"); c.fov = 32
	for k in 12: # Rennen, geduckt gehen, Absprung, Scheitel, Fallen, Landen
		var fall: Array = [[-6.5, 0, 0, 0, 0], [-6.5, 0, 0, 0, 0], [-6.5, 0, 0, 0, 0], [-2.4, 1, 0, 0, 0], [-2.4, 1, 0, 0, 0], [0, 1, 0, 0, 0], [-5, 0, 1, 6, 0], [-5, 0, 1, 1, 0], [-5, 0, 1, -7, 0], [-3, 0, 0, 0, .55], [0, 0, 0, 0, 0], [-4.3, 0, 0, 0, 0]][k]; hf.tempo = Vector3(0, 0, fall[0]); hf.ducken = fall[1]; hf.landung = 0
		for q in 30 + k * 2: hf._hist = 0; hf._takt = 0; hf.sprung = fall[2]; hf.vy = fall[3]; hf.schritt(.03)
		if fall[4] > 0: hf.landung = fall[4]; hf._hist = 0; hf._takt = 0; hf.schritt(.001)
		c.position = Vector3(5.0, 1.3, -.6); c.look_at(Vector3(0, .95, 0)); await warte(3); await RenderingServer.frame_post_draw; var b := sv.get_texture().get_image(); b.convert(Image.FORMAT_RGBA8); im.blit_rect(b, Rect2i(0, 0, 300, 300), Vector2i(k % 6 * 300, k / 6 * 300))
	im.save_webp("%s/lauf.webp" % aus); print("LUFT fertig")
