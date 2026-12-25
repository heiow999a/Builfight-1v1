class_name Hud
extends Control
# Anzeige und Touch-Steuerung. Alles in einer Zeichenfläche mit festen Plätzen, nichts überlappt.
var sp: Spiel; var karte: TextureRect; var f: Font; var tf: Font; var tips: Array = []; var hin := ""; var hin_t := 0.0; var plus_: Array = []; var tz := 0.0; var tz_kopf := false; var schadenszahl := 0.0; var rot := 0.0; var rot_w := 0.0; var knoepfe := {}; var gedr := {}; var stick := -1; var stick_0 := Vector2.ZERO; var stick_p := Vector2.ZERO; var schau := {}; var ende_ := {}; var pausiert := false; var ks: ShaderMaterial; var S := 1.0; var ln := 0.0; var naechst: Array = []; var gas := 0.0; var blick_ruhe := 0.0; var bx := 0.0; var bau_zeit := 0.0
signal raus
var adm: Adm; var gk: Grosskarte
static var ps := false # PlayStation-Controller: andere Tastennamen
static func tn(t: String) -> String: return {"A": "Kreuz", "B": "Kreis", "X": "Quadrat", "Y": "Dreieck", "LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2"}.get(t, t) if ps else t
const HELL := Color(.94, .95, .93); const MATT := Color(.94, .95, .93, .62); const BLAU := Color(.36, .68, .90); const GLAS := Color(.05, .06, .06, .40)
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; f = load("res://bilder/text.ttf"); tf = load("res://bilder/titel.ttf"); karte = TextureRect.new(); karte.mouse_filter = MOUSE_FILTER_IGNORE; karte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; add_child(karte); karte.show_behind_parent = true; visible = false; gk = Grosskarte.new(self); add_child(gk)
func start(s: Spiel) -> void:
	sp = s; gk.visible = false; ende_ = {}; tanzwahl = false; sack = false; laute = {}; zuschau_ = false; tips = []; visible = true; pausiert = false; gedr = {}; stick_an = false; edit_an = false; schau = {}; pb = []; rand_t = 0
	if ks == null:
		var sh := Shader.new(); sh.code = "shader_type canvas_item;\nuniform vec2 mitte; uniform float dreh; uniform float weite; uniform vec3 zone; uniform vec3 ziel;\nvoid fragment(){ vec2 p=(UV-.5)*2.; float r=length(p); float s=sin(dreh),c=cos(dreh); vec2 w=mitte+vec2(c*p.x+s*p.y,-s*p.x+c*p.y)*weite; vec3 k=texture(TEXTURE,w/1300.+.5).rgb; if(max(abs(w.x),abs(w.y))>648.) k=vec3(.07,.08,.07); float a=length(p); float kegel=smoothstep(.55,.0,abs(p.x)/max(.02,-p.y))*step(p.y,0.)*smoothstep(.9,.0,r)*.22; k+=kegel; float dz=distance(w,zone.xy)-zone.z; k=mix(k,vec3(.30,.42,.58),step(0.,dz)*.45); float l=weite*.022; k=mix(k,vec3(.55,.75,.95),1.-smoothstep(l*.6,l,abs(dz))); float dw=abs(distance(w,ziel.xy)-ziel.z); k=mix(k,vec3(1.),1.-smoothstep(l*.4,l*.8,dw)); float rand=smoothstep(.965,.98,r); k=mix(k,vec3(.80,.82,.80),rand*.8); COLOR=vec4(k,(1.-smoothstep(.985,1.,r))*mix(.82,.9,rand)); }"
		ks = ShaderMaterial.new(); ks.shader = sh; karte.material = ks; karte.texture = kartenbild(sp.welt)
static func kartenbild(w: Welt) -> ImageTexture: # Straßen, Häuser, Wald und Höhen als Karte
	var im := Image.create(768, 768, false, Image.FORMAT_RGB8); var k := Welt.KM * 2 / 768.0 # ein Bildpunkt sind knapp zwei Meter
	for y in 768:
		for x in 768:
			var wx := (x + .5) * k - Welt.KM; var wz := (y + .5) * k - Welt.KM; var c := w.karte.get_pixel(int(wx) + Welt.HK, int(wz) + Welt.HK); var h := w.hoch(wx, wz); var h2 := w.hoch(wx + 4, wz + 4); var g := clampf(.5 + (h - h2) * .16, .25, .85); var b := Color(.23, .27, .18) * (.55 + g * .8); b = b.lerp(Color(.50, .46, .36), clampf(c.g, 0, 1) * .75); b = b.lerp(Color(.66, .66, .62), clampf(c.r * 1.3 - .2, 0, 1)); if absf(fposmod(h, 6.0) - 3.0) < .3: b = b.darkened(.18)
			if h < Welt.WASSER + .25 and Welt.fluss(wx, wz) < 9.5: b = Color(.20, .38, .48)
			im.set_pixel(x, y, b)
	for ck: Vector2i in w.baum_ort: for p: Vector3 in w.baum_ort[ck]: im.fill_rect(Rect2i(int((p.x + Welt.KM) / k), int((p.z + Welt.KM) / k), 1, 2), Color(.13, .18, .10))
	for p: Vector2 in w.bruecken: im.fill_rect(Rect2i(int((p.x + Welt.KM) / k) - 2, int((p.y + Welt.KM) / k) - 2, 5, 5), Color(.72, .70, .64))
	for h in w.haeuser: var r := Rect2i(int((h.ort.x + Welt.KM) / k), int((h.ort.z + Welt.KM) / k), maxi(3, int(h.nx * G.T / k)), maxi(3, int(h.nz * G.T / k))); im.fill_rect(r.grow(1), Color(.12, .12, .11)); im.fill_rect(r, Color(.80, .76, .68) if h.typ != "halle" else Color(.70, .62, .56))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func hinweis(t: String, d := 2.0) -> void: hin = t; hin_t = d
func meldung(t: String) -> void:
	tips.push_front([t, 5.0]); if tips.size() > 3: tips.pop_back()
func plus(t: String) -> void: plus_ = [t, 1.2]
func trefferzeichen(k: bool, s: float) -> void: tz = .22; tz_kopf = k; schadenszahl = s
func getroffen(von: Vector3) -> void: rot = 1.0; var d := von - sp.ich.global_position; rot_w = atan2(d.x, -d.z) + sp.ich.gier
func ende(s: bool, pl: int, a: int, lohn: Dictionary) -> void: ende_ = {sieg = s, platz = pl, ab = a, lohn = lohn, t = 0.0, tot = false}; tanzwahl = false; zuschau_ = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; gk.zu()
func raus_platz(pl: int, lohn: Dictionary) -> void: ende_ = {sieg = false, platz = pl, ab = sp.ich.abschuesse, lohn = lohn, t = 0.0, tot = true}; tanzwahl = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; gk.zu()
var tanzwahl := false; var tanz_i := -1; var zuschau_ := false; var halt_s := {}
# ---------- Eingabe
# Safari vergibt Finger-Nummern, die auch negativ sein können: deshalb eigene Merker statt Vergleich mit 0
var lauf_fest := false # läuft ohne Finger weiter
var stick_an := false; var edit_finger := 0; var edit_an := false; var schau_faktor := 1.0
const GLEICH := {mat = "laden", reset = "laden", drehen = "bau"} # teilen sich einen Platz
static func plaetze(g: Vector2, S_: float) -> Dictionary: # verschiebbare Touch-Knöpfe: Name -> [Ort, Radius]
	var r := g.x; var u := g.y; var d := {feuer = [Vector2(r - 172 * S_, u - 214 * S_), 56 * S_], feuer2 = [Vector2(64 * S_, u - 330 * S_), 40 * S_], sprung = [Vector2(r - 56 * S_, u - 226 * S_), 40 * S_], ducken = [Vector2(r - 56 * S_, u - 134 * S_), 36 * S_], ziel = [Vector2(r - 62 * S_, u - 326 * S_), 40 * S_], edit = [Vector2(r - 282 * S_, u - 290 * S_), 42 * S_], bau = [Vector2(r - 172 * S_, u - 340 * S_), 42 * S_], laden = [Vector2(r - 282 * S_, u - 192 * S_), 36 * S_], tanz = [Vector2(238 * S_, u - 318 * S_), 30 * S_], renn = [Vector2(150 * S_, u - 320 * S_), 30 * S_], stick = [Vector2(150 * S_, u - 200 * S_), 74 * S_]}
	if G.E.rutsch_k: d.rutsch = [Vector2(r - 135 * S_, u - 127 * S_), 31 * S_]
	for n: String in d: if G.E.pos.has(n): var q: Vector2 = G.E.pos[n]; d[n][0] = Vector2(q.x * r, q.y * u)
	return d
static func groesse(g: Vector2) -> float: # Maßstab der Anzeige: nach Auflösung, eigener Einstellung und echter Gerätegröße
	return clampf(minf(g.y / 720.0, g.x / 1280.0), .5, 2.2) * G.E.hud_g * (1.08 if G.touch else 1.0) * geraet()
static var _ger := -1.0; static var hoehe_mm := 0.0
static func geraet() -> float: # auf Tablets sind Daumen nicht größer: Knöpfe höchstens so groß wie auf einem 7-Zoll-Handy
	if _ger > 0: return _ger
	_ger = 1.0; if not G.mobil: return _ger
	var dpi := float(DisplayServer.screen_get_dpi()); var px := float(DisplayServer.window_get_size().y); if G.args.has("mm"): hoehe_mm = float(G.args["mm"])
	elif dpi > 40 and px > 100: hoehe_mm = px / dpi * 25.4 * (.62 if OS.has_feature("web") else 1.0) # der Browser rechnet mit 96 Punkten je Zoll, Handys haben je CSS-Punkt rund 155
	if hoehe_mm > 30: _ger = clampf(84.0 / hoehe_mm, .62, 1.0)
	return _ger
var pl := {}
func _layout() -> void:
	var g := size; S = groesse(g)
	pl = plaetze(g, S); var r := g.x; var u := g.y; var k := {}; var a := sp.ich; var luft := a.modus != "boden"; var P := func(x: float, y: float, rad: float) -> Array: return [Vector2(x, y), rad]
	k["pause"] = P.call(r - 44 * S, 42 * S, 24 * S); k["karte"] = P.call(112 * S, 110 * S, 92 * S)
	if not ende_.is_empty():
		knoepfe = {}; if ende_.t > (2.2 if ende_.sieg else .7): knoepfe["ende"] = P.call(r * .5 + (170 * S if ende_.tot else (minf(330 * S, r * .5 - 296 * S) if ende_.sieg else 0.0)), u * .86, 34 * S); if ende_.tot: knoepfe["zusehen"] = P.call(r * .5 - 170 * S, u * .86, 34 * S)
		return
	if zuschau_ and not pausiert: knoepfe = {"ende": P.call(r * .5, u - 46 * S, 30 * S), "karte": k["karte"]}; return
	if sack and not pausiert: knoepfe = _sackplaetze(); return
	if tanzwahl:
		knoepfe = {}; for i in Profil.tz.size(): var w := -PI / 2 + TAU * i / Profil.tz.size(); knoepfe["t%d" % i] = P.call(r * .5 + cos(w) * 150 * S, u * .5 + sin(w) * 150 * S, 56 * S)
		knoepfe["tzu"] = P.call(r * .5, u * .5, 40 * S); return
	if sp.auftakt and sp.auftakt.phase == "einstieg" and not pausiert: knoepfe = {}; return
	if pausiert: knoepfe = {"weiter": P.call(r * .5 - 216 * S, u * .55, 60 * S), "opt": P.call(r * .5 - 72 * S, u * .55, 60 * S), "admin": P.call(r * .5 + 72 * S, u * .55, 60 * S), "raus": P.call(r * .5 + 216 * S, u * .55, 60 * S)}; return
	if G.a_ok(): k["admin"] = P.call(r - 104 * S, 42 * S, 24 * S)
	var ed := sp.edit.size() > 0
	if G.touch:
		k["feuer"] = pl.feuer; k["feuer2"] = pl.feuer2; k["sprung"] = pl.sprung; k["ducken"] = pl.ducken; k["ziel"] = pl.ziel; k["edit"] = pl.edit
		if a.fz:
			k = {"pause": k["pause"], "karte": k["karte"], "nimm": P.call(r - 66 * S, u - 330 * S, 40 * S)}
			if a.fz_i == 0: k["sprung"] = P.call(r - 130 * S, u - 214 * S, 58 * S); if a.fz.art == "kopter": k["ducken"] = P.call(r - 130 * S, u - 84 * S, 50 * S)
		elif luft: k = {"pause": k["pause"], "karte": k["karte"], "sprung": P.call(r - 130 * S, u - 200 * S, 66 * S)}
		elif ed:
			k.erase("ziel"); k["reset"] = pl.laden
			if sp.bau.teile.has(sp.edit.k) and sp.bau.teile[sp.edit.k].typ == "r": k["drehen"] = pl.bau
		else:
			k["bau"] = pl.bau
			if not sp.baut: k["tanz"] = pl.tanz
			k["renn"] = pl.renn; if pl.has("rutsch"): k["rutsch"] = pl.rutsch
			if sp.baut: k["mat"] = pl.laden
			else: k["laden"] = pl.laden
	if not luft:
		if G.touch: k["sack"] = P.call(r - (164 if G.a_ok() else 104) * S, 42 * S, 24 * S)
		bx = minf(r * .5, r - 690 * S)
		if sp.baut: for i in 4: k["b%d" % i] = P.call(bx + (i - 1.5) * 84 * S, u - 58 * S, 38 * S)
		if naechst.size() and naechst[0] == "t" and not ed and sp.taschen.has(naechst[1]):
			for i in mini(6, sp.taschen[naechst[1]].li.size()): k["l%d" % i] = [_tlage(i), 28 * S]
		elif not naechst.is_empty() and not ed: k["nimm"] = P.call(r * .5 + 200 * S, u * .56, 34 * S)
		for i in 6: k["s%d" % i] = P.call(r - (472 if i == 0 else 484 - i * 84) * S, u - 50 * S, 40 * S)
	knoepfe = k
func _knopf(p: Vector2) -> String:
	var b := ""; var bd := 1e9
	for n: String in knoepfe:
		var k: Array = knoepfe[n]; var d := p.distance_to(k[0]); var ok := d < float(k[1]) * 1.18
		if n.length() == 2 and n[0] == "l": ok = absf(p.x - k[0].x) < 132 * S and absf(p.y - k[0].y) < 30 * S
		elif sack and n[0] in ["c", "n", "s"]: ok = absf(p.x - k[0].x) < (118 * S if n[0] == "n" else (90 * S if n[0] == "s" else (56 * S if int(n.substr(1)) < 5 else 41 * S))) and absf(p.y - k[0].y) < (28 * S if n[0] == "n" else (32 * S if n[0] == "s" else 46 * S))
		elif n.length() == 2 and n[0] == "s": ok = absf(p.x - k[0].x) < 42 * S and absf(p.y - k[0].y) < 42 * S
		elif n in ["ende", "zusehen", "weiter", "raus", "admin_"]: ok = absf(p.x - k[0].x) < 160 * S and absf(p.y - k[0].y) < 36 * S if not pausiert else d < float(k[1]) * 1.18
		if ok and d < bd: bd = d; b = n
	return b
func _bereit() -> bool: return visible and sp != null and is_instance_valid(sp) and sp.ich != null and (adm == null or not adm.visible and adm.m.opt == null) and not gk.visible
func _notification(w: int) -> void: # Fenster oder Tab gewechselt: die Loslass-Ereignisse kommen nie an
	if w in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]: loslassen()
func loslassen() -> void: # alles Gedrückte beenden, sonst läuft oder schießt die Figur von allein weiter
	stick_an = false; lauf_fest = false; edit_an = false; schau = {}; gedr = {}; halt_s = {}; zieh = -1; zieh_an = false
	if sp == null or not is_instance_valid(sp) or sp.ich == null: return
	sp.tasten = {}; sp.feuer = false; sp.bau_halt.clear(); sp.ich.hoch_ = false; sp.ich.runter_ = false; sp.ich.sprint = false
	if sp.edit.size(): sp.edit_an_aus(false)
	if not G.touch: sp.ich.zielen = false
var _war_bereit := false
func _input(e: InputEvent) -> void:
	if not _bereit():
		if _war_bereit and visible: loslassen() # Karte, Optionen oder Admin haben sich gerade darübergelegt
		_war_bereit = false; return
	_war_bereit = true
	if e is InputEventScreenTouch: _finger(e)
	elif e is InputEventScreenDrag: _wisch(e)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: G.pad = false; _drehen(e.relative * .0022)
	elif e is InputEventMouseButton and not G.touch and e.device != InputEvent.DEVICE_ID_EMULATION: _maus(e)
	elif e is InputEventKey and not e.echo: _taste(e)
func _finger(e: InputEventScreenTouch) -> void:
	G.touch = true; G.pad = false; var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position; var i := e.index
	if e.pressed:
		var n := _knopf(p)
		if n != "":
			gedr[i] = n; if not sack and n.length() == 2 and n[0] == "s" and n != "s0" and sp.ich.slots[int(n[1]) - 1].size(): zieh = int(n[1]); zieh_i = i; zieh_0 = p; zieh_p = p; zieh_an = false
			_tat(n, true)
			if n in ["feuer", "sprung"]: schau[i] = p
			return
		if sack: return
		if sp.edit.size() and p.distance_to(pl.stick[0]) > 92 * S: # Finger direkt auf die Felder legen und ziehen
			sp.edit_zeiger = e.position
			if sp.edit_feld(false) >= 0: edit_an = true; edit_finger = i; sp.edit_finger(e.position); return
			sp.edit_zeiger = Vector2(-1, -1)
		if p.x < size.x * .42 and not stick_an: stick_an = true; stick = i; stick_0 = p; stick_p = p; lauf_fest = false
		else: schau[i] = p
	else:
		if zieh > 0 and i == zieh_i:
			if zieh_an:
				var z := _platz_an(p)
				if z > 0: sp.tauschen(zieh, z)
				else: sp.wegwerfen_platz(zieh)
			zieh = -1; zieh_an = false
		if gedr.has(i): _tat(gedr[i], false); gedr.erase(i)
		if stick_an and stick == i: stick_an = false; if knoepfe.has("renn") and p.distance_to(pl.renn[0]) < 42 * S: lauf_fest = true; hinweis("Läuft von selbst weiter", 1.2) # Finger auf dem Knopf losgelassen
		if edit_an and edit_finger == i: edit_an = false; sp.edit_finger(e.position); sp.edit_finger(Vector2(-1, -1))
		schau.erase(i)
func _wisch(e: InputEventScreenDrag) -> void:
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position; var i := e.index
	if zieh > 0 and i == zieh_i: zieh_p = p; if p.distance_to(zieh_0) > 26 * S: zieh_an = true
	if stick_an and i == stick: stick_p = p
	elif edit_an and i == edit_finger: sp.edit_finger(e.position)
	elif schau.has(i): var d: Vector2 = p - schau[i]; schau[i] = p; _drehen(d * .0052 / S * _hilfe())
func _maus(e: InputEventMouseButton) -> void:
	G.pad = false
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if e.pressed:
			var n := _knopf(get_local_mouse_position())
			if n != "": _tat(n, true)
			elif ende_.is_empty() and not pausiert and not sack: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	match e.button_index:
		MOUSE_BUTTON_LEFT: _tat("feuer", e.pressed)
		MOUSE_BUTTON_RIGHT:
			if sp.edit.size(): if e.pressed: sp.edit_reset()
			sp.ich.zielen = e.pressed and not sp.baut and sp.edit.is_empty()
		MOUSE_BUTTON_WHEEL_UP: if e.pressed: _naechste(1)
		MOUSE_BUTTON_WHEEL_DOWN: if e.pressed: _naechste(-1)
func _taste(e: InputEventKey) -> void:
	sp.tasten[e.physical_keycode] = e.pressed; if not e.pressed: return
	G.pad = false; if sack and not e.physical_keycode in [KEY_I, KEY_TAB, KEY_ESCAPE]: return
	match e.physical_keycode:
		KEY_I, KEY_TAB: _tat("sack", true)
		KEY_SPACE: _tat("sprung", true)
		KEY_CTRL: _tat("ducken", true)
		KEY_R: _tat("drehen" if sp.edit.size() or sp.baut else "laden", true)
		KEY_E: _tat("nimm", true)
		KEY_B: _tat("bau", true)
		KEY_F: _tat("edit", true)
		KEY_T: _tat("mat", true)
		KEY_K: _tat("admin", true)
		KEY_M: _tat("karte", true)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var z: int = e.physical_keycode - KEY_1
			if tanzwahl: _tat("t%d" % z, true)
			else: sp.waehlen(z)
		KEY_G: _tat("tanz", true)
		KEY_Z: sp.wegwerfen()
		KEY_Q: _bauart("w")
		KEY_X: _bauart("b")
		KEY_C: _bauart("r")
		KEY_V: _bauart("d")
		KEY_ESCAPE: _tat("szu" if sack else "pause", true)
func _bauart(t: String) -> void: sp.edit_zu(); sp.bau_an(t); sp.ich.zielen = false
func _naechste(r: int) -> void: # durch Hacke und Waffen blättern
	var l := [0]
	for i in 5: if sp.ich.slots[i].size(): l.append(i + 1)
	sp.waehlen(l[posmod(l.find(sp.ich.platz) + r, l.size())])
func _dinge() -> void: # nächsten Verband oder Schutzplatte in die Hand nehmen
	for i in range(1, 6): var n := (sp.ich.platz + i - 1) % 5 + 1; if Waffen.DINGE.has(sp.ich.slots[n - 1].get("art", "")): sp.waehlen(n); return
	hinweis("Keine Verbände oder Platten", 1)
func _hilfe() -> float: # Zielhilfe: bremst den Blick nahe am Gegner, zieht nie von selbst
	if not G.E.hilfe or not G.touch and not G.pad or sp.baut or sp.edit.size() or sp.ich.waffe == "hacke": return 1.0
	var b := 9.0
	for q in sp.gegner(): var d := q.global_position.distance_to(sp.ich.global_position); if d < 70: b = minf(b, sp._winkel(q.global_position + Vector3(0, 1.1, 0)) / maxf(1.2, 34.0 / maxf(d, 4)))
	return .5 if b < 1 else 1.0
func _drehen(d: Vector2) -> void:
	var k: float = G.empf * (.45 * G.E.touch_ziel if sp.ich.zielen else (G.E.touch_bau if sp.baut or sp.edit.size() else 1.0)); if G.E.invy: d.y = -d.y
	if d.length() > .002: blick_ruhe = 0.0
	sp.ich.gier -= d.x * k; sp.ich.neig = clampf(sp.ich.neig - d.y * k, -1.35, 1.3)
func _tat(n: String, an: bool) -> void:
	var a := sp.ich
	if n in ["feuer", "feuer2"]:
		if sp.edit.size(): sp.edit_an_aus(an); sp.feuer = false; return
		sp.feuer = an
		if an and sp.baut and sp.edit.is_empty(): sp.bau_druck(sp.bau_t)
		return
	if n == "sprung": a.hoch_ = an
	if n == "ducken" and a.fz: a.runter_ = an; return
	if n in ["b0", "b1", "b2", "b3"]: # Bauteil antippen setzt es sofort, Halten baut weiter
		var bt: String = ["w", "b", "r", "d"][int(n[1])]
		if an: _bauart(bt); sp.bau_druck(bt); sp.bau_halt[bt] = true
		else: sp.bau_halt.erase(bt)
		return
	if not an: return
	if sack and knoepfe.has(n) and n != "szu": sack_tat(n); return
	match n:
		"sack":
			if sack: sack_zu()
			else: sack_auf()
		"szu": sack_zu()
		"sprung": a.spr = true
		"ducken":
			if a.fz: return
			if a.im_sprint() and not (G.touch and G.E.rutsch_k): a.rutschen() # aus dem Sprint heraus wird gerutscht, außer es gibt dafür einen eigenen Knopf
			else: a.ducken = not a.ducken
		"rutsch": if a.fz == null: a.rutschen()
		"renn":
			if lauf_fest: lauf_fest = false; return
			G.E.renn = not G.E.renn; G.sichern(); hinweis("Auto-Sprint an" if G.E.renn else "Auto-Sprint aus", 1)
		"ziel": a.zielen = not a.zielen
		"laden": sp.laden()
		"bau":
			if sp.edit.size(): sp.edit_zu(); sp.baut = false
			elif sp.baut: sp.baut = false; sp.bau_halt.clear()
			else: _bauart(sp.bau_t)
		"edit": sp.editieren()
		"reset": sp.edit_reset()
		"drehen": sp.rampe_drehen()
		"mat": sp.bau_art = Bauten.ARTEN[(Bauten.ARTEN.find(sp.bau_art) + 1) % 3]
		"nimm": sp.nehmen()
		"l0", "l1", "l2", "l3", "l4", "l5", "l6", "l7", "l8", "l9": sp.tasche_nehmen(int(n[1]))
		"karte": Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; gk.auf(); get_viewport().set_input_as_handled()
		"s0", "s1", "s2", "s3", "s4", "s5": sp.waehlen(int(n[1]))
		"tanz": tanzwahl = not tanzwahl; tanz_i = -1; sp.feuer = false; stick_an = false; if tanzwahl and not G.touch: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"t0", "t1", "t2", "t3", "t4", "t5", "tzu":
			tanzwahl = false; if n != "tzu" and int(n[1]) < Profil.tz.size(): sp.edit_zu(); sp.baut = false; sp.tanzen(Profil.tanz(int(n[1])))
			if not G.touch and not G.pad: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		"zusehen": ende_ = {}; zuschau_ = true
		"admin": sp.feuer = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; adm.auf()
		"opt": adm.m.optionen()
		"pause": pausiert = not pausiert; sp.feuer = false; sp.bau_halt.clear(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"weiter":
			pausiert = false
			if not G.touch and not G.pad: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		"raus", "ende": raus.emit()
# ---------- Controller, Belegung wie im bisherigen Spiel (Nummern nach Browser-Standard)
# 0 A, 1 B, 2 X, 3 Y, 4 LB, 5 RB, 6 LT, 7 RT, 8 View, 9 Menü, 10 L3, 11 R3, 12 hoch, 13 runter, 14 links, 15 rechts
const JOY := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, -1, -2, JOY_BUTTON_BACK, JOY_BUTTON_START, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
var pv: Array[bool] = []; var pb: Array[bool] = []; var pw := Vector2.ZERO; var b_seit := -1.0; var b_vor := false
static var pad_test := {} # Prüfläufe geben hier Eingaben vor
static func pad_lesen() -> Dictionary: # {k: 16 Knöpfe, l, r}
	if pad_test.size(): return pad_test
	for j in Input.get_connected_joypads():
		var k: Array[bool] = []; var kn := Input.is_joy_known(j); var l := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y)); var r := Vector2(Input.get_joy_axis(j, JOY_AXIS_RIGHT_X), Input.get_joy_axis(j, JOY_AXIS_RIGHT_Y))
		for i in 16:
			if kn: k.append(Input.get_joy_axis(j, JOY_AXIS_TRIGGER_LEFT) > .3 if i == 6 else (Input.get_joy_axis(j, JOY_AXIS_TRIGGER_RIGHT) > .3 if i == 7 else Input.is_joy_button_pressed(j, JOY[i])))
			else: k.append(Input.is_joy_button_pressed(j, i as JoyButton))
		if k.has(true) or l.length() > .2 or r.length() > .2 or Input.get_connected_joypads().size() == 1: return {k = k, l = l, r = r, aktiv = k.has(true) or l.length() > .25 or r.length() > .25}
	return {}
var tp_alt := false
var tp_n := -1.0
func _touchpad() -> bool: # im Browser liefert die Engine diese Taste nicht mit: eine kleine Abfrage zählt die Drücke
	if OS.has_feature("web"):
		var q: Variant = JavaScriptBridge.eval("(function(){if(window.__tpn===undefined){window.__tpn=0;var v=false;setInterval(function(){var a=false,g=navigator.getGamepads?navigator.getGamepads():[];for(var i=0;i<g.length;i++)if(g[i])for(var k=17;k<g[i].buttons.length;k++)if(g[i].buttons[k].pressed)a=true;if(a&&!v)window.__tpn++;v=a},25)}return window.__tpn})()", true); var z := float(q) if q is float or q is int else 0.0; var neu := z > tp_n and tp_n >= 0; tp_n = z; if neu: tp_alt = false
		return neu
	for j in Input.get_connected_joypads(): if Input.is_joy_button_pressed(j, JOY_BUTTON_TOUCHPAD): return true
	return false
func _pad(dt: float) -> void:
	var g := pad_lesen(); pw = Vector2.ZERO
	if g.is_empty():
		if G.pad: G.pad = false; G.touch = G.mobil
		return
	if g.aktiv and not G.pad:
		G.pad = true; G.touch = false; stick_an = false; schau = {}
		for j in Input.get_connected_joypads(): var jn := (Input.get_joy_name(j) + Input.get_joy_guid(j)).to_lower(); ps = jn.contains("dual") or jn.contains("054c") or jn.contains("4c05") or jn.contains("playstation") or jn.contains("ps4") or jn.contains("ps5")
	pv = pb; pb = g.k; if pv.is_empty(): pv = pb
	if not G.pad: return
	var tp := _touchpad(); var tf := tp and not tp_alt; tp_alt = tp
	if gk.visible:
		if tf: gk.zu()
		else: gk.pad(pb, g.l, dt, g.r)
		return
	if (tf or pb[8] and not pv[8]) and not sack: _tat("karte", true); return
	var ed := func(i: int) -> bool: return pb[i] and not pv[i]
	var los := func(i: int) -> bool: return pv[i] and not pb[i]
	if pb[10] and pb[11] and not (pv[10] and pv[11]): _tat("admin", true); return
	if not ende_.is_empty():
		if knoepfe.has("ende") and (ed.call(0) or ed.call(1)): _tat("ende" if ed.call(1) or not ende_.tot else "zusehen", true)
		return
	if zuschau_ and not pausiert:
		if ed.call(1): _tat("ende", true)
		return
	if sack and not pausiert: _sackpad(ed, g.l); return
	if tanzwahl: # Kreuz hoch halten, mit dem rechten Stick wählen, loslassen tanzt
		var rs: Vector2 = g.r if g.r.length() > g.l.length() else g.l
		if rs.length() > .5: var n := Profil.tz.size(); tanz_i = posmod(roundi((rs.angle() + PI / 2) / TAU * n), n)
		if ed.call(1): _tat("tzu", true)
		elif ed.call(0) or not pb[12] and pv[12]: _tat("t%d" % maxi(0, tanz_i), true)
		return
	if pausiert:
		if ed.call(0) or ed.call(9) or ed.call(1): _tat("weiter", true)
		elif ed.call(3): _tat("raus", true)
		elif ed.call(2): _tat("admin", true)
		elif ed.call(5): _tat("opt", true)
		return
	if ed.call(9): _tat("pause", true); return
	var a := sp.ich; var dz: float = G.E.tot; var l: Vector2 = g.l; var r: Vector2 = g.r
	if l.length() > dz: pw = l.normalized() * minf(1, (l.length() - dz) / (.92 - dz))
	if r.length() > dz: blick_ruhe = 0.0
	if r.length() > dz: var m := pow(minf(1, (r.length() - dz) / (.95 - dz)), 1.7); var v := 3.5 * G.padx * (1.9 * G.E.pad_bau if sp.baut or sp.edit.size() else (.5 * G.E.pad_ziel if a.zielen else 1.0)) as float * _hilfe(); var d := r.normalized() * m * v * dt; a.gier -= d.x; a.neig = clampf(a.neig - d.y * .75 * (-1 if G.E.invy else 1), -1.35, 1.3)
	a.hoch_ = pb[0]
	if a.fz: # Fahrzeug: R2 Gas oder steigen, L2 Bremse oder sinken, Kreuz Handbremse oder steigen, Quadrat steigt aus
		gas = float(pb[7]) - float(pb[6]) if a.fz.art == "quad" else 0.0; if a.fz.art == "kopter": a.hoch_ = pb[0] or pb[7]; a.runter_ = pb[1] or pb[6]
		if ed.call(2): sp.aussteigen()
		return
	if ed.call(0): _tat("sprung", true)
	if ed.call(11): _tat("ducken", true)
	if ed.call(10): _tat("edit", true)
	if ed.call(1): # B öffnet das Editieren sofort; nur angetippt ohne Auswahl = Baumodus
		b_seit = 0.0; b_vor = false
		if sp.edit.is_empty(): sp.editieren(true); b_vor = sp.edit.size() > 0
	if b_seit >= 0:
		b_seit += minf(dt, .06) # Ruckler zählen nicht als Halten
		if b_vor and (sp.edit.is_empty() or sp.edit.sel or sp.edit_wahl): b_seit = -1
		elif b_seit > .18:
			b_seit = -1
			if not b_vor: _tat("edit", true)
		elif not pb[1]:
			b_seit = -1
			if b_vor: sp.edit_zu(); _tat("bau", true)
			elif sp.edit.size(): sp.edit_fertig()
			else: _tat("bau", true)
	if sp.edit.size():
		sp.feuer = false
		if pb[5] and not sp.edit_wahl: sp.edit_an_aus(true)
		elif not pb[5] and sp.edit_wahl: sp.edit_an_aus(false)
		if sp.edit.is_empty(): return
		if ed.call(7): sp.edit_reset()
		if ed.call(2): _tat("drehen", true)
	elif sp.baut:
		for q: Array in [[7, "w"], [6, "r"], [5, "b"], [4, "d"]]: # Knopf setzt das Teil sofort, Halten baut weiter
			if ed.call(q[0]): sp.bau_an(q[1]); sp.bau_druck(q[1]); sp.bau_halt[q[1]] = true
			elif not pb[q[0]]: sp.bau_halt.erase(q[1])
		sp.feuer = false
		if ed.call(3): sp.baut = false; sp.bau_halt.clear()
		if ed.call(2): _tat("drehen", true)
	else:
		sp.bau_halt.clear(); sp.feuer = pb[7] and (sp.feuer or ed.call(7)); a.zielen = pb[6]
		if ed.call(4): _naechste(-1)
		if ed.call(5): _naechste(1)
		if ed.call(3):
			if a.platz: sp.waehlen(0)
			else: _naechste(1)
		if ed.call(2): # antippen nimmt, was da liegt; halten lädt nach
			if naechst.size(): sp.nehmen(); xhalt = 0.0
			else: sp.laden()
		elif xhalt >= 0: xhalt = xhalt + dt if pb[2] else -1.0; if xhalt > .4: xhalt = -1.0; sp.laden()
	if naechst.size() and naechst[0] == "t" and sp.taschen.has(naechst[1]) and not sp.baut and sp.edit.is_empty() and (pb[12] or pb[13] or pv[12] or pv[13]): # an einer Beutetasche wählt das Steuerkreuz
		var tn_ := mini(6, sp.taschen[naechst[1]].li.size()); if ed.call(12): twahl = posmod(twahl - 1, tn_)
		elif ed.call(13): twahl = posmod(twahl + 1, tn_)
	else:
		if ed.call(13): _tat("mat", true)
		if ed.call(12): _tat("tanz", true)
	if ed.call(14): _dinge()
	if ed.call(15): _tat("sack", true)
func _rand() -> void: # Platz neben Kamera-Aussparung und Rundungen
	var l := 0.0
	if OS.has_feature("web"):
		var q: Variant = JavaScriptBridge.eval("(function(){var d=window.__sr;if(!d){d=document.createElement('div');d.style.cssText='position:fixed;visibility:hidden;padding-left:env(safe-area-inset-left);padding-right:env(safe-area-inset-right)';document.body.appendChild(d);window.__sr=d}var c=getComputedStyle(d);return Math.max(parseFloat(c.paddingLeft)||0,parseFloat(c.paddingRight)||0)/innerWidth})()", true)
		if q is float or q is int: l = float(q)
	elif OS.has_feature("mobile"):
		var a := DisplayServer.get_display_safe_area(); var w := DisplayServer.window_get_size(); if w.x > 0: l = maxf(a.position.x, w.x - a.end.x) / float(w.x)
	var x := clampf(l, 0, .1) * get_viewport_rect().size.x * .82; offset_left = x; offset_right = -x
var rand_t := 0.0
func a_platz() -> int: return sp.ich.platz
func _process(dt: float) -> void:
	if not visible or sp == null or not is_instance_valid(sp) or sp.ich == null: return
	rand_t -= dt
	if rand_t < 0: rand_t = 1.5; _rand()
	if sack: snah = sp.nahes(); if not sp.ich.lebt or sp.ich.modus != "boden": sack_zu()
	for lk: String in laute.keys(): laute[lk].t -= dt * (1.1 if laute[lk].art == "schuss" else 1.5); if laute[lk].t <= 0: laute.erase(lk)
	blick_ruhe += dt; if not G.pad: gas = 0.0
	hin_t -= dt; tz -= dt; rot = maxf(0, rot - dt * 1.4); ln += dt
	if plus_.size():
		plus_[1] -= dt
		if plus_[1] < 0: plus_ = []
	for t: Array in tips: t[1] -= dt
	tips = tips.filter(func(t: Array) -> bool: return t[1] > 0); such_t -= dt
	if such_t <= 0 or naechst.size() and not (sp.beute if naechst[0] == "b" else (sp.taschen if naechst[0] == "t" else (sp.fahrz if naechst[0] == "f" else sp.kisten))).has(naechst[1]): such_t = .09; naechst = sp.naechstes() if sp.ich.lebt and sp.ich.modus == "boden" else []
	var offen := adm != null and (adm.visible or adm.m.opt != null)
	if not offen: _pad(dt)
	if not is_instance_valid(sp) or sp == null: return
	if ende_.size(): ende_.t += dt / maxf(Engine.time_scale, .05)
	for i: int in gedr.keys(): # Platz lange halten wirft die Ausrüstung weg
		var gn: String = gedr[i]; if gn.length() == 2 and gn[0] == "s" and gn != "s0" and int(gn[1]) == -1: halt_s[i] = halt_s.get(i, 0.0) + dt; if halt_s[i] > .55: halt_s.erase(i); gedr.erase(i); sp.wegwerfen()
	for i: int in halt_s.keys(): if not gedr.has(i): halt_s.erase(i)
	bild_t += dt; if bild_t > .0155 or knoepfe.is_empty(): bild_t = 0; _layout()
	var w := pw; var t := sp.tasten; var a := sp.ich
	if not G.args.has("auto"):
		if stick_an:
			var d := (stick_p - stick_0) / (58 * S); w = d.limit_length(1.0) if d.length() > .12 else Vector2.ZERO; a.sprint = d.length() > (.85 if G.E.renn else 1.5) and d.y < -.55 # ohne Auto-Sprint: Finger weit über den Ring hinaus schieben
		elif lauf_fest and G.touch:
			w = Vector2(0, -1); a.sprint = G.E.renn
			if a.modus != "boden" or a.fz or not a.lebt or a.ducken and not a.rutscht: lauf_fest = false
		elif pw.length() > 0: a.sprint = pw.length() > .9 and pw.y < -.6 and not a.zielen
		else:
			w = Vector2(float(t.get(KEY_D, false) or t.get(KEY_RIGHT, false)) - float(t.get(KEY_A, false) or t.get(KEY_LEFT, false)), float(t.get(KEY_S, false) or t.get(KEY_DOWN, false)) - float(t.get(KEY_W, false) or t.get(KEY_UP, false))).limit_length(1); a.sprint = t.get(KEY_SHIFT, false)
			if not G.touch and not G.pad: a.hoch_ = t.get(KEY_SPACE, false); a.runter_ = t.get(KEY_CTRL, false)
		a.wunsch = w if not pausiert and not sack and ende_.is_empty() and not offen and not gk.visible else Vector2.ZERO
	self_modulate.a = G.E.hud_a if ende_.is_empty() and not pausiert else 1.0; if ruhe_bild: ruhe_bild.modulate = Color(1, 1, 1, 1) * self_modulate.a; karte.visible = _karte_da(); var R := 92 * S; karte.position = Vector2(20, 18) * S; karte.size = Vector2(R, R) * 2; var p := a.global_position; ks.set_shader_parameter("mitte", Vector2(p.x, p.z)); ks.set_shader_parameter("dreh", -a.gier); ks.set_shader_parameter("weite", (260.0 if not a.modus in ["boden", "fahr"] else (105.0 if a.fz == null else 165.0))); ks.set_shader_parameter("zone", Vector3(sp.zone.x, sp.zone.y, sp.zr if sp.modus != "bau" else 9999.0)); ks.set_shader_parameter("ziel", Vector3(sp.ziel_z.x, sp.ziel_z.y, sp.ziel_r if sp.modus == "br" else 9999.0)); if sp.auftakt and sp.auftakt.phase == "insel": ks.set_shader_parameter("mitte", Vector2.ZERO); ks.set_shader_parameter("dreh", 0.0); ks.set_shader_parameter("weite", 350.0)
	_rohr_takt()
	mal_t += dt; if mal_t > .0155: mal_t = 0; queue_redraw(); _ruhe_takt(.0167) # Anzeige höchstens 60-mal je Sekunde
var mal_t := 0.0; var such_t := 0.0; var bild_t := 0.0
# ---------- Zeichnen
func _karte_da() -> bool: return ende_.is_empty() and not (sp.auftakt and sp.auftakt.phase == "einstieg")
func verlauf(r: Rect2, o: Color, u: Color) -> void: Z.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([o, o, u, u]))
func gross(p: Vector2, t: String, g: float, c: Color, rand := Color(.05, .05, .06, .9)) -> void: # Titelschrift, mittig
	var gi := int(g * S); var w := tf.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; Z.draw_string_outline(tf, p - Vector2(w * .5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, int(g * .16 * S), rand); Z.draw_string(tf, p - Vector2(w * .5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, c)
func txt(p: Vector2, t: String, g: float, c := HELL, al := 0, b := 0.0) -> void:
	var gi := int(g * S); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; var x := p.x - (w * .5 if al == 1 else (w if al == 2 else 0.0)); Z.draw_string_outline(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, int(3 * S), Color(0, 0, 0, .45 * c.a)); Z.draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, c); var _b := b
func gk_nadel(q: Vector2, c: Color) -> void: Z.draw_circle(q, 9 * S, Color(0, 0, 0, .5)); Z.draw_circle(q, 7 * S, c); Z.draw_circle(q, 2.6 * S, Color(.05, .05, .05))
func kasten(r: Rect2, c := GLAS, rand := Color(1, 1, 1, .0)) -> void:
	Z.draw_rect(r, c); if rand.a > 0: Z.draw_rect(r, rand, false, 1.6 * S)
func rund(n: String, aktiv := false) -> Vector2:
	var k: Array = knoepfe[n]; var c: Vector2 = k[0]; var r: float = k[1]; var g := gedr.values().has(n) or aktiv; Z.draw_circle(c, r, Color(.06, .07, .08, .30) if not g else Color(.75, .78, .76, .34)); Z.draw_arc(c, r, 0, TAU, 48, Color(.92, .94, .92, .38 if not g else .95), 1.3 * S, true); return c
# ---------- Ruhige Ebene: Knöpfe, Plätze, Leben und Material liegen in einer eigenen Bildfläche und werden nur neu gezeichnet,
# wenn sich etwas ändert. Das spart je Bild rund 150 Zeichenaufrufe.
var Z: CanvasItem = self; var ruhe: Control; var ruhe_vp: SubViewport; var ruhe_bild: TextureRect; var _rs := 0; var _rt := 0.0
func _ruhe_bauen() -> void:
	ruhe_vp = SubViewport.new(); ruhe_vp.transparent_bg = true; ruhe_vp.disable_3d = true; ruhe_vp.gui_disable_input = true; ruhe_vp.handle_input_locally = false; ruhe_vp.size_2d_override_stretch = true; ruhe_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(ruhe_vp); ruhe = Control.new(); ruhe_vp.add_child(ruhe); ruhe.draw.connect(_ruhe_zeichnen)
	ruhe_bild = TextureRect.new(); ruhe_bild.texture = ruhe_vp.get_texture(); ruhe_bild.mouse_filter = MOUSE_FILTER_IGNORE; ruhe_bild.show_behind_parent = true; ruhe_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; ruhe_bild.material = m; add_child(ruhe_bild); move_child(ruhe_bild, 0)
var rohr: ColorRect
func _rohr_takt() -> void: # Zielfernrohr: liegt unter allen Anzeigen, damit Knöpfe und Kompass sichtbar bleiben
	var a := sp.ich; var an: bool = a.lebt and a.zielen and a.waffe == "praezision" and a.modus == "boden" and not sp.baut and ende_.is_empty() and not sack
	if rohr == null:
		if not an: return
		rohr = ColorRect.new(); var q := ShaderMaterial.new(); q.shader = load("res://shaders/fernrohr.gdshader"); rohr.material = q; rohr.mouse_filter = MOUSE_FILTER_IGNORE; rohr.show_behind_parent = true; add_child(rohr); move_child(rohr, 0)
	rohr.visible = an; rohr.position = Vector2(-position.x, 0); rohr.size = Vector2(size.x + position.x * 2, size.y); (rohr.material as ShaderMaterial).set_shader_parameter("mass", rohr.size); (rohr.material as ShaderMaterial).set_shader_parameter("mx", position.x + size.x * .5)
func _ruhe_takt(dt: float) -> void:
	if ruhe_vp == null: _ruhe_bauen()
	var a := sp.ich; var st := [size, S, gedr.values(), knoepfe.keys(), int(a.sch), int(a.hp), a.mat, a.slots, a.platz, sp.baut, sp.bau_art, sp.bau_t, sp.edit.size(), a.modus, a.lebt, a.zielen, a.ducken, G.E.renn, lauf_fest, a.rutscht, pausiert, sack, ende_.is_empty(), G.touch, G.pad, G.edit_auto, sp.modus]
	for n: String in knoepfe: st.append(knoepfe[n][0])
	var h := hash(st); _rt += dt; if h == _rs and _rt < .30: return # die 0,3 s fangen alles ab, was hier nicht erfasst ist
	_rs = h; _rt = 0.0; var gr := Vector2i((size * get_viewport().get_final_transform().get_scale()).round()).maxi(2); if ruhe_vp.size != gr or ruhe_vp.size_2d_override != Vector2i(size): ruhe_vp.size = gr; ruhe_vp.size_2d_override = Vector2i(size)
	ruhe.size = size; ruhe_bild.size = size; ruhe.queue_redraw(); ruhe_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
func _ruhe_zeichnen() -> void:
	if sp == null or not is_instance_valid(sp) or sp.ich == null or not ende_.is_empty() or sp.auftakt and sp.auftakt.phase == "einstieg": return
	var a := sp.ich; var u := size.y; var W := HELL; Z = ruhe
	if knoepfe.has("admin") and not pausiert and ende_.is_empty(): var ca := rund("admin"); Z.draw_polyline(PackedVector2Array([ca + Vector2(-9, -9) * S, ca + Vector2(0, -12) * S, ca + Vector2(9, -9) * S, ca + Vector2(8, 4) * S, ca + Vector2(0, 12) * S, ca + Vector2(-8, 4) * S, ca + Vector2(-9, -9) * S]), HELL, 2 * S, true)
	if knoepfe.has("sack") and not pausiert: var cs := rund("sack"); Z.draw_rect(Rect2(cs + Vector2(-9, -5) * S, Vector2(18, 15) * S), HELL, false, 2 * S); Z.draw_arc(cs + Vector2(0, -5) * S, 6 * S, PI, TAU, 14, HELL, 2 * S, true); Z.draw_rect(Rect2(cs + Vector2(-4, 1) * S, Vector2(8, 4) * S), HELL)
	# Leben und Schild
	var L := Vector2(22 * S, u - 66 * S); kasten(Rect2(L - Vector2(6, 6) * S, Vector2(252, 52) * S), Color(.04, .05, .05, .36))
	for i in 2: var v := clampf((a.sch if i == 0 else a.hp) / 100, 0, 1); var o := L + Vector2(24, 4 + i * 21) * S; Z.draw_rect(Rect2(o, Vector2(176, 9) * S), Color(0, 0, 0, .45)); Z.draw_rect(Rect2(o, Vector2(176 * v, 9) * S), BLAU if i == 0 else (Color(.90, .91, .89) if v > .3 else Color(.82, .25, .18))); txt(o + Vector2(184, 10) * S, str(int(ceilf((a.sch if i == 0 else maxf(0, a.hp))))), 14)
	if a.modus == "boden":
		for i in 3: # Material: Bild und Menge, das gewählte ist hell umrandet, unter 10 wird die Zahl rot
			var n: String = Bauten.ARTEN[i]; var an := sp.bau_art == n and sp.baut; var o := L + Vector2(-6 + i * 85, -52) * S; var rr := Rect2(o, Vector2(82, 40) * S); var v: int = a.mat[n]; Z.draw_rect(rr, Color(.04, .05, .05, .50)); Z.draw_rect(rr, Color(1, 1, 1, .9 if an else .16), false, (2.2 if an else 1.0) * S); var fa := [Color(.80, .60, .36), Color(.74, .36, .25), Color(.68, .72, .76)][i] as Color
			for q in 3: Z.draw_rect(Rect2(o + Vector2(7 + q * 2, 9 + q * 8) * S, Vector2(20, 6) * S), fa.darkened(q * .14))
			txt(o + Vector2(77, 27) * S, str(v) if sp.modus != "bau" else "∞", 18, HELL if v >= 10 or sp.modus == "bau" else Color(1, .35, .28), 2)
	var s0 := L + Vector2(10, 8) * S; Z.draw_polyline(PackedVector2Array([s0 + Vector2(-6, -5) * S, s0 + Vector2(0, -7) * S, s0 + Vector2(6, -5) * S, s0 + Vector2(5, 3) * S, s0 + Vector2(0, 7) * S, s0 + Vector2(-5, 3) * S, s0 + Vector2(-6, -5) * S]), BLAU, 1.8 * S, true); s0.y += 21 * S; Z.draw_line(s0 - Vector2(6, 0) * S, s0 + Vector2(6, 0) * S, W, 3.4 * S); Z.draw_line(s0 - Vector2(0, 6) * S, s0 + Vector2(0, 6) * S, W, 3.4 * S)
	if a.modus == "boden" and a.lebt and knoepfe.has("s0") and knoepfe.has("s5"): _slots(a)
	if G.touch and ende_.is_empty() and not pausiert and not sack: _touch(a)
	Z = self
func _draw() -> void:
	if sp == null or not is_instance_valid(sp) or sp.ich == null: return
	var g := size; var a := sp.ich; var r := g.x; var u := g.y; var M := g * .5; var W := HELL
	if rot > 0: # Trefferrichtung
		for i in 5: Z.draw_rect(Rect2(Vector2.ONE * i * 7 * S, g - Vector2.ONE * i * 14 * S), Color(.55, .06, .04, .13 * rot), false, 8 * S)
		Z.draw_arc(M, 120 * S, rot_w - PI / 2 - .35, rot_w - PI / 2 + .35, 20, Color(.85, .15, .1, rot), 7 * S, true)
	if not ende_.is_empty(): _abspann(g, M, u); return
	if sp.auftakt and sp.auftakt.phase == "einstieg" and not pausiert:
		if sp.auftakt.blende > 0: Z.draw_rect(Rect2(Vector2(-position.x, 0), Vector2(g.x + position.x * 2, u)), Color(.9, .93, .95, sp.auftakt.blende))
		return
	var wt := 260.0 if not a.modus in ["boden", "fahr"] else (105.0 if a.fz == null else 165.0)
	# Karte: Pfeil, Mitspieler, Sturm
	var Rk := 92 * S; var K := Vector2(20, 18) * S + Vector2(Rk, Rk); if karte.visible and not (sp.auftakt and sp.auftakt.phase == "insel"): Z.draw_colored_polygon(PackedVector2Array([K + Vector2(0, -9) * S, K + Vector2(6.5, 7) * S, K + Vector2(0, 3.5) * S, K + Vector2(-6.5, 7) * S]), W)
	var yy := 0
	for id: int in sp.akt:
		var o: Akteur = sp.akt[id]; if o == a or o.bot or o.team != a.team: continue
		var d := o.global_position - a.global_position; var q := Vector2(d.x, d.z).rotated(a.gier) / wt; q = q.limit_length(.92); if karte.visible and a.global_position.z < 900: Z.draw_circle(K + q * Rk, 4.5 * S, Color(.35, .85, .45))
		var bx := Rect2(r - 236 * S, (92 + yy * 46) * S, 216 * S, 38 * S); kasten(bx); txt(bx.position + Vector2(8, 15) * S, o.anzeige, 13); Z.draw_rect(Rect2(bx.position + Vector2(8, 22) * S, Vector2(200, 4) * S), Color(0, 0, 0, .5)); Z.draw_rect(Rect2(bx.position + Vector2(8, 22) * S, Vector2(200 * o.sch / 100, 4) * S), BLAU); Z.draw_rect(Rect2(bx.position + Vector2(8, 29) * S, Vector2(200, 4) * S), Color(0, 0, 0, .5)); Z.draw_rect(Rect2(bx.position + Vector2(8, 29) * S, Vector2(200 * maxf(0, o.hp) / 100, 4) * S), Color(.42, .72, .35)); yy += 1
		var vk := sp.kam; var kp := o.global_position + Vector3(0, 2.15, 0); if not vk.is_position_behind(kp): var s2 := vk.unproject_position(kp) - position; txt(s2, "%s  %d m" % [o.anzeige, int(d.length())], 12, Color(.6, .95, .65, .9), 1)
	var st := ""
	if sp.modus == "br": var se := int(ceilf(maxf(0, sp.pt))); st = ("Sturm zieht: %d:%02d  •  %d übrig" if sp.zieht else "Sturm: %d:%02d  •  %d übrig") % [se / 60, se % 60, sp.lebend]
	elif sp.modus == "duell": st = "Runde %d" % sp.runde; for id: int in sp.siege: st += "  •  %s %d" % [("Du" if id == a.id else (sp.akt[id].anzeige if sp.akt.has(id) else "?")), sp.siege[id]]
	else: st = "Übung"
	if sp.auftakt and sp.auftakt.phase == "flug": _flug(M, u, K, Rk, wt)
	if sp.auftakt and sp.auftakt.phase == "insel": _insel(M, u); st = "Spawninsel"
	var br := Rect2(20 * S, (24 + (184 if karte.visible else 0)) * S, maxf(184 * S, f.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * S)).x + 18 * S), 26 * S); kasten(br); txt(br.position + Vector2(9, 18) * S, st, 14)
	if sp.modus != "bau" and karte.visible: # Abschüsse groß unter der Karte
		var kb := Rect2(br.position + Vector2(0, 31 * S), Vector2(92, 36) * S); kasten(kb, Color(.04, .05, .05, .50)); var kc := kb.position + Vector2(20, 18) * S; Z.draw_arc(kc, 9 * S, 0, TAU, 32, Color(1, .45, .35), 2 * S, true)
		for q: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: Z.draw_line(kc + q * 5 * S, kc + q * 13 * S, Color(1, .45, .35), 2 * S, true)
		txt(kb.position + Vector2(82, 26) * S, str(a.abschuesse), 23, HELL, 2)
	_kompass(Vector2(r * .5, 0), a.gier)
	for id: int in sp.marken: # Markierungen: Nadel in der Welt und auf der kleinen Karte
		var mc: Color = Spiel.MF[posmod(sp.akt.keys().find(id), 4)]; var mw: Vector2 = sp.marken[id]; var d2 := mw - Vector2(a.global_position.x, a.global_position.z); Z.draw_circle(K + (d2.rotated(a.gier) / wt).limit_length(.93) * Rk, 5.5 * S, mc); var mp := Vector3(mw.x, sp.welt.hoch(mw.x, mw.y) + 3.0, mw.y)
		if not sp.kam.is_position_behind(mp): var ms := sp.kam.unproject_position(mp) - position; Z.draw_line(ms, ms + Vector2(0, 26) * S, Color(mc, .7), 2.4 * S); gk_nadel(ms, mc); txt(ms + Vector2(0, -34) * S, "%d m" % int(d2.length()), 13, mc, 1)
	if G.a_ok() and adm and adm.aktiv_zahl() > 0: _admin(M)
	for i in tips.size(): txt(Vector2(r - 20 * S, (92 + yy * 46 + 14 + i * 20) * S), tips[i][0], 13, Color(1, 1, 1, clampf(tips[i][1], 0, .85)), 2)
	if a.lebt and a.modus == "boden" and not (a.zielen and a.waffe == "praezision" and not sp.baut): _fadenkreuz(M, a)
	if laute.size() and a.lebt: _lautbild(M)
	if tz > 0: var c := Color(1, .35, .25) if tz_kopf else W; for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: Z.draw_line(M + q * 9 * S, M + q * 17 * S, c, 2.4 * S, true)
	if tz > 0: txt(M + Vector2(26, -14) * S, str(int(schadenszahl)), 17, Color(1, .82, .35) if tz_kopf else W)
	if sp.blick_t > 0: # Haltbarkeit des getroffenen Teils
		var lb := sp.bau.leben(sp.blick_teil)
		if lb.size() and not (sp.welt.fest.st.has(sp.blick_teil) and sp.welt.fest.st[sp.blick_teil].stark):
			var al := clampf(sp.blick_t * 2, 0, 1); var fr: float = lb[0] / lb[1]; var bo := Rect2(M + Vector2(-70, 42) * S, Vector2(140, 9) * S); Z.draw_rect(bo.grow(2 * S), Color(0, 0, 0, .55 * al)); Z.draw_rect(Rect2(bo.position, Vector2(bo.size.x * fr, bo.size.y)), Color(Color(.86, .30, .20).lerp(Color(.62, .84, 1.0), fr), al)); txt(M + Vector2(0, 66) * S, "%d / %d" % [int(lb[0]), int(lb[1])], 12, Color(HELL, al), 1)
	if plus_.size(): txt(M + Vector2(0, 92) * S, plus_[0], 16, W, 1)
	var tx := hin if hin_t > 0 else ""
	if a.modus == "fall": tx = "Freier Fall  •  " + ("Knopf" if G.touch else (tn("A") if G.pad else "Leertaste")) + " öffnet den Gleiter  •  %d m" % int(a.global_position.y - sp.welt.hoch(a.global_position.x, a.global_position.z))
	elif a.modus == "gleit" and hin_t <= 0: tx = "Gleiten  •  nach unten schauen sinkt schneller"
	elif a.modus == "flug": tx = ""
	if a.fz and a.fz.art == "kopter" and a.fz.dreh < .9 and a.fz_i == 0: tx = "Rotor läuft an …"
	if a.heilzeit > 0: tx = "Versorgen …  %.1f" % a.heilzeit
	if a.ladezeit > 0: Z.draw_arc(M, 26 * S, -PI / 2, -PI / 2 + TAU * (1 - a.ladezeit / (float(Waffen.W[a.waffe].get("laden", 1)) * Waffen.STUFE[a.stufe][3])), 40, W, 3 * S, true)
	if not a.lebt and ende_.is_empty(): tx = "Ausgeschaltet" + ("  •  Zuschauen: " + sp.zuschau.anzeige if sp.zuschau and is_instance_valid(sp.zuschau) and sp.zuschau.lebt else "")
	if tx != "": var w := f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * S)).x; var y := u * .80 if a.modus != "boden" else u * .70; kasten(Rect2(M.x - w * .5 - 14 * S, y - 22 * S, w + 28 * S, 34 * S), Color(.05, .06, .06, .55)); txt(Vector2(M.x, y), tx, 17, W, 1)
	if naechst.size() and naechst[0] == "b" and not sp.beute.has(naechst[1]): naechst = []; knoepfe.erase("nimm")
	if a.fz and ende_.is_empty(): _cockpit(a, M, u)
	if knoepfe.has("nimm") and naechst.size():
		var k: Array = knoepfe.nimm; var n := "Kiste öffnen"; if naechst[0] == "k" and sp.kisten[naechst[1]].get("klein", false): n = "Munitionskiste öffnen"
		if naechst[0] == "f": n = Fahrzeug.ARTEN[sp.fahrz[naechst[1]].art].name + (" fahren" if sp.fahrz[naechst[1]].fahrer() == 0 else ": mitfahren")
		if naechst[0] == "t": n = "Tasche: alles antippen, was du willst"
		if naechst[0] == "b": var art: String = sp.beute[naechst[1]].art; n = Waffen.STUFE[sp.beute[naechst[1]].st][0] + " • " + Waffen.W[art].name if Waffen.ist_waffe(art) else beute_name(art)
		var w := f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * S)).x; var c := rund("nimm"); _hand(c); kasten(Rect2(c + Vector2(-w * .5 - 8 * S, -70 * S), Vector2(w + 16 * S, 28 * S))); txt(c + Vector2(0, -50) * S, n, 14, HELL, 1)
		if naechst[0] == "b" and Waffen.ist_waffe(sp.beute[naechst[1]].art): Z.draw_rect(Rect2(c + Vector2(-w * .5 - 8 * S, -44 * S), Vector2(w + 16 * S, 4 * S)), Waffen.STUFE[sp.beute[naechst[1]].st][1])
		if not G.touch: txt(c + Vector2(0, 52) * S, "E" if not G.pad else tn("X"), 13, MATT, 1)
	if naechst.size() and naechst[0] == "t" and not sack: _taschenliste()
	if zieh >= 0 and zieh_an: # Gegenstand hängt am Finger
		var x: Dictionary = a.slots[zieh - 1] if zieh > 0 else {}
		if x.size(): _gegenstand(x.art, x.get("st", 0), zieh_p, 1.25); var ueber := _platz_an(zieh_p); txt(zieh_p + Vector2(0, 54) * S, "Tauschen" if ueber > 0 and ueber != zieh else ("" if ueber == zieh else "Ablegen"), 14, HELL, 1)
	if G.touch and ende_.is_empty() and not pausiert and not sack: _stick(a)
	if sack and not pausiert: _sackbild(M); return
	var p := rund("pause") if knoepfe.has("pause") else Vector2.ZERO
	if p != Vector2.ZERO: Z.draw_rect(Rect2(p + Vector2(-7, -8) * S, Vector2(5, 16) * S), W); Z.draw_rect(Rect2(p + Vector2(2, -8) * S, Vector2(5, 16) * S), W)
	if tanzwahl: _tanzrad(M)
	if zuschau_ and knoepfe.has("ende"): _balken("ende", "Zurück zur Lobby", Color(.95, .70, .20), Color(.12, .09, .03))
	if sp.auftakt and sp.auftakt.blende > 0: Z.draw_rect(Rect2(Vector2(-position.x, 0), Vector2(g.x + position.x * 2, u)), Color(.9, .93, .95, sp.auftakt.blende))
	if pausiert:
		Z.draw_rect(Rect2(Vector2(-position.x, 0), Vector2(g.x + position.x * 2, g.y)), Color(.03, .035, .035, .62)); gross(Vector2(M.x, u * .40), "PAUSE", 46, W)
		for n: String in knoepfe:
			if n in ["weiter", "raus", "admin", "opt"]:
				var c := rund(n); txt(c + Vector2(0, 6) * S, {weiter = "Weiter", raus = "Lobby", admin = "Admin", opt = "Optionen"}[n], 17, W, 1)
				if G.pad: txt(c + Vector2(0, 84) * S, {weiter = tn("A"), raus = tn("Y"), admin = tn("X"), opt = tn("RB")}[n], 15, MATT, 1)
			elif n == "auto": var c := rund(n, G.edit_auto); txt(c + Vector2(0, 6) * S, "An" if G.edit_auto else "Aus", 16, W, 1); txt(c + Vector2(56, 6) * S, "Editieren beim Loslassen bestätigen", 16, W)
static func beute_name(a: String) -> String: return Waffen.MUN[a.substr(2)][0] if a.begins_with("m:") else (Waffen.W[a].name if Waffen.W.has(a) else {holz = "Holz", ziegel = "Ziegel", metall = "Metall"}.get(a, a))
func _balken(n: String, t: String, c: Color, sc: Color) -> void: # breite Knöpfe
	var k: Array = knoepfe[n]; var h := Vector2(150, 30) * S; var o: Vector2 = k[0]; var sh := Vector2(8, 0) * S; Z.draw_colored_polygon(PackedVector2Array([o - h + sh, o + Vector2(h.x, -h.y) + sh, o + h - sh, o + Vector2(-h.x, h.y) - sh]), c); var gi := int(19 * S); var w := tf.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; Z.draw_string(tf, o + Vector2(-w * .5, 7 * S), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, sc)
	if G.pad: txt(o + Vector2(0, -38) * S, tn("A" if n == "zusehen" or not ende_.get("tot", false) and not zuschau_ else "B"), 15, MATT, 1)
func _insel(M: Vector2, _u: float) -> void:
	var rs := sp.auftakt.rest(); var z := ceili(rs); var p := fposmod(rs, 1.0); txt(Vector2(M.x, 92 * S), "Das Flugzeug startet in", 17, Color(HELL, .9), 1); gross(Vector2(M.x, 158 * S), str(z), 58 + (18 * p if z <= 5 else 0.0), Color(1, .80, .28) if z <= 5 else HELL)
func _flug(M: Vector2, u: float, K: Vector2, Rk: float, wt: float) -> void:
	var at := sp.auftakt; var a := sp.ich; var l := PackedVector2Array() # Flugbahn auf der kleinen Karte
	for i in 41: var q := at.a.lerp(at.b, i / 40.0) - a.global_position; var v := Vector2(q.x, q.z).rotated(a.gier) / wt; if v.length() < .97: l.append(K + v * Rk)
	if l.size() > 1: Z.draw_polyline(l, Color(1, .85, .35, .9), 2.4 * S, true)
	if at.gesprungen: return
	var p := at.fortschritt(); var b := Rect2(M.x - 190 * S, 84 * S, 380 * S, 5 * S); Z.draw_rect(b, Color(0, 0, 0, .45)); Z.draw_rect(Rect2(b.position, Vector2(b.size.x * p, b.size.y)), Color(1, .80, .28)); Z.draw_circle(Vector2(b.position.x + b.size.x * p, b.position.y + 2.5 * S), 7 * S, HELL); Z.draw_circle(Vector2(b.position.x + b.size.x * .9, b.position.y + 2.5 * S), 4 * S, Color(.9, .3, .2)); var o := ""; var bd := 90.0
	for x: Array in Welt.ORTE: var d := Vector2(x[1] - a.global_position.x, x[2] - a.global_position.z).length(); if d < bd: bd = d; o = x[0]
	if o != "": txt(Vector2(M.x, 116 * S), "Über " + o, 17, HELL, 1)
	var t := "Knopf „Springen“ antippen" if G.touch else ((tn("A") if G.pad else "Leertaste") + " zum Abspringen"); gross(Vector2(M.x, u * .80), "ABSPRINGEN", 34 + 1.5 * sin(ln * 5), Color(1, .80, .28)); txt(Vector2(M.x, u * .80 + 28 * S), t, 15, HELL, 1)
	for x: Array in Welt.ORTE: # Ortsnamen in der Landschaft
		var q := Vector3(x[1], 14, x[2]); if sp.kam.is_position_behind(q): continue
		var d := sp.kam.global_position.distance_to(q); if d < 620: txt(sp.kam.unproject_position(q) - position, x[0], 15, Color(HELL, clampf((620 - d) / 200, 0, .9)), 1)
var zieh := -1; var zieh_i := 0; var zieh_0 := Vector2.ZERO; var zieh_p := Vector2.ZERO; var zieh_an := false
func _platz_an(p: Vector2) -> int: # welcher Platz liegt unter diesem Punkt (0 keiner)
	for i in range(1, 6): if knoepfe.has("s%d" % i): var c: Vector2 = knoepfe["s%d" % i][0]; if absf(p.x - c.x) < 43 * S and absf(p.y - c.y) < 46 * S: return i
	return 0
func _gegenstand(art: String, st: int, c: Vector2, g := 1.0) -> void:
	if Waffen.ist_waffe(art): var h := Vector2(41, 24) * S * g; verlauf(Rect2(c - h, h * 2), Color(Waffen.STUFE[st][1], .35), Color(Waffen.STUFE[st][1], .9)); Z.draw_texture_rect(Katalog.lade("res://bilder/w_%s.png" % art), Rect2(c + Vector2(-41, -17) * S * g, Vector2(82, 34) * S * g), false)
	elif Waffen.DINGE.has(art): _ding(art, c)
	elif art.begins_with("m:"): var fa: Color = Waffen.MUN[art.substr(2)][2]; for i in 3: Z.draw_rect(Rect2(c + Vector2(-13 + i * 10, -9) * S, Vector2(7, 19) * S), fa); Z.draw_rect(Rect2(c + Vector2(-13 + i * 10, -13) * S, Vector2(7, 5) * S), fa.darkened(.35))
	else: for q in 3: Z.draw_rect(Rect2(c + Vector2(-13 + q * 2, -10 + q * 8) * S, Vector2(24, 6) * S), {holz = Color(.80, .60, .36), ziegel = Color(.74, .36, .25), metall = Color(.68, .72, .76)}[art])
func _taschenliste() -> void: # Inhalt der Beutetasche, jede Zeile lässt sich antippen
	if not sp.taschen.has(naechst[1]): return
	var li: Array = sp.taschen[naechst[1]].li; var zl := mini(3, li.size()); var sp_ := 2 if li.size() > 3 else 1; var e := _tlage(0) - Vector2(122, 34) * S; kasten(Rect2(e - Vector2(6, 26) * S, Vector2(250 * sp_ + 6, 34 + zl * 62) * S), Color(.04, .05, .06, .62)); txt(e + Vector2(4, -7) * S, "Beutetasche" + ("" if G.touch else ("  •  Kreuz ↑↓, %s nimmt" % tn("X") if G.pad else "  •  E nimmt")), 15 if G.touch else 14)
	twahl = clampi(twahl, 0, maxi(0, mini(6, li.size()) - 1))
	for i in mini(6, li.size()):
		var x: Array = li[i]; var r := Rect2(_tlage(i) - Vector2(120, 28) * S, Vector2(240, 56) * S); Z.draw_rect(r, Color(.10, .12, .13, .78)); Z.draw_rect(r, Color(1, 1, 1, .95 if i == twahl and not G.touch else .16), false, (2.6 if i == twahl and not G.touch else 1.4) * S); _gegenstand(x[0], x[2], r.position + Vector2(48, 28) * S); txt(r.position + Vector2(98, 26) * S, beute_name(x[0]), 16); txt(r.position + Vector2(98, 45) * S, Waffen.STUFE[x[2]][0] if Waffen.ist_waffe(x[0]) else "%d Stück" % x[1], 13, (Waffen.STUFE[x[2]][1] as Color).lightened(.3) if Waffen.ist_waffe(x[0]) else MATT)
func _tlage(i: int) -> Vector2: return Vector2(size.x - (408 - (i / 3) * 250) * S, (124 + (i % 3) * 62) * S) # oben rechts, frei von den Touch-Knöpfen
func _tanzrad(M: Vector2) -> void:
	Z.draw_circle(M, 236 * S, Color(.03, .05, .06, .66)); Z.draw_arc(M, 236 * S, 0, TAU, 96, Color(1, .80, .28, .7), 2 * S, true)
	for n: String in knoepfe:
		var c: Vector2 = knoepfe[n][0]; var rr: float = knoepfe[n][1]
		if n == "tzu":
			Z.draw_circle(c, rr, Color(.14, .16, .17, .9))
			for q: Vector2 in [Vector2(1, 1), Vector2(1, -1)]: Z.draw_line(c - q * 11 * S, c + q * 11 * S, HELL, 3 * S, true)
		else:
			var e := Katalog.eintrag("tanz", Profil.tanz(int(n[1]))); var an := G.pad and tanz_i == int(n[1]); Z.draw_circle(c, rr, Color(Waffen.STUFE[e[3]][1], .85 if an else .38)); Z.draw_arc(c, rr, 0, TAU, 48, HELL if an else Waffen.STUFE[e[3]][1], 2.4 * S, true); var b := Katalog.bild("tanz", e[0])
			if b: Z.draw_texture_rect(b, Rect2(c - Vector2(rr, rr) * .86, Vector2(rr, rr) * 1.72), false)
			txt(c + Vector2(0, rr + 16 * S), e[1], 13, HELL, 1); if not G.touch and not G.pad: txt(c + Vector2(-rr, -rr + 14 * S), str(int(n[1]) + 1), 13, MATT, 1)
static func _feder(x: float) -> float: x = clampf(x, 0, 1); return 1 + 2.7 * pow(x - 1, 3) + 1.7 * pow(x - 1, 2) # schießt etwas über und setzt sich
func _abspann(g: Vector2, M: Vector2, u: float) -> void: # Ende einer Runde
	var t: float = ende_.t; var gold := Color(1, .78, .24); var W := HELL; var voll := Rect2(Vector2(-position.x, 0), Vector2(g.x + position.x * 2, u)); var lohn: Dictionary = ende_.lohn; var y0 := u * .30
	if ende_.sieg:
		verlauf(Rect2(voll.position.x, u * .5, voll.size.x, u * .5), Color(.02, .03, .05, 0), Color(.02, .03, .05, .8 * clampf(t, 0, 1)))
		if t < .5: Z.draw_rect(voll, Color(1, .95, .8, (.5 - t) * 1.5))
		var al := clampf((t - .35) * 1.4, 0, 1); var o := Vector2(M.x, y0 - 24 * S) # drehende Strahlen hinter der Schrift
		for i in 18: var w := TAU * i / 18 + t * .16; var l := (330 + 60 * sin(i * 2.4)) * S * al; Z.draw_colored_polygon(PackedVector2Array([o, o + Vector2.from_angle(w - .07) * l, o + Vector2.from_angle(w + .07) * l]), Color(1, .80, .30, .10 * al))
		var wort := "KÖNIGLICHER SIEG" if sp.modus == "br" else "DUELL GEWONNEN"; var gi := int(66 * S) if sp.modus == "br" else int(62 * S); var br := tf.get_string_size(wort, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; var x := M.x - br * .5; var bn := clampf((t - .25) * 3, 0, 1); var bh := 58 * S * bn; Z.draw_colored_polygon(PackedVector2Array([Vector2(x - 74 * S, y0 - 26 * S - bh), Vector2(x + br + 90 * S, y0 - 26 * S - bh), Vector2(x + br + 58 * S, y0 - 26 * S + bh), Vector2(x - 106 * S, y0 - 26 * S + bh)]), Color(.10, .16, .30, .86)); for sgn: float in [-1.0, 1.0]: Z.draw_line(Vector2(x - 90 * S, y0 - 26 * S + sgn * bh), Vector2(x + br + 74 * S, y0 - 26 * S + sgn * bh), gold, 4 * S, true)
		for i in wort.length(): # Buchstaben fallen einzeln ein
			var ch := wort[i]; var ct := (t - .45 - i * .055) / .42; if ct > 0: var f1 := _feder(ct); Z.draw_set_transform(Vector2(x + tf.get_string_size(wort.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x, y0), 0, Vector2.ONE * lerpf(2.4, 1.0, f1)); var gl := maxf(0, 1 - absf(fposmod(t * 9 - i, 34.0) - 2) * .5); Z.draw_string_outline(tf, Vector2.ZERO, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, int(12 * S), Color(.30, .14, .02, clampf(ct * 3, 0, 1))); Z.draw_string(tf, Vector2.ZERO, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, Color(gold.lerp(Color.WHITE, gl), clampf(ct * 3, 0, 1)))
		Z.draw_set_transform(Vector2.ZERO)
		if t > 1.3: txt(Vector2(M.x, y0 + 62 * S), "#1 von 100" if sp.modus == "br" else "Drei Runden gewonnen", 22, Color(W, clampf((t - 1.3) * 3, 0, 1)), 1)
	else:
		Z.draw_rect(voll, Color(.03, .04, .05, .66 * clampf(t * 2, 0, 1))); var f1 := _feder(t / .5); Z.draw_set_transform(Vector2(M.x, y0), 0, Vector2.ONE * lerpf(.6, 1, f1)); gross(Vector2.ZERO, ("PLATZ %d" % ende_.platz) if sp.modus == "br" else "NIEDERLAGE", 66, W); Z.draw_set_transform(Vector2.ZERO); if sp.modus == "br": txt(Vector2(M.x, y0 + 40 * S), "Dein Team ist noch dabei" if ende_.tot and _team_lebt() else "Ausgeschieden", 18, MATT, 1)
	var a0 := 1.6 if ende_.sieg else .4; if t < a0: return
	var f2 := clampf((t - a0) / 1.1, 0, 1); f2 = 1 - pow(1 - f2, 3); if ende_.sieg: M.x += minf(330 * S, M.x - 296 * S)
	var oy := u * .54 # drei Zahlen zählen hoch
	var za := [["Abschüsse", int(ende_.ab), HELL], ["Erfahrung", int(lohn.get("xp", 0)), Color(.50, .80, 1)], ["Royals", int(lohn.get("royals", 0)), gold]]
	for i in 3:
		var c := Vector2(M.x + (i - 1) * 190 * S, oy); Z.draw_rect(Rect2(c - Vector2(86, 46) * S, Vector2(172, 98) * S), Color(.05, .07, .09, .72)); Z.draw_rect(Rect2(c + Vector2(-86, 49) * S, Vector2(172, 3) * S), za[i][2]); gross(c + Vector2(14 if i == 2 else 0, 12) * S, ("+" if i else "") + str(roundi(za[i][1] * f2)), 40, za[i][2]); txt(c + Vector2(0, 38) * S, za[i][0], 14, MATT, 1); if i == 2: Z.draw_texture_rect(Katalog.lade("res://bilder/royal.png"), Rect2(c + Vector2(-78, -26) * S, Vector2(38, 38) * S), false)
	var lz: Array = lohn.get("zeilen", []); var tz_ := ""; for q: Array in lz: if int(q[1]) > 0: tz_ += "%s +%d     " % [q[0], q[1]]
	txt(Vector2(M.x, oy + 82 * S), tz_.strip_edges(), 14, MATT, 1)
	if lohn.has("nach"): var bb := Rect2(M.x - 276 * S, oy + 100 * S, 552 * S, 12 * S); Z.draw_rect(bb, Color(0, 0, 0, .5)); Z.draw_rect(Rect2(bb.position, Vector2(bb.size.x * Profil.rest() / float(Profil.bedarf(lohn.nach)) * f2, bb.size.y)), Color(.36, .68, .95)); txt(bb.position + Vector2(0, 32 * S), "Level %d" % lohn.nach, 15, W); if lohn.nach > lohn.vor: gross(Vector2(M.x, bb.position.y + 36 * S), "LEVEL AUF!", 22, Color(.55, .85, 1)); txt(bb.position + Vector2(bb.size.x, 32 * S), "%d / %d" % [Profil.rest(), Profil.bedarf(lohn.nach)], 14, MATT, 2)
	if knoepfe.has("ende"): _balken("ende", "Zurück zur Lobby", Color(.95, .70, .20), Color(.12, .09, .03))
	if knoepfe.has("zusehen"): _balken("zusehen", "Zuschauen", Color(.22, .42, .62), HELL)
func _team_lebt() -> bool:
	for id: int in sp.akt: if not sp.akt[id].bot and sp.akt[id].lebt: return true
	return false
func _admin(M: Vector2) -> void:
	var a := sp.ich; var kam := sp.kam; var rot_ := Color(1, .22, .16); var gr := Color(.30, .92, .48); var bis := G.az("espD")
	if G.adm.aim and G.adm.aimFovShow and a.lebt and not sp.baut and sp.edit.is_empty(): Z.draw_arc(M, size.y * .5 * tan(deg_to_rad(minf(G.adm.aimFov, 150) * .5)) / tan(deg_to_rad(kam.fov * .5)), 0, TAU, 72, gr if sp.adm_ziel else Color(1, 1, 1, .5), 1.6 * S, true)
	if G.adm.esp:
		for q in sp.gegner():
			var qp := q.glatt(); var d := qp.distance_to(a.global_position); if d > bis or kam.is_position_behind(qp): continue
			var f := kam.unproject_position(qp) - position; var h := kam.unproject_position(qp + Vector3(0, 1.95, 0)) - position; var ht := maxf(8, f.y - h.y); var br := ht * .48; var c := gr if sp.frei_sicht(q.global_position + Vector3(0, 1.3, 0)) else rot_
			if G.adm.line: Z.draw_line(Vector2(M.x, size.y), f, Color(c, .6), 1.4 * S, true)
			if G.adm.box: Z.draw_rect(Rect2(h.x - br * .5, h.y, br, ht), c, false, 1.8 * S)
			if G.adm.hp: Z.draw_rect(Rect2(h.x - br * .5 - 7 * S, h.y, 3 * S, ht), Color(0, 0, 0, .6)); Z.draw_rect(Rect2(h.x - br * .5 - 7 * S, h.y + ht * (1 - q.hp / 100), 3 * S, ht * q.hp / 100), Color(.35, .86, .45)); Z.draw_rect(Rect2(h.x - br * .5 - 12 * S, h.y + ht * (1 - q.sch / 100), 3 * S, ht * q.sch / 100), BLAU)
			var tn := (q.anzeige if G.adm.name else "") + ("  %d m" % int(d) if G.adm.dist else ""); if tn != "": txt(h - Vector2(0, 6) * S, tn, 12, HELL, 1)
			if G.adm.wpn: txt(Vector2(h.x, f.y + 15 * S), Waffen.W[q.waffe].name, 11, MATT, 1)
		for id: int in sp.ferne: # weit entfernte Gegner: gleiche Boxen, weich mitgeführt
			var b: Dictionary = sp.ferne[id]; if b.has("ab") and not b.has("aus"): continue
			var p := sp.fernort(id); var d := p.distance_to(a.global_position); if d > bis or kam.is_position_behind(p): continue
			var f := kam.unproject_position(p) - position; var h := kam.unproject_position(p + Vector3(0, 1.95, 0)) - position; var ht := maxf(9 * S, f.y - h.y); h.y = f.y - ht; var br := ht * .48; var c := gr if id == sp.adm_nr else rot_
			if G.adm.line: Z.draw_line(Vector2(M.x, size.y), f, Color(c, .35), 1.0 * S, true)
			if G.adm.box: Z.draw_rect(Rect2(h.x - br * .5, h.y, br, ht), c, false, 1.4 * S)
			if (G.adm.name or G.adm.dist) and (d < 320 or absf(f.x - M.x) < 90 * S and absf(f.y - M.y) < 90 * S): txt(h - Vector2(0, 5) * S, (b.name if G.adm.name else "") + ("  %d m" % int(d) if G.adm.dist else ""), 10, MATT, 1)
	if G.adm.loot:
		for dd: Dictionary in [sp.kisten, sp.beute]:
			for k: int in dd:
				var o: Dictionary = dd[k]; var p: Vector3 = o.p; var d := p.distance_to(a.global_position); if d > minf(bis, 90) or o.get("auf", false) or kam.is_position_behind(p): continue
				txt(kam.unproject_position(p + Vector3(0, .6, 0)) - position, ("Kiste" if o.has("auf") else str(Waffen.W[o.art].name if Waffen.W.has(o.art) else o.art).capitalize()) + " %d m" % int(d), 11, Color(1, .82, .4) if o.has("auf") else Color(.75, .85, 1), 1)
	if G.adm.radar:
		var Rk := 92 * S; var K := Vector2(20, 18) * S + Vector2(Rk, Rk); var pk := []
		for q in sp.gegner(): pk.append(q.global_position)
		for id: int in sp.ferne: pk.append(sp.fernort(id))
		for p: Vector3 in pk: var q := Vector2(p.x - a.global_position.x, p.z - a.global_position.z).rotated(a.gier) / (260.0 if a.modus != "boden" else 105.0); if q.length() < .95: Z.draw_circle(K + q * Rk, 3 * S, rot_)
	txt(Vector2(M.x, 64 * S if G.touch else 84 * S), "ADMIN", 11, Color(gr, .9), 1)
func _kompass(o: Vector2, gier: float) -> void:
	var grad := fposmod(-rad_to_deg(gier), 360.0); var B := 270 * S
	for i in 24: var x := o.x - B + i * B / 12; var al := .34 * (1 - absf(i + .5 - 12) / 12); Z.draw_rect(Rect2(roundf(x), 16 * S, roundf(x + B / 12) - roundf(x), 30 * S), Color(.06, .07, .07, al))
	var te := []
	for i in range(-14, 15):
		var w := (roundf(grad / 7.5) + i) * 7.5; var dx := (w - grad) * 4.6 * S; if absf(dx) > B: continue
		var al := 1 - pow(absf(dx) / B, 2); var gr := posmod(int(roundf(w * 10)), 3600) / 10.0; var c := Color(.94, .95, .93, .85 * al); var gz := is_equal_approx(fposmod(gr, 15.0), 0) or is_equal_approx(fposmod(gr, 15.0), 15); Z.draw_line(Vector2(o.x + dx, 18 * S), Vector2(o.x + dx, (25 if gz else 22) * S), c, 1.3 * S)
		if gz: var n: String = {0: "N", 45: "NO", 90: "O", 135: "SO", 180: "S", 225: "SW", 270: "W", 315: "NW"}.get(int(gr), str(int(gr))); te.append([dx, n, c])
	Z.draw_colored_polygon(PackedVector2Array([Vector2(o.x - 6 * S, 6 * S), Vector2(o.x + 6 * S, 6 * S), Vector2(o.x, 14 * S)]), HELL)
	for x: Array in te: txt(Vector2(o.x + x[0], 41 * S), x[1], 14, x[2], 1) # gleiche Schriftgröße, damit alles in einem Zug gezeichnet wird
func _slots(a: Akteur) -> void:
	for i in 6:
		var c: Vector2 = knoepfe["s%d" % i][0]; var h := (Vector2(28, 28) if i == 0 else Vector2(39, 33)) * S; var x: Dictionary = {art = "hacke"} if i == 0 else a.slots[i - 1]; var an := a.platz == i and not sp.baut; if an: c.y -= 6 * S
		var rc := Rect2(c - h, h * 2); var art: String = x.get("art", ""); var fa := Color(.55, .60, .63); if Waffen.ist_waffe(art): fa = Waffen.STUFE[x.st][1]
		if art == "" and not an: Z.draw_rect(rc, Color(.05, .07, .08, .22)); Z.draw_rect(rc, Color(1, 1, 1, .10), false, 1.0 * S); continue # leere Plätze zurückhaltend
		Z.draw_rect(rc, Color(.05, .07, .08, .55)); if art != "" and i: verlauf(rc, Color(fa, .22 if Waffen.ist_waffe(art) else .08), Color(fa, .82 if Waffen.ist_waffe(art) else .25))
		if art == "hacke":
			var hb := Katalog.bild("hacke", a.sol.hacke_id)
			if hb: Z.draw_texture_rect(hb, Rect2(c - Vector2(21, 27) * S, Vector2(42, 54) * S), false)
		elif Waffen.ist_waffe(art): var wb: Texture2D = Katalog.lade("res://bilder/w_%s.png" % art); Z.draw_texture_rect(wb, Rect2(c + Vector2(-41, -29) * S, Vector2(82, 34) * S), false); txt(c + Vector2(35, 27) * S, str(x.mag), 17, HELL, 2); txt(c + Vector2(-35, 27) * S, str(a.vorrat[Waffen.W[art].mun]), 11, Color(HELL, .8))
		elif art != "": _ding(art, c + Vector2(0, -5) * S); txt(c + Vector2(35, 27) * S, str(x.n), 17, HELL, 2)
		Z.draw_rect(rc, HELL if an else Color(1, 1, 1, .20), false, (2.6 if an else 1.2) * S)
		if not G.touch and not G.pad: txt(rc.position + Vector2(5, 14) * S, str(i + 1), 11, MATT)
	if not sp.baut and a.platz > 0: # Name über den Plätzen
		var x := a.sl()
		if x.size():
			var nm: String = Waffen.W[x.art].name; if Waffen.ist_waffe(x.art): nm = Waffen.STUFE[x.st][0] + " • " + nm
			txt(Vector2(size.x - 20 * S, size.y - 98 * S) if not G.touch else Vector2(bx, size.y - 22 * S), nm, 14, Waffen.STUFE[x.st][1].lightened(.35) if x.has("st") else HELL, 2 if not G.touch else 1)
	if sp.baut:
		for i in 4: var c: Vector2 = knoepfe["b%d" % i][0]; var an: bool = sp.bau_t == ["w", "b", "r", "d"][i]; kasten(Rect2(c - Vector2(36, 34) * S, Vector2(72, 68) * S), Color(.10, .22, .34, .55) if an else Color(.05, .08, .11, .42), Color(.75, .9, 1, .95 if an else .25)); _bauteil(i, c, Color(.62, .84, 1.0) if an else Color(.45, .66, .82, .85)); if not G.touch: txt(c + Vector2(0, -40) * S, ([tn("RT"), tn("RB"), tn("LT"), tn("LB")] if G.pad else ["Q", "X", "C", "V"])[i], 12, MATT, 1)
	if not G.touch and sp.t < 40 or not G.touch and (sp.baut or sp.edit.size()) and bau_zeit < 25:
		if sp.baut or sp.edit.size(): bau_zeit += .016
		var hz := ""
		if G.pad:
			var w9 := [["RB", "Felder"], ["B", "Fertig"], ["RT", "Zurücksetzen"], ["X", "Drehen"]] if sp.edit.size() else ([["B", "Baumodus aus"], ["L3", "Editieren"], ["", "Kreuz runter Material"]] if sp.baut else [["B", "Bauen"], ["L3", "Editieren"], ["X", "Laden"], ["Y", "Hacke"], ["LB", "/"], ["RB", "Waffe"], ["", "Kreuz hoch Tanz"], ["", "Kreuz links Heilen"], ["", "Kreuz rechts Inventar"], ["", "Touchpad Karte"]]); for w8: Array in w9: hz += (tn(w8[0]) + " " + w8[1] + "   ") if w8[0] != "" else str(w8[1]) + "   "
		elif sp.edit.size(): hz = "RB Felder wählen   B Fertig   RT Zurücksetzen   X Drehen" if G.pad else "Linksklick Felder   F Fertig   Rechtsklick Zurücksetzen   R Drehen"
		elif sp.baut: hz = "B Baumodus aus   L3 Editieren   Kreuz runter Material" if G.pad else "Klick setzen   F Editieren   T Material   B Baumodus aus"
		else: hz = "B Bauen   L3 Editieren   X Laden   Y Hacke   LB/RB Waffe" if G.pad else "Q Wand   C Rampe   X Boden   V Dach   F Editieren   R Laden   E Nehmen   G Tanz   I Inventar"
		txt(Vector2(size.x * .5, 66 * S), hz, 12, MATT, 1)
func _bauteil(i: int, c: Vector2, f_: Color) -> void:
	var q := func(p: Array) -> void: 
		var v := PackedVector2Array()
		for x: Vector2 in p: v.append(c + x * S)
		var fl := f_; fl.a *= .28; Z.draw_colored_polygon(v, fl); v.append(v[0]); Z.draw_polyline(v, f_, 2 * S, true)
	match i:
		0: q.call([Vector2(-14, -16), Vector2(12, -21), Vector2(12, 16), Vector2(-14, 21)]); q.call([Vector2(12, -21), Vector2(17, -18), Vector2(17, 13), Vector2(12, 16)])
		1: q.call([Vector2(-24, 2), Vector2(0, -10), Vector2(24, 2), Vector2(0, 14)]); Z.draw_line(c + Vector2(-24, 6) * S, c + Vector2(0, 18) * S, f_, 2 * S, true); Z.draw_line(c + Vector2(0, 18) * S, c + Vector2(24, 6) * S, f_, 2 * S, true)
		2: q.call([Vector2(-22, 18), Vector2(-22, 10), Vector2(-10, 10), Vector2(-10, 1), Vector2(2, 1), Vector2(2, -8), Vector2(14, -8), Vector2(14, -17), Vector2(22, -17), Vector2(22, 18)])
		3: q.call([Vector2(-24, 12), Vector2(0, -18), Vector2(6, 20)]); q.call([Vector2(6, 20), Vector2(0, -18), Vector2(24, 8)])
func _ding(art: String, c: Vector2) -> void:
	if art == "verband": Z.draw_rect(Rect2(c - Vector2(15, 13) * S, Vector2(30, 26) * S), Color(.93, .93, .90)); Z.draw_rect(Rect2(c - Vector2(9, 3) * S, Vector2(18, 6) * S), Color(.85, .20, .16)); Z.draw_rect(Rect2(c - Vector2(3, 9) * S, Vector2(6, 18) * S), Color(.85, .20, .16))
	else:
		var v := PackedVector2Array()
		for q: Vector2 in [Vector2(-14, -13), Vector2(0, -17), Vector2(14, -13), Vector2(12, 6), Vector2(0, 17), Vector2(-12, 6)]: v.append(c + q * S)
		Z.draw_colored_polygon(v, Color(.25, .60, .95)); v.append(v[0]); Z.draw_polyline(v, Color(.75, .90, 1), 2 * S, true); Z.draw_line(c + Vector2(0, -12) * S, c + Vector2(0, 11) * S, Color(.75, .90, 1, .7), 2 * S)
func _fadenkreuz(M: Vector2, a: Akteur) -> void:
	var s := (7 + 420 * (float(Waffen.W[a.waffe].get("streu", 0.0)) * (.35 if a.zielen else 1.0) + a.streu * .012 + Vector2(a.velocity.x, a.velocity.z).length() * .0018)) * S; s = minf(s, 34 * S)
	for q: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: Z.draw_line(M + q * s, M + q * (s + 9 * S), Color(0, 0, 0, .4), 3.4 * S); Z.draw_line(M + q * s, M + q * (s + 9 * S), HELL, 1.7 * S)
	Z.draw_circle(M, 1.4 * S, HELL)
	if sp.hacke_da: Z.draw_arc(M, 13 * S, 0, TAU, 28, Color(0, 0, 0, .35), 3.2 * S, true); Z.draw_arc(M, 13 * S, 0, TAU, 28, Color(1, .80, .30), 1.7 * S, true) # Spitzhacke in Reichweite
func _hand(c: Vector2) -> void: Z.draw_line(c + Vector2(0, -11) * S, c + Vector2(0, 6) * S, HELL, 2.6 * S, true); Z.draw_polyline(PackedVector2Array([c + Vector2(-7, 0) * S, c + Vector2(0, 8) * S, c + Vector2(7, 0) * S]), HELL, 2.6 * S, true); Z.draw_line(c + Vector2(-9, 13) * S, c + Vector2(9, 13) * S, HELL, 2.6 * S, true)
func _patrone(c: Vector2, g: float) -> void:
	var d := Vector2(.707, .707) * g; var n := Vector2(.707, -.707) * g; var v := PackedVector2Array([c - d * 22 - n * 2, c - d * 14 - n * 7, c + d * 12 - n * 7, c + d * 12 + n * 7, c - d * 14 + n * 7, c - d * 22 + n * 2]); Z.draw_colored_polygon(v, HELL); Z.draw_colored_polygon(PackedVector2Array([c + d * 14 - n * 8, c + d * 18 - n * 8, c + d * 18 + n * 8, c + d * 14 + n * 8]), HELL)
func _mann(c: Vector2, p: Array, g := 1.0) -> void: # Strichfigur mit Volumen: [Kopf, dann Linienzüge]
	Z.draw_circle(c + (p[0] as Vector2) * S * g, 4.2 * S * g, HELL)
	for i in range(1, p.size()):
		var v := PackedVector2Array()
		for x: Vector2 in p[i]: v.append(c + x * S * g)
		Z.draw_polyline(v, HELL, 4 * S * g, true)
func _pfeil(c: Vector2, d: float) -> void: # hoch, runter oder Handbremse
	if d == 0: Z.draw_arc(c, 17 * S, 0, TAU, 32, HELL, 3 * S, true); txt(c + Vector2(0, 8) * S, "P", 21, HELL, 1); return
	Z.draw_polyline(PackedVector2Array([c + Vector2(-16, -d * 8) * S, c + Vector2(0, d * 10) * S, c + Vector2(16, -d * 8) * S]), HELL, 5 * S, true)
func _stick(_a: Akteur) -> void: # bewegt sich ständig, bleibt deshalb in der schnellen Ebene
	if pl.is_empty(): return
	var o := stick_0 if stick_an else pl.stick[0] as Vector2; Z.draw_circle(o, 74 * S, Color(.10, .11, .11, .22)); Z.draw_arc(o, 74 * S, 0, TAU, 60, Color(1, 1, 1, .38), 1.5 * S, true); var d := (stick_p - stick_0).limit_length(62 * S) if stick_an else Vector2.ZERO; Z.draw_circle(o + d, 30 * S, Color(.86, .88, .86, .38)); Z.draw_arc(o + d, 30 * S, 0, TAU, 40, Color(1, 1, 1, .5), 1.3 * S, true)
	for q: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: var n := q.orthogonal(); Z.draw_polyline(PackedVector2Array([o + q * 56 * S + n * 6 * S, o + q * 62 * S, o + q * 56 * S - n * 6 * S]), Color(1, 1, 1, .5), 1.8 * S, true)
func _touch(a: Akteur) -> void:
	if pl.is_empty(): return
	for n: String in knoepfe:
		if n in ["pause", "karte", "admin", "sack", "nimm", "s0", "s1", "s2", "s3", "s4", "s5", "l0", "l1", "l2", "l3", "l4", "l5", "l6", "l7", "l8", "l9", "t0", "t1", "t2", "t3", "t4", "t5", "tzu", "ende", "zusehen", "b0", "b1", "b2", "b3"]: continue
		var c := rund(n, n == "ziel" and a.zielen or n == "ducken" and a.ducken and not a.rutscht or n == "rutsch" and a.rutscht or n == "renn" and (G.E.renn or lauf_fest) or n == "bau" and sp.baut)
		match n:
			"feuer", "feuer2": 
				if sp.edit.size(): Z.draw_rect(Rect2(c - Vector2(12, 12) * S, Vector2(24, 24) * S), HELL, false, 3 * S); Z.draw_circle(c, 4 * S, HELL)
				elif sp.baut: _bauteil(["w", "b", "r", "d"].find(sp.bau_t), c, HELL)
				else: _patrone(c, S * (1.25 if n == "feuer" else .9))
			"ziel": Z.draw_arc(c, 15 * S, 0, TAU, 32, HELL, 2 * S, true); Z.draw_circle(c, 2 * S, HELL); for q: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: Z.draw_line(c + q * 8 * S, c + q * 21 * S, HELL, 2 * S, true)
			"sprung":
				if a.fz: _pfeil(c, -1.0 if a.fz.art == "kopter" else 0.0)
				elif a.modus != "boden":
					Z.draw_circle(c + Vector2(0, 19) * S, 5 * S, HELL); Z.draw_arc(c + Vector2(0, -2) * S, 24 * S, PI, TAU, 24, HELL, 3 * S, true); Z.draw_line(c + Vector2(-24, -2) * S, c + Vector2(24, -2) * S, HELL, 2 * S); for x: float in [-20.0, 0.0, 20.0]: Z.draw_line(c + Vector2(x, -2) * S, c + Vector2(0, 16) * S, HELL, 1.5 * S, true); Z.draw_circle(c + Vector2(0, 19) * S, 5 * S, HELL)
				else: _mann(c, [Vector2(5, -15), [Vector2(2, -8), Vector2(-2, 3)], [Vector2(-11, -2), Vector2(-3, -7), Vector2(4, -7), Vector2(11, -13)], [Vector2(-2, 3), Vector2(7, 6), Vector2(5, 15)], [Vector2(-2, 3), Vector2(-7, 9), Vector2(-14, 12)]])
			"ducken" when a.fz != null: _pfeil(c, 1.0)
			"ducken": _mann(c, [Vector2(1, -12), [Vector2(-1, -5), Vector2(-5, 4)], [Vector2(-1, -4), Vector2(9, -3)], [Vector2(-5, 4), Vector2(5, 4), Vector2(5, 14)], [Vector2(-5, 4), Vector2(-7, 13), Vector2(-14, 13)]], .95)
			"renn": # Läufer; mit Tempostrichen beim Sprinten, mit Punkt darüber beim Weiterlaufen ohne Finger
				_mann(c + Vector2(2, 0) * S, [Vector2(5, -14), [Vector2(2, -7), Vector2(-2, 3)], [Vector2(-8, -1), Vector2(-3, -6), Vector2(5, -5), Vector2(10, -1)], [Vector2(-2, 3), Vector2(6, 5), Vector2(3, 14)], [Vector2(-2, 3), Vector2(-7, 9), Vector2(-14, 8)]], .82)
				if G.E.renn: for y: float in [-9.0, -2.0, 5.0]: Z.draw_line(c + Vector2(-21, y) * S, c + Vector2(-13, y) * S, HELL, 2 * S, true)
				if lauf_fest: Z.draw_circle(c + Vector2(17, -14) * S, 4 * S, HELL)
			"rutsch": _mann(c, [Vector2(-12, -7), [Vector2(-9, -1), Vector2(-3, 8)], [Vector2(-8, 0), Vector2(-14, 8)], [Vector2(-3, 8), Vector2(6, 9), Vector2(16, 11)], [Vector2(-3, 8), Vector2(4, 1), Vector2(9, 9)]], .95)
			"laden": Z.draw_arc(c, 14 * S, -PI * .35, PI * 1.25, 28, HELL, 2.6 * S, true); Z.draw_colored_polygon(PackedVector2Array([c + Vector2(1, -19) * S, c + Vector2(13, -13) * S, c + Vector2(3, -5) * S]), HELL)
			"tanz": _mann(c, [Vector2(0, -14), [Vector2(-13, -13), Vector2(-7, -5), Vector2(0, -6), Vector2(8, -7), Vector2(14, -1)], [Vector2(0, -6), Vector2(1, 4)], [Vector2(-9, 14), Vector2(-6, 7), Vector2(1, 4), Vector2(9, 8), Vector2(7, 15)]], .9)
			"bau": Z.draw_line(c + Vector2(-12, 14) * S, c + Vector2(7, -7) * S, HELL, 3.6 * S, true); Z.draw_line(c + Vector2(0, -13) * S, c + Vector2(13, 0) * S, HELL, 7 * S, true); Z.draw_line(c + Vector2(13, 14) * S, c + Vector2(-9, -9) * S, HELL, 2.6 * S, true)
			"edit":
				if sp.edit.size(): Z.draw_polyline(PackedVector2Array([c + Vector2(-14, 1) * S, c + Vector2(-4, 12) * S, c + Vector2(15, -11) * S]), HELL, 4.5 * S, true)
				else:
					for x in 3: for y in 3: Z.draw_rect(Rect2(c + Vector2(-16 + x * 11, -16 + y * 11) * S, Vector2(9, 9) * S), HELL if not (x == 1 and y > 0) else Color(1, 1, 1, .22))
			"reset": Z.draw_arc(c, 13 * S, -PI * .8, PI * .75, 28, HELL, 2.8 * S, true); Z.draw_colored_polygon(PackedVector2Array([c + Vector2(-19, -9) * S, c + Vector2(-5, -9) * S, c + Vector2(-12, 3) * S]), HELL)
			"drehen": Z.draw_arc(c, 15 * S, PI * .1, PI * .95, 24, HELL, 2.8 * S, true); Z.draw_arc(c, 15 * S, PI * 1.1, PI * 1.95, 24, HELL, 2.8 * S, true); _bauteil(2, c, HELL)
			"mat": for q in 3: Z.draw_rect(Rect2(c + Vector2(-13 + q * 3, -11 + q * 8) * S, Vector2(20, 6) * S), [Color(.72, .56, .36), Color(.66, .32, .22), Color(.60, .63, .66)][q] if q == Bauten.ARTEN.find(sp.bau_art) else MATT)
# ---------- Inventar: ansehen, umsortieren, ablegen und Beute auswählen. Touch, Controller und Tastatur.
var sack := false; var swahl := "c0"; var sgriff := -1; var twahl := 0; var snah: Array = []; var xhalt := -1.0
func sack_auf() -> void:
	if not sp.ich.lebt or sp.ich.modus != "boden" or not ende_.is_empty(): return
	sp.edit_zu(); sp.baut = false; sp.bau_halt.clear(); sp.feuer = false; sp.ich.zielen = false; sack = true; sgriff = -1; stick_an = false; schau = {}; tanzwahl = false; snah = sp.nahes(); swahl = "n0" if snah.size() else "c%d" % maxi(0, sp.ich.platz - 1); _layout()
	if not G.touch: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func sack_zu() -> void:
	sack = false; sgriff = -1; _layout(); if not G.touch and not G.pad: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _sackplaetze() -> Dictionary:
	var k := {}; var n := snah.size(); var x0 := size.x * .5 - (150 * S if n else 0.0); var y0 := size.y * .5 - 96 * S
	for i in 5: k["c%d" % i] = [Vector2(x0 + (i - 2) * 116 * S, y0), 46 * S]
	for i in 7: k["c%d" % (5 + i)] = [Vector2(x0 + (i - 3) * 84 * S, y0 + 122 * S), 38 * S]
	for i in n: k["n%d" % i] = [Vector2(x0 + 462 * S, y0 + (i * 58 - 34) * S), 27 * S]
	k["sab"] = [Vector2(x0 - 190 * S, y0 + 226 * S), 30 * S]; k["sall"] = [Vector2(x0, y0 + 226 * S), 30 * S]; k["szu"] = [Vector2(x0 + 190 * S, y0 + 226 * S), 30 * S]; return k
func _sackding(n: String) -> Array: # [Art, Zahl, Stufe] an dieser Stelle, leer wenn nichts da ist
	if n[0] == "n": var i := int(n.substr(1)); return snah[i][3] if i < snah.size() else []
	var i := int(n.substr(1)); if i < 5: var x: Dictionary = sp.ich.slots[i]; return [x.art, x.get("mag", x.get("n", 1)), x.get("st", 0)] if x.size() else []
	if i < 9: var m: String = Waffen.MUN.keys()[i - 5]; return ["m:" + m, sp.ich.vorrat[m], 0]
	return [Bauten.ARTEN[i - 9], sp.ich.mat[Bauten.ARTEN[i - 9]], 0]
func sack_tat(n: String) -> void: # nehmen, zum Tauschen greifen, ablegen
	if n in ["sab", "sall"]:
		if swahl[0] != "c": return
		var i := int(swahl.substr(1))
		if i < 5: sp.wegwerfen_platz(i + 1); sgriff = -1
		else: sp.ablegen_vorrat(_sackding(swahl)[0], n == "sall")
		return
	if n[0] == "n":
		swahl = n; var i := int(n.substr(1)); if i < snah.size(): sp.nimm_nahes(snah[i]); snah = sp.nahes()
		if snah.is_empty(): swahl = "c0"
		else: swahl = "n%d" % mini(i, snah.size() - 1)
		return
	swahl = n; var i := int(n.substr(1))
	if i > 4: sgriff = -1
	elif sgriff < 0: sgriff = i if sp.ich.slots[i].size() else -1
	elif sgriff == i: sgriff = -1
	else: sp.tauschen(sgriff + 1, i + 1); sgriff = -1
func _sackschritt(r: Vector2) -> void: # Auswahl zum nächsten Feld in dieser Richtung
	if not knoepfe.has(swahl): swahl = "c0"
	var o: Vector2 = knoepfe[swahl][0]; var b := 1e9; var z := swahl
	for n: String in knoepfe:
		if not n[0] in ["c", "n"] or n == swahl: continue
		var d: Vector2 = knoepfe[n][0] - o; var l := d.dot(r); if l < 8 * S: continue
		var w := l + absf(d.dot(r.orthogonal())) * 2.2; if w < b: b = w; z = n
	swahl = z
var _sp_alt := Vector2.ZERO
func _sackpad(ed: Callable, l: Vector2) -> void:
	var r := Vector2.ZERO
	if ed.call(12): r = Vector2.UP
	elif ed.call(13): r = Vector2.DOWN
	elif ed.call(14): r = Vector2.LEFT
	elif ed.call(15): r = Vector2.RIGHT
	var s := Vector2.ZERO; if l.length() > .6: s = Vector2(signf(l.x), 0) if absf(l.x) > absf(l.y) else Vector2(0, signf(l.y))
	if s != _sp_alt and s != Vector2.ZERO: r = s
	_sp_alt = s; if r != Vector2.ZERO: _sackschritt(r)
	if ed.call(1) or ed.call(9): sack_zu()
	elif ed.call(0): sack_tat(swahl)
	elif ed.call(2): sack_tat("sab" if swahl[0] == "c" else swahl)
	elif ed.call(3): sack_tat("sall")
func _sackbild(M: Vector2) -> void:
	Z.draw_rect(Rect2(Vector2(-position.x, 0), Vector2(size.x + position.x * 2, size.y)), Color(.02, .03, .035, .66)); var x0 := size.x * .5 - (150 * S if snah.size() else 0.0); var y0 := size.y * .5 - 96 * S; gross(Vector2(x0, y0 - 84 * S), "INVENTAR", 30, HELL); var _m := M
	for n: String in knoepfe:
		var c: Vector2 = knoepfe[n][0]
		if n[0] == "s":
			var t: String = {sab = "Ablegen", sall = "Alles ablegen", szu = "Schließen"}[n]; var h := Vector2(88, 28) * S; Z.draw_rect(Rect2(c - h, h * 2), Color(.13, .17, .20, .95) if n != "szu" else Color(.42, .15, .13, .95)); Z.draw_rect(Rect2(c - h, h * 2), Color(1, 1, 1, .22), false, 1.3 * S); txt(c + Vector2(0, 6) * S, t + ("" if not G.pad else "  (" + tn({sab = "X", sall = "Y", szu = "B"}[n]) + ")"), 15, HELL, 1); continue
		var x := _sackding(n); var an := n == swahl
		if n[0] == "n":
			var r := Rect2(c - Vector2(118, 26) * S, Vector2(236, 52) * S); Z.draw_rect(r, Color(.10, .13, .15, .92)); Z.draw_rect(r, HELL if an else Color(1, 1, 1, .18), false, (2.6 if an else 1.2) * S); if x.is_empty(): continue
			_gegenstand(x[0], x[2], r.position + Vector2(46, 26) * S, .95); txt(r.position + Vector2(94, 24) * S, beute_name(x[0]), 15); txt(r.position + Vector2(94, 42) * S, Waffen.STUFE[x[2]][0] if Waffen.ist_waffe(x[0]) else "%d Stück" % x[1], 12, (Waffen.STUFE[x[2]][1] as Color).lightened(.3) if Waffen.ist_waffe(x[0]) else MATT); continue
		var i := int(n.substr(1)); var gr := (Vector2(54, 44) if i < 5 else Vector2(38, 40)) * S; if i == sgriff: c.y -= 9 * S
		var rc := Rect2(c - gr, gr * 2); Z.draw_rect(rc, Color(.09, .12, .14, .92)); Z.draw_rect(rc, Color(1, .80, .28) if i == sgriff else (HELL if an else Color(1, 1, 1, .18)), false, (3.0 if an or i == sgriff else 1.2) * S)
		if x.size(): _gegenstand(x[0], x[2], c - Vector2(0, (8 if i < 5 else 10) * S), 1.1 if i < 5 else 1.0); txt(c + Vector2(gr.x - 6 * S, gr.y - 6 * S), str(x[1]), 15, HELL if i < 5 or x[1] > 0 else MATT, 2)
		if i < 5: txt(c + Vector2(-gr.x + 6 * S, -gr.y + 15 * S), str(i + 1), 11, MATT)
	if snah.size(): txt(Vector2(x0 + 344 * S, y0 - 74 * S), "In Reichweite", 16, HELL)
	var g := _sackding(swahl); var hz := ""
	if sgriff >= 0: hz = "Jetzt den Platz wählen, mit dem getauscht wird"
	elif g.size(): hz = beute_name(g[0]) + ("  •  antippen zum Nehmen" if swahl[0] == "n" and G.touch else ("  •  " + tn("A") + " nimmt es" if swahl[0] == "n" and G.pad else ("  •  zum Tauschen zwei Plätze nacheinander wählen" if int(swahl.substr(1)) < 5 else "  •  Ablegen teilt eine Portion ab")))
	if hz != "": txt(Vector2(x0, y0 + 184 * S), hz, 14, MATT, 1)
# ---------- Geräusche sichtbar machen: Bögen rund um die Bildmitte zeigen, woher etwas kommt
var laute := {}
func laut_da(a: Akteur, p: Vector3, art: String) -> void:
	if not G.E.laute or a == sp.ich or a.team == sp.ich.team: return
	var d := p.distance_to(sp.ich.global_position); if d > (50.0 if art == "schuss" else 25.0): return
	laute["%d%s" % [a.id, art]] = {p = p, art = art, t = 1.0, d = d}
func _lautbild(M: Vector2) -> void:
	for k: String in laute:
		var l: Dictionary = laute[k]; var d: Vector3 = l.p - sp.ich.global_position; var w := atan2(d.x, -d.z) + sp.ich.gier - PI / 2; var schuss: bool = l.art == "schuss"; var e := Vector2(d.x, d.z).length(); var al: float = clampf(l.t * 1.8, 0, 1); var c := Color(1, .97, .92) if schuss else (Color(1, .16, .12) if e <= 15 else Color(1, .84, .16)); c.a = al
		var nah := 1.0 - clampf(e / (50.0 if schuss else 25.0), 0, 1); var R := (168 if schuss else 140) * S; var b := lerpf(.10, .24, nah); Z.draw_arc(M, R, w - b, w + b, 18, Color(0, 0, 0, .55 * al), (9 + 5 * nah) * S, true); Z.draw_arc(M, R, w - b, w + b, 18, c, (5 + 5 * nah) * S, true); var o := M + Vector2.from_angle(w) * (R + 24 * S); Z.draw_circle(o, 14 * S, Color(.04, .05, .06, .62 * al))
		if schuss: _patrone2(o, c)
		else: _sohle(o, c)
func _cockpit(a: Akteur, M: Vector2, u: float) -> void: # Tempo, Zustand, Höhe und Bedienung
	var f := a.fz; var o := Vector2(M.x, u - 64 * S); kasten(Rect2(o - Vector2(150, 34) * S, Vector2(300, 72) * S), Color(.04, .05, .06, .55)); txt(o + Vector2(-60, 10) * S, "%d" % int(f.velocity.length() * 3.6), 32, HELL, 2); txt(o + Vector2(-54, 10) * S, "km/h", 14, MATT)
	if f.art == "kopter": txt(o + Vector2(134, 8) * S, "%d m hoch" % int(maxf(0, f.hoehe())), 17, HELL, 2)
	else: txt(o + Vector2(134, 8) * S, Fahrzeug.ARTEN[f.art].name, 17, HELL, 2)
	var v: float = clampf(f.hp / float(Fahrzeug.ARTEN[f.art].hp), 0, 1); Z.draw_rect(Rect2(o + Vector2(-134, 20) * S, Vector2(268, 6) * S), Color(0, 0, 0, .5)); Z.draw_rect(Rect2(o + Vector2(-134, 20) * S, Vector2(268 * v, 6) * S), Color(.42, .78, .42) if v > .35 else Color(.88, .28, .18)); var t := ""
	if knoepfe.has("nimm"): var c := rund("nimm"); txt(c + Vector2(0, 5) * S, "Raus", 15, HELL, 1)
	if G.pad: t = tn("X") + " Aussteigen" if a.fz_i else ("%s Gas   %s Bremse   %s Handbremse   %s Aussteigen" % [tn("RT"), tn("LT"), tn("A"), tn("X")] if f.art == "quad" else "%s Steigen   %s Sinken   Stick Fliegen   %s Aussteigen" % [tn("RT"), tn("LT"), tn("X")])
	elif not G.touch: t = "E Aussteigen" if a.fz_i else ("W S Gas und Bremse   A D Lenken   Leertaste Handbremse   E Aussteigen" if f.art == "quad" else "Leertaste Steigen   Strg Sinken   W A S D Fliegen   E Aussteigen")
	if t != "": txt(Vector2(M.x, 66 * S), t, 13, MATT, 1)
func _sohle(o: Vector2, c: Color) -> void: # zwei Schuhabdrücke
	for s: float in [-1.0, 1.0]: var q := o + Vector2(s * 4.2, s * 2.4) * S; Z.draw_circle(q + Vector2(0, -3.4) * S, 2.9 * S, c); Z.draw_circle(q + Vector2(0, -.6) * S, 2.3 * S, c); Z.draw_circle(q + Vector2(0, 4.2) * S, 2.1 * S, c)
func _patrone2(o: Vector2, c: Color) -> void:
	Z.draw_rect(Rect2(o + Vector2(-2.6, -2) * S, Vector2(5.2, 9) * S), c); Z.draw_colored_polygon(PackedVector2Array([o + Vector2(-2.6, -3) * S, o + Vector2(0, -9) * S, o + Vector2(2.6, -3) * S]), c)
