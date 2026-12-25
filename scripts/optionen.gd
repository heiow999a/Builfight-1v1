class_name Optionen
extends Control
# Einstellungen: Touch, Controller, HUD, Grafik, Ton und Spiel. In der Lobby und in der Pause, alles wirkt sofort.
const SEITEN := ["Touch", "Controller", "HUD", "Grafik", "Ton und Spiel"]
var m: Node; var L: Lobby; var tab := 0; var inhalt: VBoxContainer; var reiter: Array[Button] = []; var pv: Array[bool] = []; var bauer: Control; var gegr := ""; var griff := Vector2.ZERO; var tafel: PanelContainer; var x_b: Button
func _init(main: Node) -> void: m = main; L = main.lobby
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); z_index = 30; theme = _gross(L.theme.duplicate()); var d := ColorRect.new(); d.color = Color(.02, .03, .05, .78); d.set_anchors_and_offsets_preset(PRESET_FULL_RECT); d.offset_left = -300; d.offset_right = 300; add_child(d); tafel = PanelContainer.new(); tafel.add_theme_stylebox_override("panel", L.flaeche(Color(.07, .095, .12, .98), 10, Color(1, 1, 1, .12), 24, 18)); tafel.set_anchors_and_offsets_preset(PRESET_FULL_RECT); tafel.offset_left = 40; tafel.offset_right = -40; tafel.offset_top = 22; tafel.offset_bottom = -18; add_child(tafel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); tafel.add_child(v); var h := HBoxContainer.new(); v.add_child(h); var t := L.text("Optionen", 30, Lobby.HELL, true); t.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(t); x_b = L.knopf("Schließen", zu, Color(.62, .18, .15), 24); x_b.custom_minimum_size = Vector2(230, 72); h.add_child(x_b); var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 8); v.add_child(r)
	for i in SEITEN.size(): var b := L.knopf(SEITEN[i], zeige.bind(i), Lobby.FELD, 22); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.custom_minimum_size.y = 68; r.add_child(b); reiter.append(b)
	var sc := ScrollContainer.new(); sc.scroll_deadzone = 26; sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(sc); inhalt = VBoxContainer.new(); inhalt.size_flags_horizontal = SIZE_EXPAND_FILL; inhalt.add_theme_constant_override("separation", 10); sc.add_child(inhalt); zeige(1 if G.pad else 0)
func zu() -> void: G.sichern(); m.opt = null; queue_free()
func _gross(c: Theme) -> Theme: # große Schieberegler zum Anfassen
	var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([Color(1, 1, 1), Color(1, 1, 1), Color(1, 1, 1, 0)]); gr.offsets = PackedFloat32Array([0, .86, 1]); g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .5); g.fill_to = Vector2(1, .5); g.width = 40; g.height = 40
	for n: String in ["grabber", "grabber_highlight", "grabber_disabled"]: c.set_icon(n, "HSlider", g)
	c.set_stylebox("slider", "HSlider", L.flaeche(Color(.02, .03, .05), 6, Color(0, 0, 0, 0), 0, 6)); c.set_stylebox("grabber_area", "HSlider", L.flaeche(Lobby.GOLD, 6, Color(0, 0, 0, 0), 0, 6)); c.set_stylebox("grabber_area_highlight", "HSlider", L.flaeche(Lobby.GOLD, 6, Color(0, 0, 0, 0), 0, 6)); return c
func zeige(i: int) -> void:
	tab = i; for c in inhalt.get_children(): (c as CanvasItem).hide(); c.queue_free()
	for k in reiter.size(): L.farbe(reiter[k], Lobby.BLAU if k == i else Lobby.FELD)
	match i:
		0:
			regler("Sensi", G.empf, .2, 4.0, .05, func(x: float) -> void: G.empf = x); wert("Sensi beim Zielen", "touch_ziel", .2, 3.0, .05); wert("Sensi beim Bauen und Editieren", "touch_bau", .2, 3.0, .05); schalter("Blick hoch/runter umkehren", "invy"); schalter("Zielhilfe", "hilfe", "Bremst den Blick nahe am Gegner, zieht nie von selbst.")
			schalter("Auto-Sprint", "renn", "Auch im Spiel über dem Joystick umschaltbar. Aus: Sprinten nur, wenn du den Finger weit nach vorn schiebst. Finger auf dem Knopf loslassen: läuft von selbst weiter.")
			schalter("Eigener Knopf zum Rutschen", "rutsch_k", "Aus: Ducken im Sprint rutscht. An: Ducken duckt immer, gerutscht wird mit dem eigenen Knopf.")
		1:
			regler("Sensi", G.padx, .2, 4.0, .05, func(x: float) -> void: G.padx = x); wert("Sensi beim Zielen", "pad_ziel", .2, 3.0, .05); wert("Sensi beim Bauen und Editieren", "pad_bau", .2, 3.0, .05); wert("Totzone der Sticks", "tot", .04, .35, .01); schalter("Blick hoch/runter umkehren", "invy"); schalter("Zielhilfe", "hilfe", "Bremst den Blick nahe am Gegner, zieht nie von selbst.")
		2:
			wert("Größe", "hud_g", .7, 1.3, .05); wert("Deckkraft", "hud_a", .3, 1.0, .05); var b := L.knopf("KNÖPFE VERSCHIEBEN", hud_an, Lobby.GOLD, 20, true); b.custom_minimum_size.y = 76; for z: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(z, Color(.14, .09, .02))
			inhalt.add_child(b); inhalt.add_child(L.knopf("HUD zurücksetzen", func() -> void: G.E.pos = {}; G.E.hud_g = 1.0; G.E.hud_a = 1.0; zeige(2), Lobby.FELD))
		3:
			wahl("Voreinstellung", G.PRESET, G.qual, func(x: int) -> void: G.preset(x); m.schaerfe(); zeige.call_deferred(3), "Setzt alles darunter. Voll wirksam nach einem Neustart."); wahl("FPS-Anzeige", ["Aus", "Einfach", "Messwerte"], int(G.E.fps_an), func(x: int) -> void: G.E.fps_an = float(x)); wert("Auflösung", "aufl", .5, 1.0, .05); wahl("Ultra-Effekte", ["Aus", "An"], int(bool(G.E.ultra)), func(x: int) -> void: G.E.ultra = x == 1; m.schaerfe(), "Indirektes Licht und Spiegelungen. Nur für sehr starke Geräte."); wahl("Bildrate", ["30", "60", "120"], [30, 60, 120].find(int(G.E.fps)), func(x: int) -> void: G.E.fps = [30.0, 60.0, 120.0][x]; m.schaerfe(), "120 nur auf Displays mit 120 Hz. Dieses Gerät meldet %d Hz." % roundi(m.hz())); wert("Sichtfeld", "sicht", 55, 85, 1); schalter("Schatten", "schatten")
		4:
			wert("Lautstärke", "laut", 0, 1.5, .05); wert("Schritte", "schritt", 0, 2.0, .05); wert("Tanzmusik", "musik", 0, 1.5, .05); schalter("Geräusche anzeigen", "laute", "Schüsse bis 50 m, Schritte bis 15 m rot und bis 25 m gelb."); var e := func(x: int) -> void: G.edit_auto = x == 1
			wahl("Schnell-Edit", ["Aus", "An"], int(G.edit_auto), e, "An: Editieren ist fertig, sobald du loslässt."); inhalt.add_child(L.text("Schrittgeräusche: swuing und ceberation (CC BY 3.0), EminYILDIRIM (CC BY 4.0), Ali_6868 (CC0), alle freesound.org, bearbeitet", 14, Lobby.MATT)); inhalt.add_child(L.knopf("Admin", func() -> void: zu(); m.adm.auf(), Lobby.FELD, 22))
	if G.pad: reiter[i].grab_focus.call_deferred()
func zeile(t: String, info := "") -> HBoxContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", L.flaeche(Lobby.FELD, 5, Color(0, 0, 0, 0), 16, 6)); p.mouse_filter = MOUSE_FILTER_PASS; inhalt.add_child(p); var h := HBoxContainer.new(); h.custom_minimum_size.y = 72; h.add_theme_constant_override("separation", 14); p.add_child(h); var v := VBoxContainer.new(); v.custom_minimum_size.x = 400; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); v.add_child(L.text(t, 23))
	if info != "": var l := L.text(info, 17, Lobby.MATT); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	return h
func regler(t: String, w: float, von: float, bis: float, st: float, f: Callable) -> void: # Schieber mit - und +
	var h := zeile(t); var fmt := func(x: float) -> String: return str(int(x)) if st >= 1 else ("%.2f" % x).replace(".", ",")
	var s := HSlider.new(); s.min_value = von; s.max_value = bis; s.step = st; s.value = w; s.focus_mode = FOCUS_ALL; s.custom_minimum_size.y = 68; s.size_flags_horizontal = SIZE_EXPAND_FILL; s.size_flags_vertical = SIZE_SHRINK_CENTER; var l := L.text(fmt.call(w), 26, Lobby.GOLD, true); l.custom_minimum_size.x = 86; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; var mi := L.knopf("–", func() -> void: s.value -= st, Color(.17, .21, .25), 34); mi.custom_minimum_size = Vector2(88, 68); var pl := L.knopf("+", func() -> void: s.value += st, Color(.17, .21, .25), 34); pl.custom_minimum_size = Vector2(88, 68); h.add_child(mi); h.add_child(s); h.add_child(pl); h.add_child(l)
	s.value_changed.connect(func(x: float) -> void: l.text = fmt.call(x); f.call(x))
func wert(t: String, k: String, von: float, bis: float, st: float) -> void: regler(t, G.E[k], von, bis, st, func(x: float) -> void: G.E[k] = x; m.schaerfe())
func wahl(t: String, li: Array, i: int, f: Callable, info := "") -> void:
	var h := zeile(t, info); var bs: Array[Button] = []
	for k in li.size(): var b := L.knopf(li[k], func() -> void: f.call(k); _an(bs, k), Lobby.FELD, 22); b.custom_minimum_size.y = 68; b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(b); bs.append(b)
	_an(bs, i)
func _an(bs: Array[Button], i: int) -> void: for k in bs.size(): L.farbe(bs[k], Lobby.BLAU if k == i else Color(.17, .21, .25))
func schalter(t: String, k: String, info := "") -> void: wahl(t, ["Aus", "An"], int(G.E[k]), func(x: int) -> void: G.E[k] = x == 1; m.schaerfe(), info)
# ---------- Knöpfe verschieben
const NAME := {feuer = "Feuern", feuer2 = "Feuern", sprung = "Springen", ducken = "Ducken", ziel = "Zielen", edit = "Edit", bau = "Bauen", laden = "Laden", tanz = "Tanz", stick = "Joystick", renn = "Sprint", rutsch = "Rutschen"}
func hud_an() -> void:
	tafel.visible = false; bauer = Control.new(); bauer.set_anchors_and_offsets_preset(PRESET_FULL_RECT); bauer.mouse_filter = MOUSE_FILTER_STOP; add_child(bauer); bauer.draw.connect(_mal); bauer.gui_input.connect(_zieh); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); h.anchor_left = .5; h.anchor_right = .5; h.offset_left = -220; h.offset_right = 220; h.offset_top = 70; h.alignment = BoxContainer.ALIGNMENT_CENTER; bauer.add_child(h); h.add_child(L.knopf("Zurücksetzen", func() -> void: G.E.pos = {}; bauer.queue_redraw(), Lobby.FELD)); h.add_child(L.knopf("Fertig", hud_aus, Lobby.BLAU, 19))
func hud_aus() -> void: bauer.queue_free(); bauer = null; tafel.visible = true; G.sichern()
func _s() -> float: return clampf(minf(size.y / 720.0, size.x / 1280.0), .5, 2.2) * G.E.hud_g * 1.08 * Hud.geraet()
func _mal() -> void:
	var f := L.theme.default_font; var pl := Hud.plaetze(size, _s()); var s := _s(); bauer.draw_string(f, Vector2(0, 50), "Knöpfe an ihren Platz ziehen", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Lobby.HELL)
	for i in 6: var c := Vector2(size.x - (472 if i == 0 else 484 - i * 84) * s, size.y - 50 * s); bauer.draw_rect(Rect2(c - Vector2(39, 33) * s, Vector2(78, 66) * s), Color(1, 1, 1, .10))
	for n: String in pl: var c: Vector2 = pl[n][0]; var r: float = pl[n][1]; bauer.draw_circle(c, r, Color(Lobby.GOLD, .5) if n == gegr else Color(.25, .45, .62, .6)); bauer.draw_arc(c, r, 0, TAU, 48, Lobby.HELL, 2, true); bauer.draw_string(f, c + Vector2(-80, 5), NAME[n], HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Lobby.HELL)
func _zieh(e: InputEvent) -> void: # Finger werden als Maus gemeldet
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		gegr = ""; if e.pressed: var pl := Hud.plaetze(size, _s()); var b := 1e9; for n: String in pl: var d: float = (pl[n][0] as Vector2).distance_to(e.position); if d < maxf(40, pl[n][1]) and d < b: b = d; gegr = n; griff = pl[n][0] - e.position
	elif e is InputEventMouseMotion and gegr != "": var r: float = Hud.plaetze(size, _s())[gegr][1]; var q: Vector2 = (e.position + griff).clamp(Vector2(r, r), size - Vector2(r, r)); G.E.pos[gegr] = q / size
	bauer.queue_redraw()
func _process(dt: float) -> void: # Controller: LB/RB Seite, B schließt
	var g := Hud.pad_lesen(); if g.is_empty(): return
	var k: Array[bool] = g.k; if pv.size() != k.size(): pv = k
	if g.aktiv and not G.pad: G.pad = true; G.touch = false; pv = k; zeige(tab); return
	var ed := func(i: int) -> bool: return k[i] and not pv[i]
	if ed.call(1):
		pv = k
		if bauer: hud_aus()
		else: zu()
		return
	if bauer == null and (ed.call(4) or ed.call(5)): zeige(posmod(tab + (1 if ed.call(5) else -1), SEITEN.size()))
	pv = k; Menue.takt(g, bauer if bauer else tafel as Control, dt, reiter[tab])
