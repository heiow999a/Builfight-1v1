class_name Bauten
extends Node3D
# Bauteile auf dem Raster G.T x G.H. Höhen in Schritten von 0,64 m (6 Schritte = 1 Etage), damit am Hang gebaut werden kann.
const S := .64
const ARTEN := ["holz", "ziegel", "metall"]
const LEBEN := {holz = 150.0, ziegel = 300.0, metall = 450.0}
var teile := {}          # Schlüssel -> {typ, i, j, y, r, art, form, hp, max, node}
var netze := {}
var welt: Welt
signal weg(p: Vector3)
static func schl(t: String, i: int, j: int, y: int, r: int) -> String: return "%s,%d,%d,%d,%d" % [t, i, j, y, r]
static func lage(t: String, i: int, j: int, y: int, r: int) -> Transform3D:
	var o := Vector3((i + .5) * G.T, y * S, (j + .5) * G.T)
	if t == "w": o = Vector3((i + .5) * G.T, y * S, j * G.T) if r == 0 else Vector3(i * G.T, y * S, (j + .5) * G.T); return Transform3D(Basis(Vector3.UP, 0.0 if r == 0 else PI / 2), o)
	return Transform3D(Basis(Vector3.UP, r * PI / 2), o)
func phase(i: int, j: int, p: Vector3) -> int: # Höhenraster der Umgebung übernehmen: Häuser 0, sonst Nachbarteile, sonst Gelände
	for h in welt.haeuser: if i * G.T > h.ort.x - G.T * 1.6 and i * G.T < h.ort.x + h.nx * G.T + G.T * .6 and j * G.T > h.ort.z - G.T * 1.6 and j * G.T < h.ort.z + h.nz * G.T + G.T * .6: return 0
	var best := 99.0; var f := -1
	for k: String in teile:
		var t: Dictionary = teile[k]
		if absi(t.i - i) <= 2 and absi(t.j - j) <= 2: var d: float = absf(t.i - i) + absf(t.j - j) + absf(t.y * S - p.y) * .1; if d < best: best = d; f = posmod(t.y, 6)
	return f if f >= 0 else posmod(roundi(welt.hoch((i + .5) * G.T, (j + .5) * G.T) / S), 6)
func ziel(t: String, p: Vector3, gier: float, neig: float) -> Array: # [i, j, y, r]
	var v := Vector3(-sin(gier), 0, -cos(gier)); var i := floori(p.x / G.T); var j := floori(p.z / G.T); var r := 0; var ax := absf(v.x) > absf(v.z); var vor := .35
	if t == "w":
		if ax: r = 1; i += 1 if v.x > 0 else 0
		else: j += 1 if v.z > 0 else 0
		if absf((i * G.T - p.x) if ax else (j * G.T - p.z)) < .45:
			if ax: i += 1 if v.x > 0 else -1
			else: j += 1 if v.z > 0 else -1
		vor = 1.0
	else:
		var q := p + v * (2.9 if t == "r" else 2.5); 
		if neig > .75 and t != "r": q = p
		i = floori(q.x / G.T); j = floori(q.z / G.T); vor = 1.9 if t == "r" else .9
		if t == "r": r = (3 if v.x > 0 else 1) if ax else (0 if v.z < 0 else 2)
	var ph := phase(i, j, p); var y := floori((p.y + vor) / S); y -= posmod(y - ph, 6)
	if t in ["b", "d"] and neig > .45: y += 6
	if t == "w" and neig > .8: y += 6
	if t in ["b", "w"] and neig < -1.1 and t == "b" and p.y - y * S > 1.0: pass
	return [i, j, y, r]
func geht(t: String, z: Array) -> String: # "" = erlaubt, sonst Grund
	if teile.has(schl(t, z[0], z[1], z[2], z[3] if t == "w" or t == "r" else 0)): return "Schon belegt"
	if t != "w":
		for q in 4: if teile.has(schl(t, z[0], z[1], z[2], q)): return "Schon belegt"
		if t == "r" and teile.has(schl("d", z[0], z[1], z[2], 0)) or t == "d" and _rampe(z[0], z[1], z[2]): return "Schon belegt"
	var y0: float = z[2] * S
	for h in welt.haeuser: # Überlappungsprüfung gegen Häuser
		var a := h.ort.x; var b := a + h.nx * G.T; var c := h.ort.z; var d := c + h.nz * G.T; var top := h.et * G.H - .1; var x: float = (z[0] + (.5 if t != "w" or z[3] == 0 else 0.0)) * G.T; var w: float = (z[1] + (.5 if t != "w" or z[3] == 1 else 0.0)) * G.T
		if x > a - .1 and x < b + .1 and w > c - .1 and w < d + .1 and y0 < top + (2.4 if not (h.typ in ["kontor", "flach"]) else 0.0): return "Gebäude im Weg"
	var bo := welt.hoch((z[0] + .5) * G.T, (z[1] + .5) * G.T)
	if y0 < bo - 2.6: return "Im Boden"
	if y0 > bo + 1.0 and not _halt(t, z): return "Kein Halt"
	return ""
func _rampe(i: int, j: int, y: int) -> bool:
	for q in 4: if teile.has(schl("r", i, j, y, q)): return true
	return false
func _ecken(t: String, i: int, j: int, y: int, r: int) -> Array[Vector3i]: # Auflagepunkte auf dem Raster
	var a: Array[Vector3i] = []
	if t == "w":
		var e := Vector3i(i + (1 if r == 0 else 0), y, j + (0 if r == 0 else 1)); a = [Vector3i(i, y, j), e, Vector3i(i, y + 6, j), Vector3i(e.x, y + 6, e.z)]
	else:
		for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var hoch_ := 0
			if t == "r": hoch_ = 6 if (r == 0 and q.y == 0) or (r == 2 and q.y == 1) or (r == 3 and q.x == 1) or (r == 1 and q.x == 0) else 0
			a.append(Vector3i(i + q.x, y + hoch_, j + q.y))
	return a
func _halt(t: String, z: Array) -> bool:
	var e := _ecken(t, z[0], z[1], z[2], z[3]); var h := haus_halt(e)
	if h: return true
	for k: String in teile:
		var u: Dictionary = teile[k]
		if absi(u.i - z[0]) > 1 or absi(u.j - z[1]) > 1 or absi(u.y - z[2]) > 6: continue
		var n := 0
		for p in _ecken(u.typ, u.i, u.j, u.y, u.r): if p in e: n += 1
		if n >= 2: return true
	return false
func haus_halt(e: Array[Vector3i]) -> bool:
	var n := 0
	for p in e:
		var w := Vector3(p.x * G.T, p.y * S, p.z * G.T)
		for h in welt.haeuser: if w.x > h.ort.x - .1 and w.x < h.ort.x + h.nx * G.T + .1 and w.z > h.ort.z - .1 and w.z < h.ort.z + h.nz * G.T + .1 and w.y < h.et * G.H + .1 and w.y > -.1: n += 1; break
	return n >= 2
func setzen(t: String, z: Array, art: String, form := 0, von := 1) -> bool:
	var r: int = z[3] if t in ["w", "r"] else 0; var k := schl(t, z[0], z[1], z[2], r)
	if teile.has(k): return false
	var b := StaticBody3D.new(); b.transform = lage(t, z[0], z[1], z[2], r); b.collision_layer = 1 | 4; b.set_meta("teil", k); add_child(b); teile[k] = {typ = t, i = int(z[0]), j = int(z[1]), y = int(z[2]), r = r, art = art, form = form, hp = LEBEN[art], max = LEBEN[art], node = b, von = von, auf = false}; _aussehen(k); return true
func _aussehen(k: String) -> void:
	var t: Dictionary = teile[k]; var b: StaticBody3D = t.node
	for c in b.get_children(): c.free()
	if t.typ == "r": b.transform = lage("r", t.i, t.j, t.y, t.r if t.form == 0 else 0)
	var n := netz(t.typ, t.art, t.form, t.auf); var m := MeshInstance3D.new(); m.mesh = n[0]; b.add_child(m); var c := CollisionShape3D.new(); c.shape = n[1]; b.add_child(c)
func umbauen(k: String, form: int, r := -1) -> void:
	if not teile.has(k): return
	teile[k].form = form; teile[k].auf = false
	if r >= 0 and teile[k].typ == "r": teile[k].r = r
	_aussehen(k)
func tuer(k: String, auf: bool) -> void:
	if teile.has(k) and teile[k].auf != auf: teile[k].auf = auf; _aussehen(k)
func treffer(k: String, sch: float) -> bool: # wahr, wenn zerstört
	if not teile.has(k): return false
	teile[k].hp -= sch
	return teile[k].hp <= 0
func entfernen(k: String) -> void:
	if not teile.has(k): return
	var n: Node3D = teile[k].node; weg.emit(n.global_position + Vector3(0, 1.5, 0)); n.queue_free(); teile.erase(k)
func haltlos() -> Array[String]: # was nach einem Treffer keinen Weg zum Boden mehr hat
	var ok := {}; var offen: Array[String] = []; var pk := {}
	for k: String in teile:
		var t: Dictionary = teile[k]; var e := _ecken(t.typ, t.i, t.j, t.y, t.r)
		for p in e: if not pk.has(p): pk[p] = []
		for p in e: pk[p].append(k)
		if t.y * S <= welt.hoch((t.i + .5) * G.T, (t.j + .5) * G.T) + 1.0 or haus_halt(e): ok[k] = true; offen.append(k)
	while offen.size():
		var t: Dictionary = teile[offen.pop_back()]; var z := {}
		for p in _ecken(t.typ, t.i, t.j, t.y, t.r): for n: String in pk[p]: if not ok.has(n): z[n] = int(z.get(n, 0)) + 1
		for n: String in z: if z[n] >= 2: ok[n] = true; offen.append(n)
	var a: Array[String] = []
	for k: String in teile: if not ok.has(k): a.append(k)
	return a
# --- Netze: Bretter mit Lücken, Rahmen, Streben. Je Form einmal erzeugt.
func netz(t: String, art: String, form: int, auf := false) -> Array:
	var k := "%s%s%d%s" % [t, art, form, auf]
	if netze.has(k): return netze[k]
	var b := Bauer.new(); var r := RandomNumberGenerator.new(); r.seed = hash("%s%s" % [t, art]); b.ton = Color(.5, r.randf(), .5); var T := G.T; var hz := art == "holz"; var rah := "bauholz" if hz else ("beton" if art == "ziegel" else "metall")
	match t:
		"w": _wand(b, r, art, rah, form, auf)
		"b":
			for i in 4: if not (form >> i & 1): _platte(b, r, art, rah, Vector3(((i & 1) - .5) * T * .5, 0, ((i >> 1) - .5) * T * .5), T * .5)
		"r":
			if form == 0: _lauf(b, r, art, rah, Vector3.ZERO, T, 0, G.H, 0, true)
			else:
				var q := Formen.treppe(form)
				for i in 4:
					if not q.has(i): continue
					var c := Vector3(((i & 1) - .5) * T * .5, q[i][1] * G.H, ((i >> 1) - .5) * T * .5)
					if q[i][0] < 0:
						_platte(b, r, art, rah, c, T * .5)
						for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: b.box(rah, Vector3(c.x + e.x * (T * .25 - .1), c.y * .5, c.z + e.y * (T * .25 - .1)), Vector3(.12, c.y, .12))
					else: _lauf(b, r, art, rah, c, T * .5, q[i][0], G.H * .5, c.y, q[i][1] == 0.0)
		"d": _dach(b, r, art, rah, form)
	var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(b.kol); netze[k] = [b.netz(), f]; return netze[k]
func _platte(b: Bauer, r: RandomNumberGenerator, art: String, rah: String, c: Vector3, l: float) -> void:
	if art == "holz":
		var x := -l * .5 + .01
		while x < l * .5 - .04: var w := minf(r.randf_range(.18, .28), l * .5 - x); b.box("bauholz", c + Vector3(x + w * .5, .02, r.randfn(0, .012)), Vector3(w - .02, .045, l - .02), Basis.IDENTITY, 2, 0, false, Color.WHITE * r.randf_range(.72, 1.0)); x += w
	else: b.box("ziegelwand" if art == "ziegel" else "rostblech", c, Vector3(l - .01, .1, l - .01), Basis.IDENTITY, 2)
	for q: float in [-l * .5 + .08, 0.0, l * .5 - .08]: b.box(rah, c + Vector3(0, -.08, q), Vector3(l - .01, .14, .12), Basis.IDENTITY, 0)
	b.kbox(c + Vector3(0, -.05, 0), Vector3(l, .2, l))
func _lauf(b: Bauer, r: RandomNumberGenerator, art: String, rah: String, c: Vector3, l: float, d: int, hoehe: float, y0: float, boden: bool) -> void: # Treppenlauf, steigt in Richtung d
	var D := Basis(Vector3.UP, -d * PI / 2); var P := func(x: float, y: float, z: float) -> Vector3: return Vector3(c.x, y0 + y, c.z) + D * Vector3(x, 0, z)
	var A: Vector3 = P.call(0, .02, l * .5); var E: Vector3 = P.call(0, hoehe + .02, -l * .5); var bs := D * Basis(Vector3.RIGHT, atan2(hoehe, l)); var ln := (E - A).length(); var qx := D * Vector3.RIGHT; var rd := l * .5 - .1
	for s: float in [-1.0, 1.0]: b.balken(rah, A + qx * s * rd + Vector3(0, -.12, 0), E + qx * s * rd + Vector3(0, -.12, 0), .12, .2)
	if art == "holz":
		var u := .12
		while u < ln - .05: b.box("bauholz", A.lerp(E, u / ln) + qx * r.randfn(0, .015), Vector3(l - r.randf_range(.02, .12), .05, .23), bs * Basis(Vector3.UP, r.randfn(0, .008)), 0, 0, false, Color.WHITE * r.randf_range(.74, 1.0)); u += .315
	else: b.box("ziegelwand" if art == "ziegel" else "rostblech", (A + E) * .5, Vector3(l - .02, .1, ln), bs, 2)
	var un := -y0
	for s: float in [-1.0, 1.0]:
		b.box(rah, P.call(s * rd, (hoehe - .3 + un) * .5, -l * .5 + .1), Vector3(.13, hoehe - .3 - un, .13), D)
		if boden and l > 3: b.box(rah, P.call(s * rd, hoehe * .25 - .12, 0.0), Vector3(.12, hoehe * .5 - .25, .12), D); b.box(rah, P.call(s * rd, .09, 0.0), Vector3(.12, .12, l), D, 2); b.balken(rah, P.call(s * rd, .2, 0.1), P.call(s * rd, hoehe - .8, -l * .5 + .1), .09)
	b.kbox((A + E) * .5 - bs.y * .06, Vector3(l, .16, ln + .12), bs)
func _dach(b: Bauer, r: RandomNumberGenerator, art: String, rah: String, form: int) -> void:
	var T := G.T; var top := G.H if form else G.H * .62; var P := func(i: int) -> Vector3: return Vector3(((i & 1) - .5) * T, top * Formen.dachhoehe(form, i & 1, i >> 1), ((i >> 1) - .5) * T)
	var F := []; var ma := "bauholz" if art == "holz" else ("ziegeldach" if art == "ziegel" else "dachblech")
	if form == 0:
		var S_ := Vector3(0, top, 0); for e: Vector2i in [Vector2i(0, 1), Vector2i(1, 3), Vector2i(3, 2), Vector2i(2, 0)]: F.append([P.call(e.x), P.call(e.y), S_])
	else: var k: int = Formen.DIAG[form]; F = [[P.call(k), P.call(k ^ 1), P.call(3 - k)], [P.call(k), P.call(k ^ 2), P.call(3 - k)]]
	for f: Array in F:
		var A: Vector3 = f[0]; var B: Vector3 = f[1]; var C: Vector3 = f[2]; var n := (B - A).cross(C - A).normalized(); n = n if n.y > 0 else -n; var uv := func(p: Vector3) -> Vector2: return Vector2(p.x, p.z * 1.2)
		b.tri(ma, A, B, C, n, uv.call(A), uv.call(B), uv.call(C)); b.tri(ma, A - n * .03, B - n * .03, C - n * .03, -n, uv.call(A), uv.call(B), uv.call(C)); b.kol.append_array(PackedVector3Array([A, B, C]))
		for e: Array in [[A, B], [B, C], [C, A]]: b.balken(rah, (e[0] as Vector3) + Vector3(0, .02, 0), (e[1] as Vector3) + Vector3(0, .02, 0), .13)
		if art == "holz":
			var hor: Array = [A, B, C]; hor.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.y < y.y); var U: Vector3 = hor[0]; var V: Vector3 = hor[1]; var S2: Vector3 = hor[2]
			for z in 6: var g := (z + .5) / 6.0; b.balken("bauholz", U.lerp(S2, g) + n * .035, V.lerp(S2, g) + n * .035, .24, .03, Color.WHITE * r.randf_range(.74, 1.0))
func _wand(b: Bauer, r: RandomNumberGenerator, art: String, rah: String, form: int, auf: bool) -> void:
	var U := G.T / 3.0; var Q := G.H / 3.0; var L := -G.T * .5; var hz := art == "holz"; var ma := "ziegelwand" if art == "ziegel" else "rostblech"; var d := .2 if art == "ziegel" else .08; var rt := .17 if hz else .24
	var tr: Array = Formen.CUT.get(form, []); var ecke := {}; for t: Array in tr: ecke[t[0]] = t
	var voll := func(c: int, z: int) -> bool: return c >= 0 and c < 3 and z >= 0 and z < 3 and not (form >> (z * 3 + c) & 1) and not ecke.has(z * 3 + c)
	for c in 3: # Bretter laufen durch, wo Felder übereinander stehen bleiben
		for p in 7:
			var hell := Color.WHITE * r.randf_range(.72, 1.0); var br := U / 7.0; var x := L + (c + (p + .5) / 7.0) * U; var j1 := r.randf_range(0, .035); var j2 := r.randf_range(0, .05); var dreh := r.randfn(0, .005); var ab := r.randfn(0, .007); var z := 0
			while z < 3:
				if voll.call(c, z):
					var e := z
					while e < 3 and voll.call(c, e): e += 1
					if hz: var u0 := z * Q + (j1 if z else .0); var u1 := e * Q - j2; b.box("bauholz", Vector3(x, (u0 + u1) * .5, ab), Vector3(br - r.randf_range(.012, .035), u1 - u0, .038), Basis(Vector3.BACK, dreh), 1, 0, false, hell)
					z = e
				elif ecke.has(z * 3 + c):
					var t: Array = ecke[z * 3 + c]; var s := 1 - (p + .5) / 7.0 if t[1] else (p + .5) / 7.0; var l := (1 - s) * Q; var u0: float = (z + 1) * Q - l if t[2] else z * Q
					if hz: b.box("bauholz", Vector3(x, u0 + l * .5, ab), Vector3(br - .02, l, .038), Basis.IDENTITY, 1, 0, false, hell)
					z += 1
				else: z += 1
	for z in 3:
		var c := 0
		while c < 3:
			if not voll.call(c, z): c += 1; continue
			var e := c
			while e < 3 and voll.call(e, z): e += 1
			var g := Vector2((e - c) * U, Q); var m := Vector3(L + (c + e) * .5 * U, (z + .5) * Q, 0); b.kbox(m, Vector3(g.x, g.y, .18))
			if not hz: for s: float in [-1.0, 1.0]: b.face(ma, m + Vector3(-g.x * .5, -g.y * .5, s * d * .5), Vector3(g.x, 0, 0), Vector3(0, g.y, 0), Vector3(0, 0, s), Vector2(m.x, -m.y))
			c = e
		for q in 3: # Rahmenhölzer an allen Kanten zwischen fest und offen
			if not voll.call(q, z): continue
			var m := Vector3(L + (q + .5) * U, (z + .5) * Q, 0)
			for s in [-1, 1]:
				if not voll.call(q + s, z): var rand: bool = (q + s) < 0 or q + s > 2; b.box(rah, m + Vector3(s * (U * .5 - (.07 if rand else .045)), 0, 0), Vector3(.14 if rand else .09, Q, rt))
				if not voll.call(q, z + s) and not ecke.has((z + s) * 3 + q if z + s >= 0 and z + s < 3 else -1): b.box(rah, m + Vector3(0, s * (Q * .5 - .06), 0), Vector3(U, .12, rt - .01), Basis.IDENTITY, 0)
	for t: Array in tr:
		var c: int = t[0] % 3; var z: int = t[0] / 3; var A := Vector3(L + (c + t[1]) * U, (z + t[2]) * Q, 0); var B := A + Vector3(-U if t[1] else U, 0, 0); var C := A + Vector3(0, -Q if t[2] else Q, 0); var N := Vector3(0, 0, .09)
		if not hz: for s: float in [-1.0, 1.0]: var o := Vector3(0, 0, s * d * .5); b.tri(ma, A + o, B + o, C + o, Vector3(0, 0, s), Vector2(A.x, -A.y), Vector2(B.x, -B.y), Vector2(C.x, -C.y))
		b.balken(rah, B, C, .1, rt); b.kol.append_array(PackedVector3Array([A + N, B + N, C + N, A - N, B - N, C - N, B + N, C + N, C - N, B + N, C - N, B - N, A + N, B + N, B - N, A + N, B - N, A - N, A + N, C + N, C - N, A + N, C - N, A - N]))
	for i: int in Formen.POST.get(form, []): var x := L + .18 if i % 3 == 0 else -L - .18; var y := (i / 3 + .5) * Q; b.box(rah, Vector3(x, y, 0), Vector3(.36, Q, .2), Basis.IDENTITY, 1, 0, true)
	if form == 0:
		if hz: b.balken(rah, Vector3(L + .2, G.H - .3, .055), Vector3(-.2, .3, .055), .14, .05); b.box(rah, Vector3(1.2, 1.9, .05), Vector3(2.4, .15, .05), Basis(Vector3.BACK, .03), 0)
		for s: float in [-1.0, 1.0]: b.box(rah, Vector3(s * (G.T * .5 - .07), G.H * .5, 0), Vector3(.14, G.H, rt))
	for c: int in Formen.TUER.get(form, []): # Türblatt mit Angeln und Griff
		var x0 := L + c * U + .06; var w := U - .12; var h := Q * 2 - .08; var D := Basis(Vector3.UP, -1.45 if auf else 0.0); var o := Vector3(x0, 0, 0); var P := func(x: float, y: float, z: float) -> Vector3: return o + D * Vector3(x, y, z)
		if hz: for i in 6: b.box("altholz", P.call((i + .5) * w / 6, h * .5 + .02, 0.0), Vector3(w / 6 - .012, h - .03, .04), D, 1, 0, false, Color.WHITE * r.randf_range(.8, 1.0))
		else: b.box("metall", P.call(w * .5, h * .5 + .02, 0.0), Vector3(w, h - .03, .05), D)
		for y: float in [.35, h * .5, h - .3]: b.box("bauholz" if hz else "metall", P.call(w * .5, y, .03), Vector3(w - .05, .13, .03), D, 0); b.box("dunkel", P.call(.14, y, .05), Vector3(.28, .05, .012), D)
		for s: float in [-1.0, 1.0]: b.box("dunkel", P.call(w - .12, 1.08, s * .06), Vector3(.03, .18, .05), D)
		if not auf: b.kbox(Vector3(x0 + w * .5, h * .5, 0), Vector3(w, h, .12))
