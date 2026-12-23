class_name PruefTipp
extends RefCounted
# Ein Tipp genügt: echte Berührungen, bei denen der Finger wie am Handy ein paar Punkte verrutscht. Wischen muss weiter scrollen, ohne etwas auszuwählen.
var p: Pruef; var m: Node3D; var schlecht := 0
func _init(q: Pruef) -> void: p = q; m = q.m
func ok(n: String, w: bool) -> void: print("TIPP ", "ok     " if w else "FEHLER ", n); schlecht += int(not w)
func tipp(b: Control, weg := Vector2(5, 7), schritte := 4) -> void:
	if b == null: return
	var f := m.get_viewport().get_screen_transform(); var o := b.get_global_transform_with_canvas() * (b.size * .5); var e := InputEventScreenTouch.new(); e.pressed = true; e.position = f * o; Input.parse_input_event(e); await p.warte(2)
	for i in schritte: var d := InputEventScreenDrag.new(); d.position = f * (o + weg * (i + 1.0) / schritte); d.relative = f.basis_xform(weg / schritte); d.screen_relative = d.relative; Input.parse_input_event(d); await p.warte(1)
	var l := InputEventScreenTouch.new(); l.pressed = false; l.position = f * (o + weg); Input.parse_input_event(l); await p.warte(3)
func finde(w: Node, t: String) -> Button:
	for b: Button in w.find_children("*", "Button", true, false): if b.text == t and b.is_visible_in_tree(): return b
	return null
func lauf() -> void:
	m.get_viewport().disable_3d = true; Input.emulate_touch_from_mouse = true; G.touch = true; G.pad = false; G.mobil = true; if m.intro: m.intro.queue_free(); m.intro = null
	await p.warte(5); var L: Lobby = m.lobby; L.visible = true; print("TIPP Berührung erkannt: ", DisplayServer.is_touchscreen_available())
	for c: Control in L.find_children("*", "Control", true, false): if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(L.rk.shop.get_global_rect().get_center()): print("TIPP über SHOP: ", c.get_class(), " ", c.get_global_rect(), " Filter ", c.mouse_filter, " ", c.get_path())
	for r: String in ["shop", "spind", "spiel", "shop", "spiel", "spind"]: await tipp(L.rk[r]); ok("Wechsel " + r, L.reiter == r)
	for x: Array in [["skin", "s08"], ["gleiter", "g14"], ["hacke", "h02"], ["tanz", "t11"]]: if not x[1] in Profil.besitz[x[0]]: Profil.besitz[x[0]].append(x[1])
	for r: String in ["shop", "spind"]:
		await tipp(L.rk[r]); ok("Reiter " + r, L.reiter == r)
		for a: Array in L.ARTEN:
			await tipp(finde(L, a[1])); ok("%s: %s" % [r, a[1]], L.art == a[0])
			var ks := L.kacheln.keys(); if ks.size() < 2: continue
			var id: String = ks[mini(2, ks.size() - 1)] if ks[mini(2, ks.size() - 1)] != L.wahl else ks[0]; await tipp(L.kacheln[id][0]); ok("%s: Kachel %s gewählt" % [r, id], L.wahl == id); if r == "spind": ok("spind: %s gleich angelegt" % id, L._angelegt(id))
	if L.reiter != "shop": L.zeige("shop"); await p.warte(3)
	await tipp(finde(L, L.ARTEN[0][1])); var alt := L.wahl; var sc: ScrollContainer = L.seite.find_children("*", "ScrollContainer", true, false)[0]; await tipp(L.kacheln[L.kacheln.keys()[1]][0], Vector2(3, -160), 12); ok("Wischen scrollt (%d) und wählt nichts" % sc.scroll_vertical, sc.scroll_vertical > 60 and L.wahl == alt)
	m.optionen(); await p.warte(4); var o: Optionen = m.opt
	for i in Optionen.SEITEN.size(): await tipp(o.reiter[i]); ok("Optionen: Seite " + Optionen.SEITEN[i], o.tab == i)
	await tipp(o.reiter[3]); for x: Array in [["Aus", "fps_an", 0], ["Messwerte", "fps_an", 2], ["60", "fps", 60], ["120", "fps", 120]]: await tipp(finde(o.inhalt, x[0])) if x[0] != "Aus" else await tipp(finde(o.inhalt, "Aus")); ok("Optionen: %s" % x[0], int(G.E[x[1]]) == x[2])
	await tipp(o.reiter[0]); var s: HSlider = o.inhalt.find_children("*", "HSlider", true, false)[0]; var w := s.value; await tipp(finde(o.inhalt, "+")); ok("Optionen: Plus-Knopf", s.value > w)
	await tipp(o.x_b); ok("Optionen schließen", m.opt == null); print("TIPP Fehler: ", schlecht)
