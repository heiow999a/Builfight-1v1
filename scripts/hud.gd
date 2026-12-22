class_name Hud
extends Control
# Anzeige und Touch-Steuerung. Alles in einer Zeichenfläche mit festen Plätzen, nichts überlappt.
var sp: Spiel; var karte: TextureRect; var f: Font; var tips: Array = []; var hin := ""; var hin_t := 0.0; var plus_: Array = []; var tz := 0.0; var tz_kopf := false; var schadenszahl := 0.0; var rot := 0.0; var rot_w := 0.0; var knoepfe := {}; var gedr := {}; var stick := -1; var stick_0 := Vector2.ZERO; var stick_p := Vector2.ZERO; var schau := {}; var ende_ := {}; var pausiert := false; var ks: ShaderMaterial; var S := 1.0; var ln := 0.0; var naechst: Array = []
signal raus
const HELL := Color(.94, .95, .93); const MATT := Color(.94, .95, .93, .62); const BLAU := Color(.36, .68, .90); const GLAS := Color(.05, .06, .06, .40)
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; f = ThemeDB.fallback_font; karte = TextureRect.new(); karte.mouse_filter = MOUSE_FILTER_IGNORE; karte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; add_child(karte); karte.show_behind_parent = true; visible = false
func start(s: Spiel) -> void:
	sp = s; ende_ = {}; tips = []; visible = true; pausiert = false; gedr = {}; stick = -1; schau = {}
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
func _layout() -> void:
	var g := size; S = clampf(minf(g.y / 720.0, g.x / 1280.0), .5, 2.2); if G.touch: S *= 1.08
	var r := g.x; var u := g.y; var k := {}; var a := sp.ich; var luft := a.modus != "boden"
	var P := func(x: float, y: float, rad: float) -> Array: return [Vector2(x, y), rad]
	k["pause"] = P.call(r - 44 * S, 42 * S, 24 * S)
	if not ende_.is_empty(): knoepfe = {"ende": P.call(r * .5, u * .72, 60 * S)}; return
	if pausiert: knoepfe = {"weiter": P.call(r * .5 - 110 * S, u * .55, 60 * S), "raus": P.call(r * .5 + 110 * S, u * .55, 60 * S)}; return
	if G.touch:
		k["feuer"] = P.call(r - 172 * S, u - 214 * S, 56 * S); k["feuer2"] = P.call(64 * S, u - 330 * S, 40 * S); k["sprung"] = P.call(r - 56 * S, u - 226 * S, 40 * S); k["ducken"] = P.call(r - 56 * S, u - 134 * S, 36 * S); k["ziel"] = P.call(r - 62 * S, u - 326 * S, 40 * S)
		if luft: k = {"pause": k["pause"], "sprung": P.call(r - 120 * S, u - 220 * S, 54 * S)}
		else:
			k["bau"] = P.call(r - 172 * S, u - 340 * S, 42 * S)
			if sp.baut: k["form"] = P.call(r - 282 * S, u - 290 * S, 36 * S); k["mat"] = P.call(r - 282 * S, u - 200 * S, 36 * S)
			else: k["laden"] = P.call(r - 282 * S, u - 184 * S, 36 * S)
	if not luft:
		if sp.baut: for i in 4: k["b%d" % i] = P.call(r * .5 + (i - 1.5) * 84 * S, u - 58 * S, 38 * S)
		if not naechst.is_empty(): k["nimm"] = P.call(r * .5 + 200 * S, u * .56, 34 * S)
		k["s0"] = P.call(r - 382 * S, u - 48 * S, 30 * S); k["s1"] = P.call(r - 274 * S, u - 48 * S, 62 * S); k["s2"] = P.call(r - 118 * S, u - 48 * S, 62 * S)
		k["verband"] = P.call(300 * S, u - 46 * S, 26 * S); k["platte"] = P.call(362 * S, u - 46 * S, 26 * S)
	knoepfe = k
func _knopf(p: Vector2) -> String:
	var b := ""; var bd := 1e9
	for n: String in knoepfe: var k: Array = knoepfe[n]; var d := p.distance_to(k[0]); var ok: bool = d < float(k[1]) * 1.18 if not n in ["s1", "s2"] else absf(p.x - k[0].x) < k[1] * 1.15 and absf(p.y - k[0].y) < 40 * S; if ok and d < bd: bd = d; b = n
	return b
func _input(e: InputEvent) -> void:
	if not visible or sp == null or not is_instance_valid(sp) or sp.ich == null: return
	if e is InputEventScreenTouch:
		G.touch = true; var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			var n := _knopf(p)
			if n != "":
				gedr[e.index] = n; _tat(n, true)
				if n in ["feuer", "sprung"]: schau[e.index] = p
			elif p.x < size.x * .40 and stick < 0: stick = e.index; stick_0 = p; stick_p = p
			else: schau[e.index] = p
		else:
			if gedr.has(e.index): _tat(gedr[e.index], false); gedr.erase(e.index)
			if stick == e.index: stick = -1
			schau.erase(e.index)
	elif e is InputEventScreenDrag:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.index == stick: stick_p = p
		elif schau.has(e.index): var d: Vector2 = p - schau[e.index]; schau[e.index] = p; _drehen(d * .0052 / S)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _drehen(e.relative * .0022)
	elif e is InputEventMouseButton and not G.touch:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			if e.pressed:
				var n := _knopf(get_global_mouse_position())
				if n != "": _tat(n, true)
				elif ende_.is_empty() and not pausiert: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		match e.button_index:
			MOUSE_BUTTON_LEFT: sp.feuer = e.pressed
			MOUSE_BUTTON_RIGHT: if sp.baut and e.pressed: sp.umbauen() 
			MOUSE_BUTTON_WHEEL_UP: if e.pressed: sp.waehlen(1 if sp.ich.waffe != sp.ich.slots[0] else 2)
			MOUSE_BUTTON_WHEEL_DOWN: if e.pressed: sp.waehlen(0)
		if e.button_index == MOUSE_BUTTON_RIGHT: sp.ich.zielen = e.pressed and not sp.baut
	elif e is InputEventKey and not e.echo:
		sp.tasten[e.physical_keycode] = e.pressed; if not e.pressed: return
		match e.physical_keycode:
			KEY_SPACE: _tat("sprung", true)
			KEY_C, KEY_CTRL: sp.ich.ducken = not sp.ich.ducken
			KEY_R: if sp.baut: _tat("mat", true)
			KEY_E: _tat("nimm", true)
			KEY_Q: _tat("bau", true)
			KEY_F: _tat("form", true)
			KEY_1: sp.waehlen(0)
			KEY_2: sp.waehlen(1)
			KEY_3: sp.waehlen(2)
			KEY_4: sp.heilen("verband")
			KEY_5: sp.heilen("platte")
			KEY_Z, KEY_Y: sp.bau_an("w")
			KEY_X: sp.bau_an("b")
			KEY_V: sp.bau_an("r")
			KEY_G: sp.bau_an("d")
			KEY_ESCAPE: _tat("pause", true)
		if e.physical_keycode == KEY_R and not sp.baut: sp.laden()
func _drehen(d: Vector2) -> void: var k := G.empf * (.45 if sp.ich.zielen else 1.0); sp.ich.gier -= d.x * k; sp.ich.neig = clampf(sp.ich.neig - d.y * k, -1.35, 1.3)
func _tat(n: String, an: bool) -> void:
	var a := sp.ich
	if n in ["feuer", "feuer2"]: sp.feuer = an; return
	if not an: return
	match n:
		"sprung": a.spr = true
		"ducken": a.ducken = not a.ducken
		"ziel": a.zielen = not a.zielen
		"laden": sp.laden()
		"bau":
			if sp.baut: sp.baut = false
			else: sp.bau_an(sp.bau_t); a.zielen = false
		"form": sp.umbauen()
		"mat": sp.bau_art = Bauten.ARTEN[(Bauten.ARTEN.find(sp.bau_art) + 1) % 3]
		"nimm": sp.nehmen()
		"b0": sp.bau_an("w")
		"b1": sp.bau_an("b")
		"b2": sp.bau_an("r")
		"b3": sp.bau_an("d")
		"s0": sp.waehlen(0)
		"s1": sp.waehlen(1)
		"s2": sp.waehlen(2)
		"verband": sp.heilen("verband")
		"platte": sp.heilen("platte")
		"pause": pausiert = not pausiert; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"weiter": pausiert = false
		"raus", "ende": raus.emit()
func _process(dt: float) -> void:
	if not visible or sp == null or not is_instance_valid(sp) or sp.ich == null: return
	hin_t -= dt; tz -= dt; rot = maxf(0, rot - dt * 1.4); ln += dt
	if plus_.size(): plus_[1] -= dt; if plus_[1] < 0: plus_ = []
	for t: Array in tips: t[1] -= dt
	tips = tips.filter(func(t: Array) -> bool: return t[1] > 0); naechst = sp.naechstes() if sp.ich.lebt and sp.ich.modus == "boden" else []; _layout(); var w := Vector2.ZERO; var t := sp.tasten
	if stick >= 0:
		var d := (stick_p - stick_0) / (62 * S); w = d.limit_length(1.0); sp.ich.sprint = d.length() > 1.25 and d.y < -.7
	elif not G.args.has("auto"): w = Vector2(float(t.get(KEY_D, false) or t.get(KEY_RIGHT, false)) - float(t.get(KEY_A, false) or t.get(KEY_LEFT, false)), float(t.get(KEY_S, false) or t.get(KEY_DOWN, false)) - float(t.get(KEY_W, false) or t.get(KEY_UP, false))).limit_length(1); sp.ich.sprint = t.get(KEY_SHIFT, false)
	if not G.args.has("auto"): sp.ich.wunsch = w if not pausiert and ende_.is_empty() else Vector2.ZERO
	var R := 92 * S; karte.position = Vector2(20, 18) * S; karte.size = Vector2(R, R) * 2; var p := sp.ich.global_position; ks.set_shader_parameter("mitte", Vector2(p.x, p.z)); ks.set_shader_parameter("dreh", -sp.ich.gier); ks.set_shader_parameter("weite", 260.0 if sp.ich.modus != "boden" else 105.0); ks.set_shader_parameter("zone", Vector3(sp.zone.x, sp.zone.y, sp.zr if sp.modus != "bau" else 9999.0)); ks.set_shader_parameter("ziel", Vector3(sp.ziel_z.x, sp.ziel_z.y, sp.ziel_r if sp.modus == "br" else 9999.0)); queue_redraw()
# ---------- Zeichnen
func txt(p: Vector2, t: String, g: float, c := HELL, al := 0, b := 0.0) -> void:
	var gi := int(g * S); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; var x := p.x - (w * .5 if al == 1 else (w if al == 2 else 0.0)); draw_string_outline(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, int(3 * S), Color(0, 0, 0, .45 * c.a)); draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, c); var _b := b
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
		var vk := sp.kam; var kp := o.global_position + Vector3(0, 2.15, 0); if not vk.is_position_behind(kp): var s2 := vk.unproject_position(kp); txt(s2, "%s  %d m" % [o.anzeige, int(d.length())], 12, Color(.6, .95, .65, .9), 1)
	var st := ""
	if sp.modus == "br": var se := int(ceilf(maxf(0, sp.pt))); st = ("Sturm zieht: %d:%02d  •  %d übrig" if sp.zieht else "Sturm: %d:%02d  •  %d übrig") % [se / 60, se % 60, sp.lebend]
	elif sp.modus == "duell": st = "Runde %d" % sp.runde; for id: int in sp.siege: st += "  •  %s %d" % [("Du" if id == a.id else (sp.akt[id].anzeige if sp.akt.has(id) else "?")), sp.siege[id]]
	else: st = "Übung"
	var br := Rect2(20 * S, (24 + 184) * S, maxf(184 * S, f.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * S)).x + 18 * S), 26 * S); kasten(br); txt(br.position + Vector2(9, 18) * S, st, 14)
	_kompass(Vector2(r * .5, 0), a.gier)
	# Leben und Schild
	var L := Vector2(22 * S, u - 66 * S); kasten(Rect2(L - Vector2(6, 6) * S, Vector2(252, 52) * S), Color(.04, .05, .05, .36))
	for i in 2: var v := clampf((a.sch if i == 0 else a.hp) / 100, 0, 1); var o := L + Vector2(24, 4 + i * 21) * S; draw_rect(Rect2(o, Vector2(176, 9) * S), Color(0, 0, 0, .45)); draw_rect(Rect2(o, Vector2(176 * v, 9) * S), BLAU if i == 0 else (Color(.90, .91, .89) if v > .3 else Color(.82, .25, .18))); txt(o + Vector2(184, 10) * S, str(int(ceilf((a.sch if i == 0 else maxf(0, a.hp))))), 14)
	var s0 := L + Vector2(10, 8) * S; draw_polyline(PackedVector2Array([s0 + Vector2(-6, -5) * S, s0 + Vector2(0, -7) * S, s0 + Vector2(6, -5) * S, s0 + Vector2(5, 3) * S, s0 + Vector2(0, 7) * S, s0 + Vector2(-5, 3) * S, s0 + Vector2(-6, -5) * S]), BLAU, 1.8 * S, true); s0.y += 21 * S; draw_line(s0 - Vector2(6, 0) * S, s0 + Vector2(6, 0) * S, W, 3.4 * S); draw_line(s0 - Vector2(0, 6) * S, s0 + Vector2(0, 6) * S, W, 3.4 * S)
	if a.modus == "boden" and a.lebt and knoepfe.has("s0") and (not sp.baut or knoepfe.has("b0")): _slots(a)
	for i in tips.size(): txt(Vector2(r - 20 * S, (92 + yy * 46 + 14 + i * 20) * S), tips[i][0], 13, Color(1, 1, 1, clampf(tips[i][1], 0, .85)), 2)
	if a.lebt and a.modus == "boden" and not (a.zielen and a.waffe == "praezision" and not sp.baut): _fadenkreuz(M, a)
	elif a.lebt and a.zielen and a.waffe == "praezision": draw_arc(M, u * .47, 0, TAU, 96, Color(0, 0, 0, .96), u * .06, true); draw_rect(Rect2(0, 0, M.x - u * .47, u), Color.BLACK); draw_rect(Rect2(M.x + u * .47, 0, M.x, u), Color.BLACK); draw_line(Vector2(M.x - u * .47, M.y), Vector2(M.x + u * .47, M.y), Color(0, 0, 0, .8), 1.4 * S); draw_line(Vector2(M.x, 0), Vector2(M.x, u), Color(0, 0, 0, .8), 1.4 * S)
	if tz > 0: var c := Color(1, .35, .25) if tz_kopf else W; for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(M + q * 9 * S, M + q * 17 * S, c, 2.4 * S, true)
	if tz > 0: txt(M + Vector2(26, -14) * S, str(int(schadenszahl)), 17, Color(1, .82, .35) if tz_kopf else W)
	if plus_.size(): txt(M + Vector2(0, 96) * S, plus_[0], 16, W, 1)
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
		draw_rect(Rect2(Vector2.ZERO, g), Color(.03, .035, .035, .62)); var ti := "Pause"
		if not ende_.is_empty(): ti = ("Gewonnen" if ende_.sieg else "Niederlage") if sp.modus == "duell" else ("Sieg! Letztes Team" if ende_.sieg else "Platz %d" % (ende_.platz + 1)); txt(Vector2(M.x, u * .5), "Abschüsse: %d" % ende_.ab, 20, MATT, 1)
		txt(Vector2(M.x, u * .40), ti, 44, W, 1)
		for n: String in knoepfe: if n in ["ende", "weiter", "raus"]: var c := rund(n); txt(c + Vector2(0, 6) * S, {ende = "Lobby", weiter = "Weiter", raus = "Lobby"}[n], 17, W, 1)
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
		for i in 4: var c: Vector2 = knoepfe["b%d" % i][0]; var an: bool = sp.bau_t == ["w", "b", "r", "d"][i]; kasten(Rect2(c - Vector2(36, 34) * S, Vector2(72, 68) * S), Color(.10, .22, .34, .55) if an else Color(.05, .08, .11, .42), Color(.75, .9, 1, .95 if an else .25)); _bauteil(i, c, Color(.62, .84, 1.0) if an else Color(.45, .66, .82, .85)); if not G.touch: txt(c + Vector2(0, -40) * S, ["Z", "X", "V", "G"][i], 12, MATT, 1)
	elif not G.touch: txt(Vector2(size.x * .5, size.y - 20 * S), "Q Bauen   F Wand umbauen   R Laden   C Ducken   E Nehmen", 13, MATT, 1)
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
	var o := stick_0 if stick >= 0 else Vector2(150 * S, size.y - 200 * S); draw_circle(o, 74 * S, Color(.10, .11, .11, .22)); draw_arc(o, 74 * S, 0, TAU, 60, Color(1, 1, 1, .38), 1.5 * S, true); var d := (stick_p - stick_0).limit_length(62 * S) if stick >= 0 else Vector2.ZERO; draw_circle(o + d, 30 * S, Color(.86, .88, .86, .38)); draw_arc(o + d, 30 * S, 0, TAU, 40, Color(1, 1, 1, .5), 1.3 * S, true)
	for q: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: var n := q.orthogonal(); draw_polyline(PackedVector2Array([o + q * 56 * S + n * 6 * S, o + q * 62 * S, o + q * 56 * S - n * 6 * S]), Color(1, 1, 1, .5), 1.8 * S, true)
	for n: String in knoepfe:
		if n in ["pause", "nimm", "s0", "s1", "s2", "verband", "platte", "b0", "b1", "b2", "b3"]: continue
		var c := rund(n, n == "ziel" and a.zielen or n == "ducken" and a.ducken or n == "bau" and sp.baut)
		match n:
			"feuer", "feuer2": 
				if sp.baut: _bauteil(["w", "b", "r", "d"].find(sp.bau_t), c, HELL)
				else: _patrone(c, S * (1.25 if n == "feuer" else .9))
			"ziel": draw_arc(c, 15 * S, 0, TAU, 32, HELL, 2 * S, true); draw_circle(c, 2 * S, HELL); for q: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: draw_line(c + q * 8 * S, c + q * 21 * S, HELL, 2 * S, true)
			"sprung":
				if a.modus != "boden":
					draw_circle(c + Vector2(0, 19) * S, 5 * S, HELL); draw_arc(c + Vector2(0, -2) * S, 24 * S, PI, TAU, 24, HELL, 3 * S, true); draw_line(c + Vector2(-24, -2) * S, c + Vector2(24, -2) * S, HELL, 2 * S); for x: float in [-20.0, 0.0, 20.0]: draw_line(c + Vector2(x, -2) * S, c + Vector2(0, 16) * S, HELL, 1.5 * S, true); draw_circle(c + Vector2(0, 19) * S, 5 * S, HELL)
				else: _mann(c, [Vector2(5, -15), [Vector2(2, -8), Vector2(-2, 3)], [Vector2(-11, -2), Vector2(-3, -7), Vector2(4, -7), Vector2(11, -13)], [Vector2(-2, 3), Vector2(7, 6), Vector2(5, 15)], [Vector2(-2, 3), Vector2(-7, 9), Vector2(-14, 12)]])
			"ducken": _mann(c, [Vector2(1, -12), [Vector2(-1, -5), Vector2(-5, 4)], [Vector2(-1, -4), Vector2(9, -3)], [Vector2(-5, 4), Vector2(5, 4), Vector2(5, 14)], [Vector2(-5, 4), Vector2(-7, 13), Vector2(-14, 13)]], .95)
			"laden": draw_arc(c, 14 * S, -PI * .35, PI * 1.25, 28, HELL, 2.6 * S, true); draw_colored_polygon(PackedVector2Array([c + Vector2(1, -19) * S, c + Vector2(13, -13) * S, c + Vector2(3, -5) * S]), HELL)
			"bau": draw_line(c + Vector2(-12, 14) * S, c + Vector2(7, -7) * S, HELL, 3.6 * S, true); draw_line(c + Vector2(0, -13) * S, c + Vector2(13, 0) * S, HELL, 7 * S, true); draw_line(c + Vector2(13, 14) * S, c + Vector2(-9, -9) * S, HELL, 2.6 * S, true)
			"form": draw_rect(Rect2(c - Vector2(13, 13) * S, Vector2(26, 26) * S), HELL, false, 2.2 * S); draw_rect(Rect2(c + Vector2(-4, -3) * S, Vector2(8, 16) * S), HELL)
			"mat": for q in 3: draw_rect(Rect2(c + Vector2(-13 + q * 3, -11 + q * 8) * S, Vector2(20, 6) * S), [Color(.72, .56, .36), Color(.66, .32, .22), Color(.60, .63, .66)][q] if q == Bauten.ARTEN.find(sp.bau_art) else MATT)
