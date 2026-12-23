class_name PruefAnzeige
extends RefCounted
# Touch-Knöpfe auf vielen Bildschirmformen: liegt alles im Bild, überlappt nichts, sind die Knöpfe groß genug? Dazu Totzonen, hängende Tasten, Leistungsregler.
var p: Pruef; var m: Node3D; var s: Spiel; var h: Hud; var schlecht := 0
func _init(q: Pruef) -> void: p = q; m = q.m
func ok(n: String, w: bool) -> void:
	if not w: schlecht += 1
	print("ANZEIGE ", "ok     " if w else "FEHLER ", n)
func knoepfe(titel: String, g: Vector2) -> Array:
	h._layout(); var l := []; var k := h.knoepfe
	for n: String in k:
		var o: Vector2 = k[n][0]; var r: float = k[n][1] * .92
		if o.x - r < 0 or o.y - r < 0 or o.x + r > g.x or o.y + r > g.y: l.append("%s: %s ragt hinaus" % [titel, n])
		for q: String in k:
			if q <= n or n == "s0" and q == "s1": continue # die beiden Plätze stoßen aneinander, es gilt der nähere
			if o.distance_to(k[q][0]) < r + float(k[q][1]) * .92: l.append("%s: %s auf %s" % [titel, n, q])
	return l
func lauf() -> void:
	m.beginnen("bau", 5); s = m.spiel; h = m.hud; await p.phys(4); await p.warte(3); h.set_process(false); s.set_process(false); s.set_physics_process(false); G.touch = true; G.pad = false; G.mobil = true; var a := s.ich; h.set_anchors_preset(Control.PRESET_TOP_LEFT); var weite := {}
	for q: Array in [["16:9 Handy", 1280.0, 65.0], ["20:9 Handy", 1600.0, 68.0], ["21:9 Handy mit Aussparung", 1555.0, 68.0], ["kleines Handy 4,7 Zoll", 1280.0, 58.0], ["iPhone quer", 1558.0, 64.0], ["Tablet 4:3, 11 Zoll", 960.0, 168.0], ["Tablet 16:10, 10 Zoll", 1152.0, 135.0], ["Falthandy fast quadratisch", 864.0, 128.0]]:
		var g := Vector2(q[1], 720.0) if q[1] >= 1280 else Vector2(1280, 1280.0 * 720.0 / q[1]); h.size = g; Hud._ger = -1.0; G.args["mm"] = str(q[2]); G.E.pos = {}; var l := []; a.modus = "boden"; a.fz = null; s.edit = {}; h.naechst = []; h.sack = false; h.tanzwahl = false; s.baut = false
		l += knoepfe("normal", g); s.baut = true; l += knoepfe("bauen", g); s.baut = false; h.naechst = ["b", 1]; l += knoepfe("aufheben", g); h.naechst = []; s.taschen[9] = {p = Vector3.ZERO, node = null, li = [["gewehr", 1, 1], ["m:leicht", 1, 0], ["holz", 5, 0], ["platte", 1, 0], ["smg", 1, 1], ["verband", 1, 0]]}; h.naechst = ["t", 9]; l += knoepfe("tasche", g); h.naechst = []; s.taschen.erase(9)
		a.modus = "gleit"; l += knoepfe("luft", g); a.modus = "boden"; a.fz = s.fahrz[901]; a.fz_i = 0; a.modus = "fahr"; l += knoepfe("quad", g); a.fz = s.fahrz[902]; l += knoepfe("hubschrauber", g); a.fz = null; a.modus = "boden"; h.tanzwahl = true; l += knoepfe("tanzrad", g); h.tanzwahl = false; h.pausiert = true; l += knoepfe("pause", g); h.pausiert = false
		h._layout(); var mm: float = h.knoepfe.sprung[1] * 2 / g.y * float(q[2]); print("ANZEIGE ", "ok     " if l.is_empty() else "FEHLER ", q[0], ": Maßstab %.2f, Sprungknopf %.1f mm" % [h.S, mm], "" if l.is_empty() else " " + str(l)); schlecht += int(l.size() > 0)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); Hud._ger = -1.0; G.args.erase("mm"); h.set_process(true); await p.warte(2)
	# Totzonen: driftende Sticks bewegen nichts, volle Auslenkung gibt volles Tempo, dazwischen stetig
	s.set_process(true); var pr := PruefEingabe.new(p); pr.s = s; pr.h = h; await pr.pad([], Vector2(.13, -.02), Vector2(-.10, .08)); await pr.pad([0]); await pr.pad([]); var g0 := a.gier; await pr.pad([], Vector2(.13, -.02), Vector2(-.10, .08), 12); ok("Stickdrift bewegt Figur nicht", h.pw == Vector2.ZERO); ok("Stickdrift dreht Blick nicht", absf(a.gier - g0) < .0001)
	await pr.pad([], Vector2(0, -.16)); ok("knapp über der Totzone langsam", h.pw.length() > 0 and h.pw.length() < .08); await pr.pad([], Vector2(0, -.94)); ok("Anschlag gibt volles Tempo", h.pw.length() > .99); await pr.pad([], Vector2(.7, -.7)); ok("schräg nicht schneller", h.pw.length() <= 1.001); await pr.pad([]); Hud.pad_test = {}; G.pad = false; G.touch = true
	# Hängende Eingaben: Fensterwechsel und Überlagerung
	h._layout(); await pr.finger(h.pl.stick[0], true, 5); await pr.finger(h.knoepfe.feuer[0], true, 6); ok("Stick und Feuer gedrückt", h.stick_an and s.feuer); h.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT); ok("nach Fensterwechsel alles losgelassen", not h.stick_an and not s.feuer and h.gedr.is_empty())
	s.tasten[KEY_W] = true; h.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT); ok("Taste W hängt nicht", s.tasten.is_empty())
	# Leistungsregler mit künstlichen Bildzeiten
	var L: Leistung = m.leistung; L.set_process(false); G.qual = 2; G.sparen = 0; m.aufl(1.0); L.neu(); var lauf_ := func(ms: float, sek: float) -> void: L.ruhe = 0; for i in int(sek * 1000 / ms): L._process(ms / 1000.0)
	lauf_.call(30.0, 6.0); var x: float = m.get_viewport().scaling_3d_scale; ok("zu langsam: Auflösung sinkt bis zum Boden (%.2f), dann Sparstufe %d" % [x, G.sparen], x < .80 and G.sparen > 0); ok("MSAA sinkt mit den Sparstufen", m.get_viewport().msaa_3d < Viewport.MSAA_4X)
	lauf_.call(16.6, 50.0); ok("stabil: Auflösung zurück (%.2f)" % m.get_viewport().scaling_3d_scale, m.get_viewport().scaling_3d_scale > .97); lauf_.call(16.6, 90.0); ok("lange stabil: Sparstufe zurück (%d)" % G.sparen, G.sparen < 2)
	G.args["warm"] = "3"; L._warm_t = 0; L._process(.0166); ok("heiß: Bildrate begrenzt auf %d, Sparstufe %d" % [Engine.max_fps, G.sparen], Engine.max_fps == 45 and G.sparen >= 2); G.args["warm"] = "0"; L._warm_t = 0; L._process(.0166); ok("abgekühlt: Grenze wieder %d" % Engine.max_fps, Engine.max_fps == L.deckel() and L.warm == 0); G.args.erase("warm")
	print("ANZEIGE Fehler: ", schlecht)
