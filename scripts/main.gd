extends Node3D
# Ablauf: Ladebildschirm, Intro, Lobby, Spiel
var welt: Welt; var kam := Camera3D.new(); var env: Environment; var ton := Ton.new(); var hud := Hud.new(); var adm: Adm; var spiel: Spiel; var cl := CanvasLayer.new(); var lobby: Lobby; var puppe: Soldat; var bereit := false; var modus := "br"; var lauf := 0.0; var letzte := ""; var intro: Intro; var gross_f := 0.0
func _ready() -> void:
	Menue.einrichten(); if G.neu_preset and not G.args.has("qual"): G.preset(2); G.sichern()
	var li := Licht.aufbauen(self); env = li[0]; sonne = li[1]; kam.far = 1100; kam.near = .06; add_child(kam); kam.make_current(); add_child(ton); add_child(cl); hud.raus.connect(_raus)
	var la := Ladebild.new(); cl.add_child(la)
	get_viewport().disable_3d = true; var t0 := Time.get_ticks_msec(); welt = Welt.new(); add_child(welt); await welt.bauen(func(f: float, s: String) -> void: la.stand(f * .94, s); await get_tree().process_frame)
	Spiel.baumfeld(welt); print("Welt fertig nach ", Time.get_ticks_msec() - t0, " ms")
	for fk: String in Skins.ECHT: # die Soldaten, die im Spiel vorkommen, vorab laden; alles andere erst, wenn es im Spind gewählt wird
		if not Nachlader.da(fk): continue # Browser: kommt erst in der Lobby
		Skins.vorladen(fk); la.stand(.97, "Soldaten"); await get_tree().process_frame
	cl.add_child(hud); adm = Adm.new(self); cl.add_child(adm); hud.adm = adm; Profil.laden(); var k := Profil.kit(); puppe = Soldat.new(Color.WHITE, k[0], k[2], k[1]); add_child(puppe); puppe.position = Vector3(19.5, welt.hoch(19.5, 4) + .0, 3.4); puppe.rotation.y = PI + .5; puppe.nimm("gewehr"); schaerfe(); lobby = Lobby.new(self); cl.add_child(lobby); Netz.status.connect(func(s: String) -> void: meldung(s); print("Netz: ", s)); Netz.liste.connect(_liste); Netz.getrennt.connect(_getrennt); la.stand(1.0, "Fertig"); await get_tree().process_frame; await get_tree().process_frame; get_viewport().disable_3d = false; la.stand(1.0, "Aufwärmen"); await _vorwaermen(); bereit = true; la.weg()
	_android_hz(); cl.add_child(Messung.new()); leistung = Leistung.new(self); add_child(leistung); add_child(nach); nach.da_ist.connect(_nachgeladen); nach.ruhig = func() -> bool: return spiel == null
	nach.start(Profil.kit()) # eigene Zeile, sonst gehört der Aufruf zur Funktion davor
	if G.args.has("test"): Pruef.new(self, str(G.args["test"]))
	else: intro_an()
var leistung: Leistung; var nach := Nachlader.new(); var _spaeter: Array[String] = []; var _sp := 0.0
func _nachgeladen(id: String) -> void: # sofort zeigen, wenn es gerade gewählt ist; sonst später in Ruhe vorbereiten
	if lobby and lobby.wahl == id or id in Profil.kit():
		puppe_zeigen(); if lobby: lobby.nachgeladen(id)
	_spaeter.append(id)
func _vorbereiten(dt: float) -> void: # höchstens ein Skin alle 0,2 s und nur in der Lobby, damit im Spiel nichts ruckelt
	_sp -= dt; if _sp > 0 or _spaeter.is_empty() or spiel or intro: return
	_sp = .2; var id: String = _spaeter.pop_front(); if id[0] == "s": Skins.vorladen(id)
	else: Soldat.teil(id)
func _vorwaermen() -> void: # alles einmal hinter dem Ladebild zeichnen: Shader und Texturen sind dann fertig, im Spiel ruckelt nichts
	var o := Node3D.new(); add_child(o); kam.position = Vector3(19, welt.hoch(19, 8) + 1.6, 9); kam.look_at(Vector3(19, welt.hoch(19, 8) + 1.2, 0)); o.position = kam.position + Vector3(0, -1.2, -5); var t := Truhe.new(); o.add_child(t); var bt := Bauten.new(); bt.welt = welt; bt.fest = welt.fest; var x := -3.0
	for art: String in Bauten.ARTEN: for typ: String in ["w", "b", "r", "d"]: for st in 3: var mi := MeshInstance3D.new(); var nz: Array = bt.netz(typ, art, 0, false, st); mi.mesh = nz[0]; o.add_child(mi); mi.scale = Vector3.ONE * .12; mi.position = Vector3(x, 1.5, 0); x += .18
	for i in 5:
		var s := Soldat.new(Color.WHITE, Skins.ECHT[i]); o.add_child(s); s.position = Vector3(-3 + i * .32, 0, -1.5); s.nimm(["gewehr", "flinte", "smg", "praezision", "pistole"][i % 5]); s.schritt(.05)
	for i in 5: var ri := MeshInstance3D.new(); ri.mesh = Spiel._ring(i); ri.position = Vector3(-2 + i, .1, .5); o.add_child(ri)
	for a: String in ["Barrel_01", "cement_bag", "ammo_box", "palette", "metal_jerrycan_green"]: var mi := MeshInstance3D.new(); mi.mesh = Welt.requisit(a); o.add_child(mi)
	for n in 2: await get_tree().process_frame
	t.auf(); for n in 3: await get_tree().process_frame
	o.queue_free(); bt.free()
func intro_an() -> void: lobby.visible = false; puppe.visible = false; intro = Intro.new(self); add_child(intro); intro.fertig.connect(func() -> void: intro.queue_free(); intro = null; lobby.visible = true; puppe.visible = true; lobby.modulate.a = 0; lobby.create_tween().tween_property(lobby, "modulate:a", 1.0, .5))
var sonne: DirectionalLight3D; var opt: Optionen
func optionen() -> void: if opt == null: opt = Optionen.new(self); cl.add_child(opt)
var _hz := 0.0
func hz() -> float: # Bildwiederholrate des Displays
	if OS.has_feature("web"):
		var q: Variant = JavaScriptBridge.eval("window.__hz||0", true); var x := float(q) if q is float or q is int else 0.0; if x > 20: _hz = 120.0 if x > 100 else (90.0 if x > 76 else 60.0)
	elif _hz == 0: _hz = DisplayServer.screen_get_refresh_rate()
	return _hz if _hz > 20 else 60.0
func ziel_fps() -> float: return minf(G.E.fps, hz())
func _android_hz() -> void: # dem System sagen, dass die Spielfläche 120 Bilder zeigen will
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"): return
	var rt: Object = Engine.get_singleton("AndroidRuntime"); var akt: Object = rt.getActivity(); if akt == null: return
	var f := func() -> void:
		var offen: Array = [akt.getWindow().getDecorView()]
		while offen.size():
			var v: Object = offen.pop_back(); if v == null: continue
			if v.has_java_method("getHolder"):
				var sf: Object = v.getHolder().getSurface(); if sf and sf.has_java_method("setFrameRate"): sf.setFrameRate(float(maxf(60.0, G.E.fps)), 0)
			elif v.has_java_method("getChildCount"): for i in int(v.getChildCount()): offen.append(v.getChildAt(i))
	akt.runOnUiThread(rt.createRunnableFromGodotCallable(f))
func schnell() -> bool: return G.mobil and ziel_fps() > 75
func grenze() -> float: # am Handy nie mehr Bildpunkte als das Display hat; für 90/120 Bilder und bei Wärme weniger, das ist der größte Posten für Hitze
	if not G.mobil: return G.E.aufl
	return minf(1.0, [.74, .86, 1.0][G.qual] * G.E.aufl) * (.82 if schnell() else 1.0) * [1.0, .94, .88, .80, .70][leistung.warm if leistung else 0]
func aufl(x: float) -> void: # einzige Stelle, die 3D-Auflösung und Kantenglättung setzt
	# Android mit OpenGL (Vulkan ist nicht betroffen): MSAA zusammen mit Skalierung oder Glow legt in Godot 4.6 (GLES3, rt_msaa) je Bild einen Framebuffer an und gibt ihn nie frei.
	# Irgendwann schlägt das Anlegen fehl und das 3D-Bild steht verkleinert in der Ecke. Deshalb dort nur eins von beiden.
	var vp := get_viewport(); var puffer := x < .999 or env.glow_enabled; var kante := Viewport.MSAA_4X if G.qual == 2 and G.sparen == 0 and not G.mobil else (Viewport.MSAA_2X if G.sparen < 3 else Viewport.MSAA_DISABLED) # jede Sparstufe entlastet zuerst die Kantenglättung
	if puffer and (OS.has_feature("android") and RenderingServer.get_current_rendering_method() == "gl_compatibility" or G.args.has("wie_android")): kante = Viewport.MSAA_DISABLED
	if vp.msaa_3d != kante: vp.msaa_3d = kante
	vp.scaling_3d_scale = x; if Licht.modern(): vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if x < .995 and RenderingServer.get_current_rendering_method() == "forward_plus" else Viewport.SCALING_3D_MODE_BILINEAR
	if kante_nach == null: kante_nach = Kantenfilter.new(); add_child(kante_nach)
	kante_nach.an(kante == Viewport.MSAA_DISABLED and not Licht.modern()) # Ersatz, wo es kein MSAA geben darf
var kante_nach: Kantenfilter
func schaerfe() -> void: # Einstellungen anwenden
	if G.mobil: RenderingServer.viewport_set_anisotropic_filtering_level(get_viewport().get_viewport_rid(), [RenderingServer.VIEWPORT_ANISOTROPY_2X, RenderingServer.VIEWPORT_ANISOTROPY_4X, RenderingServer.VIEWPORT_ANISOTROPY_4X if schnell() else RenderingServer.VIEWPORT_ANISOTROPY_8X][G.qual])
	aufl(clampf(grenze(), .35, 1.0)); Engine.max_fps = leistung.deckel() if leistung else (int(G.E.fps) if G.E.fps < 119 else 0); get_viewport().mesh_lod_threshold = [3.0, 2.0, 1.0][G.qual] + G.sparen + (1.0 if G.mobil and G.qual == 2 else 0.0); sonne.shadow_enabled = G.E.schatten; if G.sparen > 2: sonne.shadow_enabled = false
	RenderingServer.directional_shadow_atlas_set_size(mini([1024, 2048, 4096][G.qual], 2048 if G.mobil else 4096), true); env.glow_enabled = G.qual == 2; aufl(get_viewport().scaling_3d_scale); Licht.hoch(env, sonne, get_viewport())
	if RenderingServer.get_current_rendering_method() == "mobile": env.ssao_enabled = false; env.ssil_enabled = false; env.ssr_enabled = false; if schnell() or G.sparen > 0: env.glow_enabled = false # gibt es dort nicht, sonst nur Warnungen
	aufl(get_viewport().scaling_3d_scale); sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if schnell() or G.qual == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sonne.directional_shadow_max_distance = ([28.0, 55.0, 140.0][G.qual] if not schnell() else minf(30.0, [28.0, 34.0, 60.0][G.qual])) * [1.0, .8, .65, .65][G.sparen]; AudioServer.set_bus_volume_db(0, linear_to_db(maxf(.0001, G.E.laut)))
func meldung(s: String) -> void: letzte = s; if lobby and lobby.fensterart == "freunde": lobby._freunde()
func _getrennt(s: String) -> void:
	if s != "": meldung(s)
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
func _liste() -> void:
	if lobby == null: return
	if lobby.fensterart == "freunde": lobby._freunde()
	lobby.stand()
func puppe_zeigen() -> void: # Figur zeigt, was im Spind oder Shop gewählt ist
	if puppe == null: return
	var k := Profil.kit(); var a := lobby.art if lobby and lobby.reiter != "spiel" else ""; var w := lobby.wahl if lobby else ""
	if a == "skin": k[0] = w
	elif a == "gleiter": k[1] = w
	elif a == "hacke": k[2] = w
	if puppe.skin_id != k[0] or puppe.ersatz != "": puppe.kleide(k[0])
	if a != "gleiter" and puppe.offen: puppe.schirm_auf(false)
	puppe.geraet(k[2], k[1]); puppe.nimm("hacke" if a == "hacke" else "gewehr"); puppe.tanze(w if a == "tanz" else ""); gross_f = 1.0 if a == "gleiter" else 0.0; puppe.am_boden = a != "gleiter"
	if a == "gleiter": puppe.schirm_auf(true)
func _start() -> void:
	if spiel or Netz.an and not Netz.host: return
	var m := modus; if m == "duell" and Netz.namen.size() > 2: meldung("Das Duell ist für genau zwei Spieler."); lobby._freunde(); return
	var s := randi() % 1000000
	if Netz.aktiv() and Netz.namen.size() > 1: Netz.kits[1] = Profil.kit(); Netz.start.rpc(m, s, Netz.namen, Netz.kits)
	beginnen(m, s)
func beginnen(m: String, s: int) -> void:
	kam.h_offset = 0; versatz = 0; weite = 0
	if spiel: spiel.queue_free(); spiel = null
	if intro: intro.queue_free(); intro = null
	lobby.zu(); ton.tanz(""); lobby.visible = false; puppe.visible = false; spiel = Spiel.new(welt, hud, kam, env, ton); add_child(spiel); Netz.spiel = spiel; spiel.beginnen(m, s)
	if not G.touch and not G.pad and not G.args.has("test"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if G.touch and OS.has_feature("web") and not G.args.has("test") and JavaScriptBridge.eval("!!document.fullscreenEnabled", true): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
var lp := false
func _lobby_pad(dt: float) -> void: # Controller in der Lobby: Fokus sichtbar machen, A und Kreuz laufen über Godots Oberfläche
	if adm.visible or opt: return
	var g := Hud.pad_lesen(); if g.is_empty(): return
	if g.aktiv and not G.pad: G.pad = true; G.touch = false; lobby.zeige(lobby.reiter)
	lobby.pad(g, dt)
	if spiel: return
	if g.k[9] and not lp: _start()
	lp = g.k[9]
func _raus() -> void:
	kam.h_offset = 0; Netz.spiel = null; Engine.time_scale = 1.0; ton.tanz(""); ton.motor(0); ton.wind(0)
	if Netz.an and Netz.host and Netz.sendbar(): Netz.alle(["abbruch"])
	if spiel: spiel.queue_free(); spiel = null
	hud.visible = false; hud.sp = null; lobby.visible = true; puppe.visible = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; env.fog_density = .0014; lobby.zeige("spiel")
func _process(dt: float) -> void:
	if not bereit: return
	if spiel: return
	_vorbereiten(dt)
	if not Bauten.fertig():
		if _bv == null: _bv = Bauten.new()
		_bv.vorbereiten(0, 1500)
	elif _bv: _bv.free(); _bv = null
	if intro: intro.takt(dt); return
	_lobby_pad(dt); if spiel: return
	lauf += dt; var g := gross_f; var seit := .0 if lobby.reiter == "spiel" else 1.0; versatz = lerpf(versatz, seit, minf(1, dt * 5)); weite = lerpf(weite, g, minf(1, dt * 5)); var m := puppe.position + Vector3(0, 1.12 + weite * 1.7, 0); var w := .35 + sin(lauf * .12) * .10 + weite * .5; var d := lerpf(3.4, 11.5, weite); kam.position = m + Vector3(sin(w) * d, .25 + weite * .3, cos(w) * d); kam.look_at(m + Vector3(0, .02, 0)); kam.fov = 48; kam.h_offset = versatz * lobby.frei_mitte() * d * tan(deg_to_rad(24.0)); puppe.neig = 0; puppe.anlegen = .25; puppe.position.y = welt.hoch(19.5, 4) + weite * 1.2; puppe.schritt(dt); welt.gras_um(kam.position)
var _bv: Bauten; var versatz := 0.0; var weite := 0.0
