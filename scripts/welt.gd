class_name Welt
extends Node3D
# Karte 1024 m (spielbar 632 m): 10 Städte und 2 weitere benannte Orte. Alles liegt auf dem Raster aus G.
const GR := 1024.0
const RAND := 316.0         # spielbar von -RAND bis RAND
const ZE := 4.0
const N := 257
var hoehe := PackedFloat32Array()
var haeuser: Array[Haus] = []
var karte: Image
var beute: Array = []        # [Ort, Haus?]
var kisten: Array = []       # [Ort, Drehung] in den Häusern
var baum_netze: Array = []
var baum_ort := {}           # Zelle -> Array[Vector3] (zum Abbauen und für Bots)
var fest := Fest.new()
var gras_ref: Node3D
var _gras := {}; var _gras_n: Array = []
var _rq := {}                # Requisiten: Name -> {Kachel -> [[Transform, Licht]]}
var nk := FastNoiseLite.new()
const STR := [ # [Art 0 Asphalt/1 Erde, Breite, Punkte]
	[1, 6.2, [[-256, 40], [-190, 22], [-120, 2], [-66, -3], [-10, 2], [40, 3], [74, -4], [100, -30]]], [0, 8.0, [[100, -30], [122, -62], [133, -92], [133, -250]]], [0, 7.0, [[133, -112], [190, -112], [262, -96]]], [0, 6.0, [[133, -112], [84, -112]]],
	[1, 5.0, [[8, 2], [9, -40], [6, -66], [-20, -110], [-30, -180], [-10, -262]]], [1, 5.0, [[-26, 1], [-27, 34], [-20, 66], [4, 90], [20, 150], [60, 262]]], [1, 4.6, [[-120, 2], [-134, 40], [-132, 92], [-138, 150]]], [1, 4.6, [[74, -4], [120, 40], [160, 96], [170, 150]]], [1, 4.6, [[20, 150], [100, 140], [170, 150], [262, 170]]], [1, 4.4, [[-30, -180], [-110, -150], [-170, -140]]],
	[1, 5.4, [[-70, -235], [70, -235]]], [1, 5.4, [[-318, 12], [-265, 12], [-215, 20], [-190, 22]]], [0, 6.0, [[74, -4], [160, 8], [215, 20], [318, 20]]], [0, 6.0, [[-50, 235], [100, 235]]], [1, 5.0, [[-138, 150], [-190, 200], [-205, 235], [-312, 235]]], [1, 5.0, [[170, 150], [212, 215], [212, 262], [312, 262]]], [1, 5.0, [[-170, -140], [-215, -200], [-215, -265], [-312, -265]]]]
const ORTE := [["Ziegelhausen", 0, 2, 78, 66], ["Stahlwerk", 133, -122, 70, 80], ["Kornhof", -134, 100, 40, 48], ["Sonnenfeld", 172, 150, 34, 34], ["Wolfsruh", -172, -140, 26, 26],
	["Nordhafen", 0, -235, 52, 38], ["Kiesgrube", -265, 12, 46, 38], ["Tannberg", 265, 20, 50, 38], ["Südstadt", 25, 235, 52, 38], ["Altmarkt", -255, 235, 48, 38], ["Bergwacht", 260, 262, 48, 38], ["Funkturm", -265, -265, 48, 36]]
const MUSTER := { # Siedlungen: [Typ, Zelle x, Zelle z, Drehung] um die Ortsmitte, Straße verläuft dazwischen
	a = [["dorfhaus", -8, -4, 2], ["backstein", -3, -4, 2], ["kate", 3, -3, 2], ["blechhaus", -8, 2, 0], ["kontor", -3, 2, 0], ["kate", 3, 2, 0], ["schuppen", 7, -4, 2]],
	b = [["lager", -8, -5, 3], ["flach", -3, -4, 2], ["flach", 2, -4, 2], ["halle", -8, 2, 3], ["schuppen", -3, 2, 0], ["huette", 0, 2, 0], ["blechhaus", 4, 2, 0]],
	c = [["kate", -7, -3, 2], ["huette", -3, -3, 2], ["dorfhaus", 1, -4, 2], ["kate", -7, 2, 0], ["backstein", -2, 2, 0], ["schuppen", 4, 2, 0]]}
const SIEDLUNG := {"Nordhafen": "b", "Kiesgrube": "c", "Tannberg": "a", "Südstadt": "a", "Altmarkt": "a", "Bergwacht": "c", "Funkturm": "b"}
static var _hs: Array = []
static func plan() -> Array: # alle Häuser der Karte
	if _hs.is_empty():
		_hs = HS.duplicate()
		for o: Array in ORTE:
			if not SIEDLUNG.has(o[0]): continue
			var ci := roundi(o[1] / G.T); var cj := roundi(o[2] / G.T)
			for h: Array in MUSTER[SIEDLUNG[o[0]]]: _hs.append([h[0], ci + h[1], cj + h[2], h[3]])
	return _hs
const HS := [ # [Typ, Zelle x, Zelle z, Drehung (0 Eingang Nord, 2 Süd, 3 West, 1 Ost)]
	["dorfhaus", -9, -5, 2], ["blechhaus", -4, -4, 2], ["backstein", 3, -4, 2], ["dorfhaus", 8, -5, 2], ["backstein", -10, 2, 0], ["dorfhaus", -4, 3, 0], ["kontor", 3, 3, 0], ["blechhaus", 9, 2, 0], ["kate", -8, -10, 2], ["blechhaus", 3, -10, 3], ["kate", -2, -11, 1], ["backstein", -9, 8, 0], ["kate", -3, 8, 3], ["dorfhaus", 2, 9, 0], ["kate", 9, 8, 0], ["huette", -13, -2, 2], ["schuppen", 0, -6, 2], ["schuppen", 13, -5, 2], ["huette", 13, 3, 0], ["schuppen", -6, 6, 0],
	["halle", 28, -30, 3], ["halle", 28, -22, 3], ["lager", 21, -31, 1], ["flach", 21, -26, 1], ["kontor", 21, -21, 1], ["flach", 28, -36, 3], ["flach", 34, -25, 2], ["halle", 34, -20, 0], ["lager", 16, -25, 1], ["huette", 22, -36, 1], ["flach", 28, -16, 3],
	["dorfhaus", -31, 15, 1], ["lager", -25, 16, 3], ["schuppen", -30, 21, 0], ["kate", -31, 24, 1], ["halle", -25, 23, 3], ["backstein", 34, 26, 0], ["kate", 29, 30, 1], ["schuppen", 38, 31, 0], ["blechhaus", 34, 32, 0], ["dorfhaus", -36, -30, 2], ["kate", -31, -26, 3], ["schuppen", -37, -25, 0]]
func _ready() -> void:
	nk.seed = 7; nk.frequency = .006; nk.fractal_octaves = 4
func hoch(x: float, z: float) -> float:
	if z > 1100: return 0.0 if Vector2(x, z - 1800).length() < Auftakt.R * 1.1 else -5.0 # Spawninsel
	var a := (x + GR * .5) / ZE; var b := (z + GR * .5) / ZE; var i := clampi(floori(a), 0, N - 2); var j := clampi(floori(b), 0, N - 2); var u := clampf(a - i, 0, 1); var v := clampf(b - j, 0, 1); var k := j * N + i
	var p := hoehe[k]; var q := hoehe[k + 1]; var r := hoehe[k + N]; var s := hoehe[k + N + 1]
	return p + (q - p) * u + (r - p) * v if u + v <= 1.0 else s + (r - s) * (1 - u) + (q - s) * (1 - v)
func strasse(x: float, z: float) -> float: # Abstand zum Straßenrand (negativ = auf der Straße)
	var d := 1e9; var p := Vector2(x, z)
	for s: Array in STR:
		var q: Array = s[2]; var br: float = s[1]
		for k in q.size() - 1: d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(q[k][0], q[k][1]), Vector2(q[k + 1][0], q[k + 1][1]))) - br * .5)
	return d
func im_ort(x: float, z: float, rand := 0.0) -> float: # 0 innen … 1 weit draußen
	var d := 1e9
	for o: Array in ORTE: d = minf(d, maxf(absf(x - o[1]) - o[3], absf(z - o[2]) - o[4]))
	return d - rand
func bei_haus(x: float, z: float, r: float) -> bool:
	for h in haeuser:
		if x > h.ort.x - r and x < h.ort.x + h.nx * G.T + r and z > h.ort.z - r and z < h.ort.z + h.nz * G.T + r: return true
	return false
func haus_an(p: Vector3) -> Haus:
	for h in haeuser:
		if h._drin(p): return h
	return null
func gelaende() -> void:
	hoehe.resize(N * N)
	for j in N:
		for i in N:
			var x := i * ZE - GR * .5; var z := j * ZE - GR * .5; var d := im_ort(x, z); var s := strasse(x, z); var rd := maxf(absf(x), absf(z)); var h := nk.get_noise_2d(x, z) * 26.0 + 5.0 + nk.get_noise_2d(x * 4 + 900, z * 4) * 2.2
			h = maxf(h, -1.0) if h > 0 else h * .5; h *= smoothstep(6, 95, d); h *= lerpf(.22, 1.0, smoothstep(2, 34, s)); h += smoothstep(326, 470, rd) * (40.0 + nk.get_noise_2d(x * 1.7, z * 1.7 + 400) * 40.0); hoehe[j * N + i] = h if d > 1 else 0.0
	karte = Image.create(1024, 1024, false, Image.FORMAT_RGBA8); karte.fill(Color(0, 0, 0, 1))
	for s: Array in STR:
		var q: Array = s[2]
		for k in q.size() - 1:
			var a := Vector2(q[k][0], q[k][1]); var b := Vector2(q[k + 1][0], q[k + 1][1]); var br: float = s[1] * .5 + 3.0
			for x in range(maxi(0, int(minf(a.x, b.x) - br + 512)), mini(1023, int(maxf(a.x, b.x) + br + 512)) + 1):
				for y in range(maxi(0, int(minf(a.y, b.y) - br + 512)), mini(1023, int(maxf(a.y, b.y) + br + 512)) + 1):
					var p := Vector2(x - 511.5, y - 511.5); var d: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) - float(s[1]) * .5; var f := clampf(.5 - d / 2.2, 0, 1)
					if f > 0 or d < 2.5:
						var c := karte.get_pixel(x, y)
						if s[0] == 0: c.r = maxf(c.r, f); c.g = maxf(c.g, clampf(1.0 - d / 3.0, 0, .8))
						else: c.g = maxf(c.g, f)
						karte.set_pixel(x, y, c)
	for h: Array in plan(): # Höfe und Trampelpfade um Häuser
		var sp := {halle = [3, 5], lager = [3, 4], kontor = [3, 3], kate = [2, 2], huette = [2, 1], schuppen = [1, 2]}.get(h[0], [3, 2]) as Array; var x0: float = h[1] * G.T; var z0: float = h[2] * G.T; var w: float = sp[0] * G.T; var l: float = sp[1] * G.T; var werk: bool = x0 > 75 and z0 < -70
		for x in range(int(x0) - 6, int(x0 + w) + 7):
			for z in range(int(z0) - 6, int(z0 + l) + 7):
				var dx := maxf(maxf(x0 - x, x - x0 - w), 0); var dz := maxf(maxf(z0 - z, z - z0 - l), 0); var d := sqrt(dx * dx + dz * dz); var c := karte.get_pixel(x + 512, z + 512); var f := clampf(1.0 - d / 5.5, 0, 1)
				c.g = maxf(c.g, f * .8)
				if werk: c.r = maxf(c.r, f * .75)
				c.a = clampf(.45 + d * .3, .45, 1.0) if d < 2 else c.a; karte.set_pixel(x + 512, z + 512, c)
func gelaende_netz() -> void:
	var m := ShaderMaterial.new(); m.shader = Mats.shader("gelaende")
	for k: Array in [["gc", "gras_c"], ["gn", "gras_n"], ["wc", "wald_c"], ["wn", "wald_n"], ["ec", "erde_c"], ["en", "erde_n"], ["tc", "asphalt_c"], ["tn", "asphalt_n"]]: m.set_shader_parameter(k[0], Mats.tex(k[1]))
	m.set_shader_parameter("rausch", Mats.rausch()); m.set_shader_parameter("karte", ImageTexture.create_from_image(karte))
	var kc := 32
	for cj in (N - 1) / kc:
		for ci in (N - 1) / kc:
			var v := PackedVector3Array(); var n := PackedVector3Array(); var t := PackedFloat32Array(); var ix := PackedInt32Array()
			for j in kc + 1:
				for i in kc + 1:
					var a := ci * kc + i; var b := cj * kc + j; v.append(Vector3(a * ZE - GR * .5, hoehe[b * N + a], b * ZE - GR * .5)); var l := hoehe[b * N + maxi(a - 1, 0)]; var r := hoehe[b * N + mini(a + 1, N - 1)]; var o := hoehe[maxi(b - 1, 0) * N + a]; var u := hoehe[mini(b + 1, N - 1) * N + a]; var nn := Vector3(l - r, ZE * 2, o - u).normalized(); n.append(nn); var tg := Vector3(nn.y, -nn.x, 0).normalized(); t.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, -1.0]))
			for j in kc:
				for i in kc: var k := j * (kc + 1) + i; ix.append_array(PackedInt32Array([k, k + 1, k + kc + 1, k + 1, k + kc + 2, k + kc + 1]))
			var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TANGENT] = t; arr[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); am.surface_set_material(0, m); var mi := MeshInstance3D.new(); mi.mesh = am; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var f := PackedVector3Array() # eigene Dreiecke, damit Sicht und Kollision exakt übereinstimmen
	for j in N - 1:
		for i in N - 1:
			var p := func(a: int, b: int) -> Vector3: return Vector3(a * ZE - GR * .5, hoehe[b * N + a], b * ZE - GR * .5)
			var A: Vector3 = p.call(i, j); var B: Vector3 = p.call(i + 1, j); var C: Vector3 = p.call(i, j + 1); var DD: Vector3 = p.call(i + 1, j + 1); f.append_array(PackedVector3Array([A, B, C, B, DD, C]))
	var bo := StaticBody3D.new(); bo.name = "Boden"; var cs := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.set_faces(f); cs.shape = sh; bo.add_child(cs); add_child(bo)
func req(n: String, tr: Transform3D, l := 1.0, stk := "") -> void: # stk: gehört zu diesem Stück (Sandsackwall, Lkw)
	if not _rq.has(n): _rq[n] = {}
	var k := Vector2i(floori(tr.origin.x / 48.0), floori(tr.origin.z / 48.0))
	if not _rq[n].has(k): _rq[n][k] = []
	_rq[n][k].append([tr, l, stk])
func stell(n: String, x: float, z: float, w := 0.0, dy := 0.0, k := 1.0, l := 1.0) -> void: if not bei_haus(x, z, .2): req(n, Transform3D(Basis(Vector3.UP, w) * k, Vector3(x, hoch(x, z) + dy, z)), l)
func bauen(fortschritt: Callable) -> void:
	await fortschritt.call(.05, "Gelände"); gelaende(); gelaende_netz(); add_child(fest); var i := 0
	for h: Array in plan():
		if i % 4 == 0: await fortschritt.call(.1 + .45 * i / plan().size(), "Häuser")
		var hs := Haus.new(h[0], h[1], h[2], h[3], 100 + i * 7); haeuser.append(hs); var sicht: float = [32.0, 48.0, 75.0][G.qual]
		hs.b.marke(""); hs.fern.marke(""); var nz := [[hs.b.netz(1), hs.b.liste(1), hs.b], [hs.b.netz(2), hs.b.liste(2), hs.b], [hs.fern.netz(), hs.fern.liste(), hs.fern, true]]
		for t in 3: var mi := MeshInstance3D.new(); mi.mesh = nz[t][0]; add_child(mi); mi.visibility_range_end = [0.0, sicht + 8, 0.0][t]; mi.visibility_range_begin = sicht + 8 if t == 2 else 0.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if t == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fest.haus(hs, nz)
		for r: Array in hs.requ: req(r[0], r[1], r[2])
		for q: Vector3 in hs.beute: beute.append(q)
		kisten.append_array(hs.kisten)
		hs.b.s.clear(); hs.b.kol.clear(); hs.b.seg.clear(); hs.fern = null; i += 1
	await fortschritt.call(.6, "Straßen und Requisiten"); _strassenrand(); _bauwerke()
	await fortschritt.call(.72, "Wald"); _wald()
	await fortschritt.call(.88, "Requisiten"); _requisiten_netze(); _kraut_vorbereiten(); Fest.riss(.5); await fortschritt.call(.95, "Licht")
func _strassenrand() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 11
	# Leitwände, Paletten, Fässer entlang der Werkstraße
	for a: Array in [[129.0, -86.0, 1.5], [129.2, -84.3, 1.62], [137.5, -98.0, 1.7], [137.3, -99.8, 1.45], [128.6, -122.0, 1.57], [128.7, -123.8, 1.6], [138.0, -132.0, 1.4], [137.8, -133.8, 1.6], [138.2, -146.0, .1], [120.0, -108.3, .05], [118.2, -108.2, .0], [104.0, -116.0, .1], [127.0, -160.0, 1.5], [160.0, -108.0, 0.0], [162.0, -107.9, .1], [180.0, -116.0, .1], [20.0, 7.5, .1], [21.8, 7.6, 0.0], [-40.0, -7.5, .1], [-47.0, 6.6, .2], [58.0, -4.8, .3]]: stell("concrete_road_barrier_02", a[0], a[1], a[2], -.03)
	for a: Array in [[139.5, -118.0], [140.0, -121.6], [126.0, -140.0], [140.4, -104.6], [12.5, -9.0], [-52.0, -8.4], [90.0, -118.0], [-122.0, 84.0]]:
		var w := r.randf_range(-.2, .2)
		for k in r.randi_range(3, 7): stell("palette", a[0], a[1], w + r.randfn(0, .04), k * .148)
		req("palette", Transform3D(Basis(Vector3.UP, w) * Basis(Vector3.RIGHT, 1.2), Vector3(a[0] - .2, hoch(a[0], a[1]) + .55, a[1] - 1.15)))
	for a: Array in [[126.4, -100.0], [141.0, -127.0], [140.6, -150.0], [-20.0, -9.0], [34.0, 9.0], [-128.0, 96.0], [106.0, -121.0]]:
		for k in r.randi_range(2, 4): stell(["barrel_03", "Barrel_01", "barrel_03"][k % 3], a[0] + r.randf_range(-.9, .9), a[1] + k * .75, r.randf() * TAU)
	for a: Array in [[12.0, 6.6, 0.0], [-30.0, -6.6, 0.1], [127.0, -110.0, 1.57], [46.0, -4.5, .1], [-128.0, 70.0, 1.4], [139.0, -90.0, 1.5]]: _sandwall(a[0], a[1], a[2], r)
	for a: Array in [[24.5, -8.0], [-16.0, 8.4], [140.8, -108.0], [126.5, -131.0], [-60.0, -9.5], [52.0, 8.0]]: stell("wooden_crate_02", a[0], a[1], r.randf()); stell("wooden_military_crate", a[0] + 1.1, a[1] + .3, r.randf() * .5); stell("wooden_crate_02", a[0] + .1, a[1], r.randf(), .465)
	for a: Array in [[-33.0, 7.6, 1.4], [66.5, 12.0, 1.4], [112.0, -106.0, 1.6], [-124.0, 118.0, 2.0]]: stell("covered_car", a[0], a[1], a[2])
	for k in 26: var o: Array = ORTE[r.randi() % 3]; var x: float = r.randf_range(-1, 1) * o[3] * .9 + o[1]; var z: float = r.randf_range(-1, 1) * o[4] * .9 + o[2]; if not bei_haus(x, z, 1) and strasse(x, z) > 1: stell("old_tyre", x, z, r.randf() * 6, .02); if k % 3 == 0: stell("utility_box_01", x + 1.4, z, 0)
	# Strommasten mit Leitung
	var b := Bauer.new(); b.ton = Color(1, 1, 1)
	for li: Array in [[[-118, 9], [-86, 5], [-56, 5.5], [-22, 9.5], [14, 9], [46, 9.5], [78, 5], [104, -18], [126, -56], [138.6, -90], [138.9, -126], [138.9, -164], [139, -204]], [[14, 9], [14, -28], [12.5, -62], [-12, -108]], [[138.9, -126], [176, -118], [214, -111]]]:
		var vor: Array = []
		for p: Array in li:
			b.marke("M%d_%d" % [p[0] * 10, p[1] * 10]); var g := Vector3(p[0], hoch(p[0], p[1]), p[1]); var k := li.find(p); var nn: Array = li[mini(k + 1, li.size() - 1)] if k < li.size() - 1 else li[k - 1]; var d := Vector3(nn[0] - p[0], 0, nn[1] - p[1]).normalized(); var q := d.cross(Vector3.UP); b.rohr("altholz", g + Vector3(0, -.5, 0), g + Vector3(0, 8.2, 0), .15, .10, 7, true); b.balken("altholz", g + Vector3(0, 7.5, 0) - q * 1.1, g + Vector3(0, 7.5, 0) + q * 1.1, .1, .12); b.balken("metall", g + Vector3(0, 6.7, 0), g + Vector3(0, 7.45, 0) + q * .8, .03); b.balken("metall", g + Vector3(0, 6.7, 0), g + Vector3(0, 7.45, 0) - q * .8, .03); var at: Array = []
			for s: float in [-.95, .3, .95]: var i := g + Vector3(0, 7.56, 0) + q * s; b.rohr("beton", i, i + Vector3(0, .16, 0), .04, .03, 6, true); at.append(i + Vector3(0, .17, 0))
			if k % 2 == 1: b.balken("metall", g + Vector3(0, 6.2, 0), g + Vector3(0, 6.6, 0) - q * 1.5, .05); b.box("metall", g + Vector3(0, 6.55, 0) - q * 1.7, Vector3(.28, .1, .5)); b.box("metall", g + Vector3(0, 4.6, 0) + d * .24, Vector3(.4, .6, .3))
			for s in vor.size():
				var A: Vector3 = vor[s]; var B: Vector3 = at[s]; var L := A
				for e in range(1, 9): var f := e / 8.0; var P := A.lerp(B, f) - Vector3(0, sin(f * PI) * .9, 0); b.balken("draht", L, P, .022); L = P
			vor = at; b.kbox(g + Vector3(0, 3, 0), Vector3(.28, 7, .28))
	_setzen(b)
var _nw := 0
func _sandwall(x: float, z: float, w: float, r: RandomNumberGenerator) -> void:
	var d := Vector3(cos(w), 0, -sin(w))
	_nw += 1; var sk := "S%d" % _nw; var s := BoxShape3D.new(); s.size = Vector3(3.9, .75, .36); fest.objekt(sk, Vector3(x, hoch(x, z) + .3, z), "ziegel", 250.0, s, Transform3D(Basis(Vector3.UP, w), Vector3(x, hoch(x, z) + .36, z)))
	for y in 5:
		for k in 7 - y % 2 - (1 if y > 3 else 0): var p := Vector3(x, 0, z) + d * ((k + (y % 2) * .5) * .56 - 1.8 + r.randfn(0, .02)); req("sack", Transform3D(Basis(Vector3.UP, w + r.randfn(0, .07)), Vector3(p.x, hoch(p.x, p.z) + .06 + y * .128, p.z)), .6 + y * .1, sk)
func _setzen(b: Bauer) -> void: # Mauern, Zäune, Masten: jedes Feld einzeln zerstörbar
	b.marke(""); var m := MeshInstance3D.new(); m.mesh = b.netz(); add_child(m); var d := {}
	for k: String in b.seg: d[k] = {typ = "O", art = {M = "holz", Z = "metall", W = "metall"}.get(k[0], "ziegel"), hp = {M = 300.0, Z = 120.0, W = 1200.0}.get(k[0], 200.0)}
	fest.bauer(b, [[m.mesh, b.liste(), b]], d); b.s.clear()
func _mauer(b: Bauer, x0: float, z0: float, x1: float, z1: float, h: float) -> void: # Hofmauer aus Betonplatten zwischen Pfosten
	var A := Vector3(x0, 0, z0); var B := Vector3(x1, 0, z1); var l := A.distance_to(B); var n := maxi(1, roundi(l / 2.56)); var w := atan2(B.x - A.x, B.z - A.z); var bs := Basis(Vector3.UP, w)
	_nw += 1; var nr := _nw
	for i in n + 1: b.marke("P%d_%d" % [nr, mini(i, n - 1)]); var p := A.lerp(B, float(i) / n); p.y = hoch(p.x, p.z); b.box("beton", p + Vector3(0, h * .5 - .1, 0), Vector3(.24, h + .3, .24), bs, 1, 0, true, Color(.86, .85, .8)); b.box("beton", p + Vector3(0, h + .08, 0), Vector3(.3, .07, .3), bs)
	for i in n: b.marke("P%d_%d" % [nr, i]); var p := A.lerp(B, (i + .5) / n); p.y = hoch(p.x, p.z); b.box("beton", p + Vector3(0, h * .5 - .15, 0), Vector3(.12, h + .1, l / n - .2), bs, 2, 0, true, Color(.95, .94, .9)); b.box("beton", p + Vector3(0, h - .08, 0), Vector3(.2, .08, l / n - .2), bs, 2)
func _zaun(b: Bauer, x0: float, z0: float, x1: float, z1: float) -> void:
	var A := Vector3(x0, 0, z0); var B := Vector3(x1, 0, z1); var l := A.distance_to(B); var n := maxi(1, roundi(l / 2.8)); var d := (B - A) / l; var qn := d.cross(Vector3.UP); var bs := Basis(Vector3.UP, atan2(d.x, d.z))
	_nw += 1; var nr := _nw
	for i in n + 1:
		b.marke("Z%d_%d" % [nr, mini(i, n - 1)]); var p := A.lerp(B, float(i) / n); p.y = hoch(p.x, p.z); b.rohr("rostblech", p + Vector3(0, -.3, 0), p + Vector3(0, 2.15, 0), .04, .04, 6, true); b.balken("rostblech", p + Vector3(0, 2.12, 0), p + Vector3(0, 2.5, 0) + qn * .28, .04)
		if i < n: var q := A.lerp(B, float(i + 1) / n); q.y = hoch(q.x, q.z); b.kbox((p + q) * .5 + Vector3(0, 1.05, 0), Vector3(.1, 2.1, l / n), bs); b.face("zaun", p + Vector3(0, .04, 0), q - p, Vector3(0, 2.0, 0), qn, Vector2(0, 0), 1, 1, Color(1, 1, 1)); b.balken("rostblech", p + Vector3(0, 2.06, 0), q + Vector3(0, 2.06, 0), .035); b.balken("rostblech", p + Vector3(0, .1, 0), q + Vector3(0, .1, 0), .02); for s: float in [.33, .66, 1.0]: b.balken("draht", p + Vector3(0, 2.12 + .38 * s, 0) + qn * .28 * s, q + Vector3(0, 2.12 + .38 * s, 0) + qn * .28 * s, .014)
func _bauwerke() -> void:
	var b := Bauer.new(); b.ton = Color(1, 1, 1)
	for z: Array in [[100, -44, 100, -98], [100, -98, 80, -98], [80, -98, 80, -192], [80, -192, 128, -192], [139, -192, 200, -192], [200, -192, 200, -118], [200, -106, 200, -72], [200, -72, 140, -72], [100, -44, 112, -40], [131, -60, 140, -72]]: _zaun(b, z[0], z[1], z[2], z[3])
	for m: Array in [[-50, -7, -44, -7], [-28, -7, -21, -7], [-3, -6.5, 5, -6.5], [14, -7, 16, -7], [31, -7, 41, -7], [-50, -7, -50, -28], [-28, -7, -28, -21], [14, -7, 14, -24], [36, -7, 36, -28], [58, -9, 58, -28], [-52, 8, -52, 30], [-30, 13, -30, 24], [-4, 13, 13, 13], [-4, 13, -4, 30], [38, 12, 38, 30], [64, 9, 64, 26], [-58, 9, -52, 8], [33, 9, 45, 9], [-50, -28, -24, -28], [14, -30, 40, -30], [-22, 28, -4, 30], [13, 30, 38, 30]]: if not bei_haus((m[0] + m[2]) * .5, (m[1] + m[3]) * .5, .5): _mauer(b, m[0], m[1], m[2], m[3], 1.05)
	_wasserturm(b, Vector3(-58, 0, -36)); _wasserturm(b, Vector3(178, 0, -160)); _wasserturm(b, Vector3(-306, 0, -292)); _wasserturm(b, Vector3(300, 0, 44)); _setzen(b)
	for a: Array in [[141.5, -136.5, PI], [-150.0, 112.0, .4], [30.0, -12.0, 1.7], [125.0, -170.0, 0.1]]: _laster(Vector3(a[0], hoch(a[0], a[1]), a[1]), a[2])
func _wasserturm(b: Bauer, p: Vector3) -> void:
	b.marke("W%d" % int(p.x)); p.y = hoch(p.x, p.z); var y := 11.0
	for k in 4:
		var w := TAU * k / 4 + PI / 4; var A := p + Vector3(cos(w) * 2.7, -.4, sin(w) * 2.7); var B := p + Vector3(cos(w) * 1.9, y, sin(w) * 1.9); b.rohr("rostblech", A, B, .13, .11, 8); b.box("beton", A + Vector3(0, .4, 0), Vector3(.8, .7, .8), Basis.IDENTITY, 1, 0, true); b.kbox((A + B) * .5, Vector3(.4, y, .4)); var w2 := TAU * (k + 1) / 4 + PI / 4
		for e in 3: var f := e / 3.0 + .03; var g := (e + 1) / 3.0; var C := p + Vector3(cos(w2) * 2.7, -.4, sin(w2) * 2.7); var E := p + Vector3(cos(w2) * 1.9, y, sin(w2) * 1.9); b.balken("rostblech", A.lerp(B, f), C.lerp(E, g), .05); b.balken("rostblech", C.lerp(E, f), A.lerp(B, g), .05); b.balken("rostblech", A.lerp(B, g), C.lerp(E, g), .08)
	b.rohr("rostblech", p + Vector3(0, y, 0), p + Vector3(0, y + .12, 0), 3.0, 3.0, 20, true); b.rohr("rostblech", p + Vector3(0, y, 0), p + Vector3(0, y - 1.1, 0), 2.3, .5, 20); b.rohr("dachblech", p + Vector3(0, y + .1, 0), p + Vector3(0, y + 3.9, 0), 2.35, 2.35, 24); b.rohr("rostblech", p + Vector3(0, y + 3.8, 0), p + Vector3(0, y + 5.0, 0), 2.55, .12, 24, true); b.rohr("metall", p, p + Vector3(0, y, 0), .16, .16, 8); b.kbox(p + Vector3(0, y + 2, 0), Vector3(4, 4, 4))
	for k in 16: var w := TAU * k / 16; b.balken("metall", p + Vector3(cos(w) * 2.9, y + .1, sin(w) * 2.9), p + Vector3(cos(w) * 2.9, y + 1.1, sin(w) * 2.9), .035); var w2 := TAU * (k + 1) / 16; b.balken("metall", p + Vector3(cos(w) * 2.9, y + 1.1, sin(w) * 2.9), p + Vector3(cos(w2) * 2.9, y + 1.1, sin(w2) * 2.9), .04)
func _laster(p: Vector3, w: float) -> void: # Lkw, Front nach -z
	var b := Bauer.new(); b.ton = Color(1, 1, 1); var o := "olivlack"; var q := func(m: String, x: float, y: float, z: float, a: float, h: float, l: float, k := 0.0) -> void: b.box(m, Vector3(x, y, z), Vector3(a, h, l), Basis(Vector3.RIGHT, k), 2 if l > h else 1)
	for s: float in [-1.0, 1.0]:
		q.call("dunkel", s * .42, .82, .3, .12, .2, 6.2); q.call(o, s * .98, 1.12, -2.72, .42, .07, 1.05); q.call(o, s * .98, .98, -3.22, .42, .3, .08, -.4); q.call(o, s * .98, .94, -2.2, .42, .3, .08, .5); q.call(o, s * .52, 1.42, -2.75, .06, .42, 1.25); q.call(o, s * .98, 1.42, -1.42, .06, .78, 1.15); q.call(o, s * .95, 2.22, -1.95, .07, .85, .07, -.22); q.call(o, s * .96, 2.22, -.85, .07, .85, .08); q.call("dunkel", s * 1.3, 2.05, -2.0, .16, .3, .04); q.call("altholz", s * 1.12, 1.62, 1.6, .06, .62, 4.3)
		for k in 5: q.call("metall", s * 1.17, 1.62, -.4 + k * 1.0, .05, .72, .07)
		b.rohr("glas", Vector3(s * .72, 1.28, -3.36), Vector3(s * .72, 1.28, -3.45), .13, .13, 12, true); b.rohr(o, Vector3(s * .72, 1.28, -3.2), Vector3(s * .72, 1.28, -3.42), .16, .15, 12)
		for k in 5: b.balken("metall", Vector3(s * 1.12, 1.9, -.4 + k * 1.0), Vector3(s * 1.12, 2.75, -.4 + k * 1.0), .035); b.balken("metall", Vector3(s * 1.12, 2.75, -.4 + k), Vector3(s * .5, 3.05, -.4 + k), .035); b.balken("metall", Vector3(s * .5, 3.05, -.4 + k), Vector3(0, 3.1, -.4 + k), .035)
		b.balken("metall", Vector3(s * 1.12, 2.4, -.4), Vector3(s * 1.12, 2.4, 3.6), .03)
	q.call(o, 0.0, 1.66, -2.72, 1.12, .07, 1.35, .05); q.call(o, 0.0, 1.3, -3.36, 1.1, .62, .08); q.call("dunkel", 0.0, .86, -3.55, 2.2, .24, .14); q.call(o, 0.0, 1.35, -2.02, 1.98, .72, .1); q.call(o, 0.0, 2.66, -1.42, 1.98, .07, 1.32); q.call(o, 0.0, 1.7, -.82, 1.98, 1.5, .07); q.call("dunkel", 0.0, 1.05, -1.4, 1.9, .1, 1.2); q.call("glas", 0.0, 2.2, -1.98, 1.8, .74, .02, -.22); q.call("dunkel", 0.0, 1.5, -1.0, 1.7, .5, .14)
	for k in 7: q.call("dunkel", -.39 + k * .13, 1.3, -3.41, .05, .5, .03)
	q.call("altholz", 0.0, 1.22, 1.6, 2.3, .1, 4.4); q.call("altholz", 0.0, 1.62, 3.78, 2.24, .62, .06); q.call("altholz", 0.0, 1.62, -.56, 2.24, .62, .06); q.call("metall", .85, .82, -.3, .4, .4, .9)
	b.kbox(Vector3(0, 1.1, .1), Vector3(2.3, 1.6, 7.2)); b.kbox(Vector3(0, 2.1, -1.4), Vector3(2, 1.2, 1.3))
	var m := MeshInstance3D.new(); m.mesh = b.netz(); m.position = p; m.rotation.y = w; add_child(m); _nw += 1; var lk := "L%d" % _nw; var fo := ConcavePolygonShape3D.new(); fo.backface_collision = true; fo.set_faces(b.kol); fest.objekt(lk, p, "metall", 700.0, fo, Transform3D(Basis(Vector3.UP, w), p)).knoten = m; fest.st[lk].ruhe = p; var bs := Basis(Vector3.UP, w)
	for z: float in [-2.72, 1.6, 2.72]:
		for s: float in [-1.0, 1.0]: req("rad", Transform3D(bs, p + bs * Vector3(s * .95, .5, z)), 1.0, lk)
func _wald() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 21; var arten := []
	# [Nahnetz, Fernnetz, Stammradius]
	for a: Array in [["f", 15.5, .20, .20], ["f", 19.0, .28, .165], ["f", 11.0, .10, .21], ["k", 15.0, .34, .19], ["k", 12.0, .2, .22]]: arten.append([Natur.nadelbaum("fichte" if a[0] == "f" else "kiefer", a[1], arten.size() + 3, a[2], a[3]), Natur.fernbaum(["ffichte0", "ffichte1", "ffichte3", "fkiefer0", "fkiefer1"][arten.size()], a[1] * [.36, .33, .42, .46, .56][arten.size()], a[1]), .24])
	for a: Array in [[true, 12.0], [true, 9.5], [false, 11.0], [false, 8.5]]: arten.append([Natur.laubbaum(a[0], a[1], arten.size() + 5), Natur.fernbaum("flaub1" if a[0] else "flaub0", a[1] * (.70 if a[0] else .85), a[1]), .2])
	for a: Array in arten: baum_netze.append(a[0])
	var b1 := []; for k in 3: b1.append(Natur.busch(k, 2.1, 1.75))
	var ka := {}; var fe := {}; var baeume: Array = []; var wn := FastNoiseLite.new(); wn.seed = 3; wn.frequency = .011
	var lege := func(art: int, x: float, z: float, k: float) -> void:
		var y := hoch(x, z); var tr := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randfn(0, .02)) * k, Vector3(x, y - .1, z)); var key := Vector3i(floori(x / 40.0), art, floori(z / 40.0)); if not ka.has(key): ka[key] = []
		(ka[key] as Array).append(tr); var nr: int = ka[key].size() - 1; var fk := Vector3i(floori(x / 128.0), art, floori(z / 128.0))
		if art < 100:
			if not fe.has(fk): fe[fk] = []
			(fe[fk] as Array).append(tr)
		if art < 100 and absf(x) < 345 and absf(z) < 345: var ck := Vector2i(floori(x / 16.0), floori(z / 16.0)); if not baum_ort.has(ck): baum_ort[ck] = []
		if art < 100 and absf(x) < 345 and absf(z) < 345:
			baum_ort[Vector2i(floori(x / 16.0), floori(z / 16.0))].append(Vector3(x, y, z)); var s := CylinderShape3D.new(); s.radius = .24 * k; s.height = 7.0; var bn := "T%d" % baeume.size(); var ob := fest.objekt(bn, Vector3(x, y, z), "holz", 220.0, s, Transform3D(Basis.IDENTITY, Vector3(x, y + 3, z))); ob.tr = tr; ob.netz = arten[art][0]; baeume.append([bn, key, nr, fk, fe[fk].size() - 1, tr])
	var st := 5.4; var n := int(GR / st)
	for j in n:
		for i in n:
			var x := (i + r.randf()) * st - GR * .5; var z := (j + r.randf()) * st - GR * .5; var u := r.randf(); var v := r.randf(); var k := r.randf_range(.78, 1.2); var d := im_ort(x, z); var s := strasse(x, z); var rd := maxf(absf(x), absf(z)); var w := wn.get_noise_2d(x, z) + .10 + smoothstep(300, 390, rd) * .5 + smoothstep(40, 0, absf(d - 18.0)) * .10
			if rd > 360 and u > .45 + .3 * v: continue
			if Vector2(x + 150, z - 56).length() < 21 and u < .885: continue # Lichtung für das Intro
			if s < 2.2 or (d < 3 and bei_haus(x, z, 3.2)): continue
			if d < 0:
				if u < .10 and s > 2.6: lege.call([5, 6, 7, 8, 5, 3][r.randi() % 6], x, z, k * .85)
				elif u < .27: lege.call(100 + r.randi() % 3, x, z, r.randf_range(.45, 1.0))
				continue
			if w > .16 and u < clampf((w - .1) * 2.4, .12, .74): lege.call((r.randi() % 5) if v < .86 else 5 + r.randi() % 4, x, z, k)
			elif s < 14 and u < .16: lege.call([5, 6, 7, 3, 0, 2][r.randi() % 6], x, z, k * .95)
			elif u < .035: lege.call(r.randi() % 9, x, z, k)
			elif u > .885: lege.call(100 + r.randi() % 3, x, z, r.randf_range(.5, 1.15))
			elif u > .872 and rd < 340: stell("namaqualand_boulder_05", x, z, r.randf() * TAU, -.1, r.randf_range(.8, 3.4))
			elif u > .868 and rd < 340: stell("dead_tree_trunk", x, z, r.randf() * TAU, 0, r.randf_range(1.0, 1.8))
	for a: Array in [[116.0, -74.0, 3], [112.0, -80.0, 0], [118.5, -88.0, 3], [111.0, -90.0, 1], [146.0, -84.0, 5], [147.0, -104.0, 5], [123.0, -94.0, 5]]: lege.call(a[2], a[0], a[1], 1.0)
	var mk := {}
	for k: Vector3i in ka:
		var li: Array = ka[k]; var mitte := Vector3((k.x + .5) * 40, 0, (k.z + .5) * 40)
		if k.y >= 100: _mm(b1[k.y - 100], li, mitte, 0, [55.0, 85.0, 130.0][G.qual], false, true); continue
		var nah: float = [34.0, 52.0, 78.0][G.qual]; mk[k] = _mm(arten[k.y][0], li, mitte, 0, nah + 28, true, true)
	var mf := {}
	for k: Vector3i in fe: mf[k] = _mm(arten[k.y][1], fe[k], Vector3((k.x + .5) * 128, 0, (k.z + .5) * 128), 0, 0, false, true)
	for b: Array in baeume:
		for q: Array in [[mk[b[1]], b[2]], [mf[b[3]], b[4]]]: var t: Transform3D = b[5]; t.origin -= (q[0] as Node3D).position; fest.st[b[0]].obj.append([(q[0] as MultiMeshInstance3D).multimesh, q[1], t])
	Natur.mat(true, .4, .74, .25).set_shader_parameter("von", [34.0, 52.0, 78.0][G.qual])
func _mm(m: Mesh, li: Array, mitte: Vector3, von: float, bis: float, schatten: bool, farbe := false, lichtw: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = farbe; mm.mesh = m; mm.instance_count = li.size(); mitte.y = (li[0] as Transform3D).origin.y
	for i in li.size():
		var t: Transform3D = li[i]; t.origin -= mitte; mm.set_instance_transform(i, t)
		if farbe: var l: float = lichtw[i] if lichtw.size() else .86 + .28 * fposmod(t.origin.x * 1.7 + t.origin.z * 2.3, 1.0); mm.set_instance_color(i, Color(l, l * (1.0 if lichtw.size() else .97), l * (1.0 if lichtw.size() else .9)))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = mitte; n.visibility_range_begin = von; n.visibility_range_end = bis; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schatten else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
static func paletten_netz() -> ArrayMesh:
	var b := Bauer.new(); b.ton = Color(1.1, 1.05, .95)
	for i in 7: b.box("bauholz", Vector3(-.54 + i * .18, .13, 0), Vector3(.13, .022, .8), Basis.IDENTITY, 2)
	for z: float in [-.35, 0.0, .35]: b.box("bauholz", Vector3(0, .108, z), Vector3(1.2, .022, .1), Basis.IDENTITY, 0); b.box("bauholz", Vector3(0, .011, z), Vector3(1.2, .022, .1), Basis.IDENTITY, 0); for x: float in [-.53, 0.0, .53]: b.box("bauholz", Vector3(x, .06, z), Vector3(.13, .078, .1), Basis.IDENTITY, 0)
	return b.netz()
static var _reqm := {} # einmal laden, danach sofort da
static func requisit(n: String) -> Mesh:
	if not _reqm.has(n): _reqm[n] = _requisit(n)
	return _reqm[n]
static func _requisit(n: String) -> Mesh:
	if n == "palette": return paletten_netz()
	if n == "sack" or n == "rad": return Soldat.lade_netz(n)
	var s: Node = (load("res://requisiten/%s.glb" % n) as PackedScene).instantiate(); var m: Mesh = null
	for c in s.find_children("*", "MeshInstance3D", true, false): m = (c as MeshInstance3D).mesh; break
	for i in m.get_surface_count(): var a := m.surface_get_material(i) as BaseMaterial3D; if a: a.vertex_color_use_as_albedo = true; a.metallic_specular = .3; if n == "cement_bag": a.albedo_color = Color(.8, .72, .55)
	s.free()
	if n == "service_pistol": # das Modell enthält zwei Pistolen übereinander, dazu Magazin und Patrone; nur die untere Pistole behalten
		var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var neu := PackedInt32Array()
		for i in range(0, ix.size(), 3): var q := v[ix[i]]; if q.y < .14 and q.x > -.085 and not (q.x > .005 and q.y < .05): neu.append(ix[i]); neu.append(ix[i + 1]); neu.append(ix[i + 2])
		a[Mesh.ARRAY_INDEX] = neu; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); am.surface_set_material(0, m.surface_get_material(0)); return am
	return m
func _requisiten_netze() -> void:
	var fest_ := {concrete_road_barrier_02 = 1, wooden_military_crate = 1, wooden_crate_02 = 1, barrel_03 = 1, Barrel_01 = 1, covered_car = 1, painted_wooden_table = 1, painted_wooden_cabinet = 1, Shelf_01 = 1, old_bed_frame = 1, barrel_stove = 1, utility_box_01 = 1, namaqualand_boulder_05 = 1, WoodenTable_01 = 1, palette = 1, dead_tree_trunk = 1}
	for n: String in _rq:
		var m := requisit(n); var bb := m.get_aabb(); var gross := bb.size.length() > 1.4
		for k: Vector2i in _rq[n]:
			var li: Array = _rq[n][k]; var tr := []; var l := []
			for e: Array in li: tr.append(e[0]); l.append(clampf(e[1], .12, 1.0))
			var mn := _mm(m, tr, Vector3((k.x + .5) * 48, 0, (k.y + .5) * 48), 0, ([70.0, 110.0, 160.0] if gross else [38.0, 55.0, 80.0])[G.qual], gross, true, l)
			for i in li.size():
				var t: Transform3D = li[i][0]; var stk: String = li[i][2]; var gk := t.basis.get_scale().x
				if stk == "":
					stk = "O%s_%d_%d_%d" % [n, k.x, k.y, i]; var s: BoxShape3D = null; var stoff := "metall" if n in ["barrel_03", "Barrel_01", "covered_car", "barrel_stove", "utility_box_01", "metal_jerrycan_green", "old_bed_frame", "Shelf_01"] else ("ziegel" if n in ["concrete_road_barrier_02", "namaqualand_boulder_05", "cement_bag"] else "holz"); var hp: float = {covered_car = 400.0, concrete_road_barrier_02 = 300.0, namaqualand_boulder_05 = 220.0 * gk, dead_tree_trunk = 150.0}.get(n, 90.0)
					if fest_.has(n): s = BoxShape3D.new(); s.size = bb.size * gk * .94
					var ob := fest.objekt(stk, t.origin, stoff, hp, s, Transform3D(t.basis.orthonormalized(), t * bb.get_center())); ob.gr = bb.size * gk; ob.stark = n == "namaqualand_boulder_05" and gk > 3.2
				t.origin -= mn.position; fest.st[stk].obj.append([mn.multimesh, i, t])
# --- Gras folgt der Kamera in Kacheln
const GK := 12.0
func _geroell() -> ArrayMesh: # Steinbrocken für Straßenränder und Wege
	var b := Bauer.new(); b.ton = Color(1, 1, 1); var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 14: var w := r.randf() * TAU; var l := sqrt(r.randf()) * .85; var g := r.randf_range(.018, .062) * (1.6 if i == 0 else 1.0); b.box("fels", Vector3(cos(w) * l, g * .25, sin(w) * l), Vector3(g * r.randf_range(.9, 1.6), g * .8, g), Basis(Vector3(r.randf(), r.randf(), r.randf()).normalized(), r.randf() * 3), 1, 0, false, Color(.86, .84, .80) * r.randf_range(.7, 1.1))
	return b.netz()
func _kraut_vorbereiten() -> void:
	_gras_n = [Natur.horst("gras0", false, 1.15, .62, 2, .96, Color(.84, .84, .64)), Natur.horst("gras1", false, 1.1, .66, 2, .96, Color(.78, .82, .60)), Natur.horst("gras2", false, 1.2, 1.02, 2, .94, Color(.88, .84, .66)), Natur.horst("kraut0", true, .34, .62, 3, 1.1), Natur.horst("kraut2", true, .5, .78, 2, 1.1), Natur.horst("farn0", true, 1.3, .6, 3, 1.0), Natur.horst("gras3", false, 1.0, 1.25, 2, .92, Color(.90, .82, .66)), _geroell()]
var _job := {} # Kachel, die gerade über mehrere Bilder entsteht
func gras_weite() -> int: return maxi(1, [3, 4, 5][G.qual] - G.sparen)
func gras_um(p: Vector3, alles := false) -> void:
	if _gras_n.is_empty(): return
	if alles: # nur für Aufnahmen
		while _job.size(): _gras_weiter(100000)
	elif _job.size(): _gras_weiter(700); return
	var R := gras_weite(); var c := Vector2i(floori(p.x / GK), floori(p.z / GK))
	if c != _gmitte or R != _gr:
		_gmitte = c; _gr = R; _gfertig = false
		for k: Vector2i in _gras.keys():
			if maxi(absi(k.x - c.x), absi(k.y - c.y)) > R + 1:
				for n: Node in _gras[k]: n.queue_free()
				_gras.erase(k)
	if _gfertig or p.y - hoch(p.x, p.z) > 45: return
	for r in R + 1:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var k := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) == r and not _gras.has(k):
					_gras_kachel(k); if not alles: return
					while _job.size(): _gras_weiter(100000)
	_gfertig = true
var _gmitte := Vector2i(99999, 0); var _gr := 0; var _gfertig := false
func _gras_kachel(k: Vector2i) -> void:
	var r := RandomNumberGenerator.new(); r.seed = k.x * 7349 + k.y * 9151 + 5; var li: Array = [[], [], [], [], [], [], [], []]; var x0 := k.x * GK; var z0 := k.y * GK; var ring := maxi(absi(int(x0)), absi(int(z0))) < 370; _gras[k] = []
	if not ring: return
	var dicht: int = [120, 230, 360][G.qual]; var mh: Array = []
	for h in haeuser: if h.ort.x < x0 + GK + 1 and h.ort.x + h.nx * G.T > x0 - 1 and h.ort.z < z0 + GK + 1 and h.ort.z + h.nz * G.T > z0 - 1: mh.append(h)
	_job = {k = k, r = r, li = li, mh = mh, q = 0, n = dicht, x0 = x0, z0 = z0, a = 0, h = absi(k.x * 31 + k.y * 17)}
func _gras_weiter(us: int) -> void: # so lange rechnen, wie das Zeitbudget reicht
	var bis := Time.get_ticks_usec() + us; var r: RandomNumberGenerator = _job.r; var li: Array = _job.li; var mh: Array = _job.mh; var x0: float = _job.x0; var z0: float = _job.z0; var hs: int = _job.h; var sorte := [hs % 2, 2 if hs % 3 else 6, 3 + hs % 3]
	while _job.q < _job.n:
		if Time.get_ticks_usec() > bis: return
		_job.q += 1; var x := x0 + r.randf() * GK; var z := z0 + r.randf() * GK; var c := karte.get_pixel(clampi(int(x + 512), 0, 1023), clampi(int(z + 512), 0, 1023)); var u := r.randf(); var fl := nk.get_noise_2d(x * 9, z * 9); var art := 0; var gr := r.randf_range(.6, 1.15) * (1.0 + fl * .5); var drin := false; var am := false; var stein := false
		for h: Haus in mh:
			if x > h.ort.x - .2 and x < h.ort.x + h.nx * G.T + .2 and z > h.ort.z - .2 and z < h.ort.z + h.nz * G.T + .2: drin = true
			elif x > h.ort.x - 1.1 and x < h.ort.x + h.nx * G.T + 1.1 and z > h.ort.z - 1.1 and z < h.ort.z + h.nz * G.T + 1.1: am = true
		if drin: continue
		if c.r > .45:
			if u > (.085 if c.r > .9 else .20): continue
			gr *= .60; stein = u < .02
		elif c.g > .55 and not am:
			if u > .16: continue
			gr *= .6; stein = u < .06
		elif fl < -.18 and u > .35: continue
		var v := r.randf()
		art = sorte[0] if v < .74 else (sorte[1] if v < .89 else sorte[2])
		if fl > .12 and art < 2 and u < .5: art = sorte[1]
		if stein or c.r > .06 and c.r <= .45 and u < .22: art = 7; gr = r.randf_range(.7, 1.3)
		var y := hoch(x, z); var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randfn(0, .08)) * Basis.from_scale(Vector3(gr, gr * r.randf_range(.75, 1.2), gr)), Vector3(x, y, z)); li[art].append(t)
	var ende: float = GK * (gras_weite() + .5)
	while _job.a < li.size(): # je Bild ein Netz übergeben
		var a: int = _job.a; _job.a += 1
		if li[a].size(): _gras[_job.k].append(_mm(_gras_n[a], li[a], Vector3(x0 + GK * .5, 0, z0 + GK * .5), 0, ende, false, true)); if us < 5000: return
	_job = {}
