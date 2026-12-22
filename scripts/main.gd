extends Node3D
# Ablauf: Welt laden, Lobby, Spiel
var welt: Welt; var kam := Camera3D.new(); var env: Environment; var ton := Ton.new(); var hud := Hud.new(); var adm: Adm; var spiel: Spiel; var cl := CanvasLayer.new(); var lobby: Control; var puppe: Soldat; var bereit := false; var modus := "br"; var st: Label; var namen: Label; var start_b: Button; var code_e: LineEdit; var lauf := 0.0; var mk := {}; var raum_l: Label; var mess := 0.0; var bilder_n := 0
func _ready() -> void:
	var li := Licht.aufbauen(self); env = li[0]; kam.far = 900; kam.near = .06; add_child(kam); kam.make_current(); add_child(ton); add_child(cl); hud.raus.connect(_raus)
	var la := ColorRect.new(); la.color = Color(.07, .075, .07); la.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(la); var t := Label.new(); t.text = "STURMFRONT"; t.add_theme_font_size_override("font_size", 54); t.set_anchors_and_offsets_preset(Control.PRESET_CENTER); t.position.y -= 40; t.grow_horizontal = Control.GROW_DIRECTION_BOTH; la.add_child(t); var b := ProgressBar.new(); b.show_percentage = false; b.custom_minimum_size = Vector2(360, 6); b.set_anchors_and_offsets_preset(Control.PRESET_CENTER); b.position.y += 40; b.max_value = 1; b.grow_horizontal = Control.GROW_DIRECTION_BOTH; la.add_child(b)
	get_viewport().disable_3d = true; var t0 := Time.get_ticks_msec(); welt = Welt.new(); add_child(welt); await welt.bauen(func(f: float, _s: String) -> void: b.value = f; await get_tree().process_frame)
	print("Welt fertig nach ", Time.get_ticks_msec() - t0, " ms"); cl.add_child(hud); adm = Adm.new(self); cl.add_child(adm); hud.adm = adm; la.queue_free(); get_viewport().disable_3d = false; bereit = true; puppe = Soldat.new(); add_child(puppe); puppe.position = Vector3(19.5, welt.hoch(19.5, 4) + .0, 3.4); puppe.rotation.y = PI + .5; puppe.nimm("gewehr"); _lobby_bauen(); Netz.status.connect(func(s: String) -> void: st.text = s; print("Netz: ", s)); Netz.liste.connect(_liste); Netz.getrennt.connect(_getrennt)
	if G.args.has("test"): Pruef.new(self, str(G.args["test"]))
func _getrennt(s: String) -> void:
	if s != "": st.text = s
	_liste()
	if spiel and not Netz.an and s != "": _raus()
func _stil(b: Control, c: Color, rand := Color(1, 1, 1, .16)) -> void:
	for z: String in ["normal", "hover", "pressed", "focus", "disabled", "read_only"]:
		var s := StyleBoxFlat.new(); s.bg_color = c if z != "hover" else c.lightened(.08)
		if z == "pressed": s.bg_color = c.darkened(.2)
		s.border_color = rand; s.set_border_width_all(1)
		if z == "focus": s.draw_center = false; s.border_color = Color(1, .78, .30) if G.pad else Color(0, 0, 0, 0); s.set_border_width_all(3)
		 s.set_corner_radius_all(3); s.content_margin_left = 16; s.content_margin_right = 16; s.content_margin_top = 9; s.content_margin_bottom = 9; b.add_theme_stylebox_override(z, s)
func _kn(t: String, f: Callable, c := Color(.10, .11, .11, .72)) -> Button: var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size.y = 50; b.add_theme_font_size_override("font_size", 19); _stil(b, c); b.pressed.connect(f); return b
func _lb(t: String, g: int, c := Color(.92, .93, .91)) -> Label: var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", g); l.add_theme_color_override("font_color", c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l
func _lobby_bauen() -> void:
	lobby = Control.new(); lobby.set_anchors_preset(Control.PRESET_FULL_RECT); lobby.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(lobby); var gr := Color(.70, .73, .70)
	var li := VBoxContainer.new(); li.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); li.offset_left = 44; li.offset_top = 30; li.offset_right = 400; li.offset_bottom = -26; li.add_theme_constant_override("separation", 9); lobby.add_child(li); li.add_child(_lb("STURMFRONT", 44))
	for m: Array in [["br", "Battle Royale", "100 Teilnehmer. Freunde spielen in deinem Team."], ["duell", "Duell", "1 gegen 1 auf drei Siege, allein gegen einen Bot."], ["bau", "Bauen und üben", "Ohne Gegner, Material unbegrenzt."]]:
		var b := _kn(m[1] + "\n" + m[2], func() -> void: modus = m[0]; _liste()); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 16); b.custom_minimum_size.y = 64; mk[m[0]] = b; li.add_child(b)
	var ab := Control.new(); ab.size_flags_vertical = Control.SIZE_EXPAND_FILL; li.add_child(ab); start_b = _kn("SPIELEN", _start, Color(.72, .52, .16, .95)); start_b.custom_minimum_size.y = 62; start_b.add_theme_font_size_override("font_size", 25); li.add_child(start_b)
	for q: Array in [[Control.PRESET_LEFT_WIDE, 0, 470], [Control.PRESET_RIGHT_WIDE, -414, 0]]: var pa := ColorRect.new(); pa.color = Color(.05, .055, .05, .46); pa.mouse_filter = Control.MOUSE_FILTER_IGNORE; pa.set_anchors_and_offsets_preset(q[0]); pa.offset_left = q[1]; pa.offset_right = q[2]; lobby.add_child(pa); lobby.move_child(pa, 0)
	var re := VBoxContainer.new(); re.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); re.offset_left = -390; re.offset_right = -44; re.offset_top = 34; re.offset_bottom = -26; re.add_theme_constant_override("separation", 9); lobby.add_child(re); re.add_child(_lb("Dein Name", 15, gr)); var ne := LineEdit.new(); ne.text = G.name_ich; ne.max_length = 16; ne.custom_minimum_size.y = 46; _stil(ne, Color(.07, .08, .08, .75)); ne.text_changed.connect(func(s: String) -> void: G.name_ich = s if s != "" else "Spieler"; G.sichern()); re.add_child(ne)
	re.add_child(_lb("Mit Freunden spielen", 15, gr)); raum_l = _lb("", 34); re.add_child(raum_l); namen = _lb("", 16); re.add_child(namen); var h := HBoxContainer.new(); h.name = "wahl"; h.add_theme_constant_override("separation", 9); re.add_child(h); var ha := _kn("Raum öffnen", func() -> void: Netz.hosten(); _liste()); ha.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(ha)
	var h2 := HBoxContainer.new(); h2.name = "bei"; h2.add_theme_constant_override("separation", 9); re.add_child(h2); code_e = LineEdit.new(); code_e.placeholder_text = "Code"; code_e.max_length = 5; code_e.custom_minimum_size = Vector2(130, 50); code_e.add_theme_font_size_override("font_size", 20); _stil(code_e, Color(.07, .08, .08, .75)); code_e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h2.add_child(code_e); h2.add_child(_kn("Beitreten", func() -> void: if code_e.text.length() == 5: Netz.beitreten(code_e.text); _liste()))
	var vl := _kn("Raum verlassen", func() -> void: Netz.verlassen(); st.text = ""; _liste()); vl.name = "weg"; re.add_child(vl); st = _lb("", 15, gr); re.add_child(st); var a2 := Control.new(); a2.size_flags_vertical = Control.SIZE_EXPAND_FILL; re.add_child(a2)
	var hx := HBoxContainer.new(); hx.add_theme_constant_override("separation", 9); re.add_child(hx); var ea := _kn("", func() -> void: pass); var et := func() -> void: ea.text = "Schnell-Edit: " + ("An" if G.edit_auto else "Aus")
	et.call(); ea.pressed.connect(func() -> void: G.edit_auto = not G.edit_auto; G.sichern(); et.call(); st.text = "An: Editieren ist fertig, sobald du loslässt."); ea.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hx.add_child(ea); hx.add_child(_kn("Admin", func() -> void: adm.auf()))
	re.add_child(_lb("Blickempfindlichkeit", 15, gr)); var em := HSlider.new(); em.min_value = .3; em.max_value = 2.5; em.step = .05; em.value = G.empf; em.focus_mode = Control.FOCUS_ALL; em.custom_minimum_size.y = 30; em.value_changed.connect(func(v: float) -> void: G.empf = v; G.padx = v; G.sichern()); re.add_child(em); var qb: Button = _kn("", func() -> void: pass); var qt := func() -> void: qb.text = "Grafik: " + ["Niedrig", "Mittel", "Hoch"][G.qual] as String
	qt.call(); qb.pressed.connect(func() -> void: G.qual = (G.qual + 1) % 3; G.sichern(); qt.call(); st.text = "Gilt vollständig nach dem Neustart."; get_viewport().scaling_3d_scale = [.62, .8, 1.0][G.qual] if G.mobil else 1.0); re.add_child(qb); get_viewport().scaling_3d_scale = [.62, .8, 1.0][G.qual] if G.mobil else 1.0; _liste()
func _liste() -> void:
	if lobby == null: return
	for m: String in mk: _stil(mk[m], Color(.10, .11, .11, .72) if m != modus else Color(.26, .29, .22, .88), Color(1, 1, 1, .14 if m != modus else .8))
	var re := raum_l.get_parent(); raum_l.text = Netz.code if Netz.an else ""; raum_l.visible = Netz.an; (re.get_node("wahl") as Control).visible = not Netz.an; (re.get_node("bei") as Control).visible = not Netz.an; (re.get_node("weg") as Control).visible = Netz.an; var s := ""; for id: int in Netz.namen: s += ("Gastgeber: " if id == 1 else "Mitspieler: ") + str(Netz.namen[id]) + "\n"
	namen.text = s; namen.visible = Netz.an; start_b.text = "SPIELEN" if not Netz.an or Netz.host else "WARTET AUF GASTGEBER"; start_b.disabled = Netz.an and not Netz.host
func _start() -> void:
	if spiel or Netz.an and not Netz.host: return
	var m := modus; if m == "duell" and Netz.namen.size() > 2: st.text = "Das Duell ist für genau zwei Spieler."; return
	var s := randi() % 1000000
	if Netz.aktiv() and Netz.namen.size() > 1: Netz.start.rpc(m, s, Netz.namen)
	beginnen(m, s)
func beginnen(m: String, s: int) -> void:
	if spiel: spiel.queue_free(); spiel = null
	lobby.visible = false; puppe.visible = false; spiel = Spiel.new(welt, hud, kam, env, ton); add_child(spiel); Netz.spiel = spiel; spiel.beginnen(m, s)
	if not G.touch and not G.pad and not G.args.has("test"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if G.touch and OS.has_feature("web") and not G.args.has("test") and JavaScriptBridge.eval("!!document.fullscreenEnabled", true): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
var lp := false
func _lobby_pad() -> void: # Controller in der Lobby: Fokus sichtbar machen, A und Kreuz laufen über Godots Oberfläche
	if adm.visible: return
	var g := Hud.pad_lesen(); if g.is_empty(): return
	if g.aktiv and not G.pad: G.pad = true; G.touch = false; _fokusstil(); _liste()
	if G.pad and (get_viewport().gui_get_focus_owner() == null or not (get_viewport().gui_get_focus_owner() as Control).is_visible_in_tree()): start_b.grab_focus()
	if g.k[9] and not lp: _start()
	lp = g.k[9]
func _fokusstil() -> void:
	for c: Node in lobby.find_children("*", "Control", true, false):
		if c is Button or c is LineEdit: var s := StyleBoxFlat.new(); s.draw_center = false; s.border_color = Color(1, .78, .30); s.set_border_width_all(3); s.set_corner_radius_all(3); (c as Control).add_theme_stylebox_override("focus", s)
func _raus() -> void:
	Netz.spiel = null; Engine.time_scale = 1.0
	if Netz.an and Netz.host and Netz.sendbar(): Netz.alle(["abbruch"])
	if spiel: spiel.queue_free(); spiel = null
	hud.visible = false; hud.sp = null; lobby.visible = true; puppe.visible = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; env.fog_density = .0014; _liste()
func _process(dt: float) -> void:
	if not bereit: return
	if G.mobil: # Auflösung folgt der Bildrate
		mess += dt; bilder_n += 1
		if mess > 2.0:
			var fps := bilder_n / mess; mess = 0; bilder_n = 0; var o: float = [.62, .8, 1.0][G.qual]; var z := get_viewport().scaling_3d_scale
			if fps < 32: get_viewport().scaling_3d_scale = maxf(.45, z - .08)
			elif fps > 52 and z < o: get_viewport().scaling_3d_scale = minf(o, z + .04)
	if spiel: return
	_lobby_pad()
	lauf += dt; var m := puppe.position + Vector3(0, 1.12, 0); var w := .35 + sin(lauf * .12) * .10; kam.position = m + Vector3(sin(w) * 3.4, .25, cos(w) * 3.4); kam.look_at(m + Vector3(0, .02, 0)); kam.fov = 48; puppe.neig = 0; puppe.anlegen = .25; puppe.schritt(dt); welt.gras_um(kam.position)
