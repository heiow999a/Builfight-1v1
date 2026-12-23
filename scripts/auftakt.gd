class_name Auftakt
extends Node3D
# Beginn einer Battle-Royale-Runde als Zustandsautomat: insel -> einstieg -> flug -> spiel.
#   insel     Spawninsel mit Countdown, alle laufen frei herum
#   einstieg  Zwischenszene: alle laufen selbst über die Rampe ins Transportflugzeug, die Klappe schließt, die Maschine hebt ab. Eingaben gesperrt.
#   flug      quer über die Karte, jeder springt, wann er will
#   spiel     normale Runde
# Online gibt der Gastgeber den Takt vor (netz()), überspringen geht nur, wenn alle Mitspieler wollen.
const ORT := Vector3(0, 0, 1800); const R := 96.0; const WARTE := 10.0; const HOEHE := 265.0; const TEMPO := 40.0
const FOLGE := {insel = "einstieg", einstieg = "flug", flug = "spiel", spiel = ""} # erlaubte Übergänge, nur vorwärts
const LAUF := 6.4; const GRENZE := 16.0 # Lauftempo; spätestens so viele Sekunden nach dem Countdown geht es in die Luft
# Maße der Maschine (tools/modelle/flugzeug.py): Boden 2,65 m unter der Mitte, Laderaumboden, Scharnier der Rampe, Rampenlänge
const BODEN := 2.65; const LADE := -1.30; const SCH := 6.0; const KL := 4.75; const OFFEN := .288; const ZU := -.315; const STAND := Vector3(0, BODEN, -14)
const MOTOR := [-10.2, -5.1, 5.1, 10.2]
var sp: Spiel; var phase := "insel"; var t := 0.0; var flieger := Node3D.new(); var props: Array[Node3D] = []; var scheiben: Array[MeshInstance3D] = []; var a := Vector3.ZERO; var b := Vector3.ZERO; var dauer := 1.0; var insel := Node3D.new(); var gaeste: Array[Soldat] = []; var start := {}; var blende := 0.0; var klappe := Node3D.new(); var voll := -1.0; var gesprungen := false; var _alt := 11; var ueber := {}; var knopf: Button; var ebene: CanvasLayer; var drehz := 0.0; var kam0 := Transform3D(); var fov0 := 65.0; var takt_t := 0.0
func _init(s: Spiel, saat: int) -> void:
	sp = s; var r := RandomNumberGenerator.new(); r.seed = saat * 31 + 7; var w := r.randf() * TAU; var d := Vector3(cos(w), 0, sin(w)); var q := Vector3(-d.z, 0, d.x) * r.randf_range(-Welt.RAND * .42, Welt.RAND * .42); var l := Welt.RAND * 1.25; a = q - d * l + Vector3(0, HOEHE, 0); b = q + d * l + Vector3(0, HOEHE, 0); dauer = a.distance_to(b) / TEMPO
func platz(k: int) -> Vector3: return ORT + Vector3(-3 + k * 2.2, .1, 25)
func _ready() -> void:
	add_child(insel); insel.position = ORT; Insel.bauen(self); add_child(flieger); _flieger(); flieger.position = ORT + STAND
	for i: int in int([5, 7, 9][G.qual]): # andere Teilnehmer vertreiben sich die Zeit
		var g := Soldat.new(Color.WHITE, ["", "s21", "s22", "s23", "s24"][(i + int(sp.saat)) % 5]); insel.add_child(g); var w := -1.25 + i * 2.5 / 8.0; g.position = Vector3(sin(w) * 12.0, 0, 17 + cos(w) * 7.0 - (i % 3) * 2.4); g.rotation.y = i * 2.4; g.nimm("hacke" if i % 4 == 3 else "gewehr"); if i % 4 != 3: g.tanze("t%02d" % ((i * 7 + int(sp.saat)) % 10 + 1))
		gaeste.append(g)
	_knopf()
	if G.args.has("test") and not G.args.has("auftakt"): _absprung_direkt()
func _absprung_direkt() -> void: # Prüfläufe überspringen den Vorlauf
	for id: int in sp.akt: var x: Akteur = sp.akt[id]; if x.lokal: x.global_position = a.lerp(b, .5); x.modus = "fall"; x.neig = -.5
	for id: int in sp.ferne: sp.ferne[id].erase("ab")
	_fertig()
func _flieger() -> void: # Zelle, Rampe, vier Propeller
	flieger.add_child(Modelle.knoten("flieger")); var k := StaticBody3D.new(); k.name = "Rumpf"; var c := CollisionShape3D.new(); var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(Modelle.netz("flieger").get_faces()); c.shape = f; k.add_child(c); flieger.add_child(k)
	klappe.position = Vector3(0, LADE, SCH); flieger.add_child(klappe); klappe.add_child(Modelle.knoten("flieger_r")); var ks := StaticBody3D.new(); var kc := CollisionShape3D.new(); var kx := BoxShape3D.new(); kx.size = Vector3(2.94, .14, KL); kc.shape = kx; kc.position = Vector3(0, -.08, KL * .5); ks.add_child(kc); klappe.add_child(ks); klappe.rotation.x = OFFEN
	for x: float in MOTOR: # Nabe vor der Gondel
		var p := Node3D.new(); p.position = Vector3(x, 2.32 + absf(x) * .035 - .42, -7.58); flieger.add_child(p); p.add_child(Modelle.knoten("flieger_p")); p.rotation.z = x * 1.7; props.append(p); var s := Modelle.rotorscheibe(2.12, 4, Color(.80, .62, .16), 38.0); s.position = p.position; s.rotation.x = PI / 2; flieger.add_child(s); scheiben.append(s)
# ---------- Zustände
func _wechsel(neu: String) -> bool: # nur der nächste Zustand ist erlaubt
	if FOLGE[phase] != neu: return false
	phase = neu; t = 0; if Netz.meister(): _senden()
	return true
func _senden() -> void: Netz.alle(["auftakt", phase, t])
func netz(von: int, d: Array) -> void: # Gastgeber: Stand der Dinge; Mitspieler: "ich will überspringen"
	if d[1] == "ueber": ueber[von] = true; _pruefe_ueber(); return
	if von != 1 or Netz.meister() or phase == "spiel": return
	var li := FOLGE.keys(); var z := li.find(d[1]); var i := 0
	while li.find(phase) < z and i < 4: # hinterherhinken aufholen
		i += 1
		match FOLGE[phase]:
			"einstieg": _einsteigen()
			"flug": _flug()
			"spiel": _fertig()
	if phase == d[1] and absf(t - float(d[2])) > .25: t = float(d[2]) # gleiche Uhr für alle
func naehe(p: Vector3) -> float: var d := b - a; return clampf((p - a).dot(d) / d.length_squared(), 0, 1) # wo die Flugbahn diesem Ort am nächsten ist
func rest() -> float: return maxf(0, WARTE - t)
func fortschritt() -> float: return clampf(t / dauer, 0, 1)
func takt(dt: float) -> void:
	t += dt; blende = maxf(0, blende - dt * 1.6); takt_t += dt
	if takt_t > 1.0: takt_t = 0; if Netz.meister() and phase != "spiel": _senden()
	match phase:
		"insel":
			var s := ceili(rest()); if s != _alt and s <= 5 and s > 0: sp.ton.hier("nimm", -2)
			_alt = s; if rest() < 4.0: sp.ton.motor(.4 * (1 - rest() / 4.0))
			if t >= WARTE: _einsteigen()
		"einstieg": _einstieg_takt()
		"flug": _flug_takt()
	_regen(dt)
# ---------- Einsteigen
func _einsteigen() -> void:
	if not _wechsel("einstieg"): return
	sp.ton.motor(.45); klappe.rotation.x = OFFEN; voll = -1.0; kam0 = sp.kam.global_transform; fov0 = sp.kam.fov; ueber = {}; var alle: Array = []; for g in gaeste: alle.append(g)
	for id: int in sp.akt: if not sp.akt[id].bot: alle.append(id)
	alle.sort_custom(func(p: Variant, q: Variant) -> bool: return _ort(p).z < _ort(q).z) # wer näher steht, geht zuerst
	var i := 0
	for k: Variant in alle: start[k] = [weg(_ort(k), i), (i / 3) * .42 + (i % 3) * .14]; i += 1
	for g in gaeste: g.tanze(""); g.nimm("gewehr")
	sp.ich.ducken = false; sp.tanzen(""); if G.touch or G.pad or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: knopf.visible = true
	ebene.visible = true; _sperre()
static func weg(o: Vector3, i: int) -> PackedVector3Array: # Startplatz, Sammelpunkt, Rampenfuß, Kante, Sitzplatz im Laderaum (Weltorte)
	var bahn: float = [-.85, .85, 0.0][i % 3]; var fuss := STAND.z + SCH + KL * cos(OFFEN); var w := PackedVector3Array([o]); var p := o - ORT
	if p.z < fuss + 1.5: var s := 1.0 if p.x >= 0 else -1.0; var x := s * maxf(6.5, absf(p.x)); w.append(ORT + Vector3(x, .02, minf(p.z + 1.0, -9.0))); w.append(ORT + Vector3(s * 4.8, .02, fuss + 1.2)) # außen um den Rumpf herum
	w.append(ORT + Vector3(bahn, .02, fuss + 1.6)); w.append(ORT + Vector3(bahn, .05, fuss - .1)); w.append(ORT + Vector3(bahn, STAND.y + LADE + .03, STAND.z + SCH)); w.append(ORT + Vector3(bahn * 1.1, STAND.y + LADE + .03, STAND.z - 5.6 + (i / 3) * 1.45)); return w
func _sperre() -> void: # während der Zwischenszene gehört die Steuerung der Szene
	var i := sp.ich; sp.feuer = false; sp.bau_halt.clear(); sp.tasten.clear(); sp.baut = false; i.wunsch = Vector2.ZERO; i.zielen = false; i.spr = false; i.hoch_ = false; i.sprint = false; var h := sp.hud; h.stick_an = false; h.schau = {}; h.gedr = {}; h.tanzwahl = false; if h.gk.visible: h.gk.zu()
	if h.sack: h.sack_zu()
func _einstieg_takt() -> void:
	_sperre(); var fertig := true; var fahr := flieger.position - (ORT + STAND)
	for k: Variant in start:
		var node: Node3D = sp.akt.get(k) if k is int else k
		if node == null or not is_instance_valid(node): continue
		var w: PackedVector3Array = start[k][0]; var lang := 0.0; for z in w.size() - 1: lang += w[z].distance_to(w[z + 1])
		var tempo := maxf(LAUF, lang / (GRENZE - 4.5)); var rest_ := maxf(0, t - float(start[k][1])) * tempo; var ziel := w[0]; var ri := Vector3.ZERO; var da := false
		for z in w.size() - 1:
			var l := w[z].distance_to(w[z + 1]); ri = (w[z + 1] - w[z]) / maxf(l, .01); ziel = w[z] + ri * minf(rest_, l); if rest_ < l: break
			rest_ -= l; da = z == w.size() - 2
		if da: ri = Vector3.ZERO
		else: fertig = false
		if t < float(start[k][1]): ri = Vector3.ZERO
		if voll >= 0: ziel += fahr # im Flugzeug mitfahren
		node.global_position = ziel; var v := ri * tempo
		if node is Akteur:
			var x := node as Akteur; x.gefuehrt = .1; x.netz_ziel = ziel; x.velocity = v; x.neig = 0; x.modus = "boden"
			if v.length() > .5: x.gier = lerp_angle(x.gier, atan2(-v.x, -v.z), .18)
		else:
			var g := node as Soldat; g.tempo = v
			if v.length() > .5: g.rotation.y = lerp_angle(g.rotation.y, atan2(-v.x, -v.z), .18)
		if voll >= 0 and t - voll > 1.7: node.visible = false
	if voll < 0 and (fertig or t > GRENZE - 3.0): voll = t + .25 # erst wenn der Letzte sitzt, spätestens nach dem Zeitlimit
	if voll < 0: sp.ton.motor(clampf(.4 + t * .03, 0, .6)); return
	var u := maxf(0, t - voll); klappe.rotation.x = lerpf(OFFEN, ZU, smoothstep(0.0, 1.6, u)); sp.ton.motor(clampf(.5 + u * .15, 0, 1)); u = maxf(0, u - 1.3); var hub := maxf(0, u - 2.0)
	flieger.position = ORT + STAND + Vector3(0, hub * hub * 4.2, -u * u * 6.0); flieger.rotation.x = smoothstep(1.7, 3.2, u) * .17
	if u > 3.5: blende = clampf((u - 3.5) / .35, 0, 1)
	if u > 3.85: _flug()
func ueberspringen() -> void: # eigener Wunsch; allein sofort, online erst wenn alle wollen
	if phase != "einstieg" or ueber.has(Netz.ich()): return
	ueber[Netz.ich()] = true; if Netz.aktiv() and not Netz.meister(): Netz.chef(["auftakt", "ueber"]); knopf.text = "Warte auf die anderen …"; return
	_pruefe_ueber()
func _pruefe_ueber() -> void:
	if not Netz.meister() or phase != "einstieg": return
	var n := 0; var da := 0; for id: int in sp.akt: if not sp.akt[id].bot: n += 1; da += int(ueber.has(id))
	knopf.text = "Überspringen" if n < 2 else "Überspringen %d/%d" % [da, n]; if da >= n: blende = 1.0; _flug()
func _knopf() -> void:
	ebene = CanvasLayer.new(); ebene.layer = 3; ebene.visible = false; add_child(ebene); var c := Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; ebene.add_child(c)
	for u: float in [0.0, 1.0]: var bk := ColorRect.new(); bk.color = Color(0, 0, 0, .82); bk.mouse_filter = Control.MOUSE_FILTER_IGNORE; bk.anchor_right = 1; bk.anchor_top = u; bk.anchor_bottom = u; bk.offset_left = -300; bk.offset_right = 300; bk.offset_top = -44 if u > .5 else -10; bk.offset_bottom = 10 if u > .5 else 44; c.add_child(bk) # Kinobalken
	knopf = Button.new(); knopf.text = "Überspringen"; knopf.focus_mode = Control.FOCUS_NONE; knopf.anchor_left = 1; knopf.anchor_right = 1; knopf.anchor_top = 1; knopf.anchor_bottom = 1; knopf.offset_left = -270; knopf.offset_right = -40; knopf.offset_top = -122; knopf.offset_bottom = -58; knopf.add_theme_font_override("font", load("res://bilder/text.ttf")); knopf.add_theme_font_size_override("font_size", 20)
	for z: Array in [["normal", .45], ["hover", .6], ["pressed", .75]]: var s := StyleBoxFlat.new(); s.bg_color = Color(.04, .06, .07, z[1]); s.set_corner_radius_all(8); s.set_border_width_all(1); s.border_color = Color(1, 1, 1, .3); knopf.add_theme_stylebox_override(z[0], s)
	knopf.pressed.connect(ueberspringen); c.add_child(knopf)
var _pad_alt := true
func _process(_dt: float) -> void: # Controller und Tastatur dürfen ebenfalls überspringen
	if phase != "einstieg" or sp.hud.pausiert: return
	var g := Hud.pad_lesen(); var an: bool = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_ENTER) or g.size() > 0 and g.k[0]; if G.pad and not knopf.text.ends_with(")") and Netz.meister(): knopf.text = "Überspringen (%s)" % Hud.tn("A")
	if an and not _pad_alt and t > .4: ueberspringen()
	_pad_alt = an
# ---------- Flug
func _flug() -> void:
	if not _wechsel("flug"): return
	ebene.visible = false; sp.ton.motor(.7); klappe.rotation.x = ZU; for g in gaeste: g.queue_free()
	gaeste.clear(); start.clear(); insel.queue_free(); flieger.rotation = Vector3.ZERO; flieger.look_at_from_position(a, b); (flieger.get_node("Rumpf") as StaticBody3D).collision_layer = 0; var ich := sp.ich; ich.modus = "flug"; ich.gier = flieger.rotation.y; ich.neig = -.38; ich.velocity = Vector3.ZERO; ich.global_position = a; ich.netz_ziel = a
	for id: int in sp.akt: if not sp.akt[id].bot: sp.akt[id].visible = true; if sp.akt[id] != ich: sp.akt[id].modus = "flug"
	sp.env.fog_density = .0004; sp.kpos = a; sp.hud.hinweis("Schau dich um und spring, wo du landen willst", 4)
func _flug_takt() -> void:
	var ich := sp.ich; flieger.global_position = a.lerp(b, fortschritt()) + Vector3(0, sin(t * .7) * .5, 0); flieger.rotation.z = sin(t * .5) * .025
	if not gesprungen: ich.global_position = flieger.global_position + flieger.global_basis * Vector3(0, -1.0, 6); ich.netz_ziel = ich.global_position; ich.velocity = (b - a).normalized() * TEMPO
	if not gesprungen and (ich.spr and t > 1.0 or fortschritt() > .90): springen()
	if gesprungen: sp.ton.motor(clampf(1.0 - ich.global_position.distance_to(flieger.global_position) / 160.0, 0, .9))
	if fortschritt() >= 1.0: _fertig()
func _regen(dt: float) -> void: # Beine der Mitreisenden und Propeller, in jeder Phase
	for g in gaeste: g.schritt(dt)
	var soll := 34.0 if phase != "insel" else (2.0 + 32.0 * smoothstep(5.0, 0.0, rest())); drehz = lerpf(drehz, soll, minf(1, dt * 1.5)); var st := smoothstep(12.0, 28.0, drehz)
	for i in props.size(): props[i].rotate_z(dt * drehz * (1 if i % 2 else -1)); scheiben[i].visible = st > .02; (scheiben[i].material_override as ShaderMaterial).set_shader_parameter("st", st)
func _ort(k: Variant) -> Vector3: return (sp.akt[k] as Node3D).global_position if k is int else (k as Node3D).global_position
func springen() -> void:
	gesprungen = true; var ich := sp.ich; ich.global_position = flieger.global_position + flieger.global_basis * Vector3(0, -4.5, 17); ich.modus = "fall"; ich.luft_t = 0; ich.spr = false; ich.visible = true; ich.velocity = (b - a).normalized() * TEMPO * .7 + Vector3(0, -6, 0); sp.kpos = ich.kopf(); sp.ton.hier("wusch", 0)
func _fertig() -> void:
	if phase != "flug": phase = "spiel" # nur Prüfläufe springen direkt hierher
	else: _wechsel("spiel")
	ebene.visible = false; for id: int in sp.ferne: if sp.ferne[id].has("ab") and not sp.ferne[id].has("aus"): sp._absprung(sp.ferne[id], id)
	gaeste.clear(); flieger.visible = false; sp.ton.motor(0); if is_instance_valid(insel): insel.queue_free()
# ---------- Kamera
func kamera(dt: float) -> bool: # wahr, wenn der Auftakt die Kamera führt
	var k := sp.kam
	if phase == "einstieg":
		var ziel := Transform3D(); var f := smoothstep(0.0, 7.0, t); var fz := flieger.global_position
		if voll < 0 or t - voll < 1.4: # Halbkreis hinter dem Heck: erst die ganze Maschine, dann die Rampe
			ziel.origin = ORT + Vector3(lerpf(17.5, 6.2, f), lerpf(2.5, 1.75, f), lerpf(12.5, 5.2, f)); ziel = ziel.looking_at(ORT + Vector3(lerpf(-1, 0, f), lerpf(2.6, 1.5, f), lerpf(-9, -7, f)))
			var ein := smoothstep(0.0, 1.5, t); k.global_transform = Transform3D(Basis(kam0.basis.get_rotation_quaternion().slerp(ziel.basis.get_rotation_quaternion(), ein)), kam0.origin.lerp(ziel.origin, ein)); k.fov = lerpf(fov0, 54, ein)
		else: # Start: seitlich an der Bahn, die Kamera schwenkt mit
			var u := t - voll - 1.4; var o := ORT + Vector3(19, 2.1, -34); k.global_position = k.global_position.lerp(o, minf(1, dt * (.6 + u * 1.3))); k.global_basis = k.global_basis.slerp(Basis.looking_at(fz + Vector3(0, .8, 0) - k.global_position), minf(1, dt * 5)).orthonormalized(); k.fov = lerpf(k.fov, 58, minf(1, dt * 2))
		return true
	if phase == "flug" and not gesprungen: # frei umsehen rund um die Maschine
		var ich := sp.ich; flieger.global_position = a.lerp(b, clampf((t + Engine.get_physics_interpolation_fraction() / 60.0) / dauer, 0, 1)) + Vector3(0, sin(t * .7) * .5, 0); var bs := Basis(Vector3.UP, ich.gier) * Basis(Vector3.RIGHT, clampf(ich.neig, -1.2, .35)); k.global_position = flieger.global_position + bs * Vector3(0, 7, 46); k.global_basis = bs; k.fov = 66; return true
	return false
