class_name Adm
extends Control
# Admin-Menü wie bisher: Code 0001, nur ohne Mitspieler wirksam. Bedienbar mit Touch, Maus und Controller.
const TABS := [
	["Kampf", [["h", "Aimbot"], ["s", "aim", "Aimbot", "Zieht auf Gegner im Zielkreis"], ["r", "aimStr", "Stärke", 5, 100, 5, " %"], ["r", "aimFov", "Zielkreis", 2, 90, 1, "°"], ["o", "aimBone", "Ziel", ["Kopf", "Hals", "Körper"]], ["o", "aimKey", "Aktiv", ["Immer", "Beim Zielen", "Ziel + Feuer"]], ["s", "aimFovShow", "Zielkreis anzeigen", ""], ["s", "aimVis", "Nur sichtbare Gegner", ""],
		["h", "Durch Wände treffen"], ["s", "wallHit", "Durch Wände treffen", "Zusammen mit Aimbot oder Wallhack"], ["o", "wallAll", "Trifft", ["Im Zielkreis", "Nächsten Gegner"]], ["h", "Waffe"], ["s", "trig", "Trigger-Bot", "Schießt, sobald ein Gegner im Fadenkreuz ist"], ["r", "trigMs", "Verzögerung", 0, 400, 10, " ms"], ["s", "noRec", "Kein Rückstoß", ""], ["s", "noSpr", "Keine Streuung", ""], ["r", "rapid", "Feuerrate", 100, 400, 25, " %"], ["s", "infAmmo", "Unendlich Munition", ""], ["s", "instRel", "Sofort nachladen", ""]]],
	["Sicht", [["h", "Wallhack"], ["s", "esp", "Wallhack", "Gegner durch alle Wände sehen"], ["s", "chams", "Leuchtende Umrisse", ""], ["r", "espD", "Reichweite", 50, 1000, 50, " m"], ["h", "Anzeige"], ["s", "box", "Boxen", ""], ["s", "name", "Namen", ""], ["s", "dist", "Entfernung", ""], ["s", "hp", "Leben und Schild", ""], ["s", "wpn", "Waffe des Gegners", ""], ["s", "line", "Linien", ""], ["h", "Extras"], ["s", "loot", "Kisten und Beute anzeigen", ""], ["s", "radar", "Gegner auf der Karte", ""]]],
	["Bewegung", [["h", "Schutz"], ["s", "god", "Gottmodus", "Kein Schaden, auch nicht vom Sturm"], ["h", "Bewegung"], ["r", "speed", "Tempo", 100, 300, 10, " %"], ["r", "jump", "Sprunghöhe", 100, 600, 25, " %"], ["s", "fly", "Fliegen", "Springen = hoch, Ducken = runter"], ["s", "noclip", "Noclip", "Beim Fliegen durch Wände"], ["h", "Sofort"], ["b", "heilen", "Heilen"], ["b", "gegner", "Zu einem Gegner"], ["b", "mitte", "In die Kreismitte"], ["k", "", "Teleport: Karte antippen"]]],
	["Welt", [["h", "Bots"], ["s", "freeze", "Bots einfrieren", ""], ["o", "stufe", "Bot-Stärke", ["Leicht", "Mittel", "Schwer", "Profi", "Extrem"]], ["b", "bot1", "+1 Bot"], ["b", "bot5", "+5 Bots"], ["b", "botweg", "Bots entfernen"], ["h", "Sturm und Zeit"], ["s", "storm", "Sturm anhalten", ""], ["r", "time", "Zeit", 25, 200, 25, " %"], ["h", "Runde"], ["b", "sieg", "Sofort gewinnen"]]],
	["Bauen", [["h", "Bauen"], ["s", "unbreak", "Eigene Bauteile unzerstörbar", ""], ["s", "infMats", "Unendlich Material", ""], ["b", "bauweg", "Alle Bauten löschen"]]],
	["Menü", [["h", "Einstellungen"], ["b", "royals", "+5000 Royals"], ["b", "sperren", "Admin sperren"], ["b", "reset", "Alles zurücksetzen"]]]]
const SCHNELL := [["aim", "Aimbot"], ["esp", "Wallhack"], ["wallHit", "Durch Wände"], ["god", "Gottmodus"], ["fly", "Fliegen"], ["infAmmo", "Munition ∞"]]
var m: Node; var tab := 0; var code := ""; var inhalt: Control; var fehler := ""; var pv: Array[bool] = []
func _init(main: Node) -> void: m = main
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false; mouse_filter = MOUSE_FILTER_STOP; z_index = 20
func aktiv_zahl() -> int:
	var n := 0
	for k: String in ["aim", "trig", "noRec", "noSpr", "infAmmo", "instRel", "esp", "loot", "radar", "god", "fly", "freeze", "storm", "unbreak", "infMats"]: if G.adm[k]: n += 1
	return n
func auf() -> void: move_to_front(); visible = true; code = ""; fehler = ""; pv = []; bauen()
func zu() -> void: visible = false; G.sichern()
func _kn(t: String, f: Callable, c := Color(.12, .14, .14, .95), g := 17) -> Button: var b: Button = m._kn(t, f, c); b.add_theme_font_size_override("font_size", int(g * 1.35)); b.custom_minimum_size.y = 68; b.mouse_filter = MOUSE_FILTER_PASS; return b
func bauen() -> void:
	var fk := get_viewport().gui_get_focus_owner(); var alt := str(fk.get_meta("id", "")) if fk and is_ancestor_of(fk) else ""; var sy := 0
	if inhalt: var sc := inhalt.find_child("rolle", true, false) as ScrollContainer; sy = sc.scroll_vertical if sc else 0; remove_child(inhalt); inhalt.queue_free()
	inhalt = ColorRect.new(); (inhalt as ColorRect).color = Color(.045, .06, .065, .97); inhalt.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(inhalt); var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(PRESET_FULL_RECT); v.offset_left = 44; v.offset_right = -44; v.offset_top = 22; v.offset_bottom = -16; v.add_theme_constant_override("separation", 10); inhalt.add_child(v)
	var kz := HBoxContainer.new(); v.add_child(kz); var ti: Label = m._lb("Admin", 30); ti.size_flags_horizontal = SIZE_EXPAND_FILL; kz.add_child(ti); var z := _kn("Schließen", zu, Color(.62, .18, .15, .98), 20); z.custom_minimum_size = Vector2(230, 72); z.set_meta("id", "zu"); kz.add_child(z)
	if not G.adm.unl: _code(v)
	elif Netz.aktiv(): v.add_child(m._lb("Mit Mitspielern gesperrt. Das Admin-Menü wirkt im Battle Royale gegen Bots, im Duell gegen den Bot und in der Übung.", 20))
	else: _menue(v, sy)
	await get_tree().process_frame
	if not visible or inhalt == null: return
	var ziel: Control = null
	for c: Control in inhalt.find_children("*", "Control", true, false): if c.has_meta("id") and str(c.get_meta("id")) == alt: ziel = c
	if G.pad: (ziel if ziel else (_erster() if _erster() else z)).grab_focus()
	if sy: var s2 := inhalt.find_child("rolle", true, false) as ScrollContainer; if s2: s2.scroll_vertical = sy
func _code(v: VBoxContainer) -> void:
	var a: Label = m._lb(fehler if fehler != "" else "Code eingeben, um das Admin-Menü freizuschalten", 24, Color(1, .5, .42) if fehler != "" else Color(.72, .76, .74)); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(a); var p: Label = m._lb("*  ".repeat(code.length()) + "_  ".repeat(4 - code.length()), 40); p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(p)
	var ce := CenterContainer.new(); ce.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(ce); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); ce.add_child(g)
	for t: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Zurück", "0", ""]:
		if t == "": g.add_child(Control.new()); continue
		var b := _kn(t, _ziffer.bind(t), Color(.14, .17, .17, .95), 24 if t.length() == 1 else 15); b.custom_minimum_size = Vector2(150, 92); b.set_meta("id", "z" + t); g.add_child(b)
func _erster() -> Control:
	for c: Node in inhalt.find_children("*", "Button", true, false): if str(c.get_meta("id", "")) in ["z1", "t%d" % tab]: return c
	return null
func _ziffer(t: String) -> void:
	fehler = ""
	if t == "Zurück": code = code.left(-1) if code.length() else ""
	elif code.length() < 4: code += t
	if code.length() == 4:
		if code == "0001": G.adm.unl = true; G.sichern()
		else: fehler = "Falscher Code"
		code = ""
	bauen()
func _menue(v: VBoxContainer, _sy: int) -> void:
	var q := HBoxContainer.new(); q.add_theme_constant_override("separation", 8); v.add_child(q)
	for s: Array in SCHNELL: var b := _kn(s[1], _um.bind(s[0]), Color(.12, .42, .30, .95) if G.adm[s[0]] else Color(.12, .14, .14, .95), 15); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.set_meta("id", "q" + s[0]); q.add_child(b)
	var h := HBoxContainer.new(); h.size_flags_vertical = SIZE_EXPAND_FILL; h.add_theme_constant_override("separation", 14); v.add_child(h); var n := VBoxContainer.new(); n.custom_minimum_size.x = 210; n.add_theme_constant_override("separation", 6); h.add_child(n)
	for i in TABS.size(): var b := _kn(TABS[i][0], _reiter.bind(i), Color(.24, .30, .28, .95) if i == tab else Color(.09, .11, .11, .8)); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.set_meta("id", "t%d" % i); n.add_child(b)
	var sc := ScrollContainer.new(); sc.scroll_deadzone = 26; sc.name = "rolle"; sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.size_flags_horizontal = SIZE_EXPAND_FILL; sc.size_flags_vertical = SIZE_EXPAND_FILL; h.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = SIZE_EXPAND_FILL; l.add_theme_constant_override("separation", 7); sc.add_child(l)
	for e: Array in TABS[tab][1]:
		match e[0]:
			"h": l.add_child(m._lb(e[1], 18, Color(.40, .86, .62)))
			"s":
				var b := _kn(e[2] + ("" if e[3] == "" else "\n" + e[3]), _um.bind(e[1]), Color(.12, .36, .27, .95) if G.adm[e[1]] else Color(.11, .13, .13, .95), 16); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.set_meta("id", e[1]); l.add_child(b); var an: Label = m._lb("AN" if G.adm[e[1]] else "AUS", 21, Color(.6, 1, .78) if G.adm[e[1]] else Color(.6, .64, .62)); an.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT); an.offset_left = -66; an.offset_top = -11; an.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(an)
			"r":
				var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 10); l.add_child(z); var a: Label = m._lb(e[2], 21); a.custom_minimum_size.x = 230; z.add_child(a); var w: Label = m._lb("%d%s" % [int(G.adm[e[1]]), e[6]], 22, Color(.40, .86, .62)); w.custom_minimum_size.x = 130; w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				var st := func(d: int) -> void: G.adm[e[1]] = clampf(G.adm[e[1]] + d * e[5] * (4 if (e[4] - e[3]) / e[5] > 40 else 1), e[3], e[4]); w.text = "%d%s" % [int(G.adm[e[1]]), e[6]]
				var mi := _kn("−", st.bind(-1), Color(.14, .17, .17, .95), 24); mi.custom_minimum_size.x = 110; mi.set_meta("id", e[1] + "-"); var pl := _kn("+", st.bind(1), Color(.14, .17, .17, .95), 24); pl.custom_minimum_size.x = 110; pl.set_meta("id", e[1] + "+"); z.add_child(mi); z.add_child(w); z.add_child(pl)
			"o":
				l.add_child(m._lb(e[2], 20, Color(.72, .76, .74))); var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 6); l.add_child(z)
				for i in e[3].size(): var b := _kn(e[3][i], _opt.bind(e[1], i), Color(.12, .36, .27, .95) if int(G.adm[e[1]]) == i else Color(.11, .13, .13, .95), 15); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.set_meta("id", "%s%d" % [e[1], i]); z.add_child(b)
			"b": var b := _kn(e[2], _tat.bind(e[1]), Color(.30, .25, .12, .95), 16); b.set_meta("id", e[1]); l.add_child(b)
			"k":
				l.add_child(m._lb(e[2], 20, Color(.72, .76, .74))); var t := TextureRect.new(); t.texture = m.hud.karte.texture; t.custom_minimum_size = Vector2(300, 300); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.size_flags_horizontal = SIZE_SHRINK_BEGIN; l.add_child(t)
				t.gui_input.connect(func(ev: InputEvent) -> void:
					if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and m.spiel: m.spiel.adm_ort(clampf((ev.position.x / 300.0 - .5) * Welt.KM * 2, -Welt.RAND, Welt.RAND), clampf((ev.position.y / 300.0 - .5) * Welt.KM * 2, -Welt.RAND, Welt.RAND)); zu())
func _reiter(i: int) -> void: tab = i; bauen()
func _opt(k: String, i: int) -> void: G.adm[k] = float(i); bauen()
func _um(k: String) -> void: G.adm[k] = not G.adm[k]; bauen()
func _tat(k: String) -> void:
	var s: Spiel = m.spiel
	if k == "sperren": G.adm.unl = false; G.sichern(); bauen(); return
	if k == "reset":
		for q: String in G.ADEF: if q != "unl": G.adm[q] = G.ADEF[q]
		G.sichern(); bauen(); return
	if k == "royals": Profil.laden(); Profil.royals += 5000; Profil.sichern(); m.ton.hier("kauf"); if m.lobby: m.lobby.stand()
	if k == "royals": return
	if s == null: fehler = ""; m.meldung("Erst eine Runde starten."); zu(); return
	match k:
		"heilen": s.ich.hp = 100; s.ich.sch = 100
		"gegner": s.adm_zu_gegner(); zu()
		"mitte": s.adm_ort(s.zone.x, s.zone.y); zu()
		"bot1": s.adm_bots(1)
		"bot5": s.adm_bots(5)
		"botweg": s.adm_bots_weg()
		"sieg": zu(); s.adm_sieg()
		"bauweg": for q: String in s.bau.teile.keys(): s.bau.entfernen(q)
func _process(dt: float) -> void: # Controller: LB/RB Reiter, B schließen. Kreuz und A laufen über den Fokus.
	if not visible: return
	var g := Hud.pad_lesen(); if g.is_empty(): return
	var k: Array[bool] = g.k; if pv.is_empty(): pv = k; return
	if g.aktiv and not G.pad: G.pad = true; G.touch = false; bauen()
	var ed := func(i: int) -> bool: return k[i] and not pv[i]
	if ed.call(1) or ed.call(9): pv = k; zu(); return
	if G.adm.unl and (ed.call(4) or ed.call(5)): tab = posmod(tab + (1 if ed.call(5) else -1), TABS.size()); bauen()
	pv = k; Menue.takt(g, inhalt, dt, _erster())
func _unhandled_key_input(e: InputEvent) -> void:
	if not visible or not e is InputEventKey or not e.pressed: return
	if e.keycode == KEY_ESCAPE or e.physical_keycode == KEY_K: zu(); get_viewport().set_input_as_handled(); return
	if not G.adm.unl and e.unicode >= 48 and e.unicode <= 57: _ziffer(char(e.unicode))
	elif not G.adm.unl and e.keycode == KEY_BACKSPACE: _ziffer("Zurück")
