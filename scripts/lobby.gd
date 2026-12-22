class_name Lobby
extends Control
# Hauptmenü: oben Profil, Reiter und Royals; unten links Modus und Spielen; Spind und Shop mit Vorschau an der Figur; Fenster für Modus, Profil, Freunde, Optionen
const TINTE := Color(.055, .075, .095, .90); const FELD := Color(.10, .13, .16, .92); const GOLD := Color(.97, .73, .20); const BLAU := Color(.17, .44, .70); const HELL := Color(.95, .96, .97); const MATT := Color(.66, .71, .76)
const MODI := [["br", "Battle Royale", "100 Teilnehmer, einer gewinnt. Freunde spielen in deinem Team."], ["duell", "Duell", "1 gegen 1. Wer zuerst drei Runden holt, siegt."], ["bau", "Bauen und üben", "Ohne Gegner, Material unbegrenzt."]]
const ARTEN := [["skin", "Skins"], ["gleiter", "Gleiter"], ["hacke", "Hacken"], ["tanz", "Tänze"]]
var m: Node; var tf: Font = load("res://bilder/titel.ttf"); var reiter := "spiel"; var art := "skin"; var wahl := ""; var seite := Control.new(); var fenster: Control; var fensterart := ""; var start_b: Button; var kacheln := {}; var kn_tat: Button; var l_name: Label; var l_stufe: Label; var l_royal: Label; var l_info: Label; var rk := {}; var kopf: Button; var fr_b: Button; var gezeigt := 0.0; var pv: Array[bool] = []; var raum: Label
func _init(main: Node) -> void: m = main
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; var t := Theme.new(); t.default_font = load("res://bilder/text.ttf"); t.default_font_size = 17; theme = t; Profil.laden(); gezeigt = Profil.royals
	for q: Array in [[0.0, 1.0, 0.0, 0.0, 130.0], [0.0, 1.0, 1.0, -210.0, 0.0]]: # dunkler Verlauf oben und unten, damit alles lesbar bleibt
		var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([Color(.02, .03, .05, .78), Color(.02, .03, .05, 0)]) if q[2] == 0.0 else PackedColorArray([Color(.02, .03, .05, 0), Color(.02, .03, .05, .72)]); g.gradient = gr; g.fill_from = Vector2(0, 0); g.fill_to = Vector2(0, 1); g.width = 8; g.height = 64; var r := TextureRect.new(); r.texture = g; r.stretch_mode = TextureRect.STRETCH_SCALE; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.mouse_filter = MOUSE_FILTER_IGNORE; r.anchor_right = 1; r.anchor_top = q[2]; r.anchor_bottom = q[2]; r.offset_top = q[3]; r.offset_bottom = q[4]; r.offset_left = -200; r.offset_right = 200; add_child(r)
	seite.set_anchors_and_offsets_preset(PRESET_FULL_RECT); seite.mouse_filter = MOUSE_FILTER_IGNORE; add_child(seite)
	kopf = knopf("", func() -> void: _profil(), TINTE); kopf.position = Vector2(26, 16); kopf.size = Vector2(286, 70); add_child(kopf)
	var ta := HBoxContainer.new(); ta.anchor_left = .5; ta.anchor_right = .5; ta.offset_left = -300; ta.offset_right = 300; ta.offset_top = 20; ta.offset_bottom = 72; ta.alignment = BoxContainer.ALIGNMENT_CENTER; ta.add_theme_constant_override("separation", 8); add_child(ta)
	for q: Array in [["spiel", "SPIELEN"], ["spind", "SPIND"], ["shop", "SHOP"]]: var b := knopf(q[1], zeige.bind(q[0]), Color(0, 0, 0, 0), 23, true); b.custom_minimum_size = Vector2(150, 52); ta.add_child(b); rk[q[0]] = b
	var re := HBoxContainer.new(); re.anchor_left = 1; re.anchor_right = 1; re.offset_left = -520; re.offset_right = -26; re.offset_top = 18; re.offset_bottom = 66; re.alignment = BoxContainer.ALIGNMENT_END; re.add_theme_constant_override("separation", 8); add_child(re)
	fr_b = knopf("Freunde", func() -> void: _freunde(), TINTE, 16); re.add_child(fr_b); re.add_child(knopf("Optionen", func() -> void: _optionen(), TINTE, 16)); var ro := PanelContainer.new(); ro.add_theme_stylebox_override("panel", flaeche(TINTE, 6, Color(GOLD, .55), 12, 4)); re.add_child(ro); var rh := HBoxContainer.new(); rh.add_theme_constant_override("separation", 8); ro.add_child(rh); rh.add_child(bild(load("res://bilder/royal.png"), Vector2(36, 36))); l_royal = text(str(Profil.royals), 22, GOLD, true); l_royal.custom_minimum_size.x = 60; rh.add_child(l_royal)
	stand(); zeige("spiel")
# ---------- Bausteine
func flaeche(c: Color, radius := 6, rand := Color(0, 0, 0, 0), innen_x := 14, innen_y := 8) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(radius); s.border_color = rand; s.set_border_width_all(2 if rand.a > 0 else 0); s.content_margin_left = innen_x; s.content_margin_right = innen_x; s.content_margin_top = innen_y; s.content_margin_bottom = innen_y; s.anti_aliasing = true; return s
func farbe(b: Button, c: Color, rand := Color(0, 0, 0, 0), schraeg := 0.0) -> void:
	for z: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s := flaeche(c, 5, rand); s.skew = Vector2(schraeg, 0)
		if z == "hover": s.bg_color = c.lightened(.10) if c.a > .1 else Color(1, 1, 1, .08)
		elif z == "pressed": s.bg_color = c.darkened(.18) if c.a > .1 else Color(1, 1, 1, .14)
		elif z == "disabled": s.bg_color = Color(c.darkened(.45), c.a)
		elif z == "focus": s.draw_center = false; s.border_color = HELL if G.pad else Color(0, 0, 0, 0); s.set_border_width_all(3); s.set_expand_margin_all(3)
		b.add_theme_stylebox_override(z, s)
func knopf(t: String, f: Callable, c := FELD, g := 18, titel := false) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = FOCUS_ALL; b.custom_minimum_size.y = 48; b.add_theme_font_size_override("font_size", g); if titel: b.add_theme_font_override("font", tf)
	farbe(b, c); b.mouse_filter = MOUSE_FILTER_PASS; b.pressed.connect(func() -> void: m.ton.hier("nimm", -14); f.call()); return b
func text(t: String, g: int, c := HELL, titel := false) -> Label: var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", g); l.add_theme_color_override("font_color", c); l.mouse_filter = MOUSE_FILTER_IGNORE; return _tl(l) if titel else l
func _tl(l: Label) -> Label: l.add_theme_font_override("font", tf); return l
func bild(t: Texture2D, g: Vector2, deckend := false) -> TextureRect: var r := TextureRect.new(); r.texture = t; r.custom_minimum_size = g; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if deckend else TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.mouse_filter = MOUSE_FILTER_IGNORE; return r
func lege(n: Control, p: Vector2, g: Vector2, in_: Control) -> Control: n.position = p; n.size = g; in_.add_child(n); return n
static func pb_bild() -> Texture2D: var b := Katalog.bild("skin", Profil.pb); return b if b else load("res://icon.png")
func verlauf(st: int) -> GradientTexture2D: # Hintergrund einer Kachel nach Seltenheit
	var c: Color = Waffen.STUFE[st][1]; var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([c.lerp(Color(.10, .13, .16), .30), Color(.09, .12, .15).lerp(c, .18)]); g.gradient = gr; g.width = 32; g.height = 32; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .55); g.fill_to = Vector2(1.05, 1.1); return g
# ---------- Stand auffrischen
func stand() -> void:
	if kopf == null: return
	for c in kopf.get_children(): c.queue_free()
	var p := PanelContainer.new(); p.clip_contents = true; p.add_theme_stylebox_override("panel", flaeche(BLAU.darkened(.35), 5, Color(GOLD, .8), 2, 2)); p.mouse_filter = MOUSE_FILTER_IGNORE; lege(p, Vector2(6, 6), Vector2(58, 58), kopf); p.add_child(bild(pb_bild(), Vector2(54, 54), true)); var l := text(G.name_ich, 19); l.clip_text = true; lege(l, Vector2(76, 5), Vector2(200, 28), kopf); lege(text("Level %d" % Profil.stufe(), 14, GOLD), Vector2(76, 31), Vector2(90, 20), kopf); var bk := ColorRect.new(); bk.color = Color(0, 0, 0, .5); bk.mouse_filter = MOUSE_FILTER_IGNORE; lege(bk, Vector2(76, 55), Vector2(196, 6), kopf); var bv := ColorRect.new(); bv.color = Color(.36, .68, .95); bv.mouse_filter = MOUSE_FILTER_IGNORE; lege(bv, Vector2(76, 55), Vector2(196.0 * Profil.rest() / Profil.bedarf(Profil.stufe()), 6), kopf)
	for k: String in rk: (rk[k] as Button).add_theme_color_override("font_color", GOLD if k == reiter else HELL); farbe(rk[k], Color(1, .8, .3, .12) if k == reiter else Color(0, 0, 0, 0))
	fr_b.text = "Freunde" if not Netz.an else "Raum %s  •  %d" % [Netz.code, maxi(1, Netz.namen.size())]
	if start_b and is_instance_valid(start_b): start_b.text = "SPIELEN" if not Netz.an or Netz.host else "WARTET AUF GASTGEBER"; start_b.disabled = Netz.an and not Netz.host; start_b.add_theme_font_size_override("font_size", 34 if not start_b.disabled else 19)
	if raum and is_instance_valid(raum):
		var s := ""
		for id: int in Netz.namen: s += ("" if s == "" else "   •   ") + str(Netz.namen[id])
		raum.text = s if Netz.an else ""
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	gezeigt = lerpf(gezeigt, Profil.royals, minf(1, dt * 7)); if absf(gezeigt - Profil.royals) < 1: gezeigt = Profil.royals
	if l_royal: l_royal.text = str(roundi(gezeigt))
func zeige(r: String) -> void:
	reiter = r; for c in seite.get_children(): seite.remove_child(c); c.queue_free()
	kacheln = {}; kn_tat = null; start_b = null; raum = null; m.ton.tanz("")
	if r == "spiel": _spielseite()
	else: _katalogseite()
	m.puppe_zeigen(); stand()
# ---------- Spielen
func _spielseite() -> void:
	var v := VBoxContainer.new(); v.anchor_top = 1; v.anchor_bottom = 1; v.offset_left = 26; v.offset_right = 366; v.offset_top = -372; v.offset_bottom = -22; v.alignment = BoxContainer.ALIGNMENT_END; v.add_theme_constant_override("separation", 10); seite.add_child(v); var mb := knopf("MODUS WÄHLEN", func() -> void: _modi(), BLAU, 18, true); mb.custom_minimum_size.y = 46; v.add_child(mb); v.add_child(_moduskarte(m.modus, Vector2(340, 200), func() -> void: _modi()))
	start_b = knopf("SPIELEN", func() -> void: m._start(), GOLD, 34, true); start_b.custom_minimum_size.y = 78; for z: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: start_b.add_theme_color_override(z, Color(.14, .09, .02))
	v.add_child(start_b); raum = text("", 17, HELL); raum.anchor_left = .5; raum.anchor_right = .5; raum.anchor_top = 1; raum.anchor_bottom = 1; raum.offset_top = -48; raum.offset_bottom = -20; raum.grow_horizontal = GROW_DIRECTION_BOTH; seite.add_child(raum)
	if G.pad: start_b.grab_focus()
func _moduskarte(k: String, g: Vector2, f: Callable, gross := false) -> Button: # echtes Bild aus dem Spiel, Name darauf
	var q: Array = MODI.filter(func(x: Array) -> bool: return x[0] == k)[0]; var b := knopf("", f, TINTE); b.custom_minimum_size = g; b.clip_contents = true; farbe(b, TINTE, Color(GOLD, .9) if gross and k == m.modus else Color(1, 1, 1, .22)); var p := "res://bilder/m_%s.jpg" % k; var t := bild(load(p) if ResourceLoader.exists(p) else null, Vector2.ZERO, true); t.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 3); b.add_child(t); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([Color(.02, .03, .05, 0), Color(.02, .03, .05, .92)]); gr.offsets = PackedFloat32Array([.35, 1]); gt.gradient = gr; gt.fill_to = Vector2(0, 1); gt.width = 4; gt.height = 64; var d := bild(gt, Vector2.ZERO); d.stretch_mode = TextureRect.STRETCH_SCALE; d.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 3); b.add_child(d)
	var l := text(q[1], 26 if not gross else 27, HELL, true); l.anchor_top = 1; l.anchor_bottom = 1; l.anchor_right = 1; l.offset_left = 16; l.offset_right = -10; l.offset_top = -48 if not gross else -108; l.offset_bottom = -12 if not gross else -72; b.add_child(l)
	if gross: var e := text(q[2], 15, Color(.84, .88, .92)); e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; e.anchor_top = 1; e.anchor_bottom = 1; e.anchor_right = 1; e.offset_left = 16; e.offset_right = -14; e.offset_top = -66; e.offset_bottom = -10; b.add_child(e)
	return b
# ---------- Spind und Shop
func _katalogseite() -> void:
	var shop := reiter == "shop"; var p := PanelContainer.new(); p.anchor_left = 1; p.anchor_right = 1; p.anchor_bottom = 1; p.offset_left = -648; p.offset_right = -26; p.offset_top = 104; p.offset_bottom = -22; p.add_theme_stylebox_override("panel", flaeche(Color(TINTE, .82), 8, Color(0, 0, 0, 0), 14, 12)); seite.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h)
	for a: Array in ARTEN: var b := knopf(a[1], func() -> void: art = a[0]; zeige(reiter), BLAU if art == a[0] else FELD, 17); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.custom_minimum_size.y = 44; h.add_child(b); if art == a[0] and G.pad: b.grab_focus.call_deferred()
	var sc := ScrollContainer.new(); sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; sc.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(sc); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); g.size_flags_horizontal = SIZE_EXPAND_FILL; sc.add_child(g); var li := Katalog.liste(art).duplicate()
	if shop: li = li.filter(func(e: Array) -> bool: return e[2] > 0); li.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	else: li = li.filter(func(e: Array) -> bool: return Profil.hat(art, e[0]))
	for e: Array in li: g.add_child(_kachel(e))
	var u := VBoxContainer.new(); u.anchor_top = 1; u.anchor_bottom = 1; u.offset_left = 26; u.offset_right = 366; u.offset_top = -210; u.offset_bottom = -22; u.alignment = BoxContainer.ALIGNMENT_END; u.add_theme_constant_override("separation", 6); seite.add_child(u); l_stufe = text("", 16); u.add_child(l_stufe); l_name = text("", 32, HELL, true); u.add_child(l_name); l_info = text("", 15, MATT); l_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; u.add_child(l_info); kn_tat = knopf("", _tat, GOLD, 23, true); kn_tat.custom_minimum_size.y = 62; u.add_child(kn_tat)
	wahl = li[0][0] if shop else (Profil.tz[0] if art == "tanz" else Profil.an[art]); _waehle(wahl)
func _kachel(e: Array) -> Button:
	var b := knopf("", _tippe.bind(e[0]), FELD); b.custom_minimum_size = Vector2(140, 172); b.clip_contents = true; var h := bild(verlauf(e[3]), Vector2.ZERO); h.stretch_mode = TextureRect.STRETCH_SCALE; h.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 3); b.add_child(h); var t := bild(Katalog.bild(art, e[0]), Vector2.ZERO); t.set_anchors_and_offsets_preset(PRESET_FULL_RECT); t.offset_top = 6; t.offset_bottom = -46; t.offset_left = 6; t.offset_right = -6; b.add_child(t)
	var f := ColorRect.new(); f.color = Color(.04, .05, .07, .84); f.mouse_filter = MOUSE_FILTER_IGNORE; f.anchor_top = 1; f.anchor_bottom = 1; f.anchor_right = 1; f.offset_top = -46; f.offset_left = 3; f.offset_right = -3; f.offset_bottom = -3; b.add_child(f); var st := ColorRect.new(); st.color = Waffen.STUFE[e[3]][1]; st.mouse_filter = MOUSE_FILTER_IGNORE; lege(st, Vector2(0, 0), Vector2(400, 3), f); var n := text(e[1], 14); n.clip_text = true; n.anchor_right = 1; n.offset_left = 7; n.offset_top = 3; n.offset_right = -4; n.offset_bottom = 23; f.add_child(n); var z := text("", 14, GOLD); z.name = "z"; z.position = Vector2(7, 21); f.add_child(z); kacheln[e[0]] = [b, z, e]; return b
func _tippe(id: String) -> void:
	if id == wahl and reiter == "spind": _tat(); return
	_waehle(id)
func _waehle(id: String) -> void: wahl = id; _frisch(); m.puppe_zeigen(); if art == "tanz": m.ton.tanz(id)
func _angelegt(id: String) -> bool: return id in Profil.tz if art == "tanz" else Profil.an[art] == id
func _frisch() -> void:
	for id: String in kacheln:
		var q: Array = kacheln[id]; var hat := Profil.hat(art, id); (q[1] as Label).text = ("Angelegt" if _angelegt(id) else "Im Spind") if hat else str(q[2][2]) + " Royals"; (q[1] as Label).add_theme_color_override("font_color", Color(.55, .90, .60) if _angelegt(id) else (MATT if hat else GOLD)); farbe(q[0], FELD, HELL if id == wahl else (Color(.45, .85, .52, .8) if _angelegt(id) else Color(1, 1, 1, .10)))
	var e := Katalog.eintrag(art, wahl); if e.is_empty(): return
	l_stufe.text = Waffen.STUFE[e[3]][0]; l_stufe.add_theme_color_override("font_color", (Waffen.STUFE[e[3]][1] as Color).lightened(.25)); l_name.text = e[1]; var hat := Profil.hat(art, wahl)
	if not hat: var geht: bool = Profil.royals >= int(e[2]); kn_tat.text = "KAUFEN  %d" % e[2] if geht else "%d ROYALS FEHLEN" % (int(e[2]) - Profil.royals); kn_tat.disabled = not geht; l_info.text = "Royals gibt es für Abschüsse und Siege." if not geht else ""
	else: kn_tat.disabled = _angelegt(wahl) and (art != "tanz" or Profil.tz.size() < 2); kn_tat.text = ("ABLEGEN" if art == "tanz" and not kn_tat.disabled else "ANGELEGT") if _angelegt(wahl) else "ANLEGEN"; l_info.text = "%d von 6 Tänzen angelegt" % Profil.tz.size() if art == "tanz" else ""
	for z: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: kn_tat.add_theme_color_override(z, Color(.14, .09, .02))
	kn_tat.add_theme_color_override("font_disabled_color", Color(1, 1, 1, .55)); kn_tat.add_theme_font_size_override("font_size", 23 if kn_tat.text.length() < 16 else 18)
func _tat() -> void:
	if not Profil.hat(art, wahl):
		if not Profil.kaufen(art, wahl): return
		m.ton.hier("kauf", 2)
		if art != "tanz" or Profil.tz.size() < 6: Profil.anlegen(art, wahl)
	else: Profil.anlegen(art, wahl); m.ton.hier("laden", -6)
	_frisch(); stand(); m.puppe_zeigen(); Netz.kit_neu()
# ---------- Fenster
func auf(titel: String, g: Vector2, a: String) -> VBoxContainer:
	zu(); fensterart = a; fenster = ColorRect.new(); (fenster as ColorRect).color = Color(.02, .03, .05, .72); fenster.set_anchors_and_offsets_preset(PRESET_FULL_RECT); fenster.offset_left = -300; fenster.offset_right = 300; add_child(fenster); fenster.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed: zu())
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", flaeche(Color(.07, .095, .12, .98), 10, Color(1, 1, 1, .12), 24, 18)); p.set_anchors_and_offsets_preset(PRESET_CENTER); p.offset_left = -g.x * .5; p.offset_right = g.x * .5; p.offset_top = -g.y * .5; p.offset_bottom = g.y * .5; p.mouse_filter = MOUSE_FILTER_STOP; fenster.add_child(p); p.pivot_offset = g * .5; p.scale = Vector2(.94, .94); p.modulate.a = 0; var tw := p.create_tween().set_parallel(); tw.tween_property(p, "scale", Vector2.ONE, .18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(p, "modulate:a", 1.0, .12)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); p.add_child(v); var h := HBoxContainer.new(); v.add_child(h); var t := text(titel, 30, HELL, true); t.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(t); var x := knopf("Schließen", zu, FELD, 16); h.add_child(x); if G.pad: x.grab_focus.call_deferred()
	return v
func zu() -> void:
	if fenster: fenster.queue_free(); fenster = null; fensterart = ""; if G.pad and start_b and is_instance_valid(start_b): start_b.grab_focus()
func _modi() -> void:
	var v := auf("Modus wählen", Vector2(1040, 500), "modi"); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); h.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(h)
	for q: Array in MODI: var b := _moduskarte(q[0], Vector2(318, 380), func() -> void: m.modus = q[0]; zu(); zeige("spiel"), true); b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(b); if q[0] == m.modus and G.pad: b.grab_focus.call_deferred()
func _profil() -> void:
	var v := auf("Profil", Vector2(1080, 600), "profil"); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 26); h.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(h); var l := VBoxContainer.new(); l.custom_minimum_size.x = 500; l.add_theme_constant_override("separation", 10); h.add_child(l); var o := HBoxContainer.new(); o.add_theme_constant_override("separation", 16); l.add_child(o); var pp := PanelContainer.new(); pp.clip_contents = true; pp.add_theme_stylebox_override("panel", flaeche(BLAU.darkened(.35), 8, GOLD, 3, 3)); o.add_child(pp); var pi := bild(pb_bild(), Vector2(116, 116), true); pp.add_child(pi)
	var r := VBoxContainer.new(); r.size_flags_horizontal = SIZE_EXPAND_FILL; r.add_theme_constant_override("separation", 6); o.add_child(r); r.add_child(text("Name", 14, MATT)); var ne := eingabe(G.name_ich, 16); ne.text_changed.connect(func(s: String) -> void: G.name_ich = s.strip_edges() if s.strip_edges() != "" else "Spieler"; G.sichern(); stand()); r.add_child(ne); var lv := Profil.stufe(); r.add_child(text("Level %d     %d / %d Erfahrung" % [lv, Profil.rest(), Profil.bedarf(lv)], 15, GOLD)); var pb := ProgressBar.new(); pb.show_percentage = false; pb.custom_minimum_size.y = 8; pb.max_value = Profil.bedarf(lv); pb.value = Profil.rest(); pb.add_theme_stylebox_override("background", flaeche(Color(0, 0, 0, .5), 3, Color(0, 0, 0, 0), 0, 0)); pb.add_theme_stylebox_override("fill", flaeche(Color(.36, .68, .95), 3, Color(0, 0, 0, 0), 0, 0)); r.add_child(pb)
	l.add_child(text("Profilbild", 14, MATT)); var sc := ScrollContainer.new(); sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.size_flags_vertical = SIZE_EXPAND_FILL; l.add_child(sc); var g := GridContainer.new(); g.columns = 6; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); sc.add_child(g)
	for id: String in Profil.besitz.skin: var e := Katalog.eintrag("skin", id); var b := knopf("", func() -> void: Profil.pb = id; Profil.sichern(); pi.texture = pb_bild(); stand(), FELD); b.custom_minimum_size = Vector2(74, 74); b.clip_contents = true; farbe(b, FELD, Waffen.STUFE[e[3]][1]); var t := bild(Katalog.bild("skin", id), Vector2.ZERO, true); t.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 3); b.add_child(t); g.add_child(b)
	if Profil.besitz.skin.size() < 21: l.add_child(text("Jeder Skin aus dem Shop schaltet sein Bild frei.", 14, MATT))
	var s := Profil.st; var q := VBoxContainer.new(); q.size_flags_horizontal = SIZE_EXPAND_FILL; q.add_theme_constant_override("separation", 5); h.add_child(q); q.add_child(text("Statistik", 14, MATT)); var rn := maxi(1, s.runden); var ho := int(s.zeit / 3600); var mi := int(s.zeit / 60) % 60
	for z: Array in [["Battle Royale gespielt", s.runden], ["Siege", s.siege], ["Siegquote", "%d %%" % roundi(100.0 * s.siege / rn)], ["Top 10", s.top10], ["Beste Platzierung", s.beste if s.beste else "–"], ["Abschüsse", s.kills], ["Meiste Abschüsse in einer Runde", s.rekord], ["Duelle gewonnen", "%d von %d" % [s.duellsiege, s.duelle]], ["Spielzeit", "%d h %d min" % [ho, mi]], ["Royals verdient", s.verdient]]:
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", flaeche(FELD, 4, Color(0, 0, 0, 0), 14, 6)); q.add_child(p); var ph := HBoxContainer.new(); p.add_child(ph); var a := text(z[0], 16, Color(.80, .84, .88)); a.size_flags_horizontal = SIZE_EXPAND_FILL; ph.add_child(a); ph.add_child(text(str(z[1]), 19, HELL, true))
func eingabe(t: String, n: int) -> LineEdit: var e := LineEdit.new(); e.text = t; e.max_length = n; e.custom_minimum_size.y = 46; e.add_theme_font_size_override("font_size", 19); e.add_theme_stylebox_override("normal", flaeche(Color(.03, .045, .06, .95), 5, Color(1, 1, 1, .16))); e.add_theme_stylebox_override("focus", flaeche(Color(0, 0, 0, 0), 5, GOLD)); return e
func _freunde() -> void:
	var v := auf("Mit Freunden spielen", Vector2(620, 430), "freunde")
	if not Netz.an:
		v.add_child(text("Raum öffnen und den Code weitergeben, oder den Code eines Freundes eingeben.", 16, MATT)); (v.get_child(-1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; var b := knopf("RAUM ÖFFNEN", func() -> void: Netz.hosten(); m._liste(), GOLD, 22, true); b.custom_minimum_size.y = 62; for z: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(z, Color(.14, .09, .02))
		v.add_child(b); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h); var ce := eingabe("", 5); ce.placeholder_text = "Code"; ce.size_flags_horizontal = SIZE_EXPAND_FILL; ce.custom_minimum_size.y = 58; ce.add_theme_font_size_override("font_size", 26); h.add_child(ce); var bb := knopf("BEITRETEN", func() -> void: if ce.text.strip_edges().length() == 5: Netz.beitreten(ce.text.strip_edges()); m._liste(), BLAU, 20, true); bb.custom_minimum_size = Vector2(200, 58); h.add_child(bb)
	else:
		v.add_child(text("Code für deine Freunde", 16, MATT)); v.add_child(text(Netz.code, 58, GOLD, true)); var s := ""; for id: int in Netz.namen: s += ("Gastgeber:  " if id == 1 else "Mitspieler:  ") + str(Netz.namen[id]) + "\n"
		v.add_child(text(s, 18)); v.add_child(knopf("Raum verlassen", func() -> void: Netz.verlassen(); m.meldung(""); m._liste(), Color(.45, .16, .14)))
	v.add_child(text(m.letzte, 16, Color(.98, .82, .55))); (v.get_child(-1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
func _optionen() -> void:
	var v := auf("Optionen", Vector2(640, 460), "optionen"); var zeile := func(t: String, c: Control) -> void: var h := HBoxContainer.new(); v.add_child(h); var l := text(t, 18); l.custom_minimum_size.x = 250; h.add_child(l); c.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(c)
	var em := HSlider.new(); em.min_value = .3; em.max_value = 2.5; em.step = .05; em.value = G.empf; em.focus_mode = FOCUS_ALL; em.custom_minimum_size.y = 44; em.value_changed.connect(func(x: float) -> void: G.empf = x; G.padx = x; G.sichern()); zeile.call("Blickempfindlichkeit", em)
	var qn := ["Niedrig", "Mittel", "Hoch"]; var qb := knopf(qn[G.qual], func() -> void: pass); qb.pressed.connect(func() -> void: G.qual = (G.qual + 1) % 3; G.sichern(); qb.text = qn[G.qual] + "  (voll nach Neustart)"; m.schaerfe()); zeile.call("Grafik", qb)
	var ea := knopf("An" if G.edit_auto else "Aus", func() -> void: pass); ea.pressed.connect(func() -> void: G.edit_auto = not G.edit_auto; G.sichern(); ea.text = "An" if G.edit_auto else "Aus"); zeile.call("Schnell-Edit", ea); v.add_child(text("An: Editieren ist fertig, sobald du loslässt.", 14, MATT)); v.add_child(knopf("Admin", func() -> void: zu(); m.adm.auf(), FELD))
	if G.a_ok(): v.add_child(text("Admin ist freigeschaltet", 14, Color(.55, .90, .60)))
# ---------- Controller: LB/RB wechselt Reiter, B schließt
func pad(g: Dictionary, dt: float) -> void:
	var k: Array[bool] = g.k; if pv.size() != k.size(): pv = k
	var ed := func(i: int) -> bool: return k[i] and not pv[i]
	if ed.call(1):
		if fenster: zu()
		elif reiter != "spiel": zeige("spiel")
	if not fenster and (ed.call(4) or ed.call(5)): var l := ["spiel", "spind", "shop"]; pv = k; zeige(l[posmod(l.find(reiter) + (1 if ed.call(5) else -1), 3)])
	pv = k; Menue.takt(g, fenster if fenster else self as Control, dt, start_b if start_b and is_instance_valid(start_b) else rk[reiter])
