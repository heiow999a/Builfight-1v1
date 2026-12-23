class_name PruefKarte
extends RefCounted
# Prüft die große Karte: Zoom- und Ziehgrenzen, Tippen gegen Ziehen, Markierungen auf den Punkt, Trennung von Pause und Spiel (--test=karte)
var p: Pruef; var m: Node3D; var gut := 0; var nein: Array[String] = []
func _init(q: Pruef) -> void: p = q; m = q.m
func ok(n: String, w: bool) -> void:
	if w: gut += 1
	else: nein.append(n)
func nah(a: Vector2, b: Vector2, e := .02) -> bool: return a.distance_to(b) < e
func lauf() -> void:
	rechnen(); print("KARTE Rechnung ok=", gut, " Fehler=", nein); await bedienen(); print("KARTE gesamt ok=", gut, " Fehler=", nein)
func rechnen() -> void: # ohne Oberfläche
	var k := Kartensicht.new(); k.feld = Rect2(300, 60, 600, 600); k.zurueck(Vector2(400, 0), 1.0); ok("Zoom 1 zeigt alles, Mitte 0", k.mitte == Vector2.ZERO); k.schiebe(Vector2(500, 500)); ok("Zoom 1 lässt sich nicht schieben", k.mitte == Vector2.ZERO)
	for w: Vector2 in [Vector2(-485, -485), Vector2(485, 485), Vector2(118, -394)]: ok("hin und zurück %s" % w, nah(k.zu_welt(k.zu_bild(w)), w))
	ok("Ecke liegt in der Ecke", nah(k.zu_bild(Vector2(-485, -485)), k.feld.position)); var q := Vector2(450, 200); var vor := k.zu_welt(q); k.setze_zoom(3.0, q); ok("Ort unter dem Finger bleibt", nah(k.zu_welt(q), vor)); k.setze_zoom(99, q); ok("Zoom oben begrenzt", k.zoom == Kartensicht.NAH); k.setze_zoom(.01, q); ok("Zoom unten begrenzt", k.zoom == 1.0 and nah(k.mitte, Vector2.ZERO))
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var raus := 0
	for i in 4000: # wild zoomen und schieben: der Ausschnitt verlässt die Karte nie
		if rng.randf() < .5: k.setze_zoom(k.zoom * rng.randf_range(.5, 2.0), k.feld.position + Vector2(rng.randf(), rng.randf()) * k.feld.size)
		else: k.schiebe(Vector2(rng.randfn(0, 400), rng.randfn(0, 400)))
		var a := k.zu_welt(k.feld.position); var b := k.zu_welt(k.feld.end); if a.x < -485.01 or a.y < -485.01 or b.x > 485.01 or b.y > 485.01: raus += 1
	ok("Grenzen nach 4000 Zügen", raus == 0); k.zurueck(Vector2.ZERO, 2.0)
	k.ab(0, Vector2(500, 300), 0); k.zug(0, Vector2(506, 304)); ok("Zittern bleibt Tippen", k.los(0, 120) and k.mitte == Vector2.ZERO); k.ab(0, Vector2(500, 300), 0); k.zug(0, Vector2(560, 300)); var t := k.los(0, 120); ok("Ziehen ist kein Tippen", not t and nah(k.mitte, Vector2(-60, 0) / k.mass())); k.zurueck(Vector2.ZERO, 2.0); k.ab(0, Vector2(500, 300), 0); ok("Langes Halten ist kein Tippen", not k.los(0, 2000))
	k.ab(-7, Vector2(500, 360), 0); k.ab(4, Vector2(700, 360), 20); var mi := k.zu_welt(Vector2(600, 360)); k.zug(-7, Vector2(450, 360)); k.zug(4, Vector2(750, 360)); ok("Zwei Finger: 1,5-fach", absf(k.zoom - 3.0) < .01 and nah(k.zu_welt(Vector2(600, 360)), mi, .5)); k.zug(-7, Vector2(400, 420)); var a2 := k.los(-7, 60); var a3 := k.los(4, 80); ok("Nach zwei Fingern kein Tippen", not a2 and not a3); k.ab(1, Vector2(600, 360), 0); ok("Danach tippt es wieder", k.los(1, 50))
	ok("Raster", Kartensicht.rasterfeld(Vector2(-480, -480)) == "A1" and Kartensicht.rasterfeld(Vector2(480, 480)) == "G7" and Kartensicht.rasterfeld(Vector2(0, 0)) == "D4")
func ereig(i: int, q: Vector2, an: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.pressed = an; e.position = q; m.get_viewport().push_input(e, true); await p.warte(1)
func zieh(i: int, q: Vector2, von: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = q; e.relative = q - von; m.get_viewport().push_input(e, true); await p.warte(1)
func tipp(q: Vector2) -> void: await ereig(2, q, true); await ereig(2, q, false)
func bedienen() -> void: # echte Ereignisse durch das Fenster bis zur Markierung
	m.beginnen("br", 31); var s: Spiel = m.spiel; var h: Hud = m.hud; var g: Grosskarte = h.gk; await p.phys(4); await p.warte(3); s.fertig = true; G.touch = true; G.pad = false; h._layout(); s.ich.global_position = Vector3(-150, 1, 60); s.ich.modus = "boden"
	h._layout(); var o := s.ich.global_position; var gi := s.ich.gier; s.feuer = true; s.tasten[KEY_W] = true; h.stick_an = true; h.pw = Vector2(0, -1)
	h._tat("karte", true); await p.warte(2); ok("Karte öffnet", g.visible); ok("Eingaben beendet", not s.feuer and not s.tasten.get(KEY_W, false) and not h.stick_an and s.ich.wunsch == Vector2.ZERO)
	var Z := g.get_global_transform_with_canvas(); var w := Vector2(118, -394); await tipp(Z * g.sicht.zu_bild(w)); var ma: Vector2 = s.marken.get(Netz.ich(), Vector2.INF); ok("Markierung sitzt (%.2f m daneben)" % ma.distance_to(w), ma.distance_to(w) < 1.0)
	var c := Z * g.sicht.feld.get_center(); g.sicht.setze_zoom(3.0, g.sicht.feld.get_center()); g.sicht.ziel = 3.0; var v0 := g.sicht.mitte; await ereig(0, c, true); for i in 6: await zieh(0, c + Vector2(20 * (i + 1), 0), c + Vector2(20 * i, 0))
	await ereig(0, c + Vector2(120, 0), false); ok("Ziehen verschiebt", g.sicht.mitte.x < v0.x - 5); ok("Ziehen markiert nicht", s.marken.get(Netz.ich(), Vector2.INF) == ma); ok("Spieler steht, Blick bleibt", Vector2(s.ich.global_position.x - o.x, s.ich.global_position.z - o.z).length() < .3 and absf(s.ich.gier - gi) < .001)
	var w2 := g.sicht.mitte + Vector2(40, -25); await tipp(Z * g.sicht.zu_bild(w2)); ma = s.marken.get(Netz.ich(), Vector2.INF); ok("Markierung bei Zoom 3 (%.2f m)" % ma.distance_to(w2), ma.distance_to(w2) < .5); await tipp(Z * (g.sicht.zu_bild(w2) + Vector2(6, 4))); ok("Tippen auf die Markierung löscht", not s.marken.has(Netz.ich()))
	var z0 := g.sicht.ziel; await tipp(Z * g.minus.get_center()); ok("Minus", g.sicht.ziel < z0); await tipp(Z * g.plus.get_center()); ok("Plus", absf(g.sicht.ziel - z0) < .01); ok("Knöpfe markieren nicht", not s.marken.has(Netz.ich()))
	for i in 9: await tipp(Z * g.minus.get_center())
	for i in 60: g.sicht.takt(.05)
	ok("Minus bis alles sichtbar", absf(g.sicht.zoom - 1) < .01); var mw := InputEventMouseButton.new(); mw.button_index = MOUSE_BUTTON_WHEEL_UP; mw.pressed = true; mw.position = c; m.get_viewport().push_input(mw, true); await p.warte(1); ok("Mausrad", g.sicht.ziel > 1.1)
	await tipp(Z * Vector2(20, g.size.y * .5)); ok("Außerhalb schließt", not g.visible); ok("Nichts gedrückt danach", h.gedr.is_empty() and not s.feuer)
	var tk := InputEventKey.new(); tk.physical_keycode = KEY_M; tk.keycode = KEY_M; tk.pressed = true; g.auf(); m.get_viewport().push_input(tk, true); await p.warte(1); ok("Taste M schließt", not g.visible)
	g.auf(); var es := InputEventKey.new(); es.physical_keycode = KEY_ESCAPE; es.pressed = true; m.get_viewport().push_input(es, true); await p.warte(1); ok("Escape schließt ohne Pause", not g.visible and not h.pausiert)
	G.pad = true; g.auf(); var kn: Array[bool] = []; kn.resize(16); g.pad(kn, Vector2.ZERO, .016); var k5 := kn.duplicate(); k5[5] = true; for i in 40: g.pad(k5, Vector2.ZERO, .033)
	ok("R1 zoomt", g.sicht.zoom > 2.5); var mv := g.sicht.mitte; for i in 40: g.pad(kn, Vector2(1, 0), .033)
	ok("Linker Stick bewegt Zeiger und Ausschnitt", g.sicht.mitte.x > mv.x and g.sicht.feld.has_point(g.sicht.zu_bild(g.zeiger))); mv = g.sicht.mitte; for i in 20: g.pad(kn, Vector2.ZERO, .033, Vector2(-1, 0))
	ok("Rechter Stick schiebt", g.sicht.mitte.x < mv.x); var ka := kn.duplicate(); ka[0] = true; g.pad(kn, Vector2.ZERO, .016); g.pad(ka, Vector2.ZERO, .016); ok("Kreuz markiert am Zeiger", s.marken.has(Netz.ich()) and (s.marken[Netz.ich()] as Vector2).distance_to(g.zeiger) < .01); var kb := kn.duplicate(); kb[1] = true; g.pad(kn, Vector2.ZERO, .016); g.pad(kb, Vector2.ZERO, .016); ok("Kreis schließt", not g.visible); G.pad = false
	h._tat("pause", true); h._layout(); ok("Pause ohne Karte", h.pausiert and not h.knoepfe.has("kart") and not h.knoepfe.has("karte")); h._tat("weiter", true); ok("Optionen ohne Karte", Optionen.SEITEN.all(func(x: String) -> bool: return not x.to_lower().contains("karte")))
