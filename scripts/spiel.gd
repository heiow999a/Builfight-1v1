class_name Spiel
extends Node3D
# Spielablauf: Modi "br" (Battle Royale, Freunde als Team), "duell" (1 gegen 1, 3 Siege), "bau" (Übung ohne Gegner)
const NAMEN := ["Falke", "Wolf", "Ranger", "Kobra", "Nomad", "Viper", "Bär", "Luchs", "Rabe", "Jäger", "Anker", "Sturm", "Otter", "Puma", "Hammer", "Fuchs", "Adler", "Dachs", "Marder", "Keiler"]
var welt: Welt; var bau: Bauten; var ton: Ton; var hud: Hud; var kam: Camera3D; var env: Environment
var modus := "br"; var saat := 1; var rng := RandomNumberGenerator.new(); var ich: Akteur; var akt := {}      # id -> Akteur
var ferne := {}               # Bots, die gerade nur gerechnet werden: id -> {p, hp, ziel, name}
var beute := {}               # Nr -> {p, art, n, node}
var kisten := {}              # Nr -> {p, node, auf}
var naechste_beute := 1000
var t := 0.0; var lebend := 1; var zone := Vector2.ZERO; var zr := 330.0; var ziel_z := Vector2.ZERO; var ziel_r := 330.0; var phase := 0; var pt := 0.0; var von_z := Vector2.ZERO; var von_r := 330.0; var zieht := false
var baut := false; var bau_t := "w"; var bau_art := "holz"; var geist := MeshInstance3D.new(); var bau_z: Array = []; var bau_ok := ""
var kpos := Vector3.ZERO; var kdist := 2.4; var fov := 66.0; var hub := 0.0; var fertig := false; var tasten := {}; var send_t := 0.0; var bot_t := 0.0; var sek := 0.0; var siege := {}; var runde := 1; var pause := 0.0; var spur_i := 0; var spuren: Array[MeshInstance3D] = []; var blitz := OmniLight3D.new(); var ruck := 0.0; var auto_ := false; var feuer := false; var feuer_alt := false; var zuschau: Akteur; var wand_ring: MeshInstance3D; var raum_l := 1.0; var ld_takt := 0
const PHASEN := [[85.0, 60.0, .58], [50.0, 40.0, .55], [40.0, 35.0, .5], [30.0, 30.0, .45], [25.0, 25.0, .4], [20.0, 25.0, .0]]
func _init(w: Welt, h: Hud, k: Camera3D, e: Environment, tn: Ton) -> void: welt = w; hud = h; kam = k; env = e; ton = tn
func _ready() -> void:
	wurf = Beutewurf.new(self); add_child(wurf); bau = Bauten.new(); bau.welt = welt; bau.fest = welt.fest; welt.fest.heil(); add_child(bau); bau.weg.connect(_bruch); for bt: String in ["w", "b", "r", "d"]: for ba: String in Bauten.ARTEN: bau.netz(bt, ba, 0)
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(.45, .72, 1.0, .30); m.emission_enabled = true; m.emission = Color(.2, .42, .7); m.emission_energy_multiplier = .5; m.cull_mode = BaseMaterial3D.CULL_BACK; m.roughness = .4; geist.material_override = m; geist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; geist.visible = false; add_child(geist)
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.albedo_color = Color(1, .86, .55, .55); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for i in 14: var s := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(.012, .012, 1); s.mesh = bx; s.material_override = sm; s.visible = false; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(s); spuren.append(s)
	blitz.light_color = Color(1, .75, .4); blitz.omni_range = 7; blitz.light_energy = 0; blitz.shadow_enabled = false; add_child(blitz)
	fx = Effekte.new(self); add_child(fx)
	_sturmwand()
var fx: Effekte; var _tt := -1.0
func _bruch(p: Vector3, art: String, g: Vector3) -> void: # Teil zerbricht: Bretter, Brocken oder Blech fliegen
	if kam.global_position.distance_to(p) > 120: return
	if _tt != t: _tt = t; ton.da("bruch", p); staub(p, 1.6); fx.beben(p, .22, 16.0)
	fx.bruch(p, art, g)
func _sturmwand() -> void:
	wand_ring = MeshInstance3D.new(); var z := CylinderMesh.new(); z.top_radius = 1; z.bottom_radius = 1; z.height = 1; z.radial_segments = 96; z.rings = 1; z.cap_top = false; z.cap_bottom = false; wand_ring.mesh = z; var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;\nuniform sampler2D r : repeat_enable;\nvarying vec3 w;\nvoid vertex(){ w = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz; }\nvoid fragment(){ float a = atan(w.x, w.z); float n = texture(r, vec2(UV.x*14., w.y*.012 - TIME*.02)).r*.6 + texture(r, vec2(UV.x*40. + TIME*.02, w.y*.03)).g*.4; float h = 1.-smoothstep(20., 150., w.y); ALBEDO = mix(vec3(.34,.42,.52), vec3(.62,.70,.78), n); ALPHA = (.16+.5*smoothstep(.4,.75,n))*h; }"
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("r", Mats.rausch()); wand_ring.material_override = m; wand_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wand_ring.visible = false; add_child(wand_ring)
# ---------- Rundenstart
func beginnen(m: String, s: int) -> void:
	hud.hin_t = 0; modus = m; saat = s; rng.seed = s; t = 0; var i := 0; var ids := Netz.namen.keys() if Netz.aktiv() else [1]; ids.sort()
	for id: int in ids:
		var kit: Array = Profil.kit() if id == Netz.ich() else Netz.kits.get(id, ["", "", ""]); var f := [Color.WHITE, Color(.72, .85, 1.0), Color(1.0, .84, .70), Color(.8, .8, .8)][i % 4] as Color; var a := Akteur.new(f if kit[0] == "" else Color.WHITE, kit); a.id = id; a.lokal = id == Netz.ich(); a.anzeige = Netz.namen.get(id, G.name_ich) if Netz.aktiv() else G.name_ich; a.team = 0 if m != "duell" else i; add_child(a); akt[id] = a; siege[id] = 0; i += 1
		if a.lokal: ich = a
	match m:
		"br": _br_start(ids)
		"duell":
			if ids.size() == 1: _bot_neu(-1, "Gegner", 1); siege[-1] = 0
			_duell_runde()
		"bau":
			ich.global_position = Vector3(8, .3, 40); _voll(ich); ich.gier = 0; zr = 9999; hud.hinweis("Übung: frei bauen, unbegrenzt Material", 4)
	if m != "duell": _fahrzeuge_setzen()
	if m == "bau": _fz_neu(901, "quad", Vector3(12, 0, 47), .4); _fz_neu(902, "kopter", Vector3(-150, 0, 46), .2)
	_feuer_bauen(); kpos = ich.kopf(); hud.start(self)
func _voll(a: Akteur) -> void:
	a.slots = [{art = "gewehr", st = 2, mag = 30}, {art = "flinte", st = 2, mag = 5}, {art = "smg", st = 1, mag = 32}, {art = "praezision", st = 2, mag = 1}, {art = "platte", n = 3}]; a.vorrat = {leicht = 160, mittel = 180, schwer = 20, schrot = 40}; a.platz = 1; a.waffe = "gewehr"; a.stufe = 2; a.mat = {holz = 500, ziegel = 300, metall = 300}; a.hp = 100; a.sch = 50; a.lebt = true; a.collision_layer = FIGUR; a.ducken = false; a.zielen = false; a.heilzeit = 0; a.ladezeit = 0; a.takt = 0 # nach dem Ausscheiden war die Figur für Treffer unsichtbar
	if a.bot: a.waffe = a.get_meta("w"); a.magazin = {gewehr = 30, flinte = 5, pistole = 16, smg = 32, praezision = 1}; a.ki.feind = 0; a.ki.wt = 0.0; a.ki.ziel = Vector3.ZERO
func _br_start(ids: Array) -> void:
	auftakt = Auftakt.new(self, saat); add_child(auftakt); var k := 0
	for id: int in ids: var a: Akteur = akt[id]; a.global_position = auftakt.platz(k); a.netz_ziel = a.global_position; a.gier = 0.0; k += 1
	profi = Profi.new(self); var fq := Profi.ORT; fq.y = welt.hoch(fq.x, fq.z) + .1; ferne[Profi.ID] = {p = fq, hp = 100.0, sch = 100.0, name = Profi.NAME, z = fq, ab = clampf(auftakt.naehe(fq), .05, .86)}
	for i in 99 - ids.size(): var h: Vector3 = welt.beute[rng.randi() % welt.beute.size()]; var q := h + Vector3(rng.randf_range(-26, 26), 0, rng.randf_range(-26, 26)) if i % 4 else Vector3(rng.randf_range(-Welt.RAND + 20, Welt.RAND - 20), 0, rng.randf_range(-Welt.RAND + 20, Welt.RAND - 20)); q = _nicht_funkturm(q); q.y = welt.hoch(q.x, q.z) + .1; ferne[-1 - i] = {p = q, hp = 100.0, name = botname(i), z = q, ab = clampf(auftakt.naehe(q) + rng.randf_range(-.05, .05), .05, .86)}
	lebend = 100; zone = Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60)); zr = Welt.RAND * 1.5; von_z = zone; von_r = zr; _neue_zone(); wand_ring.visible = true; var nr := 1
	for q: Array in welt.kisten: # jedes Haus hat feste Kistenplätze, etwa vier von fünf sind belegt
		if rng.randf() < .82: _kiste(nr, q[0], q[1])
		nr += 1
	for q: Vector3 in welt.beute:
		var uz := rng.randf()
		if uz < .42: _munkiste(nr, q + Vector3(0, .02, 0))
		elif uz < .92: _lege(nr, q + Vector3(0, .1, 0), _kleinkram())
		if rng.randf() < .7: var wz := rng.randf() * TAU; _lege(nr + 5000, q + Vector3(cos(wz) * .9, .1, sin(wz) * .9), _munpack())
		nr += 1
func _nicht_funkturm(q: Vector3) -> Vector3: # dort landet nur der Profi-Bot
	var d := Vector2(q.x - Profi.ORT.x, q.z - Profi.ORT.z); if d.length() > 95: return q
	d = (d if d.length() > 1 else Vector2(1, 1)).normalized() * 100; if d.x < -40: d.x = -d.x
	if d.y < -40: d.y = -d.y
	return Vector3(Profi.ORT.x + d.x, q.y, Profi.ORT.z + d.y)
var profi: Profi
func _munpack(r := rng) -> Array: var m: String = Waffen.MUN.keys()[r.randi() % 4]; return ["m:" + m, Waffen.MUN[m][1], 0]
func _munkiste(nr: int, p: Vector3) -> void: # kleine Munitionskiste
	var n := Node3D.new(); var mi := MeshInstance3D.new(); mi.mesh = Welt.requisit("ammo_box"); mi.scale = Vector3.ONE * 2.0; mi.visibility_range_end = 60; n.add_child(mi); var ri := MeshInstance3D.new(); ri.mesh = _ring(1); ri.scale = Vector3(.8, 1, .8); ri.position.y = .02; ri.visibility_range_end = 40; n.add_child(ri); n.position = p; n.rotation.y = rng.randf() * TAU; add_child(n); kisten[nr] = {p = p, node = n, auf = false, w = 0.0, klein = true}; _merke(kisten_f, p, nr)
func _kleinkram() -> Array: # liegt offen herum: Munition, Verbände, Material
	var u := rng.randf()
	if u < .60: var m: String = Waffen.MUN.keys()[rng.randi() % 4]; return ["m:" + m, Waffen.MUN[m][1], 0]
	if u < .78: return ["verband", 2, 0]
	if u < .88: return ["platte", 1, 0]
	return [["holz", "ziegel", "metall"][rng.randi() % 3], 40, 0]
static func botname(i: int) -> String: return NAMEN[i % NAMEN.size()] + (" %d" % (i / NAMEN.size() + 1) if i >= NAMEN.size() else "")
func _duell_runde() -> void:
	for k: String in bau.teile.keys(): bau.entfernen(k)
	welt.fest.heil(); var i := 0; var m := Vector3(-150, 0, 60)
	for id: int in akt: var a: Akteur = akt[id]; var p := m + Vector3(-20 if i == 0 else 20, 0, 0); p.y = welt.hoch(p.x, p.z) + .2; a.global_position = p; a.netz_ziel = p; a.velocity = Vector3.ZERO; _voll(a); a.gier = -PI / 2 if i == 0 else PI / 2; a.neig = 0; a.sch = 100; i += 1
	zr = 60; zone = Vector2(-150, 60); hud.hinweis("Runde %d" % runde, 2)
# ---------- Beute
# ---------- Fahrzeuge
var fahrz := {}; var hinweis_fz := false
func _fahrzeuge_setzen() -> void:
	var li := []; for n: String in Welt.STADT:
		var x: float = Welt.STADT[n][0] * G.T; var z: float = Welt.STADT[n][1] * G.T; li.append(["quad", x + 7.5, z - 7.4, PI / 2]); li.append(["quad", x - 8.0, z + 7.4, -PI / 2]); var lp := Welt.landeplatz(n); li.append(["kopter", lp.x, lp.y, .6])
	for q: Array in [[-22.0, 5.4, 1.5], [46.0, -5.6, -1.6], [127.5, -72.0, .1], [-244.0, 17.5, 1.5], [258.0, 14.5, 1.5], [-128.0, 52.0, .2], [30.0, 230.0, 1.6], [6.0, -229.0, 1.6], [167.0, 128.0, .4], [-248.0, 229.5, 1.5], [255.0, 256.0, 1.6], [-258.0, -259.0, 1.5]]: li.append(["quad"] + q)
	for i in li.size(): _fz_neu(i + 1, li[i][0], Vector3(li[i][1], 0, li[i][2]), li[i][3])
func _fz_neu(n: int, art: String, p: Vector3, w: float) -> Fahrzeug:
	p.y = welt.hoch(p.x, p.z) + .06; for i in 6: if welt.bei_haus(p.x, p.z, 1.6): p.z += 2.0 * (1 if i % 2 else -1) * (i + 1)
	var f := Fahrzeug.new(self, n, art, p, w); add_child(f); fahrz[n] = f; return f
func nahes_fz() -> int: # Fahrzeug mit freiem Platz in Reichweite
	var b := 3.4; var n := 0
	for k: int in fahrz:
		var f: Fahrzeug = fahrz[k]; if f.frei() < 0: continue
		var d := Vector2(f.global_position.x - ich.global_position.x, f.global_position.z - ich.global_position.z).length() - (1.2 if f.art == "kopter" else 0.0)
		if d < b and absf(f.global_position.y - ich.global_position.y) < 2.5: b = d; n = k
	return n
func einsteigen(n: int) -> void:
	if not ich.lebt or ich.modus != "boden" or not fahrz.has(n) or fahrz[n].frei() < 0: return
	edit_zu(); baut = false; bau_halt.clear(); feuer = false; ich.zielen = false; ich.ducken = false; ich.heilzeit = 0; ich.ladezeit = 0; tanzen(""); Netz.chef(["wein", n, fahrz[n].frei()]); ich.gier = fahrz[n].gier; ich.neig = -.12
func aussteigen() -> void: if ich.fz: tat_alle(["aus", ich.fz.nr])
func _fz_raus(a: Akteur) -> void: # hier und überall gleich: Platz räumen, daneben hinstellen
	var f := a.fz; a.fz = null; if a.modus == "fahr": a.modus = "boden"
	if f == null or not is_instance_valid(f): return
	f.sitze[a.fz_i] = 0; if a.lokal: var ho := f.hoehe(); a.global_position = f.ausstieg(a.fz_i); a.velocity = f.velocity * .7; a.netz_ziel = a.global_position; if ho > 9: a.modus = "fall"; a.luft_t = 0; a.velocity.y = minf(a.velocity.y, 0)
	a.g0 = a.global_position; a.g1 = a.global_position; a.collision_mask = 1
func netz_fahrt(von: int, d: PackedFloat32Array) -> void: if fahrz.has(int(d[0])): var f: Fahrzeug = fahrz[int(d[0])]; if f.herr == von or f.herr != Netz.ich(): f.netz_lage(d)
func _fz_schaden(n: int, s: float, von := 0) -> void: # nur Gastgeber
	if not fahrz.has(n): return
	var f: Fahrzeug = fahrz[n]; f.hp -= s; if f.hp > 0: tat_alle(["fzhp", n, f.hp]); return
	for id: int in f.sitze: if id != 0: _schaden(id, 55, von)
	if fahrz.has(n): tat_alle(["fzweg", n, von])
func _druckwelle(p: Vector3, w: float, von: int) -> void: # nur Gastgeber: Explosion trifft, was frei davorsteht; mit dem Abstand schwächer
	for id: int in akt.keys():
		if not akt.has(id) or not akt[id].lebt: continue
		var z: Vector3 = akt[id].global_position + Vector3(0, 1, 0); var d := p.distance_to(z); if d < w and strahl(p, (z - p).normalized(), d - .3, akt[id], WELT).is_empty(): _schaden(id, 75.0 * (1 - d / w), von)
	var l := []; var c := Vector2i(floori(p.x / G.T), floori(p.z / G.T))
	for i in range(-1, 2):
		for j in range(-1, 2):
			var q := c + Vector2i(i, j)
			for k: String in bau.zelle.get(q, {}): l.append([p.distance_to(bau.teile[k].node.global_position + Vector3(0, 1, 0)), k])
			for k: String in welt.fest.zelle.get(q, []): if welt.fest.lebt(k): l.append([p.distance_to(welt.fest.st[k].p), k])
	for k: String in welt.fest.in_der_naehe(p): if welt.fest.lebt(k): l.append([p.distance_to(welt.fest.st[k].p), k])
	l = l.filter(func(x: Array) -> bool: return x[0] < w * .8); l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for x: Array in l.slice(0, 8): _teilschaden(x[1], 170.0 * (1 - x[0] / w), p)
	for n: int in fahrz.keys(): if fahrz.has(n) and p.distance_to(fahrz[n].global_position) < w: _fz_schaden(n, 160.0, von)
func _fz_takt(dt: float) -> void:
	for n: int in fahrz.keys(): # Kopie: ein Zusammenstoß kann das Fahrzeug mitten in der Schleife zerstören
		if not fahrz.has(n): continue
		var f: Fahrzeug = fahrz[n]
		if ich.fz == f and ich.fz_i == 0:
			var w := ich.wunsch; f.lenk = lerpf(f.lenk, w.x, minf(1, dt * 7)); f.stick = w; var g := clampf(-w.y * 1.35, -1, 1); if absf(hud.gas) > .05: g = hud.gas
			f.gas = g; f.bremse = ich.hoch_ and f.art == "quad"; f.steig = float(ich.hoch_) - float(ich.runter_)
			if f.art == "quad" and hud.blick_ruhe > 1.0 and f.velocity.length() > 3: ich.gier = lerp_angle(ich.gier, f.gier, minf(1, dt * 2.6)); ich.neig = lerpf(ich.neig, -.14, minf(1, dt * 1.6))
		f.takt(dt)
var geworfen := {} # eigene abgelegte Sachen: erst wieder aufheben, wenn man einmal weg war
var wurf: Beutewurf
# Beute und Kisten nach 8-m-Feldern, damit niemand die ganze Karte absuchen muss
const BF := 8.0; var beute_f := {}; var kisten_f := {}
func _merke(f: Dictionary, p: Vector3, nr: int) -> void:
	var c := Vector2i(floori(p.x / BF), floori(p.z / BF)); if not f.has(c): f[c] = []
	f[c].append(nr)
func im_umkreis(f: Dictionary, d: Dictionary, p: Vector3, w: float) -> Array[int]: # Nummern im Umkreis w (bis 8 m)
	var l: Array[int] = []
	for i in range(floori((p.x - w) / BF), floori((p.x + w) / BF) + 1):
		for j in range(floori((p.z - w) / BF), floori((p.z + w) / BF) + 1):
			var c := Vector2i(i, j); if not f.has(c): continue
			var li: Array = f[c]
			for q in range(li.size() - 1, -1, -1):
				if not d.has(li[q]): li.remove_at(q)
				elif p.distance_squared_to(d[li[q]].p) < w * w: l.append(li[q])
	return l
func neue_nr() -> int: naechste_beute += 1; return naechste_beute * (1 << 32) + Netz.ich() # auf jedem Gerät eindeutig: der Absender vergibt sie, alle übernehmen sie
func leg_alle(p: Vector3, d: Array, von := Vector3.INF, meins := false) -> void: # für alle ablegen; meins: nicht sofort wieder selbst einsammeln
	var nr := neue_nr(); if meins: geworfen[nr] = true
	tat_alle(["leg", p, d, von, nr])
func _lege(nr: int, p: Vector3, d: Array, von := Vector3.INF, warte := 0.0) -> void: # d: [Art, Anzahl oder Magazin, Stufe]
	var n := Node3D.new(); var mi := MeshInstance3D.new(); mi.visibility_range_end = 60; var art: String = d[0]; var st: int = d[2] if d.size() > 2 else 0; n.add_child(mi)
	if Waffen.ist_waffe(art): # Waffen schweben, der Ring zeigt die Seltenheit
		mi.mesh = Soldat.waffennetz(art); mi.position.y = .62; mi.rotation = Vector3(0, fposmod(nr * .77, TAU), 0); mi.scale = Vector3.ONE * 1.25; wurf.dreher.append(mi); var ri := MeshInstance3D.new(); ri.name = "ring"; ri.mesh = _ring(st); ri.position.y = .03; ri.visibility_range_end = 60; n.add_child(ri)
	else: mi.mesh = Welt.requisit({verband = "ammo_box", platte = "metal_jerrycan_green", holz = "palette", ziegel = "cement_bag", metall = "Barrel_01"}.get(art, "ammo_box")); mi.scale = Vector3.ONE * ({holz = .5, ziegel = .7, metall = .45}.get(art, 1.25) as float)
	n.position = p; add_child(n); beute[nr] = {p = p, art = art, n = d[1], st = st, node = n, ab = 0.0, seit = t}; _merke(beute_f, p, nr)
	if von != Vector3.INF: beute[nr].ab = t + wurf.wirf(n, von, p, warte) # springt im Bogen heraus
static var _ringe := {}
static func _ring(st: int) -> Mesh: # leuchtender Fleck am Boden in der Farbe der Seltenheit
	if _ringe.has(st): return _ringe[st]
	var q := PlaneMesh.new(); q.size = Vector2(1.5, 1.5); var sh := Shader.new(); sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;\nuniform vec4 f : source_color;\nvoid fragment(){ vec2 p=(UV-.5)*2.; float r=length(p); float a=smoothstep(1.,.1,r)*.55+smoothstep(.06,.0,abs(r-.72+.04*sin(TIME*3.)))*.8; ALBEDO=f.rgb; ALPHA=a*smoothstep(1.,.8,r); }"; var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("f", Waffen.STUFE[st][1]); q.material = m; _ringe[st] = q; return q
func _kiste(nr: int, p: Vector3, w: float) -> void: var k := Truhe.new(); k.position = p; k.rotation.y = w; add_child(k); kisten[nr] = {p = p, node = k, auf = false, w = w}; _merke(kisten_f, p, nr)
func _streuort(m: Vector3, w: float, l: float) -> Vector3: # freier Platz am Boden in dieser Richtung, nie hinter einer Wand und nicht im Treppenloch
	var raum := get_world_3d().direct_space_state; var ri := Vector3(sin(w), 0, cos(w)); var d := l; var o := m + Vector3(0, 1.05, 0)
	for y: float in [1.05, .42]: # Brusthöhe und niedrig: auch unter einem Fenster ist Wand
		var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(m + Vector3(0, y, 0), m + Vector3(0, y, 0) + ri * (l + .35), WELT))
		if h: d = minf(d, maxf(0, (m + Vector3(0, y, 0)).distance_to(h.position) - .4))
	for f: float in [1.0, .55, .2]:
		var z := o + ri * d * f; var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(z, z - Vector3(0, 6, 0), WELT)); if h and (h.position.y > m.y - 1.2 or f < .3): return (h.position as Vector3) + Vector3(0, .05, 0)
	return Vector3(m.x, m.y + .06, m.z)
var _alt_n := 0
func _beute_altern() -> void: # Gastgeber räumt alle 20 s auf: was über drei Minuten herumliegt und niemand in der Nähe hat, verschwindet
	_alt_n += 1; if _alt_n % 20: return
	var da: Array[Vector3] = []; for id: int in akt: if not akt[id].bot: da.append(akt[id].global_position)
	for n: int in beute.keys():
		if n < 100000 or t - beute[n].seit < 180: continue
		var q: Vector3 = beute[n].p; if not da.any(func(x: Vector3) -> bool: return x.distance_to(q) < 70): tat_alle(["weg", n])
func _kiste_auf(nr: int, sa: int) -> void: # auf allen Geräten gleich: Inhalt und Flugbahnen kommen aus der Saat des Gastgebers
	var k: Dictionary = kisten[nr]; k.auf = true; var r := RandomNumberGenerator.new(); r.seed = sa
	if k.get("klein", false): # Munitionskiste: drei Packungen
		(k.node as Node3D).get_child(1).queue_free(); ton.da("laden", k.p, 2)
		for i in 3: _lege(nr * 100000 + i + 50, _streuort(k.p, i * TAU / 3 + r.randf() * .8, .8), _munpack(r), k.p + Vector3(0, .3, 0), i * .07)
		return
	(k.node as Truhe).auf(); ton.da("laden", k.p, 4); ton.da("kiste", k.p, 2)
	var w := Waffen.zufall(r); var mt: String = Waffen.W[w].mun; var li: Array = [[w, Waffen.W[w].mag, Waffen.wuerfel(r)], ["m:" + mt, Waffen.MUN[mt][1] * 2, 0], ["m:" + mt, Waffen.MUN[mt][1], 0], _munpack(r), ["verband", 2, 0] if r.randf() < .55 else ["platte", 1, 0]]; if r.randf() < .5: li.append([["holz", "ziegel", "metall"][r.randi() % 3], 40, 0])
	var vorn := Vector3(sin(k.w), 0, cos(k.w))
	for i in li.size(): var wi: float = k.w + lerpf(-1.05, 1.05, i / maxf(1, li.size() - 1)); _lege(nr * 100000 + i + 50, _streuort(k.p + vorn * .55, wi, .95 + .35 * (i % 2)), li[i], k.p + Vector3(0, .62, 0) + vorn * .1, Truhe.WURF + i * .08)
var taschen := {} # Nr -> {p, node, li}
static var _tnetz: Mesh
static func _taschennetz() -> Mesh: # Rucksack am Boden
	if _tnetz: return _tnetz
	var b := Bauer.new(); b.ton = Color(1, 1, 1); b.box("olivlack", Vector3(0, .17, 0), Vector3(.46, .32, .34), Basis(Vector3.UP, .1)); b.box("olivlack", Vector3(0, .35, .0), Vector3(.42, .08, .32), Basis(Vector3.RIGHT, .12)); b.box("olivlack", Vector3(0, .13, .20), Vector3(.30, .20, .10)); for x: float in [-.13, .13]: b.box("dunkel", Vector3(x, .24, .185), Vector3(.035, .32, .02)); b.box("gold", Vector3(x, .26, .20), Vector3(.05, .04, .02))
	for x: float in [-.26, .26]: b.box("olivlack", Vector3(x, .13, 0), Vector3(.08, .20, .24))
	b.rohr("dunkel", Vector3(-.17, .42, .02), Vector3(.17, .42, .02), .06, .06, 8, true); _tnetz = b.netz(); return _tnetz
func _tasche(nr: int, p: Vector3, li: Array) -> void:
	var n := Node3D.new(); var mi := MeshInstance3D.new(); mi.mesh = _taschennetz(); mi.scale = Vector3.ONE * 1.35; mi.visibility_range_end = 90; n.add_child(mi); var st := 0; for x: Array in li: if Waffen.ist_waffe(x[0]): st = maxi(st, x[2])
	var ri := MeshInstance3D.new(); ri.mesh = _ring(st); ri.scale = Vector3(1.4, 1, 1.4); ri.position.y = .03; ri.visibility_range_end = 60; n.add_child(ri); n.position = p; add_child(n); taschen[nr] = {p = p, node = n, li = li}
func tasche_nehmen(i: int) -> void: # einen Gegenstand aus der Tasche vor mir
	var nr := nahe_tasche(); if nr == 0 or not ich.lebt: return
	var li: Array = taschen[nr].li; if i < 0 or i >= li.size(): return
	if passt(li[i][0]): Netz.chef(["twill", nr, i, li[i][0]])
func nahe_tasche() -> int:
	var b := 2.6; var nr := 0
	for n: int in taschen: var d: float = ich.global_position.distance_to(taschen[n].p); if d < b: b = d; nr = n
	return nr
func _selbst_sammeln() -> void: # Munition und Material wandern von allein ins Gepäck
	if not ich.lebt or ich.modus != "boden" or auftakt and auftakt.phase == "insel": return
	for n: int in geworfen.keys(): if not beute.has(n) or ich.global_position.distance_to(beute[n].p) > 3.4: geworfen.erase(n)
	for n in im_umkreis(beute_f, beute, ich.global_position, 2.5):
		var b: Dictionary = beute[n]; if geworfen.has(n) or t < b.ab or not (b.art.begins_with("m:") or b.art in Bauten.ARTEN): continue
		if frei_sicht(b.p + Vector3(0, .35, 0)): Netz.chef(["will", n])
	var nr := nahe_tasche()
	if nr and ich.global_position.distance_to(taschen[nr].p) < 2.0:
		var li: Array = taschen[nr].li
		for i in range(li.size() - 1, -1, -1):
			var x: Array = li[i]; if x[0].begins_with("m:") or x[0] in Bauten.ARTEN: Netz.chef(["twill", nr, i, x[0]])
			if not taschen.has(nr): break
func _ausruestung(m: Vector3, li: Array) -> void:
	if li.size(): tat_alle(["tasche", randi() % 100000000 + 1, _streuort(m, randf() * TAU, .3), li])
func _ausruestung_lose(m: Vector3, li: Array) -> void: # alles, was jemand bei sich hatte, im Kreis ablegen
	for i in li.size(): var w := TAU * i / li.size() + .5; leg_alle(_streuort(m, w, .9 + .35 * (i % 2)), li[i], m + Vector3(0, .9, 0))
func naechstes() -> Array: # was in Reichweite liegt: ["b"/"k", Nr]
	var b := 2.6; var a := []; var p := ich.global_position
	var vor := Basis(Vector3.UP, ich.gier) * Vector3.FORWARD
	for k in im_umkreis(beute_f, beute, p, 2.6): # liegt mehreres da, zählt auch, wohin man schaut
		var d: float = p.distance_to(beute[k].p); if t < beute[k].ab: continue # fliegt noch oder ist eben erst gelandet
		d += .7 * (1.0 - vor.dot((beute[k].p - p).normalized())); if d < b + 1.4: if a.is_empty() or d < b: b = d; a = ["b", k]
	for k in im_umkreis(kisten_f, kisten, p, 2.6): var d: float = p.distance_to(kisten[k].p); if not kisten[k].auf and d < b: b = d; a = ["k", k]
	for k: int in taschen: var d: float = p.distance_to(taschen[k].p); if d < b: b = d; a = ["t", k]
	if a.is_empty(): var fn := nahes_fz(); if fn: a = ["f", fn]
	return a
func passt(art: String) -> bool: # ist noch Platz? Waffen werden notfalls getauscht
	if not Waffen.DINGE.has(art) or ich.slots.any(func(x: Dictionary) -> bool: return x.is_empty() or x.get("art", "") == art and x.n < Waffen.W[art].ding): return true
	hud.hinweis("Alle 5 Plätze sind voll", 1.2); return false
func _einstecken(d: Array) -> bool: # [Art, Menge oder Magazin, Stufe]
	var art: String = d[0]; var n: int = d[1]
	if Waffen.ist_waffe(art):
		var s := 0
		for i in 5: if ich.slots[i].is_empty(): s = i + 1; break
		if s == 0: s = maxi(1, ich.platz); _ablegen(s) # voll: gegen den aktiven Platz tauschen
		ich.slots[s - 1] = {art = art, st = d[2], mag = n}; if ich.platz == 0 or ich.platz == s or not Waffen.ist_waffe(ich.waffe): waehlen(s, true)
	elif art.begins_with("m:"): ich.vorrat[art.substr(2)] += n; hud.plus("+%d %s" % [n, Waffen.MUN[art.substr(2)][0]])
	elif Waffen.DINGE.has(art):
		var s := 0; for i in 5: if ich.slots[i].get("art", "") == art and ich.slots[i].n < Waffen.W[art].ding: s = i + 1; break
		if s: ich.slots[s - 1].n += n
		else:
			for i in 5: if ich.slots[i].is_empty(): s = i + 1; break
			if s == 0: hud.hinweis("Alle 5 Plätze sind voll", 1.2); return false
			ich.slots[s - 1] = {art = art, n = n}
	else: ich.mat[art] = mini(999, ich.mat[art] + n); hud.plus("+%d %s" % [n, {holz = "Holz", ziegel = "Ziegel", metall = "Metall"}[art]])
	return true
func tauschen(a: int, b: int) -> void: # Plätze umsortieren
	if a < 1 or b < 1 or a == b: return
	var x: Dictionary = ich.slots[a - 1]; ich.slots[a - 1] = ich.slots[b - 1]; ich.slots[b - 1] = x; 
	if ich.platz == a: ich.platz = b
	elif ich.platz == b: ich.platz = a
	ton.hier("laden", -12)
func wegwerfen_platz(s: int) -> void:
	if s < 1 or not ich.lebt or ich.slots[s - 1].is_empty(): return
	_ablegen(s); if ich.platz == s: waehlen(0)
	ton.hier("nimm", -8)
func ablegen_vorrat(art: String, alles := false) -> void: # Munition oder Material teilen: art "m:leicht" oder "holz"
	if not ich.lebt: return
	var mun := art.begins_with("m:"); var hab: int = ich.vorrat[art.substr(2)] if mun else ich.mat[art]; var n := hab if alles else mini(hab, int(Waffen.MUN[art.substr(2)][1]) if mun else 50); if n <= 0: return
	if mun: ich.vorrat[art.substr(2)] -= n
	else: ich.mat[art] -= n
	leg_alle(_streuort(ich.global_position, ich.gier + PI + randf_range(-.5, .5), 1.7), [art, n, 0], ich.kopf() - Vector3(0, .5, 0), true); ton.hier("nimm", -8)
func nahes() -> Array: # alles in Reichweite zur Auswahl: ["t", Tasche, Stelle, Ding] oder ["b", Nr, 0, Ding]
	var l := []; var nr := nahe_tasche(); if nr: for i in taschen[nr].li.size(): l.append(["t", nr, i, taschen[nr].li[i]])
	for n in im_umkreis(beute_f, beute, ich.global_position, 2.8): var b: Dictionary = beute[n]; if t >= b.ab: l.append(["b", n, 0, [b.art, b.n, b.st]])
	return l.slice(0, 8)
func nimm_nahes(e: Array) -> void:
	if e[0] == "t":
		if taschen.has(e[1]) and nahe_tasche() == e[1]: tasche_nehmen(e[2])
	elif beute.has(e[1]) and ich.lebt and passt(beute[e[1]].art): Netz.chef(["will", e[1]])
func nehmen() -> void:
	if ich.fz: aussteigen(); return
	var n := naechstes(); if n.is_empty() or not ich.lebt or ich.modus != "boden" or auftakt and auftakt.phase == "insel": return
	if n[0] == "f": einsteigen(n[1]); return
	if n[0] == "k": Netz.chef(["oeffne", n[1]]); return
	if n[0] == "t": tasche_nehmen(clampi(hud.twahl, 0, taschen[n[1]].li.size() - 1)); return
	if passt(beute[n[1]].art): Netz.chef(["will", n[1]])
func _ablegen(s: int) -> void:
	var x: Dictionary = ich.slots[s - 1]; if x.is_empty(): return
	leg_alle(_streuort(ich.global_position, ich.gier + PI, 1.2), [x.art, x.get("mag", x.get("n", 1)), x.get("st", 0)], ich.kopf() - Vector3(0, .5, 0)); ich.slots[s - 1] = {}
func wegwerfen() -> void: # aktiven Platz fallen lassen
	if ich.platz == 0 or not ich.lebt: return
	_ablegen(ich.platz); waehlen(0)
static var _baumfeld := {} # Zelle -> Namen der Bäume
static func baumfeld(w: Welt) -> void: # einmal beim Laden, sonst stockt das erste Bauteil
	if _baumfeld.is_empty():
		for k: String in w.fest.st:
			if k[0] != "T": continue
			var p: Vector3 = w.fest.st[k].p; var c := Vector2i(floori(p.x / G.T), floori(p.z / G.T)); if not _baumfeld.has(c): _baumfeld[c] = []
			_baumfeld[c].append(k)
func _baeume_weg(t_: String, z: Array) -> void: # Bäume, die im neuen Bauteil stünden, brechen weg
	baumfeld(welt); var weg := []; var y: float = z[2] * .64; var m := Vector2((z[0] + .5) * G.T, (z[1] + .5) * G.T); var h := Vector2(G.T * .5, G.T * .5) + Vector2(.3, .3)
	if t_ == "w":
		if z[3] % 2 == 0: m = Vector2((z[0] + .5) * G.T, z[1] * G.T); h.y = .6
		else: m = Vector2(z[0] * G.T, (z[1] + .5) * G.T); h.x = .6
	for i in range(-1, 2):
		for j in range(-1, 2):
			for k: String in _baumfeld.get(Vector2i(z[0] + i, z[1] + j), []):
				var p: Vector3 = welt.fest.st[k].p; if not welt.fest.lebt(k) or absf(p.x - m.x) > h.x or absf(p.z - m.y) > h.y or y > p.y + 4.5: continue
				weg.append(k)
	if weg.size(): tat_alle(["teilweg", weg])
func tat_alle(a: Array) -> void: netz_tat(Netz.ich(), a); Netz.alle(a)
# ---------- Netz: Taten und Lagen
func netz_tat(von: int, a: Array) -> void:
	match a[0]:
		"will": # nur der Gastgeber vergibt Beute, so bekommt sie niemand doppelt
			if Netz.meister() and beute.has(a[1]) and akt.has(von) and akt[von].lebt: tat_alle(["weg", a[1], von])
		"weg":
			if beute.has(a[1]):
				var b: Dictionary = beute[a[1]]; var wer: Akteur = akt.get(a[2]) if a.size() > 2 else null; beute.erase(a[1])
				if wer: wurf.zieh(b.node, wer)
				else: b.node.queue_free()
				if wer and wer == ich: ton.hier("nimm", -8); _einstecken([b.art, b.n, b.st])
		"tasche": _tasche(a[1], a[2], a[3])
		"twill":
			if Netz.meister() and taschen.has(a[1]) and akt.has(von) and akt[von].lebt:
				var tl: Array = taschen[a[1]].li; var ti: int = a[2] if a[2] < tl.size() and tl[a[2]][0] == a[3] else tl.find_custom(func(x: Array) -> bool: return x[0] == a[3]) # hat jemand davor etwas genommen, ist die Stelle verrutscht
				if ti >= 0: tat_alle(["tnimm", a[1], ti, a[3], von])
		"tnimm":
			if taschen.has(a[1]):
				var tl: Array = taschen[a[1]].li; var ti: int = a[2] if a[2] < tl.size() and tl[a[2]][0] == a[3] else -1; var d := []
				if ti >= 0: d = tl[ti]; tl.remove_at(ti)
				if tl.is_empty(): taschen[a[1]].node.queue_free(); taschen.erase(a[1])
				if d.size() and a.size() > 4 and a[4] == Netz.ich(): ton.hier("nimm", -8); _einstecken(d)
		"leg": _lege(a[4] if a.size() > 4 else neue_nr(), a[1], a[2], a[3] if a.size() > 3 else Vector3.INF)
		"oeffne": if Netz.meister() and kisten.has(a[1]) and not kisten[a[1]].auf: tat_alle(["kiste", a[1], randi() % 1000000])
		"kiste": if kisten.has(a[1]) and not kisten[a[1]].auf: _kiste_auf(a[1], a[2])
		"geleert": if kisten.has(a[1]) and not kisten[a[1]].auf and not kisten[a[1]].get("klein", false): kisten[a[1]].auf = true; (kisten[a[1]].node as Truhe).leer()
		"bau":
			if not bau.setzen(a[1], a[2], a[3], 0, a[4] if a.size() > 4 else von): return
			if Netz.meister(): _baeume_weg(a[1], a[2])
			if von_profi(a, 4): _profi_wand(a[1], a[2])
			if a[1] != "w": _anheben(a[1], a[2], 0, von_profi(a, 4))
			ton.da("bau", Bauten.lage(a[1], a[2][0], a[2][1], a[2][2], a[2][3]).origin)
		"tuer": bau.tuer(a[1], a[2])
		"form":
			if not bau.teile.has(a[1]): return
			var hing := bau._nachbarn(a[1]) if Netz.meister() else {}; bau.umbauen(a[1], a[2], a[3] if a.size() > 3 else -1); var tl: Dictionary = bau.teile[a[1]]; ton.da("bau", (tl.node as Node3D).global_position)
			if tl.typ != "w" and ich: _anheben(tl.typ, [tl.i, tl.j, tl.y, tl.r], a[2], von_profi(a, 4))
			if Netz.meister(): var los := bau.nach_edit(a[1], hing); if los.size(): tat_alle(["teilweg", los])
		"teilweg":
			for k: String in a[1]:
				if welt.fest.lebt(k) and welt.fest.st[k].typ == "b": _beute_faellt(welt.fest.st[k])
				if edit.size() and edit.k == k: edit_zu()
				bau.entfernen(k)
		"teilhp": bau.zeige(a[1], a[2], a[3])
		"schuss": schuss_zeigen(von if a.size() < 4 else a[3], a[1], a[2])
		"raster": _raster(a[1], a[2], a[3])
		"phieb": if akt.has(a[1]): akt[a[1]].sol.hieb(); ton.da("hacke", akt[a[1]].global_position)
		"hieb": if akt.has(von): akt[von].sol.hieb()
		"schaden": if Netz.meister(): _schaden(a[1], a[2], von)
		"teilsch": if Netz.meister(): _teilschaden(a[1], a[2], akt[von].global_position if akt.has(von) else Vector3.ZERO)
		"heil":
			if Netz.meister() and akt.has(von) and akt[von].lebt:
				var x: Akteur = akt[von]
				if a[1] == "verband": x.hp = minf(100, x.hp + 35)
				else: x.sch = minf(100, x.sch + 50)
				tat_alle(["hp", von, x.hp, x.sch])
		"hp": if akt.has(a[1]): var x: Akteur = akt[a[1]]; var v := x.hp + x.sch; x.hp = a[2]; x.sch = a[3]; if x == ich and v > x.hp + x.sch + .5 and a.size() > 4: hud.getroffen(a[4])
		"tot": _tot(a[1], a[2], a[3])
		"auftakt": if auftakt: auftakt.netz(von, a)
		"mark":
			if a[1] == Vector2.INF: marken.erase(von)
			else: marken[von] = a[1]
		"wein": if Netz.meister() and fahrz.has(a[1]) and fahrz[a[1]].frei() >= 0: tat_alle(["ein", a[1], a[2] if fahrz[a[1]].sitze[a[2]] == 0 else fahrz[a[1]].frei(), von]) # zwei wollen denselben Platz: der Gastgeber entscheidet
		"ein":
			if a.size() > 3: von = a[3]
			if akt.has(von) and fahrz.has(a[1]) and akt[von].fz == null:
				var f: Fahrzeug = fahrz[a[1]]; var i: int = a[2] if f.sitze[a[2]] == 0 else f.frei(); if i < 0: return
				var x: Akteur = akt[von]; f.sitze[i] = von; x.fz = f; x.fz_i = i; x.modus = "fahr"; x.collision_mask = 0; f.ruhe = 0
				if i == 0: f.herr = von; f.ziel = f.global_transform; f.stumm = 9; f.ziel_v = f.velocity
				ton.da("laden", f.global_position, 0)
		"aus": if akt.has(von) and akt[von].fz: _fz_raus(akt[von])
		"fzsch": if Netz.meister(): _fz_schaden(a[1], a[2], von)
		"fzhp": if fahrz.has(a[1]): fahrz[a[1]].hp = a[2]
		"fzweg":
			if fahrz.has(a[1]):
				var f: Fahrzeug = fahrz[a[1]]; var p := f.global_position + Vector3(0, .8, 0); for id: int in f.sitze.duplicate(): if akt.has(id): _fz_raus(akt[id])
				f.queue_free(); fahrz.erase(a[1]); fx.knall(p, 1.3); fx.bruch(p, "metall", Vector3(1.8, 1.0, 2.2), 2.4); fx.bruch(p, "metall", Vector3(1.8, 1.0, 2.2), 1.5)
				if Netz.meister(): _druckwelle(p, 6.0, a[2] if a.size() > 2 else 0)
		"tanz": if akt.has(von) and akt[von] != ich: akt[von].sol.tanze(a[1])
		"abbruch": if von == 1 and Netz.ich() != 1 and not fertig: get_tree().current_scene.call_deferred("_raus")
		"ende": _ende(a[1])
		"runde": runde = a[1]; siege = a[2]; _duell_runde()
		"zone": von_z = a[1]; von_r = a[2]; ziel_z = a[3]; ziel_r = a[4]; phase = a[5]; pt = a[6]; zieht = a[7]
func netz_lage(id: int, d: PackedFloat32Array) -> void:
	if not akt.has(id) or id == Netz.ich(): return
	var a: Akteur = akt[id]; a.netz_ziel = Vector3(d[0], d[1], d[2]); a.netz_v = Vector3(d[3], d[4], d[5]); a.gier = d[6]; a.neig = d[7]; var f := int(d[8]); a.ducken = f & 1; a.zielen = f & 2; a.modus = "fahr" if a.fz else ["boden", "fall", "gleit", "flug"][(f >> 2) & 3] as String; a.waffe = Waffen.W.keys()[(f >> 4) & 7]; a.ladezeit = 1.0 if f & 128 else 0.0; a.heilzeit = 1.0 if f & 256 else 0.0; a.stumm = 0
func _lage_senden() -> void:
	var f := (1 if ich.ducken else 0) | (2 if ich.zielen else 0) | (maxi(0, ["boden", "fall", "gleit", "flug"].find(ich.modus)) << 2) | (Waffen.W.keys().find(ich.waffe) << 4) | (128 if ich.ladezeit > 0 else 0) | (256 if ich.heilzeit > 0 else 0); var p := ich.global_position; var v := ich.velocity; Netz.lage.rpc(PackedFloat32Array([p.x, p.y, p.z, v.x, v.y, v.z, ich.gier, ich.neig, f]))
func _bots_senden() -> void: # Gastgeber: nahe Bots, dazu die Zahl der Lebenden
	var d := PackedFloat32Array([lebend, t])
	for id: int in akt: var a: Akteur = akt[id]; if a.bot: d.append_array(PackedFloat32Array([id, a.global_position.x, a.global_position.y, a.global_position.z, a.gier, a.neig, Waffen.W.keys().find(a.waffe) | (8 if a.lebt else 0) | (16 if a.ducken else 0) | (["boden", "fall", "gleit"].find(a.modus) << 5), a.hp]))
	Netz.bots.rpc(d)
func netz_bots(d: PackedFloat32Array) -> void:
	lebend = int(d[0]); var da := {}
	for i in range(2, d.size(), 8):
		var id := int(d[i]); da[id] = true
		if not akt.has(id): _bot_neu(id, botname(-1 - id), 1000 - id); akt[id].global_position = Vector3(d[i + 1], d[i + 2], d[i + 3]); akt[id].netz_ziel = akt[id].global_position
		var a: Akteur = akt[id]; var p := Vector3(d[i + 1], d[i + 2], d[i + 3]); a.netz_v = (p - a.netz_ziel) / .12 if a.stumm > .02 else a.netz_v; if a.netz_v.length() > 8: a.netz_v = a.netz_v.normalized() * 6
		a.netz_ziel = p; a.gier = lerp_angle(a.gier, d[i + 4], .6); a.neig = d[i + 5]; var f := int(d[i + 6]); a.waffe = Waffen.W.keys()[f & 7]; a.lebt = f & 8; a.ducken = f & 16; a.modus = ["boden", "fall", "gleit"][clampi((f >> 5) & 3, 0, 2)]; a.hp = d[i + 7]; a.stumm = 0
	for id: int in akt.keys(): if akt[id].bot and not da.has(id): akt[id].queue_free(); akt.erase(id)
func spieler_weg(id: int) -> void:
	if akt.has(id) and akt[id].fz: _fz_raus(akt[id])
	for n: int in fahrz: if fahrz[n].herr == id: fahrz[n].herr = 1; fahrz[n].velocity = Vector3.ZERO
	if akt.has(id): akt[id].queue_free(); akt.erase(id); if modus == "br": lebend -= 1
	if modus == "duell" and not fertig: _ende(Netz.ich())
	hud.hinweis("Mitspieler hat verlassen", 3)
# ---------- Schaden (nur Gastgeber)
func _schaden(ziel: int, s: float, von: int) -> void:
	if ferne.has(ziel) and G.a_ok(): # Admin trifft über die ganze Karte
		var b: Dictionary = ferne[ziel]; b.hp -= s
		if b.hp <= 0: ferne.erase(ziel); lebend -= 1; ich.abschuesse += 1; hud.meldung("%s  >  %s" % [ich.anzeige, b.name]); hud.hinweis("Ausgeschaltet: " + b.name, 2); _pruefe_ende()
		return
	if not akt.has(ziel): return
	if ziel == ich.id and G.a("god"): return
	var a: Akteur = akt[ziel]; if not a.lebt or pause > 0 and modus == "duell": return
	if akt.has(von) and akt[von].team == a.team and von != ziel and not a.bot and modus == "br" and not akt[von].bot: return
	var r := minf(a.sch, s); a.sch -= r; a.hp -= s - r; var q := Vector3.ZERO; if akt.has(von): q = akt[von].global_position
	if a.bot: a.ki.wut = von; a.ki.wt = 6.0
	tat_alle(["hp", ziel, a.hp, a.sch, q])
	if a.hp <= 0: tat_alle(["tot", ziel, von, a.anzeige])
func _tot(ziel: int, von: int, n: String) -> void:
	if not akt.has(ziel): return
	var a: Akteur = akt[ziel]; if not a.lebt: return
	if a.fz: _fz_raus(a)
	a.lebt = false; a.hp = 0; a.collision_layer = 0; var vn := "Sturm"; a.stoss = Vector3.ZERO
	if akt.has(von) and von != ziel: var ri: Vector3 = (a.global_position - akt[von].global_position).normalized(); a.stoss = ri * (4.6 if akt[von].waffe in ["flinte", "praezision"] else 2.6) + Vector3(0, .9, 0)
	if akt.has(von): akt[von].abschuesse += 1; vn = akt[von].anzeige
	hud.meldung("%s  >  %s" % [vn, n]); if von == Netz.ich() and ziel != von: hud.hinweis("Ausgeschaltet: " + n, 2)
	if modus == "br":
		lebend -= 1
		if a.bot and Netz.meister(): _ausruestung(a.global_position, _bot_beute(a))
		elif a == ich:
			var li := []
			for x: Dictionary in a.slots: if x.size(): li.append([x.art, x.get("mag", x.get("n", 1)), x.get("st", 0)])
			for m: String in a.vorrat: if a.vorrat[m] > 0: li.append(["m:" + m, a.vorrat[m], 0])
			for m: String in a.mat: if a.mat[m] > 0: li.append([m, a.mat[m], 0])
			_ausruestung(a.global_position, li)
	if modus == "br" and a == ich and not fertig: platz_ich = lebend + 1; _abrechnen(false); hud.raus_platz(platz_ich, lohn)
	if modus == "bau" and a == ich: get_tree().create_timer(2.5).timeout.connect(_beleben)
	if Netz.meister(): _pruefe_ende()
func _beleben() -> void: if ich: ich.lebt = true; ich.hp = 100; ich.sch = 50; ich.collision_layer = 2; ich.modus = "boden"
func _pruefe_ende() -> void:
	if fertig: return
	if modus == "duell":
		var l := []; for id: int in akt: if akt[id].lebt: l.append(id)
		if l.size() <= 1 and pause <= 0: if l.size(): siege[l[0]] += 1
		if l.size() <= 1 and pause <= 0: pause = 3.5
	elif modus == "br":
		var team := 0; for id: int in akt: if not akt[id].bot and akt[id].lebt: team += 1
		if team == 0: tat_alle(["ende", 0])
		elif lebend <= team: tat_alle(["ende", 1])
var platz_ich := 0 # Platzierung beim eigenen Ausscheiden, 0 solange man lebt
func _ende(wer: int) -> void:
	if fertig: return
	for id: int in akt: if akt[id].bot: akt[id].wunsch = Vector2.ZERO; akt[id].velocity = Vector3.ZERO # sonst laufen die Beine nach dem Ende auf der Stelle
	if ich.fz: aussteigen()
	fertig = true; var sieg := wer == 1 if modus == "br" else wer == Netz.ich(); if modus != "br": lebend = 1 if sieg else 2
	_abrechnen(sieg); if sieg: _sieg_start()
	hud.ende(sieg, (1 if sieg else (platz_ich if platz_ich else lebend + 1)) if modus == "br" else lebend, ich.abschuesse, lohn)
func _teilschaden(k: String, s: float, von := Vector3.ZERO) -> void: # nur Gastgeber
	if G.a("unbreak") and bau.teile.has(k) and bau.teile[k].von == ich.id: return
	var hp := bau.treffer(k, s); if hp < 0: return
	if hp > 0: tat_alle(["teilhp", k, hp, von])
	else: tat_alle(["teilweg", bau.folgen([k])])
func _beute_faellt(b: Dictionary) -> void: # Ausrüstung auf einem zerstörten Boden fällt eine Etage tiefer
	for l: Dictionary in [beute, kisten, taschen]:
		for n: int in l:
			var q: Vector3 = l[n].p; if q.x < b.i * G.T or q.x > (b.i + 1) * G.T or q.z < b.j * G.T or q.z > (b.j + 1) * G.T or q.y < b.y * .64 - .2 or q.y > b.y * .64 + 1.5: continue
			q.y -= G.H if b.y > 0 else 0.0; l[n].p = q; if is_same(l, beute) and wurf.verschiebe(l[n].node, q): continue
			var tw := create_tween(); tw.tween_property(l[n].node, "position:y", (l[n].node as Node3D).position.y - (G.H if b.y > 0 else 0.0), .7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
var blick_teil := ""; var blick_t := 0.0   # zuletzt getroffenes Teil, für die Anzeige der Haltbarkeit
func teil_getroffen(k: String) -> void: blick_teil = k; blick_t = 2.6
# ---------- Waffen
func waehlen(n: int, sofort := false) -> void: # 0 Hacke, 1 bis 5 Plätze
	if n > 0 and ich.slots[n - 1].is_empty(): return
	if ich.platz == n and not sofort: baut = false; return
	edit_zu(); ich.platz = n; var x := ich.sl(); ich.waffe = x.get("art", "hacke"); ich.stufe = x.get("st", 0); ich.ladezeit = 0; ich.takt = .28; baut = false; ich.heilzeit = 0; ich.zielen = false; salve = 0; ton.hier("laden", -10)
func laden() -> void:
	var w := ich.waffe; var x := ich.sl(); if not Waffen.ist_waffe(w) or ich.ladezeit > 0 or x.mag >= Waffen.W[w].mag or ich.vorrat[Waffen.W[w].mun] <= 0: return
	ich.ladezeit = Waffen.W[w].laden * Waffen.STUFE[ich.stufe][3] * (.3 if G.a("instRel") else 1.0); ton.hier("laden")
func heilen(art: String) -> void:
	if ich.heilzeit > 0 or ich.sl().get("art", "") != art: return
	if ich.hp >= 100 if art == "verband" else ich.sch >= 100: hud.hinweis("Schon voll", .8); ich.takt = .6; return
	ich.heilzeit = 2.4 if art == "verband" else 3.2; ich.heilart = art; baut = false
var auftakt: Auftakt; var kampf_t := 0.0; var salve := 0; var rueck_offen := Vector2.ZERO
func _geheilt() -> void:
	var x := ich.sl(); ton.hier("nimm"); Netz.chef(["heil", ich.heilart]); if modus == "bau": return
	x.n -= 1; if x.n <= 0: ich.slots[ich.platz - 1] = {}; waehlen(0)
const WELT := 1; const FIGUR := 2 # Kollisionsebenen: 1 Gelände, Häuser, Bauteile, Bäume, Truhen, Fahrzeuge; 2 Figuren
func strahl(o: Vector3, d: Vector3, w: float, ohne: Akteur, maske := WELT | FIGUR) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(o, o + d * w, maske, [ohne.get_rid()]); return get_world_3d().direct_space_state.intersect_ray(q)
func _freunde() -> Array[RID]: # die eigene Figur und das Team halten keinen Strahl auf
	var l: Array[RID] = [ich.get_rid()]
	for id: int in akt: if akt[id] != ich and akt[id].team == ich.team: l.append(akt[id].get_rid())
	return l
const RUECK := .40 # so weit vor der Figur beginnt der Zielstrahl schon, damit auch zählt, was direkt neben der Schulter steht
func zielstrahl(weit: float, ab := Vector2.ZERO, ohne: Array[RID] = _freunde()) -> Dictionary: # {p, s, d}: was unter dem Fadenkreuz liegt. ab: Streuung quer zum Blick
	var m := kam.get_viewport().get_visible_rect().size * .5; var ko := kam.project_ray_origin(m); var d := (kam.project_ray_normal(m) + kam.global_basis.x * ab.x + kam.global_basis.y * ab.y).normalized()
	var von := ko + d * maxf(0, (ich.kopf() - ko).dot(d) - RUECK); var bis := von + d * (weit + RUECK) # was zwischen Kamera und Rücken liegt, zählt nicht
	var s := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(von, bis, WELT | FIGUR, ohne)); return {p = s.position if s else bis, s = s, d = d}
func _freie_bahn(von: Vector3, p: Vector3, ohne: Array[RID]) -> Dictionary: # was auf dem Weg zum Zielpunkt im Weg steht, sonst leer
	var d := p - von; if d.length() < .06: return {}
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(von, p - d.normalized() * .05, WELT | FIGUR, ohne))
func schiessen() -> void:
	var w := ich.waffe; var W: Dictionary = Waffen.W[w]
	if ich.takt > 0 or ich.ladezeit > 0 or not ich.lebt or ich.modus != "boden" or ich.heilzeit > 0: return
	if w == "hacke": _hieb(); return
	if Waffen.DINGE.has(w): heilen(w); return
	var x := ich.sl(); if x.mag <= 0: laden(); return
	var sf: float = Waffen.STUFE[ich.stufe][2]
	ich.takt = W.takt * 100.0 / G.az("rapid"); x.mag -= 0 if G.a("infAmmo") else 1; ich.sol.rueck = 1.0
	salve += 1
	if not G.a("noRec"): # jede Waffe zieht anders: Muster plus Zufall, ein Teil federt zurück
		var kr: float = (.62 if ich.zielen else 1.0) * (.8 if ich.ducken else 1.0) * minf(1.0, .55 + salve * .09 if W.get("auto", false) else 1.0); var hoch_: float = W.rueck * kr * randf_range(.85, 1.15); var quer: float = W.seit * kr * (W.muster * (1.0 if salve % 14 < 8 else -1.3) + randfn(0, .8)); ich.neig += hoch_; ich.gier += quer; rueck_offen += Vector2(quer, hoch_) * W.holt
	ruck = 1.0; var st: float = W.streu * (.35 if ich.zielen else 1.0) + ich.streu * .02 + Vector2(ich.velocity.x, ich.velocity.z).length() * .0028; ich.streu = minf(1.6, ich.streu + .28)
	if G.a("noSpr"): st = 0.0 if W.n == 1 else .012; ich.streu = 0
	var wz := _wandziel(W)
	if wz.size(): schuss_zeigen(ich.id, wz[1], w); hud.trefferzeichen(true, W.sch * W.kopf * W.n * sf); ton.hier("treffer", -8); Netz.chef(["schaden", wz[0], W.sch * W.kopf * W.n * sf]); return
	var o := ich.kopf(); var summe := {}; var enden: Array = []; var ohne := _freunde()
	for i in W.n:
		var zs := zielstrahl(W.weit, Vector2(randfn(0, st * .5), randfn(0, st * .5)), ohne); var s: Dictionary = zs.s; var ziel: Vector3 = zs.p
		var s2 := _freie_bahn(o, ziel, ohne); if s2: s = s2; ziel = s2.position # nicht durch Deckung direkt vor der Figur
		enden.append(ziel); if not s: continue
		var c: Object = s.collider; var ab := clampf(1.15 - o.distance_to(ziel) / W.weit, .35, 1.0)
		if c is Akteur:
			var k: bool = ziel.y - (c as Akteur).global_position.y > (1.52 if not (c as Akteur).ducken else 1.1); summe[c] = summe.get(c, 0.0) + W.sch * sf * (W.kopf if k else 1.0) * ab; if k: summe["k"] = 1
		elif c is Fahrzeug: summe[c] = summe.get(c, 0.0) + W.bau
		else: var tk := Fest.was(s); if tk != "": summe[tk] = summe.get(tk, 0.0) + W.bau
		if i < 4 and (c is Fahrzeug or c is Node and _aus_metall(s)): fx.funken(ziel, s.normal, 5)
	ich.sol.pump = 1.0; schuss_zeigen(ich.id, enden[0], w); if W.n > 1: for i in range(1, 5): _spur(ich.muendung(), enden[i])
	Netz.alle(["schuss", enden[0], w])
	for k: Variant in summe:
		if k is Akteur: hud.trefferzeichen(summe.has("k"), summe[k]); ton.hier("treffer", -8); Netz.chef(["schaden", (k as Akteur).id, summe[k]])
		elif k is Fahrzeug: hud.trefferzeichen(false, summe[k]); Netz.chef(["fzsch", (k as Fahrzeug).nr, summe[k]])
		elif k is String and k != "k": teil_getroffen(k); Netz.chef(["teilsch", k, summe[k]])
const HIEB_T := .27; var hieb_t := -1.0 # Zeit bis zum Einschlag
func _aus_metall(s: Dictionary) -> bool: var l := bau.leben(Fest.was(s)); return l.size() > 0 and l[2] == "metall"
func _hieb() -> void: ich.takt = Waffen.W.hacke.takt; ich.sol.hieb(); Netz.alle(["hieb"]); hieb_t = HIEB_T
func hackziel() -> Dictionary: # Treffer der Spitzhacke: genau das, was unter dem Fadenkreuz liegt, wenn es in Reichweite der Figur ist
	var ohne := _freunde(); var weit: float = Waffen.W.hacke.weit; var s: Dictionary = zielstrahl(weit + 1.2, Vector2.ZERO, ohne).s; if s.is_empty(): return {}
	var g := ich.global_position; var p: Vector3 = s.position; var y := clampf(p.y, g.y + .4, ich.kopf().y); if p.distance_to(Vector3(g.x, y, g.z)) > weit: return {}
	var sperre := {} # von Kopf, Brust oder Schulter aus muss der Punkt erreichbar sein, sonst trifft die Hacke das Hindernis
	for v: Vector3 in [ich.kopf(), Vector3(g.x, g.y + 1.05, g.z), ich.kopf() + kam.global_basis.x * .34 - Vector3(0, .2, 0)]:
		var h := _freie_bahn(v, p, ohne); if h.is_empty() or h.collider == s.collider and h.shape == s.shape: return s
		if sperre.is_empty(): sperre = h
	return sperre
var hacke_da := false # unter dem Fadenkreuz liegt etwas, das ein Hieb jetzt träfe
func _hackbar(s: Dictionary) -> bool: return s.size() > 0 and (s.collider is Akteur or s.collider is Fahrzeug or Fest.was(s) != "")
func _hieb_trifft() -> void:
	if not ich.lebt or ich.waffe != "hacke" or ich.modus != "boden": return
	var s := hackziel(); if s.is_empty(): return
	var c: Object = s.collider; var p: Vector3 = s.position; ton.da("hacke", p); staub(p, .7); ruck = 2.2; fx.stoss(.16)
	if c is Fahrzeug or _aus_metall(s): fx.funken(p, s.normal, 7)
	if c is Akteur: Netz.chef(["schaden", (c as Akteur).id, 20.0]); hud.trefferzeichen(false, 20); return
	if c is Fahrzeug: Netz.chef(["fzsch", (c as Fahrzeug).nr, 40.0]); hud.trefferzeichen(false, 40); return
	var k := Fest.was(s); var l := bau.leben(k); if k == "" or l.is_empty(): return
	teil_getroffen(k); Netz.chef(["teilsch", k, 50.0]); if bau.teile.has(k): return # Eigene Bauteile geben nichts zurück
	var art: String = l[2]; var n: int = 9 + int(minf(9, l[1] / 40.0)); n += 12 if l[0] <= 50 else 0; ich.mat[art] = mini(999, ich.mat[art] + n); hud.plus("+%d %s" % [n, {holz = "Holz", ziegel = "Ziegel", metall = "Metall"}[art]])
func schuss_zeigen(id: int, e: Vector3, w: String) -> void:
	if not akt.has(id): return
	var a: Akteur = akt[id]; var m := a.muendung(); a.sol.rueck = 1.0; ton.da(w, m, 6 if a == ich else 4); blitz.global_position = m; blitz.light_energy = 2.6; _feuer(a, m); _spur(m, e); staub(e, .35); hud.laut_da(a, m, "schuss")
var huelsen: Array[RigidBody3D] = []; var hu_i := 0; var flamme: MeshInstance3D; var flamme_t := 0.0
func _feuer_bauen() -> void: # beim Rundenstart, damit der erste Schuss nicht ruckelt
	flamme = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(.42, .42); var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .5); g.fill_to = Vector2(.96, .5); g.width = 64; g.height = 64; var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, .18, .45, 1.0]); gr.colors = PackedColorArray([Color(1, .96, .82, 1), Color(1, .78, .36, .85), Color(1, .42, .10, .22), Color(1, .3, .05, 0)]); g.gradient = gr
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mt.albedo_texture = g; mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mt.billboard_keep_scale = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; q.material = mt; flamme.mesh = q; flamme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(flamme)
	var hm := CylinderMesh.new(); hm.top_radius = .0055; hm.bottom_radius = .0065; hm.height = .036; hm.radial_segments = 8; hm.rings = 1; var ms := StandardMaterial3D.new(); ms.albedo_color = Color(.80, .60, .27); ms.metallic = .9; ms.roughness = .32; hm.material = ms; var form := SphereShape3D.new(); form.radius = .012
	for i in 16: var k := RigidBody3D.new(); k.mass = .02; k.collision_layer = 0; k.collision_mask = 1; k.freeze = true; k.visible = false; k.continuous_cd = true; var mi := MeshInstance3D.new(); mi.mesh = hm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; k.add_child(mi); var c := CollisionShape3D.new(); c.shape = form; k.add_child(c); add_child(k); huelsen.append(k)
func _feuer(a: Akteur, m: Vector3) -> void: # Mündungsfeuer und ausgeworfene Hülse, die mit echter Physik zu Boden fällt
	if flamme == null or m.distance_squared_to(kam.global_position) > 900: return
	flamme.global_position = m + a.blick() * .06; flamme.scale = Vector3.ONE * randf_range(.7, 1.25); flamme.visible = true; flamme_t = .045
	var h := huelsen[hu_i]; hu_i = (hu_i + 1) % huelsen.size(); var b := Basis(Vector3.UP, a.gier); h.freeze = false; h.global_transform = Transform3D(b * Basis(Vector3.RIGHT, PI / 2), m - a.blick() * .38 + b * Vector3(.04, .03, 0)); h.linear_velocity = a.velocity + b * Vector3(randf_range(1.4, 2.3), randf_range(1.5, 2.3), randf_range(-.1, .6)); h.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20)); h.visible = true; h.sleeping = false
func _spur(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b); if l < 1.5: return
	var s := spuren[spur_i]; spur_i = (spur_i + 1) % spuren.size(); s.visible = true; s.global_position = a.lerp(b, .5); s.look_at(b, Vector3.UP if absf((b - a).normalized().y) < .98 else Vector3.RIGHT); s.scale = Vector3(1, 1, l); s.set_meta("t", .05)
func staub(p: Vector3, g: float) -> void: fx.staub(p, g)
# ---------- Bauen
const MF := [Color(1, .80, .20), Color(.35, .75, 1.0), Color(.45, .90, .45), Color(1, .50, .72)] # Farben der Markierungen
var marken := {}            # Spieler -> Ort auf der Karte
var sieg_t := -1.0; var lohn := {}; var abgerechnet := false
func _abrechnen(sieg: bool) -> void: # Erfahrung, Royals und Statistik einmal je Runde
	if abgerechnet or modus == "bau": return
	abgerechnet = true; lohn = Profil.runde(modus, sieg, 1 if sieg else (lebend + (1 if not ich.lebt else 0)), ich.abschuesse, kampf_t)
func _sieg_start() -> void: # Zeitlupe, Kamerafahrt, Tanz, Konfetti
	sieg_t = 0.0; Engine.time_scale = .28; ich.zielen = false; baut = false; feuer = false; ich.wunsch = Vector2.ZERO; if edit.size(): edit_zu()
	tanzen(Profil.tanz(0)); ton.hier("sieg", 0); get_tree().create_timer(1.3, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)
	for i in 5:
		var c := CPUParticles3D.new(); c.amount = [26, 44, 60][G.qual]; c.lifetime = 4.5; c.preprocess = .0; c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; c.emission_box_extents = Vector3(5, .4, 5); c.direction = Vector3.DOWN; c.spread = 40; c.gravity = Vector3(0, -1.1, 0); c.initial_velocity_min = .4; c.initial_velocity_max = 1.4; c.angular_velocity_max = 300; c.angle_max = 360; c.damping_max = .6; var q := QuadMesh.new(); q.size = Vector2(.07, .11); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = [Color(1, .78, .2), Color(.95, .3, .22), Color(.3, .75, 1), Color(.95, .95, .95), Color(.5, .9, .4)][i]; q.material = m; c.mesh = q; add_child(c); c.global_position = ich.global_position + Vector3(0, 6.5, 0)
func _siegkamera(dt: float) -> void:
	if sieg_t < 0: return
	sieg_t += dt / maxf(Engine.time_scale, .05); var w := sieg_t * .32 + 2.6; var r := lerpf(5.2, 3.5, smoothstep(0, 3.5, sieg_t)); var m := ich.glatt() + Vector3(0, 1.15, 0); var ri := Basis(Vector3.UP, ich.gier) * Vector3(sin(w) * r, .55, cos(w) * r); var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(m, m + ri, 1)); kam.global_position = (h.position as Vector3).lerp(m, .12) if h else m + ri; kam.look_at(m + Vector3(0, .25, 0)); kam.h_offset = lerpf(0, .75, smoothstep(.8, 2.0, sieg_t)); kam.fov = 52; ich.sol.visible = true
func tanzen(n: String) -> void: # "" beendet
	if n == ich.sol.tanz or n != "" and (not ich.lebt or ich.modus != "boden"): return
	ich.sol.tanze(n); ton.tanz(n); Netz.alle(["tanz", n])
var bau_halt := {}          # gedrückt gehaltene Bauteiltasten
var bau_puffer := {}        # kurz vorgemerkte Tastendrücke: Teil -> Restzeit
var bau_folge := {}         # Teil -> Zeit bis zum nächsten Setzen beim Halten
func bau_an(typ: String) -> void: bau_t = typ; baut = true; ich.heilzeit = 0
func bau_druck(typ: String) -> void: # Taste gedrückt: sofort setzen, sonst kurz weiter versuchen
	if ich.heilzeit > 0: ich.heilzeit = 0
	bau_t = typ; bau_folge[typ] = .10
	if _setze(typ, false) != "": bau_puffer[typ] = .20
func _loesung(typ: String) -> Dictionary:
	var E := ich.global_position + Vector3(0, 1.45, 0); var f := -kam.global_basis.z; f = ich.blick(); var D := (kam.global_position + f * (kdist + 6.0) - E).normalized(); return bau.loese(typ, ich.global_position, ich.gier, ich.neig, D, ich.id, ich.is_on_floor())
func _setze(typ: String, halten: bool) -> String: # Ziel wird immer frisch für genau dieses Teil bestimmt
	if not ich.lebt or ich.modus != "boden": return "geht nicht"
	var l := _loesung(typ); if l.grund != "": return l.grund
	if halten and l.neben: return "Steht schon"
	if modus != "bau" and not G.a("infMats"):
		if ich.mat[bau_art] < 10: for q: String in Bauten.ARTEN: if ich.mat[q] >= 10: bau_art = q; break
		if ich.mat[bau_art] < 10: return "Zu wenig Material"
		ich.mat[bau_art] -= 10
	tat_alle(["bau", typ, l.z, bau_art]); return ""
func _bau_takt(dt: float) -> void:
	for typ: String in bau_puffer.keys():
		var g := _setze(typ, false); bau_puffer[typ] -= dt
		if g == "": bau_puffer.erase(typ)
		elif bau_puffer[typ] <= 0:
			bau_puffer.erase(typ)
			if g != "Steht schon": hud.hinweis(g, .9)
	var an := bau_halt.keys()
	if feuer and baut and not bau_t in an: an.append(bau_t)
	if "r" in an: an.erase("r"); an.push_front("r")
	for typ: String in an:
		if typ == "w" and "r" in an: # Treppe und Wand zusammen gehalten: Wand erst, wenn die nächste Treppe steht
			var u := bau.rampe_unter(ich.global_position)
			if u.size(): var h: Vector2i = Bauten.HOCH[u.r]; if bau._platz("r", u.i + h.x, u.j + h.y, u.y + 6) == "": continue
		bau_folge[typ] = bau_folge.get(typ, 0.0) - dt
		if bau_folge[typ] <= 0 and _setze(typ, true) == "": bau_folge[typ] = .04
func von_profi(a: Array, i: int) -> bool: return a.size() > i and a[i] is int and a[i] == Profi.ID
func _profi_wand(typ: String, z: Array) -> void: # steht man genau auf der Kante, rutscht man neben die neue Wand
	if typ != "w" or ich == null or ich.fz: return
	var p := ich.global_position; var y: float = z[2] * Bauten.S; if p.y > y + G.H - .1 or p.y + 1.8 < y: return
	var laengs: float = (p.x / G.T - z[0]) if z[3] == 0 else (p.z / G.T - z[1]); if laengs < 0 or laengs > 1: return
	var e: float = z[1] * G.T if z[3] == 0 else z[0] * G.T; var d := (p.z if z[3] == 0 else p.x) - e; if absf(d) > .48: return
	var neu := e + (.5 if d >= 0 else -.5); if z[3] == 0: ich.global_position.z = neu
	else: ich.global_position.x = neu
var rk: Array[MeshInstance3D] = []; var rk_t := 0.0; var rk_k := ""
func _raster_weg() -> void:
	for c in rk: c.visible = false
	if bau.teile.has(rk_k) and (bau.teile[rk_k].node as Node3D).get_child_count(): ((bau.teile[rk_k].node as Node3D).get_child(0) as Node3D).visible = true
	rk_k = ""
func _raster(k: String, maske: int, dauer: float) -> void: # Edit-Felder des Profi-Bots kurz zeigen
	if rk_k != "": _raster_weg()
	if not bau.teile.has(k): return
	var t: Dictionary = bau.teile[k]; var nd: Node3D = t.node; if nd.global_position.distance_squared_to(kam.global_position) > 4900: return
	if rk.is_empty():
		var sh: Shader = load("res://shaders/raster.gdshader"); var qm := QuadMesh.new(); var ms := []
		for f: Array in [[Color(.42, .66, .88), .20], [Color(.70, .82, .92, .75), .03]]: var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("farbe", f[0]); m.set_shader_parameter("fuell", f[1]); ms.append(m)
		for i in 9: var c := MeshInstance3D.new(); c.mesh = qm; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.set_meta("m", ms); add_child(c); rk.append(c)
	var li: Array = Formen.felder(maske, 0) if t.typ == "r" else []; var o := Vector3(t.i * G.T, t.y * Bauten.S, t.j * G.T)
	for i in 9:
		var c := rk[i]; c.visible = i < (4 if t.typ == "b" else 9) and not (t.typ == "r" and i == 4); if not c.visible: continue
		var an: bool = maske >> i & 1
		if t.typ == "w": c.global_transform = nd.global_transform * Transform3D(Basis.from_scale(Vector3(G.T / 3 - .07, G.H / 3 - .07, 1)), Vector3((i % 3 - 1) * G.T / 3, (i / 3 + .5) * G.H / 3, .17 * signf((nd.global_transform.affine_inverse() * kam.global_position).z)))
		elif t.typ == "r": an = not (i in li); c.global_transform = Transform3D(FLACH * Basis.from_scale(Vector3(G.T / 3 - .07, G.T / 3 - .07, 1)), o + Vector3((i % 3 + .5) * G.T / 3, .13, (i / 3 + .5) * G.T / 3))
		else: c.global_transform = Transform3D(FLACH * Basis.from_scale(Vector3(G.T / 2 - .07, G.T / 2 - .07, 1)), o + Vector3(((i & 1) + .5) * G.T / 2, .19 if kam.global_position.y > o.y else -.19, ((i >> 1) + .5) * G.T / 2))
		c.material_override = (c.get_meta("m") as Array)[1 if an else 0]
	rk_k = k; rk_t = dauer; if nd.get_child_count(): (nd.get_child(0) as Node3D).visible = false
func _anheben(typ: String, z: Array, form := 0, unter := false) -> void: # wer im neuen Bauteil steht, landet darauf
	var p := ich.global_position; var u: float = p.x - z[0] * G.T; var v: float = p.z - z[1] * G.T; if u < 0 or v < 0 or u > G.T or v > G.T: return
	var f := 0.0; if typ == "r": f = [G.T - v, G.T - u, v, u][z[3]] * G.H / G.T
	if typ == "r" and form:
		var i := (1 if u > G.T * .5 else 0) + (2 if v > G.T * .5 else 0); var q := Formen.treppe(form); if not q.has(i): return
		var e := fposmod(u, G.T * .5) / G.T * 2; var g := fposmod(v, G.T * .5) / G.T * 2; f = (q[i][1] + (0.0 if q[i][0] < 0 else [1 - g, e, g, 1 - e][q[i][0]] * .5)) * G.H
	if typ == "d": f = Formen.dachhoehe(form, u / G.T, v / G.T) * (G.H if form else G.H * .62)
	var h: float = z[2] * Bauten.S + f + .08; var fuss: float = z[2] * Bauten.S - (.9 if typ != "b" else 1.2)
	if unter and typ == "r" and h - p.y > 1.9: return # unter der hohen Seite ist Platz
	if p.y < h and p.y > fuss: ich.global_position.y = h; ich.velocity.y = maxf(0, ich.velocity.y)
# ---------- Editieren wie in Fortnite: Teil anvisieren, Felder ziehen, bestätigen
var edit := {}               # leer oder {k, mask, r, path, an, sel, vorher, letzt}
var kacheln: Array[MeshInstance3D] = []; var km: Array[ShaderMaterial] = []; var edit_wahl := false; var edit_zeiger := Vector2(-1, -1); 
var letzt_k := ""; var letzt_t := -99.0
func _teil_strahl(o: Vector3, d: Vector3) -> String: # erst genau, dann mit etwas Spielraum rundherum
	var k := _teil_wahl(o, d); if k != "": return k
	for w: Vector2 in [Vector2(.04, 0), Vector2(-.04, 0), Vector2(0, .04), Vector2(0, -.04), Vector2(.09, 0), Vector2(-.09, 0), Vector2(0, .09), Vector2(0, -.09)]: k = _teil_wahl(o, (d + kam.global_basis.x * w.x + kam.global_basis.y * w.y).normalized()); if k != "": return k
	return ""
func _teil_wahl(o: Vector3, d: Vector3) -> String:
	# "Fest" ist, was der Blick wirklich trifft. "Loch" sind editierte Teile, durch deren Öffnung man schaut.
	var L: Array = []; var ende := 10.0; var ohne: Array[RID] = [ich.get_rid()]; var w := PhysicsRayQueryParameters3D.create(o, o + d * ende, 1); var raum := get_world_3d().direct_space_state; var ges := {}
	for i in 10:
		w.exclude = ohne; var h := raum.intersect_ray(w); if h.is_empty(): break
		var k := Fest.was(h); var s: float = o.distance_to(h.position)
		if not bau.teile.has(k) or not _meins(bau.teile[k]): ende = s; break # Fremdes, Gelände und Häuser verdecken
		ohne.append(h.rid); ges[k] = 1; L.append({k = k, t = s, fest = true, alt = t - bau.teile[k].edt < 1.1, fuss = false})
	var c := Vector2i(floori(o.x / G.T), floori(o.z / G.T)); var letzt := letzt_k if t - letzt_t < 4.0 else ""
	for a in range(-3, 4):
		for b in range(-3, 4):
			var ze := c + Vector2i(a, b); if not bau.zelle.has(ze): continue
			for k: String in bau.zelle[ze]:
				var u: Dictionary = bau.teile[k]; if ges.has(k) or not _meins(u) or u.typ == "d": continue
				var y: float = u.y * Bauten.S; var s := -1.0
				if u.typ == "w":
					if u.form == 0: continue
					var n: Node3D = u.node; var lo: Vector3 = n.global_transform.affine_inverse() * o; var ld: Vector3 = n.global_basis.inverse() * d; if absf(ld.z) < .001: continue
					s = -lo.z / ld.z; var q := lo + ld * s; if absf(q.x) > G.T * .5 or q.y < 0 or q.y > G.H: continue
				else:
					if absf(d.y) < .001 or u.typ == "b" and u.form == 0: continue
					s = (y + (.1 if u.typ == "r" else 0.0) - o.y) / d.y; var q := o + d * s; if q.x < u.i * G.T or q.x > (u.i + 1) * G.T or q.z < u.j * G.T or q.z > (u.j + 1) * G.T: continue
					if u.typ == "r": if s > 0 and s < ende + .4 and k != letzt and d.y < 0: L.append({k = k, t = s - .4, fest = true, alt = false, fuss = true})
					if u.typ == "r": continue
				if s > 0 and s < ende: L.append({k = k, t = s, fest = false, alt = k == letzt, frisch = t - u.edt < 8.0, fuss = false})
	L.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.t < y.t); var S1 := {}; var own := {}
	for q: Dictionary in L:
		if not q.fest: continue
		if q.alt and own.is_empty(): own = q
		if q.alt or S1.size(): continue
		if q.fuss: if L.any(func(z: Dictionary) -> bool: return z.fest and not z.fuss and bau.teile[z.k].typ != "b" and z.t < q.t): continue
		S1 = q
	for q: Dictionary in L: if not q.fest and not q.alt and not q.frisch and bau.teile[q.k].typ == "w" and (S1.is_empty() or q.t < S1.t): return q.k # älteres Fenster: es selbst ist gemeint
	if S1.size(): return S1.k
	for q: Dictionary in L: if not q.alt and q != own: return q.k
	for q: Dictionary in L: if q.k != letzt: return q.k
	return L[0].k if L.size() else ""
func _meins(t_: Dictionary) -> bool: return modus == "bau" or t_.von == ich.id or modus == "br" and int(t_.von) > 0
func editieren(leise := false) -> void: # Edit-Taste: öffnen oder bestätigen
	if edit.size(): edit_fertig(); return
	if not ich.lebt or ich.modus != "boden": return
	var k := _teil_strahl(kam.global_position - kam.global_basis.z * nahe * .9, -kam.global_basis.z)
	if k == "":
		if not leise: hud.hinweis("Kein eigenes Bauteil im Fadenkreuz", 1)
		return
	var t: Dictionary = bau.teile[k]; edit = {k = k, mask = int(t.form), r = int(t.r), path = [], an = -1, sel = false, vorher = baut, letzt = Vector2(-1, -1), blick = Vector2.INF}; baut = false; bau_halt.clear(); bau_puffer.clear(); ich.zielen = false; feuer = false; edit_wahl = false; ton.hier("laden", -14); (t.node as Node3D).get_child(0).visible = false
func edit_zu() -> void:
	if edit.is_empty(): return
	if bau.teile.has(edit.k): (bau.teile[edit.k].node as Node3D).get_child(0).visible = true
	baut = edit.vorher; edit = {}; edit_wahl = false; edit_zeiger = Vector2(-1, -1); feuer = false
	for c in kacheln: c.visible = false
func edit_reset() -> void:
	if edit.is_empty(): return
	edit.mask = 0; edit.path = []; edit.sel = true; edit.an = -1; ton.hier("hacke", -16)
	if G.edit_auto: edit_fertig()
func edit_fertig() -> void:
	if edit.is_empty(): return
	var k: String = edit.k; if not bau.teile.has(k): edit_zu(); return
	var t: Dictionary = bau.teile[k]
	if Formen.name(t.typ, edit.mask) == "": hud.hinweis("Diese Form gibt es nicht", 1); edit.mask = int(t.form); edit.path = []; edit.sel = false; return
	var m: int = edit.mask; var r: int = edit.r; edit_zu(); letzt_k = k; letzt_t = self.t; t.edt = self.t
	if m != t.form or t.typ == "r" and r != t.r: tat_alle(["form", k, m, r])
func edit_feld(genau := false, blick := Vector3.ZERO) -> int: # Feld unter Fadenkreuz oder Finger
	var t: Dictionary = bau.teile[edit.k]; var o := kam.global_position; var d := -kam.global_basis.z if blick == Vector3.ZERO else blick
	if edit_zeiger.x >= 0: o = kam.project_ray_origin(edit_zeiger); d = kam.project_ray_normal(edit_zeiger)
	if t.typ == "w":
		var n: Node3D = t.node; var lo: Vector3 = n.global_transform.affine_inverse() * o; var ld: Vector3 = n.global_basis.inverse() * d; if absf(ld.z) < .001: return -1
		var s := -lo.z / ld.z; var q := lo + ld * s; var u := (q.x / G.T + .5) * 3; var v := q.y / G.H * 3; var ra := .04 if genau else .45; if s < 0 or u < -ra or u > 3 + ra or v < -ra or v > 3 + ra: return -1
		return clampi(floori(v), 0, 2) * 3 + clampi(floori(u), 0, 2)
	var y: float = t.y * Bauten.S + .1; if absf(d.y) < .001: return -1
	var s := (y - o.y) / d.y; var q := o + d * s; var u: float = q.x / G.T - t.i; var v: float = q.z / G.T - t.j; var rd := .02 if genau else .3
	if s < 0 or s > 26 or u < -rd or u > 1 + rd or v < -rd or v > 1 + rd: return -1
	if t.typ == "r": var i := clampi(floori(v * 3), 0, 2) * 3 + clampi(floori(u * 3), 0, 2); return -1 if i == 4 else i
	return clampi(floori(v * 2), 0, 1) * 2 + clampi(floori(u * 2), 0, 1)
func _edit_druck(i: int) -> void:
	var t: Dictionary = bau.teile[edit.k]; edit.sel = true
	if t.typ != "r":
		var b := 1 << i; if edit.an < 0: edit.an = 0 if edit.mask & b else 1
		var neu: int = edit.mask | b if edit.an == 1 else edit.mask & ~b
		if neu != edit.mask: edit.mask = neu; ton.hier("hacke", -18)
		return
	if edit.an < 0: edit.an = 1; edit.path = []
	var n: int = edit.path.size(); Formen.schritt(edit.path, i); if edit.path.size() != n: ton.hier("hacke", -18)
	var p := Formen.pfad(edit.path); edit.mask = p[0] if p.size() else -1; edit.r = p[1] if p.size() else int(t.r)
func edit_an_aus(an: bool) -> void: # Auswahltaste gedrückt oder losgelassen: sofort auswerten, nicht erst im nächsten Takt
	if edit.is_empty(): return
	if an: edit_wahl = true; edit.blick = Vector2.INF; _edit_takt()
	elif edit_wahl: _edit_takt(); edit_wahl = false; _edit_takt()
func edit_finger(p: Vector2) -> void: # Finger auf den Feldern; p.x < 0 = losgelassen
	if edit.is_empty(): return
	edit_zeiger = p; _edit_takt()
func _edit_takt() -> void:
	if edit.is_empty(): return
	if not bau.teile.has(edit.k) or not ich.lebt or ich.global_position.distance_to((bau.teile[edit.k].node as Node3D).global_position) > 13: edit_zu(); return
	var finger := edit_zeiger.x >= 0; var druck := edit_wahl or feuer or finger; var i := edit_feld(edit.sel) # Spielraum am Rand nur für das erste Feld
	if druck:
		if finger: # schnelles Wischen: jedes Feld auf dem Weg zählt
			var ziel := edit_zeiger; var von: Vector2 = edit.letzt
			if von.x >= 0 and von != ziel:
				var n := clampi(int(von.distance_to(ziel) / 12.0), 1, 24)
				for e in range(1, n): edit_zeiger = von.lerp(ziel, e / float(n)); var j := edit_feld(true); if j >= 0: _edit_druck(j)
				edit_zeiger = ziel
			edit.letzt = ziel
		else: # Fadenkreuz: Blickweg seit dem letzten Bild abtasten
			var nun := Vector2(ich.gier, ich.neig); var von: Vector2 = edit.get("blick", Vector2.INF)
			if von != Vector2.INF and von.distance_to(nun) > .02:
				var n := clampi(int(von.distance_to(nun) / .02), 2, 24)
				for e in range(1, n): var q := von.lerp(nun, e / float(n)); var j := edit_feld(true, Basis(Vector3.UP, q.x) * Basis(Vector3.RIGHT, q.y) * Vector3.FORWARD); if j >= 0: _edit_druck(j)
			edit.blick = nun
		if i >= 0: _edit_druck(i)
	else:
		edit.letzt = Vector2(-1, -1); edit.an = -1; edit.blick = Vector2.INF
		if G.edit_auto and edit.sel: edit_fertig(); return
	_edit_zeigen(i)
const FLACH := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
func _edit_zeigen(hover: int) -> void:
	if kacheln.is_empty():
		var sh: Shader = load("res://shaders/raster.gdshader"); var qm := QuadMesh.new()
		for f: Array in [[Color(.42, .66, .88), .20], [Color(.70, .82, .92, .75), .03], [Color(.88, .95, 1.0), .42], [Color(.85, .30, .22), .30]]: var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("farbe", f[0]); m.set_shader_parameter("fuell", f[1]); km.append(m)
		for i in 9: var c := MeshInstance3D.new(); c.mesh = qm; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(c); kacheln.append(c)
	var t: Dictionary = bau.teile[edit.k]; var gut := Formen.name(t.typ, edit.mask) != ""; var o := Vector3(t.i * G.T, t.y * Bauten.S, t.j * G.T); var weg: Array = Formen.felder(edit.mask, edit.r) if t.typ == "r" and gut else edit.path
	for i in 9:
		var c := kacheln[i]; c.visible = i < (4 if t.typ in ["b", "d"] else 9) and not (t.typ == "r" and i == 4); if not c.visible: continue
		var an: bool = edit.mask >= 0 and (edit.mask >> i & 1) == 1
		if t.typ == "w":
			var n: Node3D = t.node; c.global_transform = n.global_transform * Transform3D(Basis.from_scale(Vector3(G.T / 3 - .07, G.H / 3 - .07, 1)), Vector3((i % 3 - 1) * G.T / 3, (i / 3 + .5) * G.H / 3, .17 * signf((n.global_transform.affine_inverse() * kam.global_position).z)))
		elif t.typ == "r": c.global_transform = Transform3D(FLACH * Basis.from_scale(Vector3(G.T / 3 - .07, G.T / 3 - .07, 1)), o + Vector3((i % 3 + .5) * G.T / 3, .13, (i / 3 + .5) * G.T / 3)); an = not (i in weg)
		else: c.global_transform = Transform3D(FLACH * Basis.from_scale(Vector3(G.T / 2 - .07, G.T / 2 - .07, 1)), o + Vector3(((i & 1) + .5) * G.T / 2, .19 if kam.global_position.y > o.y else -.19, ((i >> 1) + .5) * G.T / 2))
		if t.typ == "d": an = not an
		c.material_override = km[2] if i == hover else (km[3] if not gut and not an else (km[1] if an else km[0]))
	geist.visible = gut and t.typ != "w"; var gm: StandardMaterial3D = geist.material_override; gm.albedo_color = Color(.45, .72, 1.0, .24); gm.emission = Color(.2, .42, .7)
	if geist.visible: geist.mesh = bau.netz(t.typ, t.art, edit.mask)[0]; geist.transform = Bauten.lage(t.typ, t.i, t.j, t.y, edit.r if t.typ == "r" and edit.mask == 0 else 0)
func rampe_drehen() -> void: # eigene Aktion: Rampe im Fadenkreuz um 90 Grad drehen
	var k: String = edit.k if edit.size() else _teil_strahl(kam.global_position - kam.global_basis.z * nahe * .9, -kam.global_basis.z); if k == "" or bau.teile[k].typ != "r": return
	var t: Dictionary = bau.teile[k]; var f: int = t.form; if f: var c := f - 1; f = 1 + (((c & 3) + 3) & 3) + (c & 28)
	var r: int = (int(t.r) + 1) % 4 if f == 0 else Formen.zu_r(Formen.treppe(f).exit); edit_zu(); tat_alle(["form", k, f, r])
var tuer_t := 0.0
func _tueren(dt: float) -> void: # Türen gehen auf, wenn jemand davorsteht
	tuer_t += dt; if tuer_t < .12: return
	tuer_t = 0
	for k: String in bau.teile:
		var t: Dictionary = bau.teile[k]; if t.typ != "w" or not Formen.TUER.has(t.form): continue
		var n: Node3D = t.node; var nah := false
		for c: int in Formen.TUER[t.form]:
			var p := n.global_transform * Vector3((c - 1) * G.T / 3, .9, 0)
			for id: int in akt: if akt[id].lebt and p.distance_to(akt[id].global_position + Vector3(0, .9, 0)) < (1.45 if not t.auf else 2.1): nah = true
		if nah != t.auf: tat_alle(["tuer", k, nah]); return
func _geist() -> void:
	if edit.size(): return
	geist.visible = baut and ich.lebt and ich.modus == "boden"; if not geist.visible: return
	var l := _loesung(bau_t); var schon: bool = l.grund == "Steht schon"; geist.visible = not schon; if schon: return
	bau_z = l.z; bau_ok = l.grund; geist.mesh = bau.netz(bau_t, bau_art, 0)[0]; geist.transform = Bauten.lage(bau_t, bau_z[0], bau_z[1], bau_z[2], bau_z[3]); geist.scale = Vector3.ONE * 1.003; var m: StandardMaterial3D = geist.material_override; var arm: bool = modus != "bau" and not G.a("infMats") and ich.mat.values().max() < 10; if arm: bau_ok = "Zu wenig Material"
	m.albedo_color = Color(1.0, .10, .06, .48) if arm else Color(.45, .72, 1.0, .30) if bau_ok == "" else Color(.9, .35, .28, .22); m.emission = Color(.2, .42, .7) if bau_ok == "" else (Color(1.0, .10, .04) if arm else Color(.5, .12, .08))
# ---------- Sturm
func _neue_zone() -> void:
	von_z = zone; von_r = zr; var f: float = PHASEN[mini(phase, 5)][2]; ziel_r = zr * f if phase else Welt.RAND * .74; var w := rng.randf() * TAU; var l := rng.randf() * maxf(0, minf(zr - ziel_r, 210)) * .8; ziel_z = zone + Vector2(cos(w), sin(w)) * l; ziel_z = ziel_z.clamp(Vector2.ONE * -Welt.RAND * .66, Vector2.ONE * Welt.RAND * .66); pt = PHASEN[mini(phase, 5)][0] + (25.0 if phase == 0 else 0.0); zieht = false
func _sturm(dt: float) -> void:
	if modus == "bau": return
	if modus == "duell": return
	if G.a("storm") or auftakt and auftakt.phase != "spiel": return
	pt -= dt
	if zieht: var l: float = PHASEN[mini(phase, 5)][1]; var f := clampf(1 - pt / l, 0, 1); zone = von_z.lerp(ziel_z, f); zr = lerpf(von_r, ziel_r, f)
	if pt <= 0 and Netz.meister():
		if zieht: phase += 1; zone = ziel_z; zr = ziel_r; _neue_zone()
		else: zieht = true; pt = PHASEN[mini(phase, 5)][1]; von_z = zone; von_r = zr
		Netz.alle(["zone", von_z, von_r, ziel_z, ziel_r, phase, pt, zieht])
	wand_ring.position = Vector3(zone.x, 60, zone.y); wand_ring.scale = Vector3(maxf(zr, .1), 240, maxf(zr, .1))
# ---------- Admin
var trig_t := 0.0; var adm_ziel := false
func gegner() -> Array[Akteur]:
	var l: Array[Akteur] = []
	for id: int in akt: if akt[id] != ich and akt[id].lebt and akt[id].team != ich.team: l.append(akt[id])
	return l
func frei_sicht(p: Vector3) -> bool: var o := ich.kopf(); return strahl(o, (p - o).normalized(), o.distance_to(p) - .4, ich, 1).is_empty()
func _winkel(p: Vector3) -> float: return rad_to_deg((-kam.global_basis.z).angle_to(p - kam.global_position))
func _ziele() -> Array: # alle Gegner der Karte: [Nr, Zielpunkt, Akteur oder null]
	var l := []; for q in gegner(): l.append([q.id, _knochen(q), q])
	for id: int in ferne: var b: Dictionary = ferne[id]; if not (b.has("ab") and not b.has("aus")): l.append([id, fernort(id) + Vector3(0, [1.62, 1.35, 1.0][int(G.adm.aimBone)], 0), null])
	return l
func fernort(id: int) -> Vector3: # weiche Lage weit entfernter Bots
	var b: Dictionary = ferne[id]; if b.has("erde") and b.has("aus") and t < b.erde: return _luftort(b)
	var p: Vector3 = b.p + b.get("v", Vector3.ZERO) * bot_t; p.y = welt.hoch(p.x, p.z); return p
func _wandziel(_W: Dictionary) -> Array: # Treffer durch Wände, nur mit Aimbot oder Wallhack
	if not G.a("wallHit") or not (G.a("aim") or G.a("esp")): return []
	var alle_: bool = G.a("aim") and G.az("wallAll") > .5; var b := []; var bw := 1e9
	for z: Array in _ziele():
		if G.a("aim") and z[0] == adm_nr: return z
		var w := _winkel(z[1]); if not alle_ and w > maxf(6, G.az("aimFov") * .5): continue
		var s := (z[1] as Vector3).distance_to(ich.global_position) if alle_ else w; if s < bw: bw = s; b = z
	return b
var adm_nr := 0
func _aim(dt: float) -> void: # je Bild vor der Kamera, damit das Ziel ohne Ruckeln verfolgt wird
	adm_ziel = false
	if not G.a("aim") or not ich.lebt or baut or edit.size() or not Waffen.ist_waffe(ich.waffe) or ich.modus != "boden": adm_nr = 0; return
	if not (G.adm.aimKey < .5 or ich.zielen or G.adm.aimKey > 1.5 and feuer): adm_nr = 0; return
	var bw: float = G.adm.aimFov * .5; var best := []; var alle_: bool = G.adm.wallHit and G.adm.wallAll > .5; var nah := 1e9
	for z: Array in _ziele():
		var w := _winkel(z[1]); var halten: bool = z[0] == adm_nr # am gewählten Gegner dranbleiben
		if G.adm.aimVis and not frei_sicht(z[1]): continue
		if halten and w < maxf(G.adm.aimFov, 25): best = z; break
		if w > G.adm.aimFov * .5: continue
		var wert := w + (z[1] as Vector3).distance_to(ich.global_position) * .02 if not alle_ else (z[1] as Vector3).distance_to(ich.global_position) * .1
		if wert < nah: nah = wert; best = z
	var _b := bw; if best.is_empty(): adm_nr = 0; return
	adm_nr = best[0]; adm_ziel = true; var p: Vector3 = best[1]; if best[2]: p += (best[2] as Akteur).glatt() - (best[2] as Akteur).global_position
	var d := p - kam.global_position; var f: float = 1.0 if G.adm.aimStr >= 95 else 1 - pow(1 - clampf(G.adm.aimStr / 160.0, 0, .95), dt * 60); ich.gier = lerp_angle(ich.gier, atan2(-d.x, -d.z), f); ich.neig = clampf(lerpf(ich.neig, atan2(d.y, Vector2(d.x, d.z).length()), f), -1.35, 1.3)
func _adm_takt(dt: float) -> void:
	var ok := G.a_ok(); ich.tempo_f = G.az("speed") / 100.0; ich.sprung_f = G.az("jump") / 100.0; ich.flug = ok and G.adm.fly and ich.modus == "boden"; ich.geist = ok and G.adm.noclip; Engine.time_scale = G.az("time") / 100.0 if not G.args.has("test") else Engine.time_scale
	if not ok: return
	if G.adm.infMats: for m: String in ich.mat: ich.mat[m] = 999
	if G.adm.infAmmo: for mn: String in ich.vorrat: ich.vorrat[mn] = 999
	if not ich.lebt or baut or edit.size() or ich.waffe == "hacke" or ich.modus != "boden": return
	if G.adm.trig:
		var s: Dictionary = zielstrahl(Waffen.W[ich.waffe].get("weit", 1.0)).s
		if s and s.collider is Akteur and (s.collider as Akteur).team != ich.team:
			trig_t += dt
			if trig_t * 1000 >= G.adm.trigMs: schiessen()
		else: trig_t = 0
var cham: Array[StandardMaterial3D] = []
func _chams() -> void: # Umrisse durch Wände
	var an: bool = G.a("esp") and G.adm.chams
	if cham.is_empty():
		if not an: return
		for f: Color in [Color(1, .12, .10, .55), Color(.25, .95, .45, .45)]: var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.no_depth_test = true; m.albedo_color = f; cham.append(m)
	for id: int in akt:
		var a: Akteur = akt[id]; if a == ich: continue
		var m: Material = null
		if an and a.lebt and a.team != ich.team and a.global_position.distance_to(ich.global_position) < G.az("espD"):
			if (ld_takt + absi(id)) % 8 == 0 or not a.has_meta("sicht"): a.set_meta("sicht", frei_sicht(a.global_position + Vector3(0, 1.3, 0)))
			m = cham[1] if a.get_meta("sicht") else cham[0]
		if a.sol.m1.material_overlay != m: a.sol.m1.material_overlay = m; a.sol.m2.material_overlay = m
func _knochen(q: Akteur) -> Vector3: return q.global_position + Vector3(0, [1.62, 1.35, 1.0][int(G.adm.aimBone)] - (.4 if q.ducken else 0.0), 0)
func adm_bots(n: int) -> void:
	if modus == "duell": hud.hinweis("Im Duell nicht möglich", 1.5); return
	for i in n: var w := randf() * TAU; var id := -2000 - randi() % 100000; var a := _bot_neu(id, botname(absi(id) % 60), 1000 - id); a.global_position = _frei(ich.global_position + Vector3(cos(w), 0, sin(w)) * randf_range(18, 40)); lebend += 1
	hud.hinweis("%d Bots dazu" % n, 1.5)
func adm_bots_weg() -> void:
	if modus == "duell": hud.hinweis("Im Duell nicht möglich", 1.5); return
	for id: int in akt.keys(): if akt[id].bot: akt[id].queue_free(); akt.erase(id)
	ferne.clear(); lebend = akt.size(); if modus == "br": _pruefe_ende()
func adm_sieg() -> void:
	if modus == "br": adm_bots_weg()
	elif modus == "duell": for q in gegner(): _schaden(q.id, 9999, ich.id)
func adm_ort(x: float, z: float) -> void: var s := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 200, z), Vector3(x, -20, z), 1)); ich.global_position = (s.position if s else Vector3(x, welt.hoch(x, z), z)) + Vector3(0, .1, 0); ich.velocity = Vector3.ZERO; ich.modus = "boden"; ich.sol.schirm_auf(false)
func adm_zu_gegner() -> void:
	var l := []; for q in gegner(): l.append(q.global_position)
	for id: int in ferne: l.append(fernort(id))
	if l.is_empty(): hud.hinweis("Kein Gegner da", 1.5); return
	var p: Vector3 = l[randi() % l.size()]; adm_ort(p.x + 7, p.z + 5)
func im_sturm(p: Vector3) -> bool: return modus != "bau" and Vector2(p.x, p.z).distance_to(zone) > zr
# ---------- Bots
func _bot_neu(id: int, n: String, team: int, bew := true) -> Akteur:
	if id == Profi.ID: n = Profi.NAME; bew = true
	var a := Akteur.new(Color.WHITE, ["s24" if id == Profi.ID else ["", "s21", "s22", "s23", "", "s22", "s21"][absi(id * 7919) % 7], "", ""]); a.id = id; a.bot = true; a.anzeige = n; a.team = team; a.set_meta("w", ["gewehr", "smg", "flinte", "pistole", "gewehr", "praezision", "smg"][absi(id) % 7]); a.waffe = a.get_meta("w") if bew else "hacke"; a.stufe = [0, 0, 1, 0, 1, 2, 0, 3][absi(id) % 8]; a.magazin = {gewehr = 30, flinte = 5, pistole = 16, smg = 32, praezision = 1}; a.ki = {ziel = Vector3.ZERO, zt = 0.0, sicht = 0.0, feind = 0, wut = 0, wt = 0.0, seite = 1.0, klemm = 0.0, bt = 0.0, reak = 0.0, sal = 0, suche = 0.0 if bew else rng.randf_range(4, 11)}; add_child(a); akt[id] = a; if id == Profi.ID: a.set_meta("w", "flinte"); a.waffe = "flinte"; a.stufe = 4; a.sch = 100
	return a
func _bot_beute(a: Akteur) -> Array: # voller Rucksack: Waffen, passende Munition, Heilung, Material
	var li := []; var w: String = a.get_meta("w"); var id := absi(a.id); if modus != "br": return li
	if a.waffe != "hacke":
		li.append([w, Waffen.W[w].mag, a.stufe]); li.append(["m:" + Waffen.W[w].mun, Waffen.MUN[Waffen.W[w].mun][1] * 2, 0]); var z: String = ["flinte", "smg", "gewehr", "flinte", "pistole", "smg"][id % 6]; if z == w: z = "gewehr" if w != "gewehr" else "flinte"
		li.append([z, Waffen.W[z].mag, [0, 1, 0, 2, 0, 1, 3][id % 7]]); li.append(["m:" + Waffen.W[z].mun, Waffen.MUN[Waffen.W[z].mun][1], 0]); li.append(["verband", 1 + id % 3, 0]); if id % 2: li.append(["platte", 1 + id % 2, 0])
	li.append(["holz", 40 + id * 7 % 90, 0]); if id % 3 == 0: li.append(["ziegel", 30 + id % 40, 0])
	return li
func _absprung(b: Dictionary, id: int) -> void: # dieser Bot verlässt jetzt das Flugzeug
	b.aus = t; b.von = auftakt.flieger.global_position + Vector3(rng.randf_range(-3, 3), -5, rng.randf_range(-3, 3)); var d: Vector3 = b.p - b.von; var w := Vector2(d.x, d.z); if w.length() > 250 and id != Profi.ID: w = w.normalized() * 250
	b.p = _frei(Vector3(b.von.x + w.x, 0, b.von.z + w.y)); if id != Profi.ID: b.p = _frei(_nicht_funkturm(b.p))
	b.z = b.p; b.erde = t + (21.0 if id != Profi.ID else maxf(21.0, w.length() / 13.0)); b.scharf = b.erde + rng.randf_range(8, 30)
func _luftort(b: Dictionary) -> Vector3: # gerechnete Lage beim Fallen und Gleiten
	var f := clampf((t - b.aus) / (b.erde - b.aus), 0, 1); var q: Vector3 = (b.von as Vector3).lerp(b.p, smoothstep(0.0, 1.0, f)); q.y = lerpf(b.von.y, b.p.y + 78, minf(1, f / .34)) if f < .34 else lerpf(b.p.y + 78, b.p.y, (f - .34) / .66); return q
func _bots(dt: float) -> void:
	if auftakt and auftakt.phase == "flug":
		for id: int in ferne: var b: Dictionary = ferne[id]; if b.has("ab") and not b.has("aus") and auftakt.fortschritt() >= b.ab: _absprung(b, id)
	bot_t += dt; var mensch: Array[Vector3] = []; for id: int in akt: if not akt[id].bot: mensch.append(akt[id].global_position)
	if modus == "br" and bot_t > .5:
		bot_t = 0; var nah := 0; for id: int in akt: if akt[id].bot: nah += 1
		for id: int in akt.keys():
			var a: Akteur = akt[id]; if not a.bot: continue
			var d := 1e9; for m in mensch: d = minf(d, m.distance_to(a.global_position) * (1.0 if a.modus == "boden" else .4))
			if not a.lebt:
				a.ki.zt = maxf(0, a.ki.zt) + .5
				if a.ki.zt > 6: a.queue_free(); akt.erase(id)
			elif d > 135:
				ferne[id] = {p = a.global_position, hp = a.hp, sch = a.sch, name = a.anzeige, z = a.ki.ziel, scharf = 0.0 if a.waffe != "hacke" else t + 6.0}
				if a.modus != "boden": ferne[id].merge({p = a.ki.land, von = a.global_position, aus = t, erde = t + 11.0, z = a.ki.land}, true)
				a.queue_free(); akt.erase(id); nah -= 1
		var grenze: int = [9, 13, 18][G.qual]
		for id: int in ferne.keys():
			var b: Dictionary = ferne[id]; var d := 1e9; if b.has("ab") and not b.has("aus"): continue # sitzt noch im Flugzeug
			if b.has("erde") and t < b.erde - .5: # in der Luft
				var lp := _luftort(b); for m in mensch: d = minf(d, m.distance_to(lp))
				if d < 230 and (nah < grenze or id == Profi.ID): var a := _bot_neu(id, b.name, 1000 - id, false); a.global_position = lp; a.hp = b.hp; a.modus = "fall" if lp.y > b.p.y + 77 else "gleit"; a.velocity = Vector3(0, -20, 0); a.ki.land = b.p; a.ki.ziel = b.z; a.gier = rng.randf() * TAU; a.neig = -.6; ferne.erase(id); nah += 1
				continue
			for m in mensch: d = minf(d, Vector2(m.x - b.p.x, m.z - b.p.z).length())
			if d < 110 and (nah < grenze or id == Profi.ID) and mensch.size() and mensch[0].y < 120: var a := _bot_neu(id, b.name, 1000 - id, t >= b.get("scharf", 0.0)); a.global_position = _frei(b.p); a.hp = b.hp; a.sch = b.get("sch", 0.0); a.ki.ziel = b.z; ferne.erase(id); nah += 1
			elif id == Profi.ID and profi: # bleibt am Funkturm; hat er jemanden gejagt, kommt er hinterher
				var pz := Vector3(b.p); if profi.gejagt or lebend < 8: for m in mensch: if pz == b.p or m.distance_to(b.p) < pz.distance_to(b.p): pz = m
				if pz == b.p and im_sturm(b.p): pz = Vector3(ziel_z.x, 0, ziel_z.y)
				var pv := Vector3(pz.x - b.p.x, 0, pz.z - b.p.z); b.p += pv.normalized() * minf(3.9, pv.length()); b.v = pv.normalized() * 7.8; b.p.y = welt.hoch(b.p.x, b.p.z)
			else: # ferne Bots laufen gerechnet zur Zone
				if b.get("scharf", 0.0) > 0 and t > b.scharf and not b.has("leer"): # hat inzwischen eine Kiste geöffnet
					b.leer = true; var bk := 0; var bd := 70.0
					for n: int in kisten: if not kisten[n].auf and not kisten[n].get("klein", false): var dk: float = kisten[n].p.distance_to(b.p); if dk < bd: bd = dk; bk = n
					if bk: tat_alle(["geleert", bk])
				var z2: Vector3 = b.z; if Vector2(b.p.x - z2.x, b.p.z - z2.z).length() < 5 or Vector2(z2.x, z2.z).distance_to(ziel_z) > ziel_r: var w := rng.randf() * TAU; var r := sqrt(rng.randf()) * ziel_r * .85; b.z = Vector3(ziel_z.x + cos(w) * r, 0, ziel_z.y + sin(w) * r)
				var v := Vector3(b.z.x - b.p.x, 0, b.z.z - b.p.z).normalized() * 2.2; b.p += v; b.v = v * 2.0; b.p.y = welt.hoch(b.p.x, b.p.z)
		# Kämpfe außer Sicht: Teilnehmerzahl folgt dem Sturm
		var soll := 100.0 * pow(clampf(1 - kampf_t / 430.0, 0, 1), 1.25); if kampf_t > 12 and lebend > soll + 2 and ferne.size() > 1 and rng.randf() < .8:
			var ks := ferne.keys(); ks.erase(Profi.ID)
			if ks.size() > 1:
				var x: int = ks[rng.randi() % ks.size()]; var y: int = ks[rng.randi() % ks.size()]
				if x != y: tat_meld(ferne[y].name, ferne[x].name); ferne.erase(x); lebend -= 1; _pruefe_ende()
	if modus == "bau":
		for id: int in akt.keys():
			var a: Akteur = akt[id]
			if a.bot and not a.lebt: a.ki.zt = maxf(0, a.ki.zt) + dt
			if a.bot and not a.lebt and a.ki.zt > 5: a.queue_free(); akt.erase(id)
	var ko := kam.global_position; var t0 := Time.get_ticks_usec()
	for id: int in akt.keys():
		var a: Akteur = akt.get(id); if a == null or not a.bot or not a.lebt: continue
		var e := a.global_position.distance_squared_to(ko); var n := 1 if id == Profi.ID or e < 256 else (2 if e < 1600 else (3 if e < 4900 else 4)); a.offen += 1 # ab 16 m genügt jeder zweite Schritt, weiter weg noch weniger; dazwischen wird für jedes Bild gemittelt
		if a.offen < n or n > 1 and a.offen < n + 3 and Time.get_ticks_usec() - t0 > 1800: a.pausiert = true; continue # Zeit für diesen Schritt ist aufgebraucht: ferne Bots kommen im nächsten dran
		a.mal = mini(a.offen, 6); a.offen = 0; _bot(a, dt * a.mal)
func tat_meld(a: String, b: String) -> void: if rng.randf() < .35: hud.meldung("%s  >  %s" % [a, b])
func _frei(p: Vector3) -> Vector3:
	var q := Vector3(p.x, 0, p.z); for i in 8: if welt.bei_haus(q.x, q.z, .8): q += Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9))
	q.y = welt.hoch(q.x, q.z) + .15; return q
func _bot_luft(a: Akteur, dt: float) -> void: # steuert auf seinen Landeplatz zu
	var d: Vector3 = a.ki.get("land", a.global_position) - a.global_position; var w := Vector2(d.x, d.z).length(); if w > 3: a.gier = lerp_angle(a.gier, atan2(-d.x, -d.z), minf(1, dt * 2.2))
	a.neig = lerpf(a.neig, -1.0 if w < 25 and a.global_position.y - a.ki.get("land", Vector3.ZERO).y > 90 else -.5, dt * 2); a.wunsch = Vector2(0, -clampf(w / 12.0, 0, 1)); a.spr = false; a.laufen(dt, welt.hoch(a.global_position.x, a.global_position.z))
	if a.modus == "boden": a.ki.ziel = _naechste_kiste(a.global_position)
func _loot(a: Akteur, dt: float) -> bool: # wahr, solange der Bot auf Beutezug ist
	var k: Dictionary = a.ki; if modus != "br": return false
	k.lz = k.get("lz", 0.0) + dt; if a.waffe != "hacke" and (k.get("satt", 0) >= 2 + absi(a.id) % 3 or im_sturm(a.global_position)): return false
	if k.lz > 38 and a.waffe == "hacke": _bot_nimmt(a, a.get_meta("w"), 0); return false # nichts erreichbar: Bodenwaffe
	var p := a.global_position
	for n in im_umkreis(beute_f, beute, p, 4.5): # liegt schon etwas Brauchbares herum?
		var b: Dictionary = beute[n]; if t < b.ab or p.distance_to(b.p) > (4.5 if a.waffe == "hacke" and Waffen.ist_waffe(b.art) else 2.4): continue
		if Waffen.ist_waffe(b.art) and (a.waffe == "hacke" or b.st > a.stufe): _bot_nimmt(a, b.art, b.st); tat_alle(["weg", n]); return true
		if b.art == "verband" and a.hp < 100: a.hp = minf(100, a.hp + 35); tat_alle(["weg", n]); return true
		if b.art == "platte" and a.sch < 100: a.sch = minf(100, a.sch + 50); tat_alle(["weg", n]); return true
	if k.get("warte", 0.0) > 0: k.warte -= dt; a.wunsch = Vector2.ZERO; return true # eben geöffnet: warten, bis die Beute gelandet ist
	var nr: int = k.get("kiste", 0)
	if nr == 0 or not kisten.has(nr) or kisten[nr].auf or k.get("kt", 0.0) > 24: # neues Ziel: nächste geschlossene Kiste im Erdgeschoss
		if k.get("kt", 0.0) > 24: k.aus = k.get("aus", {}); k.aus[nr] = 1
		k.kt = 0.0; k.weg = []; nr = 0; var bd := 90.0
		for n: int in kisten:
			var q: Dictionary = kisten[n]; if q.auf or q.get("klein", false) or q.p.y - welt.hoch(q.p.x, q.p.z) > 2.0 or k.get("aus", {}).has(n): continue
			var d: float = p.distance_to(q.p) * (.8 + .4 * fposmod(absi(a.id) * .37 + n * .61, 1.0)); if d < bd: bd = d; nr = n # nicht alle zur selben
		k.kiste = nr; if nr == 0: return false
		var h := welt.haus_an(kisten[nr].p + Vector3(0, .5, 0)); var vorn: Vector3 = kisten[nr].p + Vector3(sin(kisten[nr].w), 0, cos(kisten[nr].w)) * 1.25; var raus := welt.haus_an(p + Vector3(0, .5, 0))
		if raus and raus != h and raus.tueren.size(): var t0: Array = _tuer(raus, p); k.weg.append(t0[1]); k.weg.append(t0[0])
		if h and h != raus and h.tueren.size(): var t1: Array = _tuer(h, p); k.weg.append(t1[0]); k.weg.append(t1[1])
		k.weg.append(vorn)
	k.kt = k.get("kt", 0.0) + dt
	if p.distance_to(kisten[nr].p) < 2.1 and absf(p.y - kisten[nr].p.y) < 1.5:
		k.oeffnen = k.get("oeffnen", 0.0) + dt; a.wunsch = Vector2.ZERO; if k.oeffnen > .7: k.oeffnen = 0.0; k.warte = 1.9; k.satt = k.get("satt", 0) + 1; tat_alle(["kiste", nr, rng.randi() % 100000])
		var z: Vector3 = kisten[nr].p - p; a.gier = lerp_angle(a.gier, atan2(-z.x, -z.z), minf(1, dt * 8)); return true
	var w: Array = k.weg; while w.size() > 1 and Vector2(w[0].x - p.x, w[0].z - p.z).length() < .75: w.pop_front()
	var d2: Vector3 = w[0] - p; a.gier = lerp_angle(a.gier, atan2(-d2.x, -d2.z) + k.get("umweg", 0.0), minf(1, dt * 9)); a.wunsch = Vector2(0, -1); a.sprint = d2.length() > 9; return true
func _tuer(h: Haus, p: Vector3) -> Array:
	var b: Array = h.tueren[0]
	for t_: Array in h.tueren: if p.distance_to(t_[0]) < p.distance_to(b[0]): b = t_
	return b
func _bot_nimmt(a: Akteur, art: String, st: int) -> void: a.waffe = art; a.set_meta("w", art); a.stufe = st; a.magazin[art] = Waffen.W[art].mag; a.takt = .4; if a.global_position.distance_to(ich.global_position) < 40: ton.da("nimm", a.global_position)
func _naechste_kiste(p: Vector3) -> Vector3:
	var b := 60.0; var z := p + Vector3(8, 0, 8)
	for k: int in kisten: var d: float = p.distance_to(kisten[k].p); if d < b: b = d; z = kisten[k].p
	return z
func _bot(a: Akteur, dt: float) -> void:
	if a.modus != "boden": _bot_luft(a, dt); return
	if G.a("freeze"): a.wunsch = Vector2.ZERO; a.spr = false; a.laufen(dt, welt.hoch(a.global_position.x, a.global_position.z)); return
	if a.id == Profi.ID:
		if profi == null: profi = Profi.new(self)
		profi.takt(a, dt); return
	var k: Dictionary = a.ki; a.takt -= dt; k.sicht -= dt; k.bt -= dt; k.wt -= dt; var p := a.global_position
	if a.ladezeit > 0: a.ladezeit -= dt; if a.ladezeit <= 0: a.magazin[a.waffe] = Waffen.W[a.waffe].mag
	if k.sicht <= 0:
		k.sicht = rng.randf_range(.25, .45); var alt: int = k.feind; k.feind = 0; var b := 75.0 if modus != "duell" else 140.0
		for id: int in akt:
			var o: Akteur = akt[id]; if o == a or not o.lebt or o.team == a.team or o.modus == "fall" or id == Profi.ID: continue
			var d := p.distance_to(o.global_position); if d > b: continue
			var ri := (o.global_position - p).normalized(); var vorn: bool = ri.dot(a.blick()) > .1 or d < 12 or k.wt > 0 and k.wut == id; if not vorn: continue
			if strahl(a.kopf(), (o.kopf() - a.kopf()).normalized(), a.kopf().distance_to(o.kopf()) - .5, a, 1).is_empty(): b = d; k.feind = id
		if k.feind != 0 and k.feind != alt: k.reak = rng.randf_range(.45, 1.0) * [1.6, 1.0, .65, .4, .2][int(G.az("stufe"))]
	a.wunsch = Vector2.ZERO; a.spr = false; a.sprint = false
	if k.feind != 0 and akt.has(k.feind) and akt[k.feind].lebt and (a.waffe != "hacke" or p.distance_to(akt[k.feind].global_position) < 7):
		var o: Akteur = akt[k.feind]; var d := o.global_position + Vector3(0, 1.15, 0) - a.kopf(); var e := d.length(); a.gier = lerp_angle(a.gier, atan2(-d.x, -d.z), minf(1, dt * 7)); a.neig = lerpf(a.neig, asin(clampf(d.y / e, -1, 1)), minf(1, dt * 7)); a.zielen = e > 14; k.reak -= dt; k.zt -= dt
		if k.zt <= 0: k.zt = rng.randf_range(.7, 1.9); k.seite = [-1.0, 1.0, 0.0][rng.randi() % 3]; a.ducken = rng.randf() < .22 and e > 12
		a.wunsch = Vector2(k.seite, -1.0 if e > (22 if a.waffe != "flinte" else 7) else (.6 if e < 5 else 0.0)).limit_length(1)
		if k.wt > 5.6 and k.bt <= 0 and rng.randf() < .5: k.bt = 5.0; var z := bau.ziel("w", p, a.gier, 0); if bau.geht("w", z) == "": tat_alle(["bau", "w", z, "holz", a.id])
		if k.reak <= 0 and a.takt <= 0 and a.ladezeit <= 0: _bot_schuss(a, o, e)
	elif _loot(a, dt): a.zielen = false; a.ducken = false; a.neig = lerpf(a.neig, 0, dt * 3)
	else:
		a.zielen = false; a.ducken = false; a.neig = lerpf(a.neig, 0, dt * 3); k.zt -= dt; var zi: Vector3 = k.ziel; var fern := Vector2(zi.x - p.x, zi.z - p.z).length()
		if k.wt > 0 and akt.has(k.wut): var w: Vector3 = akt[k.wut].global_position - p; a.gier = lerp_angle(a.gier, atan2(-w.x, -w.z), dt * 5)
		if zi == Vector3.ZERO or fern < 3 or k.zt < -14 or modus == "br" and Vector2(zi.x, zi.z).distance_to(ziel_z) > ziel_r:
			k.zt = 0; var w := rng.randf() * TAU; var r := rng.randf_range(8, 45); k.ziel = p + Vector3(cos(w), 0, sin(w)) * r
			if modus == "duell": for id: int in akt: if id != a.id: k.ziel = akt[id].global_position
			if modus == "br" and Vector2(k.ziel.x, k.ziel.z).distance_to(ziel_z) > ziel_r: k.ziel = Vector3(ziel_z.x + cos(w) * ziel_r * .6, 0, ziel_z.y + sin(w) * ziel_r * .6)
		var d: Vector3 = k.ziel - p; var g := atan2(-d.x, -d.z); a.gier = lerp_angle(a.gier, g + k.get("umweg", 0.0), minf(1, dt * 4)); a.wunsch = Vector2(0, -1); a.sprint = im_sturm(p) or fern > 40
	var vv := Vector2(a.velocity.x, a.velocity.z).length(); if a.wunsch.length() > .3 and vv < .7: k.klemm += dt
	else: k.klemm = maxf(0, k.klemm - dt)
	if k.klemm > .45: k.klemm = 0; k.umweg = rng.randf_range(.8, 1.9) * (1 if rng.randf() < .5 else -1); a.spr = true; k.seite = -k.seite; get_tree().create_timer(1.6).timeout.connect(func() -> void: k.umweg = 0.0)
	a.laufen(dt, welt.hoch(p.x, p.z))
func _bot_schuss(a: Akteur, o: Akteur, e: float) -> void:
	if a.waffe == "hacke":
		if e < 2.4: a.takt = .7; a.sol.hieb(); _schaden(o.id, 15, a.id); ton.da("hacke", o.global_position)
		return
	var W: Dictionary = Waffen.W[a.waffe]; if a.magazin.get(a.waffe, 0) <= 0: a.ladezeit = W.laden; return
	a.magazin[a.waffe] -= 1; a.ki.sal += 1; a.takt = maxf(W.takt * 1.35, .15); if a.waffe != "flinte" and a.ki.sal % 5 == 0: a.takt = rng.randf_range(.5, 1.1)
	var st := .022 + .014 * o.velocity.length() / 5.0 + (.012 if o.bot else .016); st *= [1.8, 1.0, .7, .5, .3][int(G.az("stufe"))]; var summe := 0.0; var ende := Vector3.ZERO; var m := a.kopf(); var teil := ""
	for i in (W.n if W.n == 1 else 5):
		var d := (o.global_position + Vector3(0, 1.05, 0) - m).normalized(); d = (d + Vector3(rng.randfn(0, st), rng.randfn(0, st), rng.randfn(0, st))).normalized(); var s := strahl(m, d, minf(W.weit, e + 25), a); ende = s.position if s else m + d * (e + 25)
		if s and s.collider is Akteur:
			if s.collider == o: summe += W.sch * (1.6 if W.n > 1 else .62) * clampf(1.1 - e / W.weit, .3, 1)
		elif s and s.collider is Fahrzeug: _fz_schaden((s.collider as Fahrzeug).nr, W.bau * .4)
		elif s: teil = Fest.was(s)
	tat_alle(["schuss", ende, a.waffe, a.id])
	if summe > 0: _schaden(o.id, summe, a.id)
	if teil != "": _teilschaden(teil, W.bau * .7 * W.n, a.global_position)
# ---------- Takt
func _physics_process(dt: float) -> void:
	if ich == null: return
	_adm_takt(dt)
	t += dt; if auftakt == null or auftakt.phase == "spiel": kampf_t += dt
	if auftakt: auftakt.takt(dt)
	if hieb_t > 0:
		hieb_t -= dt
		if hieb_t <= 0: _hieb_trifft()
	ich.takt -= dt; if rueck_offen != Vector2.ZERO and ich.takt < 0: var rz := rueck_offen * minf(1, dt * 9); ich.gier -= rz.x; ich.neig -= rz.y; rueck_offen -= rz
	if not feuer: salve = 0
	ich.streu = maxf(0, ich.streu - dt * 3.2)
	if ich.lebt:
		if ich.sol.tanz != "" and (ich.wunsch.length() > .2 or ich.spr or baut) and sieg_t < 0: tanzen("")
		if ich.ladezeit > 0:
			ich.ladezeit -= dt
			if ich.ladezeit <= 0: var x := ich.sl(); var mt: String = Waffen.W[ich.waffe].mun; var n: int = mini(Waffen.W[ich.waffe].mag - x.mag, ich.vorrat[mt]); x.mag += n; if modus != "bau": ich.vorrat[mt] -= n
		if ich.heilzeit > 0: ich.heilzeit -= dt; if ich.heilzeit <= 0: _geheilt()
		if ich.fz == null and (auftakt == null or auftakt.phase != "einstieg"): ich.laufen(dt, welt.hoch(ich.global_position.x, ich.global_position.z)); ich.spr = false; if ich.global_position.z < 900: ich.global_position.x = clampf(ich.global_position.x, -Welt.RAND, Welt.RAND); ich.global_position.z = clampf(ich.global_position.z, -Welt.RAND, Welt.RAND)
		if feuer:
			if ich.sol.tanz != "": tanzen("")
			if edit.size() or auftakt and auftakt.phase == "insel": pass
			elif baut: pass
			elif Waffen.W[ich.waffe].get("auto", false) or not feuer_alt or ich.waffe == "hacke": schiessen()
		feuer_alt = feuer; blick_t -= dt; if edit.is_empty(): _bau_takt(dt)
	else: geist.visible = false
	for id: int in akt: var a: Akteur = akt[id]; if not a.lokal and (not a.bot or not Netz.meister()): a.folgen(dt)
	if Netz.meister() and not fertig:
		_bots(dt); _tueren(dt); sek += dt
		if sek > 1:
			sek = 0; _beute_altern()
			for id: int in akt.keys(): var a: Akteur = akt.get(id); if a and a.lebt and im_sturm(a.global_position) and a.modus in ["boden", "fahr"] and (auftakt == null or auftakt.phase == "spiel"): _schaden(id, [2.0, 3.0, 5.0, 8.0, 10.0, 12.0][mini(phase, 5)] if modus == "br" else 5.0, 0)
			for id: int in akt: var a: Akteur = akt[id]; if not a.bot: Netz.alle(["hp", id, a.hp, a.sch])
			if modus == "br": for id: int in ferne.keys(): if id != Profi.ID and kampf_t > 5 and im_sturm(ferne[id].p) and rng.randf() < .06: ferne.erase(id); lebend -= 1; _pruefe_ende()
		if pause > 0:
			pause -= dt
			if pause <= 0:
				var s := 0; for id: int in siege: if siege[id] >= 3: s = id
				if s != 0: tat_alle(["ende", s])
				else: runde += 1; tat_alle(["runde", runde, siege])
	_fz_takt(dt)
	for id: int in akt: (akt[id] as Akteur).merk()
	_sturm(dt); send_t += dt
	if Netz.sendbar() and send_t > .066: send_t = 0; _lage_senden(); for fn: int in fahrz: if fahrz[fn].herr == Netz.ich() and (fahrz[fn].besetzt() or fahrz[fn].velocity.length() > .2): Netz.fahrt.rpc(fahrz[fn].lage())
	if Netz.sendbar() and send_t == 0: if Netz.host and Engine.get_physics_frames() % 2 == 0: _bots_senden()
func _process(dt: float) -> void:
	if ich == null: return
	if flamme_t > 0: flamme_t -= dt; if flamme_t <= 0: flamme.visible = false
	if rk_k != "": rk_t -= dt; if rk_t <= 0: _raster_weg()
	ld_takt += 1; blitz.light_energy = maxf(0, blitz.light_energy - dt * 60)
	for s in spuren: if s.visible: var z: float = s.get_meta("t") - dt; s.set_meta("t", z); if z < 0: s.visible = false
	for fn: int in fahrz: if fahrz[fn].global_position.distance_squared_to(kam.global_position) < 180000: fahrz[fn].zeigen(dt)
	for id: int in akt:
		var a: Akteur = akt[id]; if (ld_takt + absi(id)) % 12 == 0: var h := welt.haus_an(a.global_position + Vector3(0, .5, 0)); a.set_meta("l", h.raum(a.global_position + Vector3(0, 1, 0)) * 1.5 if h else 1.0)
		a.wartet += dt; if a.bot and (ld_takt + absi(id)) % 4 and a.global_position.distance_squared_to(kam.global_position) > 150 and not kam.is_position_in_frustum(a.global_position + Vector3(0, 1, 0)): continue # hinter der Kamera genügt jedes vierte Bild
		a.zeigen(a.wartet, a.get_meta("l", 1.0)); a.wartet = 0; _schritte(a)
	sam_t += dt; if sam_t > .12: sam_t = 0; _selbst_sammeln()
	if ld_takt % 40 == 7: for kn: int in kisten: var kd: Dictionary = kisten[kn]; if kd.node is Truhe: (kd.node as Truhe).nah((kd.p as Vector3).distance_squared_to(kam.global_position) < 700)
	if ld_takt % 4 == 0: hacke_da = ich.waffe == "hacke" and ich.lebt and ich.modus == "boden" and not baut and edit.is_empty() and _hackbar(hackziel())
	_luftwirkung(); _aim(dt); _chams(); kamera(dt); if ich.lebt and (dt > .012 or ld_takt % 2 == 0): _geist()
	if edit.size(): _edit_takt()
	elif ld_takt % 8 == 0 and not Bauten.fertig(): bau.vorbereiten(1) # Rest der Bauformen; das meiste ist schon in der Lobby entstanden
	welt.gras_um(kam.global_position)
var wind_p: CPUParticles3D; var sam_t := 0.0
func _schritte(a: Akteur) -> void: # ein Geräusch je Fußaufsatz, im Takt der Beine
	var k := floori(a.sol.phase * 2.0 + .12); if k == a.schritt_n: return
	a.schritt_n = k; var v := Vector2(a.velocity.x, a.velocity.z).length()
	if a.modus != "boden" or not a.lebt or v < 1.0 or a.luft_z > .08: return
	var p := a.global_position; var d := p.distance_to(ich.global_position); if a != ich and d > 34: return
	var grund := "gras"; var auf := bau.rampe_unter(p).size() > 0 or p.y > welt.hoch(p.x, p.z) + .25
	if p.y < Welt.WASSER - .15 and p.z < 900: grund = "wasser"
	elif auf or welt.haus_an(p + Vector3(0, .5, 0)): grund = "holz"
	elif p.z < 900 and welt.karte.get_pixel(clampi(int(p.x) + Welt.HK, 0, welt.karte.get_width() - 1), clampi(int(p.z) + Welt.HK, 0, welt.karte.get_height() - 1)).r > .5: grund = "stein"
	var laut := .30 if a.ducken else (1.0 if v > 5.2 else .62); ton.schritt(p, grund, a == ich, laut)
	if not a.ducken: hud.laut_da(a, p, "schritt")
func _luftwirkung() -> void: # Luftschlieren und Rauschen beim Fallen und Gleiten
	if auftakt == null: return
	var fall := ich.modus == "fall" and ich.lebt; var v := ich.velocity.length()
	if wind_p == null:
		if not fall: return
		wind_p = CPUParticles3D.new(); wind_p.amount = 46; wind_p.lifetime = .55; wind_p.local_coords = false; wind_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; wind_p.emission_box_extents = Vector3(8, 5, 8); wind_p.gravity = Vector3.ZERO; wind_p.direction = Vector3.UP; wind_p.spread = 0; wind_p.initial_velocity_min = 4; wind_p.initial_velocity_max = 9; wind_p.scale_amount_min = .5; wind_p.scale_amount_max = 1.3; var b := BoxMesh.new(); b.size = Vector3(.014, 1.5, .014); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(1, 1, 1, .22); b.material = m; wind_p.mesh = b; add_child(wind_p)
	wind_p.emitting = fall; wind_p.global_position = ich.global_position + ich.velocity * .22; ton.wind(clampf(v / 46.0, 0, 1) * (1.0 if fall else .5) if ich.modus in ["fall", "gleit"] else 0.0)
func kamera(dt: float) -> void:
	if sieg_t >= 0 or auftakt and auftakt.kamera(dt): _siegkamera(dt); return
	var a := ich; if not ich.lebt: if zuschau == null or not is_instance_valid(zuschau) or not zuschau.lebt: for id: int in akt: if akt[id].team == ich.team and akt[id].lebt: zuschau = akt[id]
	if not ich.lebt and zuschau and is_instance_valid(zuschau): a = zuschau
	var luft := a.modus != "boden"; var z := ich.zielen and not baut and ich.waffe != "hacke" and not luft; var pra := z and ich.waffe == "praezision"; var bs := Basis(Vector3.UP, ich.gier) * Basis(Vector3.RIGHT, ich.neig); var pi := a.glatt() + Vector3(0, 1.68 if not a.ducken else 1.28, 0); kpos = Vector3(pi.x, lerpf(kpos.y, pi.y, minf(1, dt * 16)), pi.z) if absf(kpos.y - pi.y) < 3 else pi
	var ab := Vector3(.60, .10, 2.25); if z: ab = Vector3(.74, .20, 1.55)
	if baut: ab = Vector3(.72, .42, 3.1)
	if luft: ab = Vector3(0, 1.7, 7.4)
	fz_v = fz_v.lerp(a.fz.velocity, minf(1, dt * 3.2)) if a.fz else fz_v.lerp(Vector3.ZERO, minf(1, dt * 6)); var nach := ((fz_v - a.fz.velocity) * .075).limit_length(1.0) if a.fz else Vector3.ZERO # Kamera hängt beim Beschleunigen, Bremsen und Lenken etwas nach
	var ohne: Array[RID] = []; if a.fz: ab = Vector3(0, .85, 5.0) if a.fz.art == "quad" else Vector3(0, 2.6, 12.5); ohne = [a.fz.get_rid()]
	if pra: ab = Vector3(.0, .0, -.35)
	nachlauf = nachlauf.lerp(nach, minf(1, dt * 9)); kpos += Vector3(nachlauf.x, 0, nachlauf.z); hub = 1; kdist = lerpf(kdist, ab.z, minf(1, dt * 11)); ld_x = lerpf(ld_x, ab.x, minf(1, dt * 11)); ld_y = lerpf(ld_y, ab.y, minf(1, dt * 11)); var raum := get_world_3d().direct_space_state
	var seit := kpos + bs.x * ld_x + Vector3(0, ld_y, 0); var q := PhysicsRayQueryParameters3D.create(kpos, seit + bs.x * .22, 1, ohne); var h := raum.intersect_ray(q); if h: seit = kpos.lerp(seit, clampf((kpos.distance_to(h.position) - .24) / maxf(.01, kpos.distance_to(seit)), 0, 1))
	var ziel := seit + bs.z * kdist; var best := kdist
	for e: Vector3 in [Vector3.ZERO, bs.x * .16, -bs.x * .16, bs.y * .14, -bs.y * .14]: q = PhysicsRayQueryParameters3D.create(seit + e * .5, ziel + e + bs.z * .2, 1, ohne); h = raum.intersect_ray(q); if h: best = minf(best, maxf(.15, seit.distance_to(h.position) - .28))
	nahe = best if best < nahe else lerpf(nahe, best, minf(1, dt * 7)); ruck = maxf(0, ruck - dt * 9); kam.global_position = seit + bs.z * minf(nahe, kdist) if kdist > 0 else seit + bs.z * kdist; kam.global_basis = bs * Basis(Vector3.BACK, ruck * .002); fx.wackeln(kam); fov = lerpf(fov, (20.0 if pra else 46.0) if z else G.E.sicht + (7.0 if luft else (clampf(a.velocity.length() / 23.0, 0, 1) * 9.0 if a.fz else (5.0 if a.sprint and a.velocity.length() > 5 else 0.0))), minf(1, dt * 11)); kam.fov = fov; a.sol.visible = nahe > .55 and not pra
	env.fog_density = lerpf(env.fog_density, .0032 if im_sturm(kam.global_position) and ich.modus in ["boden", "fahr"] else lerpf(.0013, .00026, clampf((kam.global_position.y - 20.0) / 110.0, 0, 1)), dt * 2)
var fz_v := Vector3.ZERO; var nachlauf := Vector3.ZERO
var ld_x := .6; var ld_y := .1; var nahe := 2.3
