class_name Natur
# Baut Bäume, Büsche und Gras aus gescannten Karten. Nah: Stamm + Äste, fern: gekreuzte Baumbilder
static var UVS: Dictionary
static var LM := {}
static func uv(n: String) -> Rect2:
	if UVS.is_empty(): UVS = (load("res://tex/laub.json") as JSON).data
	var a: Array = UVS[n]; return Rect2(a[0], a[1], a[2], a[3])
static func mat(fern: bool, wind: float, hell: float, durch := .35, ton := Color.WHITE) -> ShaderMaterial:
	var k := "%s%s%s%s" % [fern, wind, hell, ton]
	if LM.has(k): return LM[k]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/laub.gdshader"); m.set_shader_parameter("c", load("res://tex/fern.png" if fern else "res://tex/laub.png")); m.set_shader_parameter("wind", wind); m.set_shader_parameter("hell", hell); m.set_shader_parameter("durch", durch); m.set_shader_parameter("ton", ton); m.set_shader_parameter("schein", .30 if Licht.modern() else .75); LM[k] = m; return m
class Karten:
	var tn := Color.WHITE
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var i := PackedInt32Array(); var c := PackedColorArray(); var x := PackedFloat32Array()
	func bild(p: Vector3, b: float, h: float, dr: float, a: Rect2, kern: Vector3, ao: float, ton: float) -> void: # Büschel, wird im Shader zur Kamera gedreht
		var o := v.size(); var nn := (p - kern); nn.y += .35 * nn.length() + .01; nn = nn.normalized()
		for q: Vector2 in [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(-.5, .5), Vector2(.5, .5)]:
			var e := Vector2(q.x * b, q.y * h).rotated(dr); v.append(p); n.append((nn + Vector3(q.x, q.y, 0) * .3).normalized()); u.append(Vector2(a.position.x + a.size.x * (q.x + .5), a.end.y - a.size.y * (q.y + .5))); w.append(Vector2(.05, ao * (.85 + .15 * (q.y + .5)))); c.append(Color(ton * tn.r, ton * tn.g, ton * tn.b).clamp()); x.append_array(PackedFloat32Array([e.x, e.y, 0, 0]))
		i.append_array(PackedInt32Array([o, o + 1, o + 2, o + 1, o + 3, o + 2]))
	# Karte: Fußpunkt, Richtung rechts/hoch, Kugelnormale um "kern", Wind unten/oben, Verdeckung unten/oben
	func karte(p: Vector3, r: Vector3, h: Vector3, a: Rect2, kern: Vector3, w0: float, w1: float, ao0: float, ao1: float, knick := 0.0, ton := 1.0, nh := .35) -> void:
		var seg := 2 if knick != 0.0 else 1; var b := v.size(); var q := r.cross(h).normalized()
		for j in seg + 1:
			var f := float(j) / seg
			for s in 2:
				var x := p + r * (s - .5) + h * f + q * knick * f * f; v.append(x); var nn := (x - kern); nn.y += nh * nn.length() + .01; n.append(nn.normalized()); u.append(Vector2(a.position.x + a.size.x * s, a.end.y - a.size.y * f)); w.append(Vector2(lerpf(w0, w1, f), lerpf(ao0, ao1, f))); c.append(Color(ton * tn.r, ton * tn.g, ton * tn.b).clamp())
		for j in seg: var k := b + j * 2; i.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
	func in_netz(am: ArrayMesh, m: Material) -> void:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = i; var fl := 0
		if x.size(): while x.size() < v.size() * 4: x.append(0.0)
		if x.size(): a[Mesh.ARRAY_CUSTOM0] = x; fl = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl); am.surface_set_material(am.get_surface_count() - 1, m)
static func stamm(kt: Karten, birke: bool, punkte: Array, aeste: Array = []) -> void: # Stamm im selben Netz und Bild wie das Laub
	var b := Bauer.new(); var li := []; var n9 := []
	for k in punkte.size() - 1: li.append([punkte[k][0], punkte[k + 1][0], punkte[k][1], punkte[k + 1][1], 7 if k == 0 else 6])
	for a: Array in aeste: li.append([a[0], a[1], a[2], a[3], 4])
	for q: Array in li: b.rohr("x", q[0], q[1], q[2], q[3], q[4]); n9.append(q[4])
	var d: Dictionary = b.s["x"]; var o := kt.v.size(); kt.v.append_array(d.v); kt.n.append_array(d.n); var z := Rect2(.252, .752, .121, .246) if birke else Rect2(.002, .752, .246, .246); var f := Color(.95, .95, .93) if birke else Color(.60, .58, .54)
	for s: int in n9: for i in s + 1: for e in 2: kt.u.append(Vector2(z.position.x + z.size.x * float(i) / s, z.end.y - z.size.y * e)); kt.w.append(Vector2(0, .75)); kt.c.append(f); kt.x.append_array(PackedFloat32Array([0, 0, 0, 0]))
	for i: int in d.i: kt.i.append(i + o)
static func nadelbaum(art: String, h: float, seed_: int, tief: float, breit: float) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_; var am := ArrayMesh.new(); var fi := art == "fichte"; var p := [[Vector3(0, -.3, 0), h * .017 + .06]]
	for k in range(1, 5): p.append([Vector3(r.randfn(0, .05), h * k / 4.0 * .97, r.randfn(0, .05)), lerpf(h * .014 + .03, .015, k / 4.0)])
	var kt := Karten.new(); kt.tn = Color(.86, .92, .80) if fi else Color(.90, .94, .78); var y := h * tief; var q := 0
	while y < h * .965:
		var f := (y / h - tief) / (1 - tief); var l := breit * h * (1.0 - pow(f, 1.25)) * (.5 + .5 * smoothstep(0, .16, f)) + .35; var na := 5 if f < .75 else 4
		for k in na:
			var w := TAU * k / na + q * .7 + r.randfn(0, .2); var dir := Vector3(cos(w), 0, sin(w)); var ln := l * r.randf_range(.72, 1.12); var neig := lerpf(-.30, .45, f) + r.randfn(0, .08) + (.0 if fi else .16); var h0 := (dir + Vector3.UP * neig).normalized() * ln; var rt := Vector3.UP.cross(dir).normalized() * ln * (.78 if fi else .74); rt = rt.rotated(dir, r.randfn(0, .3) + (.55 if k % 2 else -.35))
			kt.karte(Vector3(0, y + r.randf_range(-.2, .2), 0) + dir * .02, rt, h0, uv("%s%d" % [art, r.randi() % 3]), Vector3(0, y - l * .5, 0), .01, .10 * ln * .3, .32 + .3 * f, .85 + .15 * f, -.12 * ln, r.randf_range(.82, 1.15))
		y += lerpf(.62, .34, f) * (h / 14.0 + .25) * (.95 if fi else 1.12); q += 1
	kt.karte(Vector3(0, h * .84, 0), Vector3(h * .085, 0, 0), Vector3(0, h * .16, 0), uv(art + "0"), Vector3(0, h * .8, 0), .02, .06, .8, 1); kt.karte(Vector3(0, h * .84, 0), Vector3(0, 0, h * .085), Vector3(0, h * .16, 0), uv(art + "1"), Vector3(0, h * .8, 0), .02, .06, .8, 1)
	stamm(kt, false, p); kt.in_netz(am, mat(false, 1.0, 1.0, .22)); return am
static func laubbaum(birke: bool, h: float, seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_; var am := ArrayMesh.new(); var g := h * (.30 if birke else .26); var p := [[Vector3(0, -.3, 0), h * (.014 if birke else .024) + .05]]; var x := Vector3.ZERO
	for k in range(1, 6): x += Vector3(r.randfn(0, .12), h * .17, r.randfn(0, .12)); p.append([x, lerpf(h * (.012 if birke else .02) + .03, .02, k / 5.0)])
	var ae := []; var kt := Karten.new(); kt.tn = Color(.74, .90, .56) if birke else Color(.78, .92, .66); var kern := Vector3(x.x * .5, h * .60, x.z * .5); var rad := h * (.21 if birke else .31); var N := 62 if birke else 58
	if birke:
		for k in N:
			var t := (k + .5) / N; var yy := 1.0 - 2.0 * t; var ph := k * 2.39996; var ra := sqrt(1 - yy * yy); var s := pow(r.randf(), .4); var pos := kern + Vector3(cos(ph) * ra * rad, yy * h * .40, sin(ph) * ra * rad) * lerpf(.4, 1.0, s)
			var fy := clampf((pos.y - h * .2) / (h * .8), 0, 1); pos.x = kern.x + (pos.x - kern.x) * lerpf(1.1, .45, fy); pos.z = kern.z + (pos.z - kern.z) * lerpf(1.1, .45, fy)
			if k % 4 == 0: var q := clampf((pos.y - h * .12) / h, .2, .8); ae.append([p[clampi(int(q * 5.5), 1, 5)][0], pos, .035, .012])
			var gr := rad * r.randf_range(.55, .85); kt.bild(pos, gr, gr * 1.25, r.randf_range(-.5, .5), uv("laub%d" % (r.randi() % 2 + 2)), kern, lerpf(.38, 1.0, s) * lerpf(.6, 1.0, clampf((pos.y - kern.y) / rad * .5 + .5, 0, 1)), r.randf_range(.8, 1.15))
	else: # Krone aus Ästen mit einzelnen Laubballen: unregelmäßiger Umriss, Lücken zum Himmel
		var na := 10
		for a in na:
			var f := (a + r.randf()) / na; var st: Vector3 = (p[1][0] as Vector3).lerp(p[5][0], clampf(f * 1.05, 0, 1)); st.y = h * lerpf(.24, .80, f); var w := a * 2.39996 + r.randfn(0, .35); var lang := h * lerpf(.33, .15, f) * r.randf_range(.72, 1.22); var ri := Vector3(cos(w), lerpf(.38, 1.15, f) + r.randfn(0, .12), sin(w)).normalized(); var en := st + ri * lang; ae.append([st, en, h * lerpf(.011, .005, f), .014])
			for z in 3: # Zweige am Ast
				var fz := .55 + .22 * z; var o := st.lerp(en, fz); var zi := o + Vector3(r.randfn(0, 1), r.randf_range(-.1, .9), r.randfn(0, 1)).normalized() * h * r.randf_range(.05, .10); ae.append([o, zi, .03, .01])
				for c in 3:
					var pos := zi + Vector3(r.randfn(0, 1), r.randfn(.1, .7), r.randfn(0, 1)) * h * .034; var gr := h * r.randf_range(.105, .165) * lerpf(1.08, .85, f); var aus := clampf(Vector2(pos.x - kern.x, pos.z - kern.z).length() / rad, 0, 1); kt.bild(pos, gr, gr, r.randf() * TAU, uv("laub%d" % (r.randi() % 2)), o.lerp(kern, .35), lerpf(.40, 1.0, maxf(aus, clampf((pos.y - kern.y) / (h * .3), 0, 1))), r.randf_range(.78, 1.14))
		for c in 7: var pos: Vector3 = (p[5][0] as Vector3) + Vector3(r.randfn(0, .05), r.randf_range(-.06, .04), r.randfn(0, .05)) * h; var gr := h * r.randf_range(.10, .15); kt.bild(pos, gr, gr, r.randf() * TAU, uv("laub%d" % (r.randi() % 2)), kern, 1.0, r.randf_range(.9, 1.15))
	stamm(kt, birke, p, ae); var lm := mat(false, 1.0, 1.0, .35, Color(1, 1, .999)); lm.set_shader_parameter("bild", 1.0); kt.in_netz(am, lm); var _g := g; return am
static func fernnetz() -> ArrayMesh: # ein gekreuztes Baumbild für alle Arten, Größe und Bild kommen je Baum
	var am := ArrayMesh.new(); var k := Karten.new()
	for w: float in [0.3, 0.3 + PI / 2]: k.karte(Vector3(0, -.006, 0), Vector3(cos(w), 0, sin(w)), Vector3(0, 1, 0), Rect2(0, 0, 1, 1), Vector3(0, .45, 0), 0, .003, .6, 1.0, .0001, 1.0, .5)
	var m := mat(true, .4, .58, .2); m.set_shader_parameter("art", 1.0); k.in_netz(am, m); return am
static func busch(i: int, b: float, h: float) -> ArrayMesh:
	var am := ArrayMesh.new(); var k := Karten.new(); var r := RandomNumberGenerator.new(); r.seed = i
	for j in 5: var w := PI * j / 5.0 + .2; var d := Vector3(cos(w), 0, sin(w)); k.karte(Vector3(-d.z, 0, d.x) * r.randfn(0, .12) + Vector3(0, -.12, 0), d * b * r.randf_range(.85, 1.1), Vector3(r.randfn(0, .12), h * r.randf_range(.8, 1.1), r.randfn(0, .12)), uv("busch%d" % ((i + j) % 4)), Vector3(0, h * .2, 0), 0, .08, .35, 1.0, .001, r.randf_range(.9, 1.1), .5)
	k.in_netz(am, mat(false, 1.0, .98, .4)); return am
static func grasnetz() -> ArrayMesh: # zwei gekreuzte Karten, 1 m breit, 0,5 m hoch, vor dem Skalieren
	var am := ArrayMesh.new(); var k := Karten.new(); for j in 2: var w := PI * j / 2 + .4; k.karte(Vector3(0, -.02, 0), Vector3(cos(w), 0, sin(w)), Vector3(0, .5, 0), Rect2(0, 0, 1, 1), Vector3(0, -2.5, 0), 0, 0, 1, 1)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/gras.gdshader"); m.set_shader_parameter("c", load("res://tex/gras.png")); k.in_netz(am, m); return am
