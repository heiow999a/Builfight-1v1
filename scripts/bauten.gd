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
func setzen(t: String, z: Array, art: String, form := 0) -> bool:
	var r: int = z[3] if t in ["w", "r"] else 0; var k := schl(t, z[0], z[1], z[2], r)
	if teile.has(k): return false
	var b := StaticBody3D.new(); b.transform = lage(t, z[0], z[1], z[2], r); b.collision_layer = 1 | 4; b.set_meta("teil", k); add_child(b); teile[k] = {typ = t, i = int(z[0]), j = int(z[1]), y = int(z[2]), r = r, art = art, form = form, hp = LEBEN[art], max = LEBEN[art], node = b}; _aussehen(k); return true
func _aussehen(k: String) -> void:
	var t: Dictionary = teile[k]; var b: StaticBody3D = t.node
	for c in b.get_children(): c.free()
	var n := netz(t.typ, t.art, t.form); var m := MeshInstance3D.new(); m.mesh = n[0]; b.add_child(m); var c := CollisionShape3D.new(); c.shape = n[1]; b.add_child(c)
func umbauen(k: String, form: int) -> void:
	if teile.has(k): teile[k].form = form; _aussehen(k)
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
func netz(t: String, art: String, form: int) -> Array:
	var k := "%s%s%d" % [t, art, form]
	if netze.has(k): return netze[k]
	var b := Bauer.new(); var r := RandomNumberGenerator.new(); r.seed = hash(k); b.ton = Color(.5, r.randf(), .5); var T := G.T; var H := G.H; var hz := art == "holz"; var rah := "bauholz" if hz else ("beton" if art == "ziegel" else "metall")
	match t:
		"w":
			var o := Rect2(-9, 0, 0, 0); if form == 1: o = Rect2(-.8535, 0, 1.707, 2.56)
			if form == 2: o = Rect2(-.8535, 1.28, 1.707, 1.28)
			var oben := 1.28 if form == 3 else H
			if hz:
				var x := -T * .5 + .09
				while x < T * .5 - .08:
					var w := r.randf_range(.17, .27); w = minf(w, T * .5 - .03 - x); var m := x + w * .5; var st: Array = [[r.randf_range(.0, .05), oben - r.randf_range(.0, .10)]]
					if m > o.position.x - .02 and m < o.end.x + .02: st = [[o.end.y, oben - r.randf_range(0, .1)]] + ([[0.0, o.position.y]] if o.position.y > 0 else [])
					for q: Array in st: var l: float = q[1] - q[0]; b.box("bauholz", Vector3(m, q[0] + l * .5, r.randfn(0, .008)), Vector3(w - r.randf_range(.012, .05), l, .038), Basis(Vector3.BACK, r.randfn(0, .006)), 1, 0, false, Color.WHITE * r.randf_range(.72, 1.0))
					x += w
				for s: float in [-1.0, 1.0]: b.box(rah, Vector3(s * (T * .5 - .07), oben * .5, 0), Vector3(.14, oben, .17))
				for y: float in ([.10, H - .10] if form != 3 else [.1, oben - .06]): if not (form == 1 and y < 1): b.box(rah, Vector3(0, y, 0), Vector3(T, .15, .16), Basis(Vector3.BACK, r.randfn(0, .004)), 0)
				if form == 0: b.balken(rah, Vector3(-T * .5 + .2, H - .3, .055), Vector3(-.2, .3, .055), .14, .05); b.box(rah, Vector3(1.2, 1.9, .05), Vector3(2.4, .15, .05), Basis(Vector3.BACK, .03), 0)
				if o.size.x > 0: for s: float in [-1.0, 1.0]: b.box(rah, Vector3(o.get_center().x + s * (o.size.x * .5 + .05), o.get_center().y, 0), Vector3(.1, o.size.y, .14))
				if o.size.x > 0: b.box(rah, Vector3(0, o.end.y + .05, 0), Vector3(o.size.x + .3, .1, .14), Basis.IDENTITY, 0)
			else:
				var ma := "ziegelwand" if art == "ziegel" else "rostblech"; var d := .2 if art == "ziegel" else .07
				for q: Rect2 in _um(o, oben):
					for s: float in [-1.0, 1.0]: b.face(ma, Vector3(q.position.x, q.position.y, s * d * .5), Vector3(q.size.x, 0, 0), Vector3(0, q.size.y, 0), Vector3(0, 0, s), Vector2(q.position.x, -q.position.y))
				for s: float in [-1.0, 1.0]: b.box(rah, Vector3(s * (T * .5 - .07), oben * .5, 0), Vector3(.14, oben, .24))
				b.box(rah, Vector3(0, oben - .07, 0), Vector3(T, .14, .26), Basis.IDENTITY, 0)
				if o.size.x > 0: for s: float in [-1.0, 1.0]: b.box(rah, Vector3(s * (o.size.x * .5 + .04), o.get_center().y, 0), Vector3(.1, o.size.y, .26)); b.box(rah, Vector3(0, o.end.y + .05, 0), Vector3(o.size.x + .2, .1, .26), Basis.IDENTITY, 0)
			for q: Rect2 in _um(o, oben): b.kbox(Vector3(q.get_center().x, q.get_center().y, 0), Vector3(q.size.x, q.size.y, .18))
		"b":
			if hz:
				var x := -T * .5 + .02
				while x < T * .5 - .05: var w := minf(r.randf_range(.18, .28), T * .5 - x); b.box("bauholz", Vector3(x + w * .5, .02, r.randfn(0, .015)), Vector3(w - .02, .045, T - .02), Basis.IDENTITY, 2, 0, false, Color.WHITE * r.randf_range(.72, 1.0)); x += w
			else: b.box("ziegelwand" if art == "ziegel" else "rostblech", Vector3(0, .0, 0), Vector3(T, .1, T), Basis.IDENTITY, 2)
			for q: float in [-T * .5 + .08, -T / 6, T / 6, T * .5 - .08]: b.box(rah, Vector3(0, -.08, q), Vector3(T, .14, .12), Basis.IDENTITY, 0)
			b.kbox(Vector3(0, -.05, 0), Vector3(T, .2, T))
		"r":
			var A := Vector3(0, .02, T * .5); var E := Vector3(0, H + .02, -T * .5); var wk := atan2(H, T); var bs := Basis(Vector3.RIGHT, wk); var l := (E - A).length()
			for s: float in [-1.0, 1.0]: b.balken(rah, A + Vector3(s * (T * .5 - .12), -.12, 0), E + Vector3(s * (T * .5 - .12), -.12, 0), .13, .2)
			if hz:
				var u := .12
				while u < l - .05: b.box("bauholz", A.lerp(E, u / l) + Vector3(r.randfn(0, .02), .0, 0), Vector3(T - r.randf_range(.02, .14), .05, .23), bs * Basis(Vector3.UP, r.randfn(0, .008)), 0, 0, false, Color.WHITE * r.randf_range(.74, 1.0)); u += .315
				for s: float in [-1.0, 1.0]:
					var X := s * (T * .5 - .12); b.box(rah, Vector3(X, H * .5 - .15, -T * .5 + .1), Vector3(.14, H - .3, .14)); b.box(rah, Vector3(X, H * .25 - .12, 0), Vector3(.12, H * .5 - .25, .12)); b.box(rah, Vector3(X, .09, 0), Vector3(.12, .12, T), Basis.IDENTITY, 2); b.balken(rah, Vector3(X, .2, -T * .5 + .2), Vector3(X, H * .5 - .3, -.05), .09); b.balken(rah, Vector3(X, .2, 0.1), Vector3(X, H - .8, -T * .5 + .1), .09)
				b.balken(rah, Vector3(-T * .5 + .15, .3, -T * .5 + .1), Vector3(T * .5 - .15, H - .4, -T * .5 + .1), .1)
			else: b.box("ziegelwand" if art == "ziegel" else "rostblech", (A + E) * .5, Vector3(T, .1, l), bs, 2); b.balken(rah, Vector3(-T * .5 + .1, 0, -T * .5 + .1), Vector3(-T * .5 + .1, H - .2, -T * .5 + .1), .14); b.balken(rah, Vector3(T * .5 - .1, 0, -T * .5 + .1), Vector3(T * .5 - .1, H - .2, -T * .5 + .1), .14)
			b.kbox((A + E) * .5 - bs.y * .06, Vector3(T, .16, l + .12), bs)
		"d":
			var S_ := Vector3(0, H * .62, 0); var ma := "bauholz" if hz else ("ziegeldach" if art == "ziegel" else "dachblech")
			for q in 4:
				var w := q * PI / 2; var bs := Basis(Vector3.UP, w); var P := bs * Vector3(-T * .5, 0, T * .5); var Q := bs * Vector3(T * .5, 0, T * .5); var n := (Q - P).cross(S_ - P).normalized(); n = n if n.y > 0 else -n; b.tri(ma, P, Q, S_, n, Vector2(0, 0), Vector2(T, 0), Vector2(T * .5, -3.5)); b.tri(ma, P, Q, S_, -n, Vector2(0, 0), Vector2(T, 0), Vector2(T * .5, -3.5)); b.balken(rah, P + Vector3(0, .03, 0), S_ + Vector3(0, .03, 0), .14); b.balken(rah, P + Vector3(0, .02, 0), Q + Vector3(0, .02, 0), .13); b.kol.append_array(PackedVector3Array([P, Q, S_]))
				if hz: for z in 5: var f := (z + .5) / 5.0; b.balken("bauholz", P.lerp(S_, f) + n * .04, Q.lerp(S_, f) + n * .04, .2, .03)
	var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(b.kol); netze[k] = [b.netz(), f]; return netze[k]
func _um(o: Rect2, oben: float) -> Array[Rect2]:
	var T := G.T; var a: Array[Rect2] = [Rect2(-T * .5, 0, T, oben)]
	if o.size.x > 0: a = [Rect2(-T * .5, 0, o.position.x + T * .5, oben), Rect2(o.end.x, 0, T * .5 - o.end.x, oben), Rect2(o.position.x, o.end.y, o.size.x, oben - o.end.y)]
	if o.size.x > 0 and o.position.y > 0: a.append(Rect2(o.position.x, 0, o.size.x, o.position.y))
	return a
