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
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/laub.gdshader"); m.set_shader_parameter("c", load("res://tex/fern.png" if fern else "res://tex/laub.png")); m.set_shader_parameter("wind", wind); m.set_shader_parameter("hell", hell); m.set_shader_parameter("durch", durch); m.set_shader_parameter("ton", ton); m.set_shader_parameter("schein", .22 if Licht.modern() else .46); LM[k] = m; return m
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
# Stamm und Äste im selben Netz und Bild wie das Laub. rinde: "borke", "birke", "kiefer" (unten Borke, oben orange); Stamm in Ringen von gut einem Meter, damit die Rinde nicht verzerrt
static func _rohr(kt: Karten, a: Vector3, b: Vector3, r1: float, r2: float, n: int, z: Rect2, f1: Color, f2: Color, ao := .8) -> void:
	var d := (b - a).normalized(); var x := d.cross(Vector3.FORWARD if absf(d.y) > .7 else Vector3.UP).normalized(); var y := d.cross(x); var o := kt.v.size()
	for i in n + 1:
		var w := TAU * i / n; var q := x * cos(w) + y * sin(w)
		for e in 2: kt.v.append((a if e == 0 else b) + q * (r1 if e == 0 else r2)); kt.n.append(q); kt.u.append(Vector2(z.position.x + z.size.x * float(i) / n, z.end.y - z.size.y * e)); kt.w.append(Vector2(0, ao)); kt.c.append(f1 if e == 0 else f2); kt.x.append_array(PackedFloat32Array([0, 0, 0, 0]))
	for i in n: var k := o + i * 2; kt.i.append_array(PackedInt32Array([k, k + 1, k + 2, k + 2, k + 1, k + 3]))
static func _kurve(p: Array, t: float) -> Array: # Ort und Halbmesser auf der weichen Linie durch die Stammpunkte
	var n := p.size() - 1; var z := clampf(t, 0, n - .0001); var i := int(z); var f := z - i; var a: Array = p[maxi(i - 1, 0)]; var b: Array = p[i]; var c: Array = p[i + 1]; var d: Array = p[mini(i + 2, n)]
	return [(b[0] as Vector3).cubic_interpolate(c[0], a[0], d[0], f), lerpf(b[1], c[1], f)]
static func stamm(kt: Karten, rinde: String, punkte: Array, aeste: Array = [], seiten := 7) -> void:
	while kt.x.size() < kt.v.size() * 4: kt.x.append(0.0)
	var borke := Rect2(.002, .752, .246, .246); var bi := uv("r_birke"); var ki := uv("r_kiefer"); var h: float = (punkte[-1][0] as Vector3).y; var fb := Color(.62, .66, .66); var fh := Color(.98, .97, .95); var fk := Color(.66, .70, .70)
	for k in punkte.size() - 1:
		var A: Vector3 = punkte[k][0]; var B: Vector3 = punkte[k + 1][0]; var n := maxi(1, ceili(A.distance_to(B) / 1.25))
		for q in n:
			var u := _kurve(punkte, k + float(q) / n); var w := _kurve(punkte, k + float(q + 1) / n); var a: Vector3 = u[0]; var b: Vector3 = w[0]; var r1: float = u[1]; var r2: float = w[1]; var oben := a.y > h * .55
			if rinde == "birke": var f0 := Color(.62, .58, .54) if a.y < .2 else fh; _rohr(kt, a, b, r1, r2, seiten, bi, f0, fh)
			elif rinde == "kiefer" and oben: _rohr(kt, a, b, r1, r2, seiten - 1, ki, Color(.66, .58, .52) if a.y < h * .46 else fk, fk)
			else: var g1 := fb.lerp(Color(1.0, .66, .46), smoothstep(h * .10, h * .40, a.y)) if rinde == "kiefer" else fb; var g2 := fb.lerp(Color(1.0, .66, .46), smoothstep(h * .10, h * .40, b.y)) if rinde == "kiefer" else fb; _rohr(kt, a, b, r1, r2, seiten, borke, g1, g2, .72)
	for a: Array in aeste: _rohr(kt, a[0], a[1], a[2], a[3], 4, ki if rinde == "kiefer" and (a[0] as Vector3).y > h * .55 else borke, fk if rinde == "kiefer" else (Color(.50, .45, .40) if rinde == "birke" else fb), fb * .9, .62)
static func fichte(h: float, seed_: int, tief: float, breit: float, jung := false) -> ArrayMesh: # Quirle aus hängenden Ästen, dicht und kegelförmig
	var r := RandomNumberGenerator.new(); r.seed = seed_; var am := ArrayMesh.new(); var p := [[Vector3(0, -.3, 0), h * .0135 + .05], [Vector3(0, .5, 0), h * .0115 + .03]]
	for k in range(1, 4): p.append([Vector3(r.randfn(0, .04), h * k / 3.0 * .97, r.randfn(0, .04)), lerpf(h * .0115 + .03, .012, k / 3.0)])
	var kt := Karten.new(); kt.tn = Color(.70, .86, .72) if not jung else Color(.84, .98, .76); var y := h * tief; var q := 0
	while y < h * .97:
		var f := (y / h - tief) / (1 - tief); var l := breit * h * pow(1.0 - f, .86) * (.72 + .28 * smoothstep(0, .12, f)) * r.randf_range(.84, 1.10) + h * .018; var na := (6 if f < .45 else 5) if f < .8 else 4
		for k in na:
			var w := TAU * k / na + q * .62 + r.randfn(0, .13); var dir := Vector3(cos(w), 0, sin(w)); var ln := l * r.randf_range(.80, 1.12); var neig := lerpf(-.42, .55, pow(f, 1.4)) + r.randfn(0, .07); var h0 := (dir + Vector3.UP * neig).normalized() * ln; var rt := Vector3.UP.cross(dir).normalized() * ln * .80; rt = rt.rotated(dir, r.randfn(0, .22) + (.42 if k % 2 else -.30))
			kt.karte(Vector3(0, y + r.randf_range(-.12, .12) * h * .02, 0) + dir * .02, rt, h0, uv("fichte%d" % (r.randi() % 3)), Vector3(0, y - l * .8, 0), .01, .03 * ln, .30 + .25 * f, .92, .10 * ln, r.randf_range(.78, 1.12))
		y += lerpf(.050, .026, f) * h * r.randf_range(.86, 1.12) * (1.25 if jung else 1.0); q += 1
	for w: float in [0.0, PI / 2]: kt.karte(Vector3(0, h * .86, 0), Vector3(cos(w), 0, sin(w)) * h * .075, Vector3(0, h * .15, 0), uv("fichte0"), Vector3(0, h * .8, 0), .02, .05, .8, 1)
	stamm(kt, "borke", p, [], 6); kt.in_netz(am, mat(false, 1.0, 1.0, .20)); return am
static func kiefer(h: float, seed_: int, kahl := .50) -> ArrayMesh: # hoher kahler Stamm, lockere unregelmäßige Krone, dürre Aststümpfe
	var r := RandomNumberGenerator.new(); r.seed = seed_; var am := ArrayMesh.new(); var p := [[Vector3(0, -.3, 0), h * .0165 + .07], [Vector3(0, .6, 0), h * .0130 + .04]]; var x := Vector3.ZERO; var bie := r.randf_range(-.016, .016) * h
	for k in range(1, 6): x = Vector3(sin(k * .55) * bie + r.randfn(0, .035), h * k / 5.0 * .96, r.randfn(0, .035) + cos(k * .5) * bie * .5); p.append([x, lerpf(h * .0130 + .04, .03, k / 5.0)])
	var an := func(f: float) -> Vector3: return _kurve(p, 1.0 + f / .965 * 5.0)[0]
	var kt := Karten.new(); kt.tn = Color(.62, .78, .64); var ae := []; var kern := Vector3(x.x, h * lerpf(kahl, 1, .35), x.z); var na := 17
	for a in na:
		var f := lerpf(kahl, .96, pow((a + r.randf()) / na, .90)); var st: Vector3 = an.call(f); var o := (f - kahl) / (1 - kahl); var w := a * 2.39996 + r.randfn(0, .55); var lang := h * lerpf(.135, .055, o * o) * r.randf_range(.50, 1.35); var ri := Vector3(cos(w), lerpf(-.05, .95, o) + r.randfn(0, .22), sin(w)).normalized(); var en := st + ri * lang; ae.append([st, en, h * lerpf(.0052, .003, o), .010])
		for z in (5 if o < .7 else 4): # benadelte Zweige am Ast: abwechselnd flach und hochkant, damit keine Teller entstehen
			var fz: float = [1.0, .80, .66, .92, .48][z]; var wz: float = [0.0, .85, -.90, .35, 1.15][z] + r.randfn(0, .35); var d := ri.rotated(Vector3.UP, wz); d.y += r.randf_range(-.18, .62); d = d.normalized(); var ln := h * r.randf_range(.070, .112) * lerpf(1.05, .8, o); var rt := d.cross(Vector3.UP).normalized() * ln * .86; rt = rt.rotated(d, (PI * .5 if (z + a) % 2 else 0.0) + r.randfn(0, .45))
			kt.karte(st.lerp(en, fz) - d * ln * .22, rt, d * ln * 1.15, uv("kiefer%d" % (r.randi() % 3)), kern - Vector3(0, h * .06, 0), .01, .05, .50 + .25 * o, 1.0, -.10 * ln, r.randf_range(.74, 1.14))
	for w: float in [0.4, 0.4 + PI / 2]: kt.karte(p[-1][0] - Vector3(0, h * .035, 0), Vector3(cos(w), 0, sin(w)) * h * .12, Vector3(0, h * .12, 0), uv("kiefer1"), kern, .02, .06, .8, 1)
	for a in 5: var st: Vector3 = an.call(lerpf(kahl * .50, kahl * .95, (a + r.randf()) / 4.0)); var w := r.randf() * TAU; var d := Vector3(cos(w), r.randf_range(-.2, .25), sin(w)).normalized(); var ln := h * r.randf_range(.04, .085); kt.karte(st, d.cross(Vector3.UP).normalized() * ln * .5, d * ln, uv("duerr"), st - d, 0, .01, .6, .8, .0, .9)
	stamm(kt, "kiefer", p, ae, 7); kt.in_netz(am, mat(false, 1.0, 1.0, .22)); return am
static func birke(h: float, seed_: int) -> ArrayMesh: # schlank, feine Äste, hängendes Laub, Licht scheint durch
	var r := RandomNumberGenerator.new(); r.seed = seed_; var am := ArrayMesh.new(); var p := [[Vector3(0, -.3, 0), h * .0105 + .055], [Vector3(0, .5, 0), h * .0085 + .035]]; var x := Vector3.ZERO; var bie := r.randf_range(-.03, .03) * h
	for k in range(1, 6): x = Vector3(sin(k * .5) * bie + r.randfn(0, .04), h * k / 5.0 * .97, r.randfn(0, .04) - sin(k * .4) * bie * .6); p.append([x, lerpf(h * .0085 + .035, .014, k / 5.0)])
	var an := func(f: float) -> Vector3: return _kurve(p, 1.0 + f / .965 * 5.0)[0]
	var kt := Karten.new(); kt.tn = Color(.76, .90, .64); var ae := []; var kern := Vector3(x.x * .5, h * .60, x.z * .5); var na := 17
	for a in na:
		var o := (a + .6 * r.randf()) / na; var f := lerpf(.24, .95, o); var st: Vector3 = an.call(f); var w := a * 2.39996 + r.randfn(0, .3); var lang := h * (.055 + .15 * sin(PI * pow(1.0 - o, .75) * .86)) * r.randf_range(.75, 1.2); var ri := Vector3(cos(w), lerpf(.75, 1.5, o), sin(w)).normalized(); var en := st + ri * lang; ae.append([st, en, h * lerpf(.0042, .002, o), .008])
		for z in 6:
			var pos := st.lerp(en, [1.0, .74, .50, .92, .64, .84][z]) + Vector3(r.randfn(0, 1), r.randf_range(-.4, .5), r.randfn(0, 1)) * h * .016; var g := h * r.randf_range(.075, .110) * lerpf(1.08, .76, o); var aus := clampf(Vector2(pos.x - kern.x, pos.z - kern.z).length() / (h * .15), 0, 1); var ao := lerpf(.50, 1.0, maxf(aus, clampf((pos.y - kern.y) / (h * .3), 0, 1)))
			if z < 3: var wz := w + r.randfn(0, .7) + z * 1.3; kt.karte(pos - Vector3(0, g * 1.05, 0), Vector3(cos(wz), 0, sin(wz)) * g * .95, Vector3(cos(wz + 1.5) * .15 * g, g * 1.35, sin(wz + 1.5) * .15 * g), uv("haeng"), kern, .06, .015, ao, ao, .0, r.randf_range(.80, 1.14))
			else: kt.bild(pos, g * 1.1, g * 1.1, r.randf() * TAU, uv("laub%d" % (2 + r.randi() % 2)), kern, ao, r.randf_range(.95, 1.3))
	for c in 4: var pos: Vector3 = (p[-1][0] as Vector3) + Vector3(r.randfn(0, .02), r.randf_range(-.05, .0), r.randfn(0, .02)) * h; kt.bild(pos, h * .09, h * .11, r.randf() * TAU, uv("laub2"), kern, 1.0, r.randf_range(.9, 1.1))
	stamm(kt, "birke", p, ae, 7); var lm := mat(false, 1.0, 1.0, .35, Color(1, 1, .999)); lm.set_shader_parameter("bild", 1.0); kt.in_netz(am, lm); return am
static func laubbaum(h: float, seed_: int) -> ArrayMesh: # Ahorn oder Linde: gerader Stamm, durchgehende eiförmige Krone mit unruhigem Rand
	var r := RandomNumberGenerator.new(); r.seed = seed_; var am := ArrayMesh.new(); var p := [[Vector3(0, -.3, 0), h * .017 + .07], [Vector3(0, .5, 0), h * .0135 + .04]]
	for k in range(1, 6): p.append([Vector3(r.randfn(0, .05), h * k / 5.0 * .92, r.randfn(0, .05)), lerpf(h * .0135 + .04, .02, k / 5.0)])
	var kt := Karten.new(); kt.tn = Color(.76, .90, .70); var ae := []; var kern := Vector3(0, h * .60, 0); var ry := h * .385; var rx := h * .27; var N := 58; var beul := r.randf() * TAU
	for k in N: # gleichmäßig über das Ei verteilte Laubballen, einige innen, damit nichts durchscheint
		var yy := 1.0 - 2.0 * (k + .5) / N; var ph := k * 2.39996; var ra := sqrt(1 - yy * yy); var inn := k % 4 == 3; var u := (r.randf_range(.38, .62) if inn else r.randf_range(.80, 1.0)) * (1.0 + .10 * sin(ph * 2.0 + beul) + .07 * sin(yy * 7.0 + beul)); var pos := kern + Vector3(cos(ph) * ra * rx * lerpf(1.08, .80, clampf(yy * .5 + .5, 0, 1)), yy * ry, sin(ph) * ra * rx * lerpf(1.08, .80, clampf(yy * .5 + .5, 0, 1))) * u
		if k % 5 == 0 and yy < .75: var st: Vector3 = _kurve(p, 1.0 + clampf((pos.y - h * .16) / (h * .92), .24, .8) * 5.0)[0]; ae.append([st, st.lerp(pos, .9), h * .0045, .012])
		var gr := h * r.randf_range(.145, .20); var ao := lerpf(.42, 1.0, clampf(u * .7 + yy * .35, 0, 1)); kt.bild(pos, gr, gr, r.randf() * TAU, uv("laub%d" % (r.randi() % 2)), kern, ao, r.randf_range(.84, 1.16))
	stamm(kt, "borke", p, ae); var lm := mat(false, 1.0, 1.0, .35, Color(1, 1, .999)); lm.set_shader_parameter("bild", 1.0); kt.in_netz(am, lm); return am
# Baumarten der Karte: [Netz, Fernbild, Breite des Fernbilds, Höhe]; die Fernbilder entstehen aus genau diesen Netzen (--test=fernbild, tools/fernbild.py)
static var _arten: Array = []
static func arten() -> Array:
	if _arten.is_empty():
		for q: Array in [["fi", 16.5, .10, .175], ["fi", 21.0, .15, .145], ["fi", 9.5, .04, .22], ["ki", 21.0, .60], ["ki", 16.5, .52], ["bi", 14.5], ["bi", 11.0], ["la", 11.0], ["la", 8.5], ["ju", 3.4]]:
			var h: float = q[1]; var i := _arten.size(); var n: ArrayMesh
			match q[0]:
				"fi": n = fichte(h, i + 3, q[2], q[3])
				"ki": n = kiefer(h, i + 5, q[2])
				"bi": n = birke(h, i + 11)
				"la": n = laubbaum(h, i + 5)
				"ju": n = fichte(h, 41, .03, .27, true)
			if Modelle.fremd("baum_%d" % i): n = Modelle.netz("baum_%d" % i) as ArrayMesh
			_arten.append([n, "b%d" % i, h * float([.42, .36, .52, .44, .46, .46, .50, .86, .90, .66][i]), maxf(h * 1.0417, n.get_aabb().end.y * 1.02)])
	return _arten
static func fernnetz() -> ArrayMesh: # ein gekreuztes Baumbild für alle Arten, Größe und Bild kommen je Baum
	var am := ArrayMesh.new(); var k := Karten.new()
	for w: float in [0.3, 0.3 + PI / 2]: k.karte(Vector3(0, -.006, 0), Vector3(cos(w), 0, sin(w)), Vector3(0, 1, 0), Rect2(0, 0, 1, 1), Vector3(0, .45, 0), 0, .003, .6, 1.0, 0.0, 1.0, .5)
	var m := mat(true, .4, .70, .3); m.set_shader_parameter("art", 1.0); k.in_netz(am, m); return am
static func krautnetz() -> ArrayMesh: # Farn und Kraut: drei Karten, Bild je Pflanze über INSTANCE_CUSTOM
	var am := ArrayMesh.new(); var k := Karten.new(); for j in 3: var w := PI * j / 3.0; var d := Vector3(cos(w), 0, sin(w)); k.karte(Vector3(0, -.05, 0), d * 1.25, Vector3(-d.z * .12, .78, d.x * .12), Rect2(0, 0, 1, 1), Vector3(0, -.6, 0), 0, .05, .55, 1.0)
	var m := mat(true, 1.0, .99, .4); m.set_shader_parameter("art", 1.0); m.set_shader_parameter("von", 0.0); k.in_netz(am, m); return am
static func busch(i: int, b: float, h: float) -> ArrayMesh:
	var am := ArrayMesh.new(); var k := Karten.new(); k.tn = Color(.62, .74, .60); var r := RandomNumberGenerator.new(); r.seed = i
	for j in 5: var w := PI * j / 5.0 + .2; var d := Vector3(cos(w), 0, sin(w)); k.karte(Vector3(-d.z, 0, d.x) * r.randfn(0, .12) + Vector3(0, -.12, 0), d * b * r.randf_range(.85, 1.1), Vector3(r.randfn(0, .12), h * r.randf_range(.8, 1.1), r.randfn(0, .12)), uv("busch%d" % ((i + j) % 4)), Vector3(0, h * .2, 0), 0, .08, .35, 1.0, .001, r.randf_range(.9, 1.1), .5)
	k.in_netz(am, mat(false, 1.0, .98, .3)); return am
static func grasnetz() -> ArrayMesh: # drei schmale, leicht geneigte Karten, 0,72 m breit, 0,36 m hoch, vor dem Skalieren
	var am := ArrayMesh.new(); var k := Karten.new()
	for j in 3: var w := PI * j / 3 + .4; var d := Vector3(cos(w), 0, sin(w)); var q := Vector3(-d.z, 0, d.x); k.karte(q * (.10 if j != 1 else -.09) + Vector3(0, -.03, 0), d * .72, Vector3(0, .36, 0) + q * (.07 if j != 1 else -.08), Rect2(j % 2, 0, 1 - 2 * (j % 2), 1), Vector3(0, -2.5, 0), 0, 0, 1, 1)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/gras.gdshader"); m.set_shader_parameter("c", load("res://tex/gras.png")); k.in_netz(am, m); return am
