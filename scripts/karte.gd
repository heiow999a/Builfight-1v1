class_name Grosskarte
extends Control
# Große Karte als eigene Überlagerung (nicht Teil der Einstellungen). Tippen setzt oder löscht eine Markierung.
# Finger: ziehen und mit zwei Fingern zoomen. Maus: Rad und ziehen. Controller: linker Stick Zeiger, rechter Stick schieben, L1/R1 zoomen.
# Rechnung (Zoom, Grenzen, Tippen) steckt in Kartensicht, hier wird nur gezeichnet und Eingabe angenommen.
const RAHMEN := Color(.40, .68, .78, .95); const GRUND := Color(.045, .075, .098, .97)
var hud: Hud; var sicht := Kartensicht.new(); var zeiger := Vector2.ZERO; var alt: Array[bool] = []; var f: Font; var tf: Font
var fenster := Control.new(); var boden := ColorRect.new(); var baeume := MultiMeshInstance2D.new(); var bau := MeshInstance2D.new(); var sturm := ColorRect.new(); var linien := Control.new(); var rand := Control.new()
var plus := Rect2(); var minus := Rect2(); var kreuz := Rect2(); var tafel := Rect2(); var maus := false; var melder := ""; var melder_t := 0.0
func _init(h: Hud) -> void: hud = h
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false; mouse_filter = MOUSE_FILTER_STOP; f = load("res://bilder/text.ttf"); tf = load("res://bilder/titel.ttf"); z_index = 10
	for c: Control in [fenster, boden, sturm, linien, rand]: c.mouse_filter = MOUSE_FILTER_IGNORE
	fenster.clip_contents = true; add_child(fenster); fenster.add_child(boden); fenster.add_child(baeume); fenster.add_child(bau); fenster.add_child(sturm); fenster.add_child(linien); linien.set_anchors_and_offsets_preset(PRESET_FULL_RECT); boden.set_anchors_and_offsets_preset(PRESET_FULL_RECT); sturm.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(rand); rand.set_anchors_and_offsets_preset(PRESET_FULL_RECT); linien.draw.connect(_linien); rand.draw.connect(_rand)
# ---------- Auf und zu
func auf() -> void: # Spieleingaben beenden, damit nichts weiterläuft
	for i: int in hud.gedr.keys(): hud._tat(hud.gedr[i], false)
	hud.gedr.clear(); hud.sp.feuer = false; hud.sp.bau_halt.clear(); hud.sp.tasten.clear(); hud.stick_an = false; hud.edit_an = false; hud.schau = {}
	var i := hud.sp.ich; var o := Vector2.ZERO
	if i: i.wunsch = Vector2.ZERO; i.hoch_ = false; i.runter_ = false; if i.global_position.z < 900: o = Vector2(i.global_position.x, i.global_position.z)
	visible = true; alt = []; maus = false; melder = ""; _masse(); sicht.zurueck(o, 1.0); zeiger = o.clamp(Vector2(-Kartensicht.W, -Kartensicht.W), Vector2(Kartensicht.W, Kartensicht.W)); _stoffe(); _takt_bild()
func zu() -> void:
	if not visible: return
	visible = false; sicht.finger.clear(); hud.sp.tasten.clear(); hud.schau = {}
	if not G.touch and not G.pad and hud.ende_.is_empty() and not hud.pausiert and DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _masse() -> void:
	var S := hud.S; var g := minf(size.y - 100 * S, size.x * .62); var r := Rect2(((size - Vector2(g, g)) * .5 + Vector2(0, 32 * S)).round(), Vector2(g, g).round()); tafel = Rect2(r.position - Vector2(22, 74) * S, r.size + Vector2(44, 90) * S)
	sicht.feld = r; sicht.S = S; fenster.position = r.position; fenster.size = r.size; var k := Vector2(46, 42) * S
	plus = Rect2(r.end - k - Vector2(10, 10) * S, k); minus = Rect2(plus.position - Vector2(k.x + 8 * S, 0), k); kreuz = Rect2(Vector2(tafel.end.x - 50 * S, tafel.position.y + 8 * S), Vector2(42, 38) * S)
# ---------- Eingabe
func markiere(p: Vector2) -> void:
	if not sicht.auf_karte(p): return
	var s := hud.sp; var m: Vector2 = s.marken.get(Netz.ich(), Vector2.INF); var weg := m != Vector2.INF and (m - p).length() * sicht.mass() < 30.0 * hud.S
	s.tat_alle(["mark", Vector2.INF if weg else p]); s.ton.hier("nimm"); melder = "Markierung entfernt" if weg else "Markierung in %s" % Kartensicht.rasterfeld(p); melder_t = 2.2
func tipp(q: Vector2) -> void:
	if kreuz.grow(8 * hud.S).has_point(q) or not tafel.has_point(q): zu()
	elif plus.grow(4 * hud.S).has_point(q): sicht.stufe(1.6, sicht.feld.get_center())
	elif minus.grow(4 * hud.S).has_point(q): sicht.stufe(1 / 1.6, sicht.feld.get_center())
	elif sicht.feld.has_point(q): markiere(sicht.zu_welt(q))
func _gui_input(e: InputEvent) -> void:
	var z := Time.get_ticks_msec(); accept_event()
	if e is InputEventScreenTouch:
		if e.pressed: sicht.ab(e.index, e.position, z)
		else: if sicht.los(e.index, z): tipp(e.position)
	elif e is InputEventScreenDrag: sicht.zug(e.index, e.position)
	elif e is InputEventMagnifyGesture: sicht.setze_zoom(sicht.zoom * e.factor, e.position); sicht.ziel = sicht.zoom
	elif e is InputEventPanGesture: sicht.schiebe(-e.delta * 14.0)
	elif e is InputEventMouse and e.device != InputEvent.DEVICE_ID_EMULATION: _maus(e, z)
func _maus(e: InputEventMouse, z: int) -> void:
	if e is InputEventMouseMotion: if maus: sicht.zug(-99, e.position)
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			maus = b.pressed
			if b.pressed: sicht.ab(-99, b.position, z)
			else: if sicht.los(-99, z): tipp(b.position)
		elif b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: sicht.stufe(1.25 if b.button_index == MOUSE_BUTTON_WHEEL_UP else .8, b.position)
func _input(e: InputEvent) -> void: # Tasten gehören der Karte, solange sie offen ist
	if not visible or not e is InputEventKey: return
	var k := e as InputEventKey; get_viewport().set_input_as_handled()
	if not k.pressed: return
	match k.physical_keycode:
		KEY_M, KEY_ESCAPE: if not k.echo: zu()
		KEY_PLUS, KEY_KP_ADD, KEY_EQUAL: sicht.stufe(1.3, sicht.feld.get_center())
		KEY_MINUS, KEY_KP_SUBTRACT: sicht.stufe(1 / 1.3, sicht.feld.get_center())
func pad(k: Array[bool], l: Vector2, dt: float, r := Vector2.ZERO) -> void: # vom Hud je Bild gerufen
	if alt.size() != k.size(): alt = k; return
	if l.length() > .15: zeiger = (zeiger + l * l.length() * 560.0 * dt / sicht.zoom).clamp(Vector2(-Kartensicht.W, -Kartensicht.W), Vector2(Kartensicht.W, Kartensicht.W)); _zeiger_halten()
	if r.length() > .15: var vor := sicht.mitte; sicht.schiebe(-r * r.length() * sicht.feld.size.x * .9 * dt); zeiger += sicht.mitte - vor
	if k[5] or k[4]: sicht.setze_zoom(sicht.zoom * pow(2.6, dt * (1 if k[5] else -1)), sicht.zu_bild(zeiger)); sicht.ziel = sicht.zoom; _zeiger_halten()
	if k[0] and not alt[0] or k[2] and not alt[2]: markiere(zeiger)
	elif k[1] and not alt[1] or k[8] and not alt[8] or k[9] and not alt[9]: zu()
	alt = k
func _zeiger_halten() -> void: # Ausschnitt folgt dem Zeiger, bevor er den Rand erreicht
	var q := sicht.zu_bild(zeiger); var i := sicht.feld.grow(-sicht.feld.size.x * .14); sicht.schiebe(q.clamp(i.position, i.end) - q)
func _process(dt: float) -> void:
	if not visible: return
	if hud.sp == null or not is_instance_valid(hud.sp) or hud.sp.ich == null: visible = false; return
	melder_t = maxf(0, melder_t - dt); _masse(); sicht.takt(dt); _takt_bild()
# ---------- Bild
var _welt: Welt
func _stoffe() -> void: # Gelände als Schattenbild aus den Höhen, Bäume als ein Netz
	var w := hud.sp.welt; if _welt == w: return
	_welt = w; var h := Image.create_from_data(Welt.N, Welt.N, false, Image.FORMAT_RF, w.hoehe.to_byte_array()); h.convert(Image.FORMAT_RH); var m := ShaderMaterial.new(); m.shader = load("res://shaders/karte.gdshader")
	m.set_shader_parameter("hoehe", ImageTexture.create_from_image(h)); m.set_shader_parameter("karte", w.karte_tex); m.set_shader_parameter("rausch", Mats.rausch()); m.set_shader_parameter("groesse", Welt.GR); m.set_shader_parameter("punkte", float(Welt.N)); boden.material = m
	var li: PackedVector2Array = []; for k: Vector2i in w.baum_ort: for p: Vector3 in w.baum_ort[k]: li.append(Vector2(p.x, p.z))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_2D; mm.use_colors = true; var q := QuadMesh.new(); q.size = Vector2.ONE; mm.mesh = q; mm.instance_count = li.size()
	for i in li.size(): var z := fposmod(li[i].x * 1.37 + li[i].y * 2.11, 1.0); var t := 6.5 + 4.0 * z; mm.set_instance_transform_2d(i, Transform2D(Vector2(t, 0), Vector2(0, t), li[i])); mm.set_instance_color(i, Color(.10 + .05 * z, .17 + .06 * z, .09 + .03 * z, .85))
	baeume.multimesh = mm; var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([Color.WHITE, Color(.86, .9, .86), Color(1, 1, 1, 0)]); gr.offsets = PackedFloat32Array([0, .68, 1]); g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .5); g.fill_to = Vector2(1, .5); g.width = 24; g.height = 24; baeume.texture = g; var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = "shader_type canvas_item;\nuniform vec2 mitte; uniform float weite=632.; uniform vec3 zone; uniform vec3 ziel; uniform float px=1.;\nvoid fragment(){ vec2 w=mitte+(UV-.5)*2.*weite; float m=px*weite; float d=distance(w,zone.xy)-zone.z; float e=abs(distance(w,ziel.xy)-ziel.z); vec4 c=vec4(.24,.36,.62,.36*smoothstep(-m,m,d)); c=mix(c,vec4(.46,.72,1.,1.),1.-smoothstep(m*1.3,m*2.4,abs(d))); COLOR=mix(c,vec4(1.),1.-smoothstep(m*1.2,m*2.3,e)); }"; sm.shader = sh; sturm.material = sm; _bau_z = 0
var _bau_z := 0.0
func _bau_netz() -> void: # Flüsse, Straßen, Brücken und Häuser als ein Netz mit weichen Kanten: ein Zeichenaufruf. Neu nur, wenn sich der Zoom spürbar ändert
	var z := sicht.mass(); if _bau_z > 0 and maxf(z / _bau_z, _bau_z / z) < 1.25: return
	_bau_z = z; var v := PackedVector2Array(); var c := PackedColorArray(); var e := .75 / z; var S := hud.S
	var viereck := func(a: Vector2, b: Vector2, x: Vector2, y: Vector2, f: Color, g: Color) -> void: v.append_array(PackedVector2Array([a, b, x, b, y, x])); c.append_array(PackedColorArray([f, f, g, f, g, g]))
	var band := func(l: PackedVector2Array, br: float, f: Color) -> void:
		var q := PackedVector2Array(); var n := l.size(); var leer := Color(f, 0)
		for i in n: var d := (l[mini(i + 1, n - 1)] - l[maxi(i - 1, 0)]).normalized(); var k := 1.0 if i == 0 or i == n - 1 else 1.0 / maxf(.6, (l[i] - l[i - 1]).normalized().dot(d)); q.append(d.orthogonal() * k)
		var hb := br * .5
		for i in n - 1:
			var a := l[i]; var b := l[i + 1]; var p := q[i]; var r := q[i + 1]; viereck.call(a - p * (hb - e), b - r * (hb - e), a + p * (hb - e), b + r * (hb - e), f, f); viereck.call(a + p * (hb - e), b + r * (hb - e), a + p * (hb + e), b + r * (hb + e), f, leer); viereck.call(a - p * (hb - e), b - r * (hb - e), a - p * (hb + e), b - r * (hb + e), f, leer)
	var kasten := func(r: Rect2, f: Color) -> void: viereck.call(r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end, f, f)
	for t in 2: for l: Array in Welt.fluesse(): band.call(PackedVector2Array(l), [19.0, 15.5][t], [Color(.42, .39, .28), Color(.115, .315, .46)][t])
	var ti := Geometry2D.triangulate_polygon(PackedVector2Array(Gebiete.SEE)); for i in ti: v.append(Gebiete.SEE[i]); c.append(Color(.115, .315, .46))
	var ring := PackedVector2Array(Gebiete.SEE); ring.append(ring[0]); band.call(ring, 3.0, Color(.42, .39, .28))
	for t in 2: # erst der dunkle Rand, dann der Belag
		for q: Array in Welt.strassen():
			var l := PackedVector2Array(); for p: Array in q[2]: l.append(Vector2(p[0], p[1]))
			band.call(l, maxf(float(q[1]), (3.6 if q[0] == 0 else 2.6) * S / z) + (2.6 * S / z if t == 0 else 0.0), Color(.09, .10, .08) if t == 0 else (Color(.80, .80, .77) if q[0] == 0 else Color(.63, .58, .46)))
	for p: Vector2 in _welt.bruecken: var g := maxf(5.5, 3.6 * S / z); kasten.call(Rect2(p, Vector2.ZERO).grow(g + 1.2 * S / z), Color(.12, .16, .18)); kasten.call(Rect2(p, Vector2.ZERO).grow(g), Color(.93, .93, .90))
	for h in _welt.haeuser: var r := Rect2(h.ort.x, h.ort.z, h.nx * G.T, h.nz * G.T); var f := {halle = Color(.72, .70, .68), lager = Color(.80, .70, .60), schuppen = Color(.62, .56, .48), huette = Color(.66, .58, .48)}.get(h.typ, Color(.93, .90, .84)) as Color; kasten.call(Rect2(r.position + Vector2(2, 2.2) * S / z, r.size).grow(1.0 * S / z), Color(.05, .06, .05, .5)); kasten.call(r.grow(1.0 * S / z), Color(.16, .15, .13)); kasten.call(r, f)
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_COLOR] = c; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); bau.mesh = am
func _takt_bild() -> void:
	var m := boden.material as ShaderMaterial; if m: m.set_shader_parameter("mitte", sicht.mitte); m.set_shader_parameter("weite", Kartensicht.W / sicht.zoom)
	var z := sicht.mass(); baeume.position = sicht.zu_bild(Vector2.ZERO) - sicht.feld.position; baeume.scale = Vector2(z, z); _bau_netz(); bau.position = baeume.position; bau.scale = baeume.scale; var br := hud.sp.modus == "br"; sturm.visible = br
	if br: var q := sturm.material as ShaderMaterial; q.set_shader_parameter("mitte", sicht.mitte); q.set_shader_parameter("weite", Kartensicht.W / sicht.zoom); q.set_shader_parameter("zone", Vector3(hud.sp.zone.x, hud.sp.zone.y, hud.sp.zr)); q.set_shader_parameter("ziel", Vector3(hud.sp.ziel_z.x, hud.sp.ziel_z.y, hud.sp.ziel_r)); q.set_shader_parameter("px", 1.6 * hud.S / sicht.feld.size.x)
	queue_redraw(); linien.queue_redraw(); rand.queue_redraw()
func _draw() -> void: # Verdunkelung und Tafel
	var S := hud.S; draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .03, .04, .42)); draw_style_box(_kasten(GRUND, Color(.30, .52, .62, .55), 10), tafel)
	var a := tafel; var n := 26.0 * S; for q: Array in [[a.position, Vector2(1, 0), Vector2(0, 1)], [Vector2(a.end.x, a.position.y), Vector2(-1, 0), Vector2(0, 1)], [a.end, Vector2(-1, 0), Vector2(0, -1)], [Vector2(a.position.x, a.end.y), Vector2(1, 0), Vector2(0, -1)]]: # leuchtende Ecken
		var o: Vector2 = q[0] + (q[1] + q[2]) * -1.5 * S; draw_polyline(PackedVector2Array([o + q[2] * n, o + q[2] * 7 * S, o + q[1] * 7 * S, o + q[1] * n]), Color(.62, .92, 1.0), 3 * S, true)
	var mx := a.get_center().x; var y := a.position.y; var b := 178.0 * S; draw_polyline(PackedVector2Array([Vector2(mx - b - 62 * S, y + 6 * S), Vector2(mx - b, y + 6 * S), Vector2(mx - b + 26 * S, y + 38 * S), Vector2(mx + b - 26 * S, y + 38 * S), Vector2(mx + b, y + 6 * S), Vector2(mx + b + 62 * S, y + 6 * S)]), Color(RAHMEN, .55), 1.6 * S, true)
func _kasten(c: Color, r: Color, ru := 6.0) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.border_color = r; s.set_border_width_all(maxi(1, roundi(1.4 * hud.S))); s.set_corner_radius_all(int(ru * hud.S)); return s
func _linien() -> void: # alles im Kartenausschnitt, scharf in jeder Vergrößerung
	var s := hud.sp; if s == null or s.ich == null: return
	var S := hud.S; var L := linien; var z := sicht.mass(); var o := sicht.feld.position; var B := func(p: Vector2) -> Vector2: return sicht.zu_bild(p) - o
	for i in range(1, 7): var x: float = -Kartensicht.W + i * 2 * Kartensicht.W / 7; var a: Vector2 = B.call(Vector2(x, x)); L.draw_line(Vector2(a.x, 0), Vector2(a.x, sicht.feld.size.y), Color(.8, .9, .85, .13), 1); L.draw_line(Vector2(0, a.y), Vector2(sicht.feld.size.x, a.y), Color(.8, .9, .85, .13), 1)
	if s.modus == "br": # kürzester Weg in die Zone; Sturm und Kreise malt der Shader davor
		var p2 := Vector2(s.ich.global_position.x, s.ich.global_position.z); if s.ich.global_position.z < 900 and p2.distance_to(s.ziel_z) > s.ziel_r: L.draw_dashed_line(B.call(p2), B.call(s.ziel_z + (p2 - s.ziel_z).normalized() * s.ziel_r), Color(1, 1, 1, .8), 2 * S, 8 * S, true)
	if s.auftakt and s.auftakt.phase in ["insel", "flug"]: # Flugbahn
		var p1: Vector2 = B.call(Vector2(s.auftakt.a.x, s.auftakt.a.z)); var p2: Vector2 = B.call(Vector2(s.auftakt.b.x, s.auftakt.b.z)); L.draw_line(p1, p2, Color(1, .80, .28), 4 * S, true); var d := (p2 - p1).normalized() * 17 * S
		for i in 3: var e := p1.lerp(p2, .3 + .2 * i); L.draw_colored_polygon(PackedVector2Array([e, e - d + d.orthogonal() * .6, e - d - d.orthogonal() * .6]), Color(1, .80, .28))
	for x: Array in Welt.ORTE: # Namen am Rand rücken nach innen, solange der Ort im Bild ist
		var g := (19 if x[3] >= 70 else 15) * S * lerpf(1.0, 1.25, clampf((sicht.zoom - 1) / 3, 0, 1)); var hb := f.get_string_size(x[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(g)).x * .5 + 5 * S; var q: Vector2 = B.call(Vector2(x[1], x[2] - x[4] - 5)); var m: Vector2 = B.call(Vector2(x[1], x[2])); if Rect2(Vector2.ZERO, sicht.feld.size).has_point(m): q = q.clamp(Vector2(hb, g + 2 * S), sicht.feld.size - Vector2(hb, 4 * S))
		_txt(L, q, x[0], g, Color(1, .95, .74) if x[3] >= 70 else Color(1, .99, .94))
	var n := 0
	for id: int in s.akt:
		var a: Akteur = s.akt[id]; if a.bot or a.team != s.ich.team and a != s.ich: continue
		var q: Vector2 = B.call(Vector2(a.global_position.x, a.global_position.z)); var ich := a == s.ich; var c: Color = Color.WHITE if ich else Spiel.MF[n % 4]; n += 1
		if a.global_position.z > 900: continue
		var d := Vector2(0, -1).rotated(-a.gier); L.draw_circle(q, 15 * S, Color(c, .22)); var pf := PackedVector2Array([q + d * 15 * S, q + d.rotated(2.45) * 12 * S, q - d * 4 * S, q + d.rotated(-2.45) * 12 * S]); L.draw_colored_polygon(pf, c); pf.append(pf[0]); L.draw_polyline(pf, Color(.05, .07, .08, .9), 1.6 * S, true)
		if not ich: _txt(L, q + Vector2(0, 29 * S), a.anzeige, 14 * S, Color.WHITE)
	for id: int in s.marken: _nadel(L, B.call(s.marken[id]), S, Spiel.MF[posmod(s.akt.keys().find(id), 4)])
	if G.pad: var q: Vector2 = B.call(zeiger); L.draw_arc(q, 14 * S, 0, TAU, 32, Color.WHITE, 2.4 * S, true); for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: L.draw_line(q + v * 8 * S, q + v * 22 * S, Color.WHITE, 2 * S, true)
func _rand() -> void: # Kopfzeile, Raster, Knöpfe, Hinweis
	var s := hud.sp; if s == null or s.ich == null: return
	var S := hud.S; var R := rand; var r := sicht.feld; var mx := tafel.get_center().x; R.draw_rect(r, Color(.55, .75, .80, .65), false, 1.4 * S)
	_txt(R, Vector2(mx, tafel.position.y + 30 * S), "KARTE  •  " + {br = "BATTLE ROYALE", duell = "DUELL", bau = "ÜBUNG"}.get(s.modus, "") as String, 21 * S, Color(.95, .98, 1), tf, 0)
	if s.modus == "br":
		var se := int(ceilf(maxf(0, s.pt))); var vor := s.auftakt and s.auftakt.phase != "spiel"; var t := "VOR DEM ABSPRUNG" if vor else ("%s %d:%02d" % ["STURM ZIEHT:" if s.zieht else "NÄCHSTE ZONE:", se / 60, se % 60]); var t2 := "%d ÜBRIG" % s.lebend; var gi := int(15 * S); var w1 := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; var w2 := f.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; var x := mx - (w1 + w2 + 44 * S) * .5; var y := tafel.position.y + 57 * S; var c := Color(.80, .88, .92)
		R.draw_string(f, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, Color(1, .72, .45) if s.zieht and not vor else c); var k := Vector2(x + w1 + 30 * S, y - 5 * S); R.draw_circle(k + Vector2(0, -4) * S, 3.4 * S, c); R.draw_arc(k + Vector2(0, 5.5) * S, 4.2 * S, PI, TAU, 14, c, 4 * S); R.draw_string(f, Vector2(x + w1 + 44 * S, y), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, c)
	else: _txt(R, Vector2(mx, tafel.position.y + 57 * S), "Feld " + Kartensicht.rasterfeld(sicht.mitte), 15 * S, Color(.80, .88, .92), f, 0)
	for i in 7: # Beschriftung wandert mit dem Ausschnitt
		var p: float = -Kartensicht.W + (i + .5) * 2 * Kartensicht.W / 7; var q := sicht.zu_bild(Vector2(p, p)); var c := Color(.68, .80, .84, .9)
		if q.x > r.position.x + 5 * S and q.x < r.end.x - 5 * S: _txt(R, Vector2(q.x, r.position.y - 5 * S), "ABCDEFG"[i], 12 * S, c, f, 0)
		if q.y > r.position.y + 5 * S and q.y < r.end.y - 5 * S: for sx: float in [r.position.x - 11 * S, r.end.x + 11 * S]: _txt(R, Vector2(sx, q.y + 4 * S), str(i + 1), 12 * S, c, f, 0)
	for q: Array in [[plus, "+", sicht.ziel < Kartensicht.NAH - .01], [minus, "-", sicht.ziel > 1.01]]:
		var k: Rect2 = q[0]; R.draw_style_box(_kasten(Color(.05, .09, .12, .86), RAHMEN if q[2] else Color(RAHMEN, .35), 5), k); var m := k.get_center(); var c := Color(1, 1, 1, .95 if q[2] else .35); R.draw_line(m - Vector2(9, 0) * S, m + Vector2(9, 0) * S, c, 2.6 * S); if q[1] == "+": R.draw_line(m - Vector2(0, 9) * S, m + Vector2(0, 9) * S, c, 2.6 * S)
	var km := kreuz.get_center(); for v: Vector2 in [Vector2(7, 7), Vector2(7, -7)]: R.draw_line(km - v * S, km + v * S, Color(.85, .93, .96), 2.4 * S, true)
	var li := [Hud.tn("A") + ": Markieren", "Rechter Stick: Schieben", "%s / %s: Zoom" % [Hud.tn("LB"), Hud.tn("RB")], Hud.tn("B") + ": Schließen"] if G.pad else (["Tippen: Markieren", "Ziehen: Verschieben", "Zwei Finger: Zoom", "Außerhalb tippen: Schließen"] if G.touch else ["Klick: Markieren", "Ziehen: Verschieben", "Mausrad: Zoom", "M oder außerhalb: Schließen"]); var gi := int(14 * S); var b := 0.0; for t: String in li: b = maxf(b, f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x)
	var pl := size.x - tafel.end.x; if pl > b + 40 * S: # nur wenn neben der Karte Platz ist
		var k := Rect2(Vector2(tafel.end.x + (pl - b - 28 * S) * .5, size.y * .5 - 58 * S), Vector2(b + 28 * S, 104 * S)); R.draw_style_box(_kasten(Color(.05, .08, .10, .82), Color(1, 1, 1, .12), 6), k); for i in 4: _txt(R, Vector2(k.get_center().x, k.position.y + (25 + i * 22) * S), li[i], 14 * S, Color(.93, .96, .97), f, 0)
	if melder_t > 0: _txt(R, Vector2(mx, r.end.y - 18 * S), melder, 16 * S, Color(1, .95, .74, minf(1, melder_t * 2)))
func _txt(z: Control, p: Vector2, t: String, g: float, c: Color, sch: Font = null, rd := 5) -> void:
	if sch == null: sch = f
	var gi := int(g); var w := sch.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; p.x -= w * .5; if rd: z.draw_string_outline(sch, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, int(rd * hud.S), Color(.03, .05, .04, .85 * c.a))
	z.draw_string(sch, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, c)
func _nadel(z: Control, q: Vector2, S: float, c: Color) -> void: z.draw_circle(q, 4 * S, Color(0, 0, 0, .4)); z.draw_colored_polygon(PackedVector2Array([q, q + Vector2(-9.5, -17) * S, q + Vector2(9.5, -17) * S]), c); z.draw_circle(q + Vector2(0, -21) * S, 11 * S, c, true, -1, true); z.draw_circle(q + Vector2(0, -21) * S, 4.5 * S, Color(.05, .06, .07), true, -1, true)
