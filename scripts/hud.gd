class_name Hud
extends Control
# Anzeige und Touch-Steuerung. Alles in einer Zeichenfläche mit festen Plätzen, nichts überlappt.
var sp: Spiel; var karte: TextureRect; var f: Font; var tips: Array = []; var hin := ""; var hin_t := 0.0; var plus_: Array = []; var tz := 0.0; var tz_kopf := false; var schadenszahl := 0.0; var rot := 0.0; var rot_w := 0.0; var knoepfe := {}; var gedr := {}; var stick := -1; var stick_0 := Vector2.ZERO; var stick_p := Vector2.ZERO; var schau := {}; var ende_ := {}; var pausiert := false; var ks: ShaderMaterial; var S := 1.0; var ln := 0.0; var naechst: Array = []
signal raus
var adm: Adm; var gk: Grosskarte
static var ps := false # PlayStation-Controller: andere Tastennamen
static func tn(t: String) -> String: return {"A": "Kreuz", "B": "Kreis", "X": "Quadrat", "Y": "Dreieck", "LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2"}.get(t, t) if ps else t
const HELL := Color(.94, .95, .93); const MATT := Color(.94, .95, .93, .62); const BLAU := Color(.36, .68, .90); const GLAS := Color(.05, .06, .06, .40)
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; f = ThemeDB.fallback_font; karte = TextureRect.new(); karte.mouse_filter = MOUSE_FILTER_IGNORE; karte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; add_child(karte); karte.show_behind_parent = true; visible = false; gk = Grosskarte.new(self); add_child(gk)
func start(s: Spiel) -> void:
	sp = s; gk.visible = false; ende_ = {}; tips = []; visible = true; pausiert = false; gedr = {}; stick_an = false; edit_an = false; schau = {}; pb = []; rand_t = 0
	if ks == null:
		var sh := Shader.new(); sh.code = "shader_type canvas_item;\nuniform vec2 mitte; uniform float dreh; uniform float weite; uniform vec3 zone; uniform vec3 ziel;\nvoid fragment(){ vec2 p=(UV-.5)*2.; float r=length(p); float s=sin(dreh),c=cos(dreh); vec2 w=mitte+vec2(c*p.x+s*p.y,-s*p.x+c*p.y)*weite; vec3 k=texture(TEXTURE,w/768.+.5).rgb; if(max(abs(w.x),abs(w.y))>382.) k=vec3(.07,.08,.07); float a=length(p); float kegel=smoothstep(.55,.0,abs(p.x)/max(.02,-p.y))*step(p.y,0.)*smoothstep(.9,.0,r)*.22; k+=kegel; float dz=distance(w,zone.xy)-zone.z; k=mix(k,vec3(.30,.42,.58),step(0.,dz)*.45); float l=weite*.022; k=mix(k,vec3(.55,.75,.95),1.-smoothstep(l*.6,l,abs(dz))); float dw=abs(distance(w,ziel.xy)-ziel.z); k=mix(k,vec3(1.),1.-smoothstep(l*.4,l*.8,dw)); float rand=smoothstep(.965,.98,r); k=mix(k,vec3(.80,.82,.80),rand*.8); COLOR=vec4(k,(1.-smoothstep(.985,1.,r))*mix(.82,.9,rand)); }"
		ks = ShaderMaterial.new(); ks.shader = sh; karte.material = ks; karte.texture = kartenbild(sp.welt)
static func kartenbild(w: Welt) -> ImageTexture: # Straßen, Häuser, Wald und Höhen als Karte
	var im := Image.create(768, 768, false, Image.FORMAT_RGB8)
	for y in range(0, 768, 2):
		for x in range(0, 768, 2):
			var c := w.karte.get_pixel(x, y); var h := w.hoch(x - 384, y - 384); var h2 := w.hoch(x - 380, y - 380); var g := clampf(.5 + (h - h2) * .16, .25, .85); var b := Color(.23, .27, .18) * (.55 + g * .8); b = b.lerp(Color(.50, .46, .36), clampf(c.g, 0, 1) * .75); b = b.lerp(Color(.66, .66, .62), clampf(c.r * 1.3 - .2, 0, 1)); if absf(fposmod(h, 6.0) - 3.0) < .16: b = b.darkened(.22)
			for k in 4: im.set_pixel(x + (k & 1), y + (k >> 1), b)
	for ck: Vector2i in w.baum_ort: for p: Vector3 in w.baum_ort[ck]: im.fill_rect(Rect2i(int(p.x) + 383, int(p.z) + 383, 3, 3), Color(.13, .18, .10))
	for h in w.haeuser: var r := Rect2i(int(h.ort.x) + 384, int(h.ort.z) + 384, int(h.nx * G.T), int(h.nz * G.T)); im.fill_rect(r.grow(1), Color(.12, .12, .11)); im.fill_rect(r, Color(.80, .76, .68) if h.typ != "halle" else Color(.70, .62, .56))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func hinweis(t: String, d := 2.0) -> void: hin = t; hin_t = d
func meldung(t: String) -> void:
	tips.push_front([t, 5.0]); if tips.size() > 4: tips.pop_back()
func plus(t: String) -> void: plus_ = [t, 1.2]
func trefferzeichen(k: bool, s: float) -> void: tz = .22; tz_kopf = k; schadenszahl = s
func getroffen(von: Vector3) -> void: rot = 1.0; var d := von - sp.ich.global_position; rot_w = atan2(d.x, -d.z) + sp.ich.gier
func ende(s: bool, pl: int, a: int) -> void: ende_ = {sieg = s, platz = pl, ab = a}; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
# ---------- Eingabe
# Safari vergibt Finger-Nummern, die auch negativ sein können: deshalb eigene Merker statt Vergleich mit 0
var stick_an := false; var edit_finger := 0; var edit_an := false; var schau_faktor := 1.0
func _layout() -> void:
	var g := size; S = clampf(minf(g.y / 720.0, g.x / 1280.0), .5, 2.2); if G.touch: S *= 1.08
	var r := g.x; var u := g.y; var k := {}; var a := sp.ich; var luft := a.modus != "boden"; var P := func(x: float, y: float, rad: float) -> Array: return [Vector2(x, y), rad]
	k["pause"] = P.call(r - 44 * S, 42 * S, 24 * S); k["karte"] = P.call(112 * S, 110 * S, 92 * S)
	if not ende_.is_empty(): knoepfe = {"ende": P.call(r * .5, u * .72, 60 * S)}; return
	if pausiert: knoepfe = {"weiter": P.call(r * .5 - 160 * S, u * .55, 60 * S), "admin": P.call(r * .5, u * .55, 60 * S), "raus": P.call(r * .5 + 160 * S, u * .55, 60 * S), "auto": P.call(r * .5, u * .55 + 150 * S, 40 * S)}; return
	if G.a_ok(): k["admin"] = P.call(r - 104 * S, 42 * S, 24 * S)
	var ed := sp.edit.size() > 0
	if G.touch:
		k["feuer"] = P.call(r - 172 * S, u - 214 * S, 56 * S); k["feuer2"] = P.call(64 * S, u - 330 * S, 40 * S); k["sprung"] = P.call(r - 56 * S, u - 226 * S, 40 * S); k["ducken"] = P.call(r - 56 * S, u - 134 * S, 36 * S); k["ziel"] = P.call(r - 62 * S, u - 326 * S, 40 * S); k["edit"] = P.call(r - 282 * S, u - 290 * S, 42 * S)
		if luft: k = {"pause": k["pause"], "karte": k["karte"], "sprung": P.call(r - 120 * S, u - 220 * S, 54 * S)}
		elif ed:
			k.erase("ziel"); k["reset"] = P.call(r - 282 * S, u - 192 * S, 36 * S)
			if sp.bau.teile.has(sp.edit.k) and sp.bau.teile[sp.edit.k].typ == "r": k["drehen"] = P.call(r - 172 * S, u - 340 * S, 38 * S)
		else:
			k["bau"] = P.call(r - 172 * S, u - 340 * S, 42 * S)
			if sp.baut: k["mat"] = P.call(r - 282 * S, u - 192 * S, 36 * S)
			else: k["laden"] = P.call(r - 282 * S, u - 192 * S, 36 * S)
	if not luft:
		if sp.baut: for i in 4: k["b%d" % i] = P.call(r * .5 + (i - 1.5) * 84 * S, u - 58 * S, 38 * S)
		if not naechst.is_empty() and not ed: k["nimm"] = P.call(r * .5 + 200 * S, u * .56, 34 * S)
		k["s0"] = P.call(r - 382 * S, u - 48 * S, 30 * S); k["s1"] = P.call(r - 274 * S, u - 48 * S, 62 * S); k["s2"] = P.call(r - 118 * S, u - 48 * S, 62 * S); k["verband"] = P.call(300 * S, u - 46 * S, 26 * S); k["platte"] = P.call(362 * S, u - 46 * S, 26 * S)
	knoepfe = k
func _knopf(p: Vector2) -> String:
	var b := ""; var bd := 1e9
	for n: String in knoepfe:
		var k: Array = knoepfe[n]; var d := p.distance_to(k[0]); var ok: bool = d < float(k[1]) * 1.18 if not n in ["s1", "s2"] else absf(p.x - k[0].x) < k[1] * 1.15 and absf(p.y - k[0].y) < 40 * S
		if ok and d < bd: bd = d; b = n
	return b
func _bereit() -> bool: return visible and sp != null and is_instance_valid(sp) and sp.ich != null and (adm == null or not adm.visible) and not gk.visible
func _input(e: InputEvent) -> void:
	if not _bereit(): return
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
			gedr[i] = n; _tat(n, true)
			if n in ["feuer", "sprung"]: schau[i] = p
			return
		if sp.edit.size() and p.distance_to(Vector2(150 * S, size.y - 200 * S)) > 92 * S: # Finger direkt auf die Felder legen und ziehen
			sp.edit_zeiger = e.position
			if sp.edit_feld(false) >= 0: edit_an = true; edit_finger = i; sp.edit_finger(e.position); return
			sp.edit_zeiger = Vector2(-1, -1)
		if p.x < size.x * .42 and not stick_an: stick_an = true; stick = i; stick_0 = p; stick_p = p
		else: schau[i] = p
	else:
		if gedr.has(i): _tat(gedr[i], false); gedr.erase(i)
		if stick_an and stick == i: stick_an = false
		if edit_an and edit_finger == i: edit_an = false; sp.edit_finger(e.position); sp.edit_finger(Vector2(-1, -1))
		schau.erase(i)
func _wisch(e: InputEventScreenDrag) -> void:
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position; var i := e.index
	if stick_an and i == stick: stick_p = p
	elif edit_an and i == edit_finger: sp.edit_finger(e.position)
	elif schau.has(i): var d: Vector2 = p - schau[i]; schau[i] = p; _drehen(d * .0052 / S * _hilfe())
func _maus(e: InputEventMouseButton) -> void:
	G.pad = false
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if e.pressed:
			var n := _knopf(get_local_mouse_position())
			if n != "": _tat(n, true)
			elif ende_.is_empty() and not pausiert: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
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
	G.pad = false
	match e.physical_keycode:
		KEY_SPACE: _tat("sprung", true)
		KEY_CTRL: _tat("ducken", true)
		KEY_R: _tat("drehen" if sp.edit.size() or sp.baut else "laden", true)
		KEY_E: _tat("nimm", true)
		KEY_B: _tat("bau", true)
		KEY_F: _tat("edit", true)
		KEY_T: _tat("mat", true)
		KEY_K: _tat("admin", true)
		KEY_M: _tat("karte", true)
		KEY_1: sp.waehlen(0)
		KEY_2: sp.waehlen(1)
		KEY_3: sp.waehlen(2)
		KEY_4: sp.heilen("verband")
		KEY_5: sp.heilen("platte")
		KEY_Q: _bauart("w")
		KEY_X: _bauart("b")
		KEY_C: _bauart("r")
		KEY_V: _bauart("d")
		KEY_ESCAPE: _tat("pause", true)
func _bauart(t: String) -> void: sp.edit_zu(); sp.bau_an(t); sp.ich.zielen = false
func _naechste(r: int) -> void: # durch Hacke und Waffen blättern
	var l := [0]
	for i in 2: if sp.ich.slots[i] != "": l.append(i + 1)
	var j := 0 if sp.ich.waffe == "hacke" else sp.ich.slots.find(sp.ich.waffe) + 1; sp.waehlen(l[posmod(l.find(j) + r, l.size())])
func _hilfe() -> float: # Zielhilfe: bremst den Blick nahe am Gegner, zieht nie von selbst
	if not G.touch and not G.pad or sp.baut or sp.edit.size() or sp.ich.waffe == "hacke": return 1.0
	var b := 9.0
	for q in sp.gegner(): var d := q.global_position.distance_to(sp.ich.global_position); if d < 70: b = minf(b, sp._winkel(q.global_position + Vector3(0, 1.1, 0)) / maxf(1.2, 34.0 / maxf(d, 4)))
	return .5 if b < 1 else 1.0
func _drehen(d: Vector2) -> void: var k := G.empf * (.45 if sp.ich.zielen else 1.0); sp.ich.gier -= d.x * k; sp.ich.neig = clampf(sp.ich.neig - d.y * k, -1.35, 1.3)
func _tat(n: String, an: bool) -> void:
	var a := sp.ich
	if n in ["feuer", "feuer2"]:
		if sp.edit.size(): sp.edit_an_aus(an); sp.feuer = false; return
		sp.feuer = an
		if an and sp.baut and sp.edit.is_empty(): sp.bau_druck(sp.bau_t)
		return
	if n == "sprung": a.hoch_ = an
	if n in ["b0", "b1", "b2", "b3"]: # Bauteil antippen setzt es sofort, Halten baut weiter
		var bt: String = ["w", "b", "r", "d"][int(n[1])]
		if an: _bauart(bt); sp.bau_druck(bt); sp.bau_halt[bt] = true
		else: sp.bau_halt.erase(bt)
		return
	if not an: return
	match n:
		"sprung": a.spr = true
		"ducken": a.ducken = not a.ducken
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
		"karte": Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; gk.auf()
		"s0": sp.waehlen(0)
		"s1": sp.waehlen(1)
		"s2": sp.waehlen(2)
		"verband": sp.heilen("verband")
		"platte": sp.heilen("platte")
		"admin": sp.feuer = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; adm.auf()
		"auto": G.edit_auto = not G.edit_auto; G.sichern()
		"pause": pausiert = not pausiert; sp.feuer = false; sp.bau_halt.clear(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"weiter":
			pausiert = false
			if not G.touch and not G.pad: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		"raus", "ende": raus.emit()
# ---------- Controller, Belegung wie im bisherigen Spiel (Nummern nach Browser-Standard)
# 0 A, 1 B, 2 X, 3 Y, 4 LB, 5 RB, 6 LT, 7 RT, 8 View, 9 Menü, 10 L3, 11 R3, 12 hoch, 13 runter, 14 links, 15 rechts
const JOY := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, -1, -2, JOY_BUTTON_BACK, JOY_BUTTON_START, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
var pv: Array[bool] = []; var pb: Array[bool] = []; var pw := Vector2.ZERO; var b_seit := -1.0; var b_vor := false
static func pad_lesen() -> Dictionary: # {k: 16 Knöpfe, l, r}
	for j in Input.get_connected_joypads():
		var k: Array[bool] = []; var kn := Input.is_joy_known(j); var l := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y)); var r := Vector2(Input.get_joy_axis(j, JOY_AXIS_RIGHT_X), Input.get_joy_axis(j, JOY_AXIS_RIGHT_Y))
		for i in 16:
			if kn: k.append(Input.get_joy_axis(j, JOY_AXIS_TRIGGER_LEFT) > .3 if i == 6 else (Input.get_joy_axis(j, JOY_AXIS_TRIGGER_RIGHT) > .3 if i == 7 else Input.is_joy_button_pressed(j, JOY[i])))
			else: k.append(Input.is_joy_button_pressed(j, i as JoyButton))
		if k.has(true) or l.length() > .2 or r.length() > .2 or Input.get_connected_joypads().size() == 1: return {k = k, l = l, r = r, aktiv = k.has(true) or l.length() > .25 or r.length() > .25}
	return {}
var tp_alt := false
func _touchpad() -> bool: # im Browser liefert die Engine diese Taste nicht mit
	if OS.has_feature("web"): return JavaScriptBridge.eval("(function(){for(var p of navigator.getGamepads())if(p&&p.buttons[17]&&p.buttons[17].pressed)return true;return false})()", true) == true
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
		else: gk.pad(pb, g.l, dt)
		return
	if tf or pb[8] and not pv[8]: _tat("karte", true); return
	var ed := func(i: int) -> bool: return pb[i] and not pv[i]
	var los := func(i: int) -> bool: return pv[i] and not pb[i]
	if pb[10] and pb[11] and not (pv[10] and pv[11]): _tat("admin", true); return
	if not ende_.is_empty():
		if ed.call(0) or ed.call(1): _tat("ende", true)
		return
	if pausiert:
		if ed.call(0) or ed.call(9) or ed.call(1): _tat("weiter", true)
		elif ed.call(3): _tat("raus", true)
		elif ed.call(2): _tat("admin", true)
		return
	if ed.call(9): _tat("pause", true); return
	var a := sp.ich; var dz := .14; var l: Vector2 = g.l; var r: Vector2 = g.r
	if l.length() > dz: pw = l.normalized() * minf(1, (l.length() - dz) / (.92 - dz))
	if r.length() > dz: var m := pow(minf(1, (r.length() - dz) / (.95 - dz)), 1.7); var v := 3.5 * G.padx * (1.9 if sp.baut or sp.edit.size() else (.5 if a.zielen else 1.0)) * _hilfe(); var d := r.normalized() * m * v * dt; a.gier -= d.x; a.neig = clampf(a.neig - d.y * .75, -1.35, 1.3)
	a.hoch_ = pb[0]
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
		if ed.call(3): sp.waehlen(0 if a.waffe != "hacke" else (1 if a.slots[0] != "" else 2))
		if ed.call(2):
			if naechst.size(): sp.nehmen()
			else: sp.laden()
	if ed.call(13): _tat("mat", true)
	if ed.call(12): sp.heilen("verband")
	if ed.call(14): sp.heilen("platte")
	if ed.call(15): sp.nehmen()
func _rand() -> void: # Platz neben Kamera-Aussparung und Rundungen
	var l := 0.0
	if OS.has_feature("web"):
		var q: Variant = JavaScriptBridge.eval("(function(){var d=window.__sr;if(!d){d=document.createElement('div');d.style.cssText='position:fixed;visibility:hidden;padding-left:env(safe-area-inset-left);padding-right:env(safe-area-inset-right)';document.body.appendChild(d);window.__sr=d}var c=getComputedStyle(d);return Math.max(parseFloat(c.paddingLeft)||0,parseFloat(c.paddingRight)||0)/innerWidth})()", true)
		if q is float or q is int: l = float(q)
	elif OS.has_feature("mobile"):
		var a := DisplayServer.get_display_safe_area(); var w := DisplayServer.window_get_size(); if w.x > 0: l = maxf(a.position.x, w.x - a.end.x) / float(w.x)
	var x := clampf(l, 0, .1) * get_viewport_rect().size.x * .82; offset_left = x; offset_right = -x
var rand_t := 0.0
func _process(dt: float) -> void:
	if not visible or sp == null or not is_instance_valid(sp) or sp.ich == null: return
	rand_t -= dt
	if rand_t < 0: rand_t = 1.5; _rand()
	hin_t -= dt; tz -= dt; rot = maxf(0, rot - dt * 1.4); ln += dt
	if plus_.size():
		plus_[1] -= dt
		if plus_[1] < 0: plus_ = []
	for t: Array in tips: t[1] -= dt
	tips = tips.filter(func(t: Array) -> bool: return t[1] > 0); naechst = sp.naechstes() if sp.ich.lebt and sp.ich.modus == "boden" else []
	var offen := adm != null and adm.visible
	if not offen: _pad(dt)
	if not is_instance_valid(sp) or sp == null: return
	_layout(); var w := pw; var t := sp.tasten; var a := sp.ich
	if not G.args.has("auto"):
		if stick_an:
			var d := (stick_p - stick_0) / (58 * S); w = d.limit_length(1.0) if d.length() > .12 else Vector2.ZERO; a.sprint = d.length() > .85 and d.y < -.55
		elif pw.length() > 0: a.sprint = pw.length() > .9 and pw.y < -.6 and not a.zielen
		else:
			w = Vector2(float(t.get(KEY_D, false) or t.get(KEY_RIGHT, false)) - float(t.get(KEY_A, false) or t.get(KEY_LEFT, false)), float(t.get(KEY_S, false) or t.get(KEY_DOWN, false)) - float(t.get(KEY_W, false) or t.get(KEY_UP, false))).limit_length(1); a.sprint = t.get(KEY_SHIFT, false)
			if not G.touch and not G.pad: a.hoch_ = t.get(KEY_SPACE, false)
		a.wunsch = w if not pausiert and ende_.is_empty() and not offen and not gk.visible else Vector2.ZERO
	var R := 92 * S; karte.position = Vector2(20, 18) * S; karte.size = Vector2(R, R) * 2; var p := a.global_position; ks.set_shader_parameter("mitte", Vector2(p.x, p.z)); ks.set_shader_parameter("dreh", -a.gier); ks.set_shader_parameter("weite", 260.0 if a.modus != "boden" else 105.0); ks.set_shader_parameter("zone", Vector3(sp.zone.x, sp.zone.y, sp.zr if sp.modus != "bau" else 9999.0)); ks.set_shader_parameter("ziel", Vector3(sp.ziel_z.x, sp.ziel_z.y, sp.ziel_r if sp.modus == "br" else 9999.0)); queue_redraw()
# ---------- Zeichnen
func txt(p: Vector2, t: String, g: float, c := HELL, al := 0, b := 0.0) -> void:
	var gi := int(g * S); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; var x := p.x - (w * .5 if al == 1 else (w if al == 2 else 0.0)); draw_string_outline(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, int(3 * S), Color(0, 0, 0, .45 * c.a)); draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, c); var _b := b
func gk_nadel(q: Vector2, c: Color) -> void: draw_circle(q, 9 * S, Color(0, 0, 0, .5)); draw_circle(q, 7 * S, c); draw_circle(q, 2.6 * S, Color(.05, .05, .05))
func kasten(r: Rect2, c := GLAS, rand := Color(1, 1, 1, .0)) -> void:
	draw_rect(r, c); if rand.a > 0: draw_rect(r, rand, false, 1.6 * S)
func rund(n: String, aktiv := false) -> Vector2:
	var k: Array = knoepfe[n]; var c: Vector2 = k[0]; var r: float = k[1]; var g := gedr.values().has(n) or aktiv; draw_circle(c, r, Color(.10, .11, .11, .34) if not g else Color(.75, .78, .76, .34)); draw_arc(c, r, 0, TAU, 48, Color(.92, .94, .92, .55 if not g else .95), 1.5 * S, true); return c
func _draw() -> void:
	if sp == null or not is_instance_valid(sp) or sp.ich == null: return
	var g := size; var a := sp.ich; var r := g.x; var u := g.y; var M := g * .5; var W := HELL
	if rot > 0: # Trefferrichtung
		for i in 5: draw_rect(Rect2(Vector2.ONE * i * 7 * S, g - Vector2.ONE * i * 14 * S), Color(.55, .06, .04, .13 * rot), false, 8 * S)
		draw_arc(M, 120 * S, rot_w - PI / 2 - .35, rot_w - PI / 2 + .35, 20, Color(.85, .15, .1, rot), 7 * S, true)
	# Karte: Pfeil, Mitspieler, Sturm
	var Rk := 92 * S; var K := Vector2(20, 18) * S + Vector2(Rk, Rk); draw_colored_polygon(PackedVector2Array([K + Vector2(0, -9) * S, K + Vector2(6.5, 7) * S, K + Vector2(0, 3.5) * S, K + Vector2(-6.5, 7) * S]), W); var wt := 260.0 if a.modus != "boden" else 105.0
	var yy := 0
	for id: int in sp.akt:
		var o: Akteur = sp.akt[id]; if o == a or o.bot or o.team != a.team: continue
		var d := o.global_position - a.global_position; var q := Vector2(d.x, d.z).rotated(a.gier) / wt; q = q.limit_length(.92); draw_circle(K + q * Rk, 4.5 * S, Color(.35, .85, .45)); var bx := Rect2(r - 236 * S, (92 + yy * 46) * S, 216 * S, 38 * S); kasten(bx); txt(bx.position + Vector2(8, 15) * S, o.anzeige, 13); draw_rect(Rect2(bx.position + Vector2(8, 22) * S, Vector2(200, 4) * S), Color(0, 0, 0, .5)); draw_rect(Rect2(bx.position + Vector2(8, 22) * S, Vector2(200 * o.sch / 100, 4) * S), BLAU); draw_rect(Rect2(bx.position + Vector2(8, 29) * S, Vector2(200, 4) * S), Color(0, 0, 0, .5)); draw_rect(Rect2(bx.position + Vector2(8, 29) * S, Vector2(200 * maxf(0, o.hp) / 100, 4) * S), Color(.42, .72, .35)); yy += 1
		var vk := sp.kam; var kp := o.global_position + Vector3(0, 2.15, 0); if not vk.is_position_behind(kp): var s2 := vk.unproject_position(kp) - position; txt(s2, "%s  %d m" % [o.anzeige, int(d.length())], 12, Color(.6, .95, .65, .9), 1)
	var st := ""
	if sp.modus == "br": var se := int(ceilf(maxf(0, sp.pt))); st = ("Sturm zieht: %d:%02d  •  %d übrig" if sp.zieht else "Sturm: %d:%02d  •  %d übrig") % [se / 60, se % 60, sp.lebend]
	elif sp.modus == "duell": st = "Runde %d" % sp.runde; for id: int in sp.siege: st += "  •  %s %d" % [("Du" if id == a.id else (sp.akt[id].anzeige if sp.akt.has(id) else "?")), sp.siege[id]]
	else: st = "Übung"
	var br := Rect2(20 * S, (24 + 184) * S, maxf(184 * S, f.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * S)).x + 18 * S), 26 * S); kasten(br); txt(br.position + Vector2(9, 18) * S, st, 14)
	_kompass(Vector2(r * .5, 0), a.gier)
	for id: int in sp.marken: # Markierungen: Nadel in der Welt und auf der kleinen Karte
		var mc: Color = Spiel.MF[posmod(sp.akt.keys().find(id), 4)]; var mw: Vector2 = sp.marken[id]; var d2 := mw - Vector2(a.global_position.x, a.global_position.z); draw_circle(K + (d2.rotated(a.gier) / wt).limit_length(.93) * Rk, 5.5 * S, mc); var mp := Vector3(mw.x, sp.welt.hoch(mw.x, mw.y) + 3.0, mw.y)
		if not sp.kam.is_position_behind(mp): var ms := sp.kam.unproject_position(mp) - position; draw_line(ms, ms + Vector2(0, 26) * S, Color(mc, .7), 2.4 * S); gk_nadel(ms, mc); txt(ms + Vector2(0, -34) * S, "%d m" % int(d2.length()), 13, mc, 1)
	if G.a_ok() and adm and adm.aktiv_zahl() > 0: _admin(M)
	if knoepfe.has("admin") and not pausiert and ende_.is_empty(): var ca := rund("admin"); draw_polyline(PackedVector2Array([ca + Vector2(-9, -9) * S, ca + Vector2(0, -12) * S, ca + Vector2(9, -9) * S, ca + Vector2(8, 4) * S, ca + Vector2(0, 12) * S, ca + Vector2(-8, 4) * S, ca + Vector2(-9, -9) * S]), HELL, 2 * S, true)
	# Leben und Schild
	var L := Vector2(22 * S, u - 66 * S); kasten(Rect2(L - Vector2(6, 6) * S, Vector2(252, 52) * S), Color(.04, .05, .05, .36))
	for i in 2: var v := clampf((a.sch if i == 0 else a.hp) / 100, 0, 1); var o := L + Vector2(24, 4 + i * 21) * S; draw_rect(Rect2(o, Vector2(176, 9) * S), Color(0, 0, 0, .45)); draw_rect(Rect2(o, Vector2(176 * v, 9) * S), BLAU if i == 0 else (Color(.90, .91, .89) if v > .3 else Color(.82, .25, .18))); txt(o + Vector2(184, 10) * S, str(int(ceilf((a.sch if i == 0 else maxf(0, a.hp))))), 14)
	var s0 := L + Vector2(10, 8) * S; draw_polyline(PackedVector2Array([s0 + Vector2(-6, -5) * S, s0 + Vector2(0, -7) * S, s0 + Vector2(6, -5) * S, s0 + Vector2(5, 3) * S, s0 + Vector2(0, 7) * S, s0 + Vector2(-5, 3) * S, s0 + Vector2(-6, -5) * S]), BLAU, 1.8 * S, true); s0.y += 21 * S; draw_line(s0 - Vector2(6, 0) * S, s0 + Vector2(6, 0) * S, W, 3.4 * S); draw_line(s0 - Vector2(0, 6) * S, s0 + Vector2(0, 6) * S, W, 3.4 * S)
	if a.modus == "boden" and a.lebt and knoepfe.has("s0") and (not sp.baut or knoepfe.has("b0")): _slots(a)
	for i in tips.size(): txt(Vector2(r - 20 * S, (92 + yy * 46 + 14 + i * 20) * S), tips[i][0], 13, Color(1, 1, 1, clampf(tips[i][1], 0, .85)), 2)
	if a.lebt and a.modus == "boden" and not (a.zielen and a.waffe == "praezision" and not sp.baut): _fadenkreuz(M, a)
	elif a.lebt and a.zielen and a.waffe == "praezision": draw_arc(M, u * .47, 0, TAU, 96, Color(0, 0, 0, .96), u * .06, true); draw_rect(Rect2(-position.x, 0, M.x - u * .47 + position.x, u), Color.BLACK); draw_rect(Rect2(M.x + u * .47, 0, M.x, u), Color.BLACK); draw_line(Vector2(M.x - u * .47, M.y), Vector2(M.x + u * .47, M.y), Color(0, 0, 0, .8), 1.4 * S); draw_line(Vector2(M.x, 0), Vector2(M.x, u), Color(0, 0, 0, .8), 1.4 * S)
	if tz > 0: var c := Color(1, .35, .25) if tz_kopf else W; for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(M + q * 9 * S, M + q * 17 * S, c, 2.4 * S, true)
	if tz > 0: txt(M + Vector2(26, -14) * S, str(int(schadenszahl)), 17, Color(1, .82, .35) if tz_kopf else W)
	if sp.blick_t > 0: # Haltbarkeit des getroffenen Teils
		var lb := sp.bau.leben(sp.blick_teil)
		if lb.size() and not (sp.welt.fest.st.has(sp.blick_teil) and sp.welt.fest.st[sp.blick_teil].stark):
			var al := clampf(sp.blick_t * 2, 0, 1); var fr: float = lb[0] / lb[1]; var bo := Rect2(M + Vector2(-70, 42) * S, Vector2(140, 9) * S); draw_rect(bo.grow(2 * S), Color(0, 0, 0, .55 * al)); draw_rect(Rect2(bo.position, Vector2(bo.size.x * fr, bo.size.y)), Color(Color(.86, .30, .20).lerp(Color(.62, .84, 1.0), fr), al)); txt(M + Vector2(0, 66) * S, "%d / %d" % [int(lb[0]), int(lb[1])], 12, Color(HELL, al), 1)
	if plus_.size(): txt(M + Vector2(0, 92) * S, plus_[0], 16, W, 1)
	var tx := hin if hin_t > 0 else ""
	if a.modus == "fall": tx = "Freier Fall  •  " + ("Knopf" if G.touch else "Leertaste") + " öffnet den Schirm"
	elif a.modus == "gleit" and hin_t <= 0: tx = "Gleitflug  •  nach unten schauen sinkt schneller"
	if a.heilzeit > 0: tx = "Versorgen …  %.1f" % a.heilzeit
	if a.ladezeit > 0: draw_arc(M, 26 * S, -PI / 2, -PI / 2 + TAU * (1 - a.ladezeit / float(Waffen.W[a.waffe].get("laden", 1))), 40, W, 3 * S, true)
	if not a.lebt and ende_.is_empty(): tx = "Ausgeschaltet" + ("  •  Zuschauen: " + sp.zuschau.anzeige if sp.zuschau and is_instance_valid(sp.zuschau) and sp.zuschau.lebt else "")
	if tx != "": var w := f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * S)).x; var y := u * .80 if a.modus != "boden" else u * .70; kasten(Rect2(M.x - w * .5 - 14 * S, y - 22 * S, w + 28 * S, 34 * S), Color(.05, .06, .06, .55)); txt(Vector2(M.x, y), tx, 17, W, 1)
	if knoepfe.has("nimm"):
		var k: Array = knoepfe.nimm; var n := "Kiste öffnen"; if naechst[0] == "b": var art: String = sp.beute[naechst[1]].art; n = "Nehmen: " + (Waffen.W[art].name if Waffen.W.has(art) else {munition = "Munition", verband = "Verband", platte = "Schutzplatte", holz = "Holz"}.get(art, art)) as String
		var w := f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * S)).x; var c := rund("nimm"); _hand(c); kasten(Rect2(c + Vector2(42, -15) * S, Vector2(w + 16 * S, 28 * S))); txt(c + Vector2(50, 5) * S, n, 14)
		if not G.touch: txt(c + Vector2(0, -42) * S, "E", 13, MATT, 1)
	if G.touch and ende_.is_empty() and not pausiert: _touch(a)
	var p := rund("pause") if knoepfe.has("pause") else Vector2.ZERO
	if p != Vector2.ZERO: draw_rect(Rect2(p + Vector2(-7, -8) * S, Vector2(5, 16) * S), W); draw_rect(Rect2(p + Vector2(2, -8) * S, Vector2(5, 16) * S), W)
	if pausiert or not ende_.is_empty():
		draw_rect(Rect2(Vector2(-position.x, 0), Vector2(g.x + position.x * 2, g.y)), Color(.03, .035, .035, .62)); var ti := "Pause"
		if not ende_.is_empty(): ti = ("Gewonnen" if ende_.sieg else "Niederlage") if sp.modus == "duell" else ("Sieg! Letztes Team" if ende_.sieg else "Platz %d" % (ende_.platz + 1)); txt(Vector2(M.x, u * .5), "Abschüsse: %d" % ende_.ab, 20, MATT, 1)
		txt(Vector2(M.x, u * .40), ti, 44, W, 1)
		for n: String in knoepfe:
			if n in ["ende", "weiter", "raus", "admin"]:
				var c := rund(n); txt(c + Vector2(0, 6) * S, {ende = "Lobby", weiter = "Weiter", raus = "Lobby", admin = "Admin"}[n], 17, W, 1)
				if G.pad: txt(c + Vector2(0, 84) * S, {ende = "A", weiter = "A", raus = "Y", admin = "X"}[n], 15, MATT, 1)
			elif n == "auto": var c := rund(n, G.edit_auto); txt(c + Vector2(0, 6) * S, "An" if G.edit_auto else "Aus", 16, W, 1); txt(c + Vector2(56, 6) * S, "Editieren beim Loslassen bestätigen", 16, W)
func _admin(M: Vector2) -> void:
	var a := sp.ich; var kam := sp.kam; var rot_ := Color(1, .22, .16); var gr := Color(.30, .92, .48); var bis := G.az("espD")
	if G.adm.aim and G.adm.aimFovShow and a.lebt and not sp.baut and sp.edit.is_empty(): draw_arc(M, size.y * .5 * tan(deg_to_rad(minf(G.adm.aimFov, 150) * .5)) / tan(deg_to_rad(kam.fov * .5)), 0, TAU, 72, gr if sp.adm_ziel else Color(1, 1, 1, .5), 1.6 * S, true)
	if G.adm.esp:
		for q in sp.gegner():
			var d := q.global_position.distance_to(a.global_position); if d > bis or kam.is_position_behind(q.global_position): continue
			var f := kam.unproject_position(q.global_position) - position; var h := kam.unproject_position(q.global_position + Vector3(0, 1.95, 0)) - position; var ht := maxf(8, f.y - h.y); var br := ht * .48; var c := gr if sp.frei_sicht(q.global_position + Vector3(0, 1.3, 0)) else rot_
			if G.adm.line: draw_line(Vector2(M.x, size.y), f, Color(c, .6), 1.4 * S, true)
			if G.adm.box: draw_rect(Rect2(h.x - br * .5, h.y, br, ht), c, false, 1.8 * S)
			if G.adm.hp: draw_rect(Rect2(h.x - br * .5 - 7 * S, h.y, 3 * S, ht), Color(0, 0, 0, .6)); draw_rect(Rect2(h.x - br * .5 - 7 * S, h.y + ht * (1 - q.hp / 100), 3 * S, ht * q.hp / 100), Color(.35, .86, .45)); draw_rect(Rect2(h.x - br * .5 - 12 * S, h.y + ht * (1 - q.sch / 100), 3 * S, ht * q.sch / 100), BLAU)
			var tn := (q.anzeige if G.adm.name else "") + ("  %d m" % int(d) if G.adm.dist else ""); if tn != "": txt(h - Vector2(0, 6) * S, tn, 12, HELL, 1)
			if G.adm.wpn: txt(Vector2(h.x, f.y + 15 * S), Waffen.W[q.waffe].name, 11, MATT, 1)
		for id: int in sp.ferne:
			var p: Vector3 = sp.ferne[id].p + Vector3(0, 1, 0); var d := p.distance_to(a.global_position); if d > bis or kam.is_position_behind(p): continue
			var f := kam.unproject_position(p) - position; draw_rect(Rect2(f - Vector2(3, 6) * S, Vector2(6, 12) * S), rot_, false, 1.4 * S); if G.adm.dist: txt(f - Vector2(0, 9) * S, "%d m" % int(d), 10, MATT, 1)
	if G.adm.loot:
		for dd: Dictionary in [sp.kisten, sp.beute]:
			for k: int in dd:
				var o: Dictionary = dd[k]; var p: Vector3 = o.p; var d := p.distance_to(a.global_position); if d > minf(bis, 90) or o.get("auf", false) or kam.is_position_behind(p): continue
				txt(kam.unproject_position(p + Vector3(0, .6, 0)) - position, ("Kiste" if o.has("auf") else str(Waffen.W[o.art].name if Waffen.W.has(o.art) else o.art).capitalize()) + " %d m" % int(d), 11, Color(1, .82, .4) if o.has("auf") else Color(.75, .85, 1), 1)
	if G.adm.radar:
		var Rk := 92 * S; var K := Vector2(20, 18) * S + Vector2(Rk, Rk); var pk := []
		for q in sp.gegner(): pk.append(q.global_position)
		for id: int in sp.ferne: pk.append(sp.ferne[id].p)
		for p: Vector3 in pk: var q := Vector2(p.x - a.global_position.x, p.z - a.global_position.z).rotated(a.gier) / (260.0 if a.modus != "boden" else 105.0); if q.length() < .95: draw_circle(K + q * Rk, 3 * S, rot_)
	txt(Vector2(M.x, 64 * S), "ADMIN", 11, Color(gr, .9), 1)
func _kompass(o: Vector2, gier: float) -> void:
	var grad := fposmod(-rad_to_deg(gier), 360.0); var B := 270 * S
	for i in 24: var x := o.x - B + i * B / 12; var al := .34 * (1 - absf(i + .5 - 12) / 12); draw_rect(Rect2(roundf(x), 16 * S, roundf(x + B / 12) - roundf(x), 30 * S), Color(.06, .07, .07, al))
	for i in range(-14, 15):
		var w := (roundf(grad / 7.5) + i) * 7.5; var dx := (w - grad) * 4.6 * S; if absf(dx) > B: continue
		var al := 1 - pow(absf(dx) / B, 2); var gr := posmod(int(roundf(w * 10)), 3600) / 10.0; var c := Color(.94, .95, .93, .85 * al); var gz := is_equal_approx(fposmod(gr, 15.0), 0) or is_equal_approx(fposmod(gr, 15.0), 15); draw_line(Vector2(o.x + dx, 18 * S), Vector2(o.x + dx, (25 if gz else 22) * S), c, 1.3 * S)
		if gz: var n: String = {0: "N", 45: "NO", 90: "O", 135: "SO", 180: "S", 225: "SW", 270: "W", 315: "NW"}.get(int(gr), str(int(gr))); txt(Vector2(o.x + dx, 41 * S), n, 16 if not n.is_valid_int() else 11, c, 1)
	draw_colored_polygon(PackedVector2Array([Vector2(o.x - 6 * S, 6 * S), Vector2(o.x + 6 * S, 6 * S), Vector2(o.x, 14 * S)]), HELL)
func _slots(a: Akteur) -> void:
	for i in 3:
		var k: Array = knoepfe["s%d" % i]; var c: Vector2 = k[0]; var h := Vector2(30 if i == 0 else 74, 30) * S; var w := "hacke" if i == 0 else a.slots[i - 1]; var an := a.waffe == w and w != "" and not sp.baut; kasten(Rect2(c - h, h * 2), Color(.16, .17, .17, .52) if an else Color(.05, .06, .06, .36), Color(1, 1, 1, .85 if an else .18))
		if w != "": _waffenbild(w, c + (Vector2(0, -6) * S if i else Vector2.ZERO), S * (1.0 if i else .8), HELL if an else MATT)
		if i and w != "": txt(c + Vector2(66, 23) * S, "%d / %d" % [a.magazin.get(w, 0), a.vorrat[w]], 13, HELL if an else MATT, 2)
	for i in 2:
		var n: String = ["verband", "platte"][i]; var k: Array = knoepfe[n]; var c: Vector2 = k[0]; var v: int = a.dinge[n]; var cc := HELL if v > 0 else Color(1, 1, 1, .28); draw_circle(c, k[1], Color(.05, .06, .06, .36)); draw_arc(c, k[1], 0, TAU, 40, Color(1, 1, 1, .3 if v else .12), 1.3 * S, true)
		if i == 0: draw_line(c - Vector2(9, 0) * S, c + Vector2(9, 0) * S, cc, 5 * S); draw_line(c - Vector2(0, 9) * S, c + Vector2(0, 9) * S, cc, 5 * S)
		else: draw_polyline(PackedVector2Array([c + Vector2(-9, -8) * S, c + Vector2(9, -8) * S, c + Vector2(9, 5) * S, c + Vector2(0, 11) * S, c + Vector2(-9, 5) * S, c + Vector2(-9, -8) * S]), cc, 2.2 * S, true)
		txt(c + Vector2(20, 24) * S, str(v), 13, cc, 1)
	if sp.baut:
		var B := Vector2(size.x * .5, size.y - 128 * S)
		for i in 3: var n: String = Bauten.ARTEN[i]; var an := sp.bau_art == n; var c := B + Vector2((i - 1) * 62, 0) * S; kasten(Rect2(c - Vector2(28, 22) * S, Vector2(56, 44) * S), Color(.05, .06, .06, .42), Color(1, 1, 1, .8 if an else .15)); var fa := [Color(.72, .56, .36), Color(.66, .32, .22), Color(.60, .63, .66)][i] as Color; draw_rect(Rect2(c + Vector2(-15, -14) * S, Vector2(24, 5) * S), fa); draw_rect(Rect2(c + Vector2(-12, -8) * S, Vector2(24, 5) * S), fa.darkened(.15)); draw_rect(Rect2(c + Vector2(-9, -2) * S, Vector2(24, 5) * S), fa.darkened(.3)); txt(c + Vector2(0, 17) * S, str(a.mat[n]) if sp.modus != "bau" else "∞", 13, HELL, 1)
		for i in 4: var c: Vector2 = knoepfe["b%d" % i][0]; var an: bool = sp.bau_t == ["w", "b", "r", "d"][i]; kasten(Rect2(c - Vector2(36, 34) * S, Vector2(72, 68) * S), Color(.10, .22, .34, .55) if an else Color(.05, .08, .11, .42), Color(.75, .9, 1, .95 if an else .25)); _bauteil(i, c, Color(.62, .84, 1.0) if an else Color(.45, .66, .82, .85)); if not G.touch: txt(c + Vector2(0, -40) * S, ([tn("RT"), tn("RB"), tn("LT"), tn("LB")] if G.pad else ["Q", "X", "C", "V"])[i], 12, MATT, 1)
	if not G.touch:
		var hz := ""
		if G.pad:
			var w9 := [["RB", "Felder"], ["B", "Fertig"], ["RT", "Zurücksetzen"], ["X", "Drehen"]] if sp.edit.size() else ([["B", "Baumodus aus"], ["L3", "Editieren"], ["", "Kreuz runter Material"]] if sp.baut else [["B", "Bauen"], ["L3", "Editieren"], ["X", "Laden"], ["Y", "Hacke"], ["LB", "/"], ["RB", "Waffe"], ["", "Touchpad Karte"]]); for w8: Array in w9: hz += (tn(w8[0]) + " " + w8[1] + "   ") if w8[0] != "" else str(w8[1]) + "   "
		elif sp.edit.size(): hz = "RB Felder wählen   B Fertig   RT Zurücksetzen   X Drehen" if G.pad else "Linksklick Felder   F Fertig   Rechtsklick Zurücksetzen   R Drehen"
		elif sp.baut: hz = "B Baumodus aus   L3 Editieren   Kreuz runter Material" if G.pad else "Klick setzen   F Editieren   T Material   B Baumodus aus"
		else: hz = "B Bauen   L3 Editieren   X Laden   Y Hacke   LB/RB Waffe" if G.pad else "Q Wand   C Rampe   X Boden   V Dach   F Editieren   R Laden   E Nehmen"
		txt(Vector2(size.x * .5, size.y - 8 * S if not sp.baut else size.y - 176 * S), hz, 13, MATT, 1)
func _bauteil(i: int, c: Vector2, f_: Color) -> void:
	var q := func(p: Array) -> void: 
		var v := PackedVector2Array()
		for x: Vector2 in p: v.append(c + x * S)
		var fl := f_; fl.a *= .28; draw_colored_polygon(v, fl); v.append(v[0]); draw_polyline(v, f_, 2 * S, true)
	match i:
		0: q.call([Vector2(-14, -16), Vector2(12, -21), Vector2(12, 16), Vector2(-14, 21)]); q.call([Vector2(12, -21), Vector2(17, -18), Vector2(17, 13), Vector2(12, 16)])
		1: q.call([Vector2(-24, 2), Vector2(0, -10), Vector2(24, 2), Vector2(0, 14)]); draw_line(c + Vector2(-24, 6) * S, c + Vector2(0, 18) * S, f_, 2 * S, true); draw_line(c + Vector2(0, 18) * S, c + Vector2(24, 6) * S, f_, 2 * S, true)
		2: q.call([Vector2(-22, 18), Vector2(-22, 10), Vector2(-10, 10), Vector2(-10, 1), Vector2(2, 1), Vector2(2, -8), Vector2(14, -8), Vector2(14, -17), Vector2(22, -17), Vector2(22, 18)])
		3: q.call([Vector2(-24, 12), Vector2(0, -18), Vector2(6, 20)]); q.call([Vector2(6, 20), Vector2(0, -18), Vector2(24, 8)])
func _waffenbild(w: String, c: Vector2, s: float, k: Color) -> void: # Silhouetten
	var P := func(a: Array) -> void:
		var v := PackedVector2Array()
		for x: Vector2 in a: v.append(c + x * s)
		draw_colored_polygon(v, k)
	match w:
		"gewehr": P.call([Vector2(-52, -5), Vector2(-34, -5), Vector2(-34, 3), Vector2(-40, 9), Vector2(-52, 9)]); P.call([Vector2(-36, -3), Vector2(18, -5), Vector2(18, 3), Vector2(-36, 3)]); P.call([Vector2(-14, 3), Vector2(-8, 3), Vector2(-12, 14), Vector2(-18, 14)]); P.call([Vector2(0, 3), Vector2(8, 3), Vector2(13, 17), Vector2(5, 18)]); P.call([Vector2(18, -3), Vector2(52, -3), Vector2(52, -1), Vector2(18, -1)]); P.call([Vector2(-10, -11), Vector2(6, -11), Vector2(6, -6), Vector2(-10, -6)])
		"flinte": P.call([Vector2(-54, 1), Vector2(-24, -4), Vector2(-20, 2), Vector2(-52, 13)]); P.call([Vector2(-24, -5), Vector2(0, -5), Vector2(0, 3), Vector2(-20, 3)]); P.call([Vector2(0, -5), Vector2(54, -5), Vector2(54, -3), Vector2(0, -3)]); P.call([Vector2(4, -1), Vector2(26, -1), Vector2(26, 4), Vector2(4, 4)]); P.call([Vector2(0, -2), Vector2(44, -2), Vector2(44, 0), Vector2(0, 0)])
		"praezision": P.call([Vector2(-54, 0), Vector2(-22, -4), Vector2(16, -3), Vector2(16, 2), Vector2(-20, 3), Vector2(-52, 12)]); P.call([Vector2(16, -3), Vector2(54, -3), Vector2(54, -1), Vector2(16, -1)]); P.call([Vector2(-18, -10), Vector2(10, -10), Vector2(10, -6), Vector2(-18, -6)])
		"pistole": P.call([Vector2(-20, -9), Vector2(20, -9), Vector2(20, 0), Vector2(-20, 0)]); P.call([Vector2(-18, 0), Vector2(-6, 0), Vector2(-10, 17), Vector2(-21, 17)])
		"hacke": draw_line(c + Vector2(-12, 16) * s, c + Vector2(8, -10) * s, k, 3.5 * s, true); draw_arc(c + Vector2(-6, 10) * s, 26 * s, -PI * .52, -PI * .02, 18, k, 4 * s, true)
func _fadenkreuz(M: Vector2, a: Akteur) -> void:
	var s := (7 + 420 * (float(Waffen.W[a.waffe].streu) * (.35 if a.zielen else 1.0) + a.streu * .012 + Vector2(a.velocity.x, a.velocity.z).length() * .0018)) * S; s = minf(s, 34 * S)
	for q: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: draw_line(M + q * s, M + q * (s + 9 * S), Color(0, 0, 0, .4), 3.4 * S); draw_line(M + q * s, M + q * (s + 9 * S), HELL, 1.7 * S)
	draw_circle(M, 1.4 * S, HELL)
func _hand(c: Vector2) -> void: draw_line(c + Vector2(0, -11) * S, c + Vector2(0, 6) * S, HELL, 2.6 * S, true); draw_polyline(PackedVector2Array([c + Vector2(-7, 0) * S, c + Vector2(0, 8) * S, c + Vector2(7, 0) * S]), HELL, 2.6 * S, true); draw_line(c + Vector2(-9, 13) * S, c + Vector2(9, 13) * S, HELL, 2.6 * S, true)
func _patrone(c: Vector2, g: float) -> void:
	var d := Vector2(.707, .707) * g; var n := Vector2(.707, -.707) * g; var v := PackedVector2Array([c - d * 22 - n * 2, c - d * 14 - n * 7, c + d * 12 - n * 7, c + d * 12 + n * 7, c - d * 14 + n * 7, c - d * 22 + n * 2]); draw_colored_polygon(v, HELL); draw_colored_polygon(PackedVector2Array([c + d * 14 - n * 8, c + d * 18 - n * 8, c + d * 18 + n * 8, c + d * 14 + n * 8]), HELL)
func _mann(c: Vector2, p: Array, g := 1.0) -> void: # Strichfigur mit Volumen: [Kopf, dann Linienzüge]
	draw_circle(c + (p[0] as Vector2) * S * g, 4.2 * S * g, HELL)
	for i in range(1, p.size()):
		var v := PackedVector2Array()
		for x: Vector2 in p[i]: v.append(c + x * S * g)
		draw_polyline(v, HELL, 4 * S * g, true)
func _touch(a: Akteur) -> void:
	var o := stick_0 if stick_an else Vector2(150 * S, size.y - 200 * S); draw_circle(o, 74 * S, Color(.10, .11, .11, .22)); draw_arc(o, 74 * S, 0, TAU, 60, Color(1, 1, 1, .38), 1.5 * S, true); var d := (stick_p - stick_0).limit_length(62 * S) if stick_an else Vector2.ZERO; draw_circle(o + d, 30 * S, Color(.86, .88, .86, .38)); draw_arc(o + d, 30 * S, 0, TAU, 40, Color(1, 1, 1, .5), 1.3 * S, true)
	for q: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: var n := q.orthogonal(); draw_polyline(PackedVector2Array([o + q * 56 * S + n * 6 * S, o + q * 62 * S, o + q * 56 * S - n * 6 * S]), Color(1, 1, 1, .5), 1.8 * S, true)
	for n: String in knoepfe:
		if n in ["pause", "karte", "admin", "nimm", "s0", "s1", "s2", "verband", "platte", "b0", "b1", "b2", "b3"]: continue
		var c := rund(n, n == "ziel" and a.zielen or n == "ducken" and a.ducken or n == "bau" and sp.baut)
		match n:
			"feuer", "feuer2": 
				if sp.edit.size(): draw_rect(Rect2(c - Vector2(12, 12) * S, Vector2(24, 24) * S), HELL, false, 3 * S); draw_circle(c, 4 * S, HELL)
				elif sp.baut: _bauteil(["w", "b", "r", "d"].find(sp.bau_t), c, HELL)
				else: _patrone(c, S * (1.25 if n == "feuer" else .9))
			"ziel": draw_arc(c, 15 * S, 0, TAU, 32, HELL, 2 * S, true); draw_circle(c, 2 * S, HELL); for q: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: draw_line(c + q * 8 * S, c + q * 21 * S, HELL, 2 * S, true)
			"sprung":
				if a.modus != "boden":
					draw_circle(c + Vector2(0, 19) * S, 5 * S, HELL); draw_arc(c + Vector2(0, -2) * S, 24 * S, PI, TAU, 24, HELL, 3 * S, true); draw_line(c + Vector2(-24, -2) * S, c + Vector2(24, -2) * S, HELL, 2 * S); for x: float in [-20.0, 0.0, 20.0]: draw_line(c + Vector2(x, -2) * S, c + Vector2(0, 16) * S, HELL, 1.5 * S, true); draw_circle(c + Vector2(0, 19) * S, 5 * S, HELL)
				else: _mann(c, [Vector2(5, -15), [Vector2(2, -8), Vector2(-2, 3)], [Vector2(-11, -2), Vector2(-3, -7), Vector2(4, -7), Vector2(11, -13)], [Vector2(-2, 3), Vector2(7, 6), Vector2(5, 15)], [Vector2(-2, 3), Vector2(-7, 9), Vector2(-14, 12)]])
			"ducken": _mann(c, [Vector2(1, -12), [Vector2(-1, -5), Vector2(-5, 4)], [Vector2(-1, -4), Vector2(9, -3)], [Vector2(-5, 4), Vector2(5, 4), Vector2(5, 14)], [Vector2(-5, 4), Vector2(-7, 13), Vector2(-14, 13)]], .95)
			"laden": draw_arc(c, 14 * S, -PI * .35, PI * 1.25, 28, HELL, 2.6 * S, true); draw_colored_polygon(PackedVector2Array([c + Vector2(1, -19) * S, c + Vector2(13, -13) * S, c + Vector2(3, -5) * S]), HELL)
			"bau": draw_line(c + Vector2(-12, 14) * S, c + Vector2(7, -7) * S, HELL, 3.6 * S, true); draw_line(c + Vector2(0, -13) * S, c + Vector2(13, 0) * S, HELL, 7 * S, true); draw_line(c + Vector2(13, 14) * S, c + Vector2(-9, -9) * S, HELL, 2.6 * S, true)
			"edit":
				if sp.edit.size(): draw_polyline(PackedVector2Array([c + Vector2(-14, 1) * S, c + Vector2(-4, 12) * S, c + Vector2(15, -11) * S]), HELL, 4.5 * S, true)
				else:
					for x in 3: for y in 3: draw_rect(Rect2(c + Vector2(-16 + x * 11, -16 + y * 11) * S, Vector2(9, 9) * S), HELL if not (x == 1 and y > 0) else Color(1, 1, 1, .22))
			"reset": draw_arc(c, 13 * S, -PI * .8, PI * .75, 28, HELL, 2.8 * S, true); draw_colored_polygon(PackedVector2Array([c + Vector2(-19, -9) * S, c + Vector2(-5, -9) * S, c + Vector2(-12, 3) * S]), HELL)
			"drehen": draw_arc(c, 15 * S, PI * .1, PI * .95, 24, HELL, 2.8 * S, true); draw_arc(c, 15 * S, PI * 1.1, PI * 1.95, 24, HELL, 2.8 * S, true); _bauteil(2, c, HELL)
			"mat": for q in 3: draw_rect(Rect2(c + Vector2(-13 + q * 3, -11 + q * 8) * S, Vector2(20, 6) * S), [Color(.72, .56, .36), Color(.66, .32, .22), Color(.60, .63, .66)][q] if q == Bauten.ARTEN.find(sp.bau_art) else MATT)
