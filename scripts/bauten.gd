class_name Bauten
extends Node3D
# Bauteile auf dem Raster G.T x G.H. Höhen in Schritten von 0,64 m (6 Schritte = 1 Etage), damit am Hang gebaut werden kann.
const S := .64
const ARTEN := ["holz", "ziegel", "metall"]
const LEBEN := {holz = 150.0, ziegel = 300.0, metall = 450.0}
var teile := {}          # Schlüssel -> {typ, i, j, y, r, art, form, hp, max, node}
static var netze := {} # fertige Netze und Formen bleiben über Runden hinweg erhalten
var kx := {}             # Kante -> {Schlüssel: 1}
var zelle := {}          # Zelle -> {Schlüssel: 1}
var welt: Welt; var fest: Fest
signal weg(p: Vector3, art: String, g: Vector3)
static func schl(t: String, i: int, j: int, y: int, r: int) -> String: return "%s,%d,%d,%d,%d" % [t, i, j, y, r]
static func lage(t: String, i: int, j: int, y: int, r: int) -> Transform3D:
	var o := Vector3((i + .5) * G.T, y * S, (j + .5) * G.T)
	if t == "w": o = Vector3((i + .5) * G.T, y * S, j * G.T) if r == 0 else Vector3(i * G.T, y * S, (j + .5) * G.T); return Transform3D(Basis(Vector3.UP, 0.0 if r == 0 else PI / 2), o)
	return Transform3D(Basis(Vector3.UP, r * PI / 2), o)
static func kanten(t: String, i: int, j: int, y: int, r: int) -> Array[Vector3i]: # Kantenmitten: waagrecht verdoppelte Koordinaten, Höhe in Schritten
	var x := i * 2; var z := j * 2
	if t == "w":
		if r == 0: return [Vector3i(x + 1, y, z), Vector3i(x + 1, y + 6, z), Vector3i(x, y + 3, z), Vector3i(x + 2, y + 3, z)]
		return [Vector3i(x, y, z + 1), Vector3i(x, y + 6, z + 1), Vector3i(x, y + 3, z), Vector3i(x, y + 3, z + 2)]
	var e: Array[Vector3i] = [Vector3i(x + 1, y, z), Vector3i(x + 1, y, z + 2), Vector3i(x, y, z + 1), Vector3i(x + 2, y, z + 1)]
	if t == "r": e.append([Vector3i(x + 1, y + 6, z), Vector3i(x, y + 6, z + 1), Vector3i(x + 1, y + 6, z + 2), Vector3i(x + 2, y + 6, z + 1)][r])
	return e
static func beruehrt(t: String, i: int, j: int, y: int, r: int, f: int) -> Array[Vector3i]: # nur Kanten, an denen nach dem Edit noch Material sitzt
	if f == 0: return kanten(t, i, j, y, r)
	var x := i * 2; var z := j * 2; var a: Array[Vector3i] = []
	if t == "w":
		var ecke := {}; for q: Array in Formen.CUT.get(f, []): ecke[q[0]] = q
		var u := false; var o := false; var l := false; var re := false; var pf: Array = Formen.POST.get(f, [])
		for k in 9:
			var c := k % 3; var h := k / 3
			if ecke.has(k): var q: Array = ecke[k]; u = u or h == 0 and q[2] == 0; o = o or h == 2 and q[2] == 1; l = l or c == 0 and q[1] == 0; re = re or c == 2 and q[1] == 1
			elif not (f >> k & 1) or k in pf: u = u or h == 0; o = o or h == 2; l = l or c == 0; re = re or c == 2
		var ka := kanten("w", i, j, y, r); if u: a.append(ka[0])
		if o: a.append(ka[1])
		if l: a.append(ka[2] if r == 0 else ka[3])
		if re: a.append(ka[3] if r == 0 else ka[2])
		return a
	var se := [[0, 1, Vector3i(x + 1, y, z)], [2, 3, Vector3i(x + 1, y, z + 2)], [0, 2, Vector3i(x, y, z + 1)], [1, 3, Vector3i(x + 2, y, z + 1)]]
	if t == "b":
		for e: Array in se: if not (f >> int(e[0]) & 1) or not (f >> int(e[1]) & 1): a.append(e[2])
	elif t == "d":
		for e: Array in se:
			var h0 := Formen.dachhoehe(f, int(e[0]) & 1, int(e[0]) >> 1) > .5; var h1 := Formen.dachhoehe(f, int(e[1]) & 1, int(e[1]) >> 1) > .5
			if h0 and h1: a.append((e[2] as Vector3i) + Vector3i(0, 6, 0))
			elif not h0 and not h1: a.append(e[2])
	else:
		var q := Formen.treppe(f)
		for e: Array in se: if q.has(e[0]) and q[e[0]][1] == 0.0 or q.has(e[1]) and q[e[1]][1] == 0.0: a.append(e[2])
		a.append(kanten("r", i, j, y, r)[4])
	return a
const HOCH := [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0)] # bergauf je Drehung
# ---------- Wohin gebaut wird: geordnete Liste möglicher Plätze, der erste gültige gewinnt. Die Vorschau zeigt genau diesen Platz.
var achse := {}
func _platz(t: String, i: int, j: int, y: int) -> String: # Rampe oder Dach teilen sich einen Platz
	if t == "b": var k := schl("b", i, j, y, 0); return k if teile.has(k) else str(fest.raster.get(k, ""))
	var d := schl("d", i, j, y, 0); if teile.has(d): return d
	for q in 4: var k := schl("r", i, j, y, q); if teile.has(k): return k
	return ""
func _wand_an(c: Vector2i, v: Vector2i, y: int) -> bool: # geschlossene Wand zwischen Zelle c und der Zelle in Richtung v
	var k := schl("w", c.x + (1 if v.x > 0 else 0), c.y + (1 if v.y > 0 else 0), y, 1 if v.x else 0)
	if teile.has(k): var m: int = teile[k].form; return not ((m & 18) == 18 or (m & 9) == 9 or (m & 36) == 36)
	return fest.raster.has(k) and not fest.st[fest.raster[k]].tor
func rampe_unter(p: Vector3) -> Dictionary:
	var c := Vector2i(floori(p.x / G.T), floori(p.z / G.T)); if not zelle.has(c): return {}
	for k: String in zelle[c]: var t: Dictionary = teile[k]; if t.typ == "r" and t.form == 0 and absf(p.y - flaeche(t, p.x, p.z)) < .55: return t
	return {}
static func flaeche(t: Dictionary, x: float, z: float) -> float:
	var u: float = clampf(x / G.T - t.i, 0, 1); var v: float = clampf(z / G.T - t.j, 0, 1); var y: float = t.y * S
	if t.typ == "b": return y
	if t.typ == "d": return y + Formen.dachhoehe(t.form, u, v) * (G.H if t.form else G.H * .62)
	if t.form:
		var i := (1 if u >= .5 else 0) + (2 if v >= .5 else 0); var q := Formen.treppe(t.form); if not q.has(i): return -99.0
		var e := clampf(u * 2 - (i & 1), 0, 1); var g := clampf(v * 2 - (i >> 1), 0, 1); return y + (q[i][1] + (0.0 if q[i][0] < 0 else [1 - g, e, g, 1 - e][q[i][0]] * .5)) * G.H
	return y + [1 - v, 1 - u, v, u][t.r] * G.H
func phase(c: Vector2i, p: Vector3) -> int: # Höhenraster der Umgebung: nächstes Haus- oder Bauteil, sonst -1
	var best := 1e9; var f := -1
	for a in range(-2, 3):
		for b in range(-2, 3):
			var q := c + Vector2i(a, b); var w := (absi(a) + absi(b)) * 4.0; if w >= best: continue
			if zelle.has(q): for k: String in zelle[q]: var d: float = w + absf(teile[k].y * S - p.y) * .5; if d < best: best = d; f = posmod(teile[k].y, 6)
			if fest.zelle.has(q) and w < best: best = w; f = 0
	return f
func loese(t: String, p: Vector3, gier: float, neig: float, D := Vector3.ZERO, wer := 0, steht := true) -> Dictionary: # {z, grund, neben}
	var f := Vector3(-sin(gier), 0, -cos(gier)); var E := p + Vector3(0, 1.45, 0); if D == Vector3.ZERO: D = Basis(Vector3.UP, gier) * Basis(Vector3.RIGHT, neig) * Vector3.FORWARD
	var th := asin(clampf(D.y, -1, 1)); var auf := rampe_unter(p); var q: bool = achse.get(wer, false); var ax_ := absf(f.x); var az_ := absf(f.z)
	if ax_ > az_ * 1.18: q = true # knapp an der Diagonale bleibt die letzte Richtung
	elif az_ > ax_ * 1.18: q = false
	if auf.size(): var h: Vector2i = HOCH[auf.r]; if absf(h.x * f.x + h.y * f.z) > .55: q = h.x != 0 # auf der Rampe zählt ihre Richtung
	achse[wer] = q
	var a := Vector2i(int(signf(f.x)), 0) if q else Vector2i(0, int(signf(f.z))); if a == Vector2i.ZERO: a = Vector2i(1, 0) if q else Vector2i(0, -1)
	var C := Vector2i(floori(p.x / G.T), floori(p.z / G.T)); var weit := floori((p.x + f.x * G.T * .54) / G.T) != C.x if q else floori((p.z + f.z * G.T * .54) / G.T) != C.y; var A := C + a if weit else C
	var ph := posmod(auf.y, 6) if auf.size() else phase(C, p); var boden_ph := false
	if ph < 0: ph = posmod(roundi(welt.hoch((A.x + .5) * G.T, (A.y + .5) * G.T) / S), 6); boden_ph = true
	var S0 := ph + 6 * roundi((p.y + .05 - ph * S) / G.H); var K := ph + 6 * (floori((p.y + 1.7 - ph * S) / G.H) + 1); var way := 0
	if auf.size(): way = a.x * HOCH[auf.r].x + a.y * HOCH[auf.r].y
	var r := (3 if a.x > 0 else 1) if q else (0 if a.y < 0 else 2); var L: Array = []
	var dazu := func(c: Vector2i, y: int, hoch_ := false, ersatz := false) -> void: L.append([[c.x, c.y, y, r if t == "r" else 0], hoch_, ersatz])
	if t == "w":
		var rand := func(c: Vector2i, y: int, ersatz := false) -> void: L.append([[c.x + (1 if a.x > 0 else 0), c.y + (1 if a.y > 0 else 0), y, 1 if q else 0], false, ersatz])
		if way > 0:
			if _platz("r", (C + a).x, (C + a).y, auf.y + 6) != "": rand.call(C + a, auf.y + 6)
			if p.y < auf.y * S + G.H * .45: rand.call(C, auf.y); rand.call(C, auf.y + 6)
			else: rand.call(C, auf.y + 6); rand.call(C, auf.y)
		else:
			if th > .6: rand.call(C, S0 + 6)
			rand.call(C, S0); rand.call(C, S0 + 6); rand.call(C, S0 + 12)
			if not steht: rand.call(C, S0 - 6, true)
	else:
		var oben := func() -> void:
			for k: int in [K, K + 6]:
				var s := (k * S - E.y) / maxf(D.y, .05); var o := floori((E.x + D.x * s) / G.T) != C.x if q else floori((E.z + D.z * s) / G.T) != C.y
				if o: dazu.call(C + a, k, true); dazu.call(C, k, true)
				else: dazu.call(C, k, true); dazu.call(C + a, k, true)
		var flach := func() -> void:
			if way > 0: dazu.call(C + a, auf.y + 6); dazu.call(C + a * 2, auf.y + (12 if t == "r" else 6)); return
			if auf.size() and way < 0: dazu.call(C + a, auf.y); dazu.call(C + a, auf.y - 6); return
			if auf.size(): dazu.call(C + a, S0); dazu.call(C, auf.y + 6, t != "r"); dazu.call(C + a, auf.y); return
			var zu := _wand_an(C, a, S0); if weit and zu: dazu.call(C, S0) # Wand direkt davor: in die eigene Zelle bauen
			var pl := _platz("r", A.x, A.y, S0); var ist_r: bool = pl != "" and teile.has(pl) and teile[pl].typ == "r" and not zu
			if t == "r":
				dazu.call(A, S0)
				if ist_r: dazu.call(A + HOCH[teile[pl].r], S0 + 6)
			elif ist_r and A != C: dazu.call(A, S0 + 6); dazu.call(A + HOCH[teile[pl].r], S0 + 6)
			else:
				dazu.call(A, S0); dazu.call(C + a if A == C else A + a, S0)
			if not steht: dazu.call(A, S0 - 6, false, true); dazu.call(A, S0 + 6, false, true)
		if t == "r":
			if th > 1.0: oben.call()
			flach.call()
		elif th > .42: oben.call(); flach.call()
		elif th < -1.0: dazu.call(C, auf.y if auf.size() else S0); flach.call()
		else: flach.call()
	if not boden_ph and auf.is_empty(): # kein Anschluss an die Umgebung: auf das Gelände setzen
		var c := C if t == "w" else A; var y := roundi(welt.hoch((c.x + .5) * G.T, (c.y + .5) * G.T) / S)
		if absf(y * S - p.y) < 2.0:
			if t == "w": L.append([[c.x + (1 if a.x > 0 else 0), c.y + (1 if a.y > 0 else 0), y, 1 if q else 0], false, true])
			else: dazu.call(c, y, false, true)
	var schon := false; var grund := "Kein Anschluss"
	for l: Array in L:
		var z: Array = l[0]; var g := geht(t, z)
		if g == "Steht schon": schon = true; continue
		if l[2] and schon: continue
		if g == "" and t != "w":
			var d := Vector2i(z[0], z[1]) - C; var cc := C; var v := Vector2i(signi(d.x), signi(d.y))
			for i in maxi(absi(d.x), absi(d.y)):
				var y: int = z[2]
				if l[1]: var b: float = ((cc.x + (1 if v.x > 0 else 0)) * G.T - E.x) / (D.x if absf(D.x) > 1e-5 else 1e-5) if v.x else ((cc.y + (1 if v.y > 0 else 0)) * G.T - E.z) / (D.z if absf(D.z) > 1e-5 else 1e-5); y = mini(y, ph + 6 * floori((E.y + D.y * b - ph * S) / G.H)) if b > 0 else y
				if _wand_an(cc, v, y): g = "Wand im Weg"
				cc += v
			if g == "" and t == "b": var h: float = z[2] * S - p.y; if h > 1.15 and h < 1.95 and p.x + .3 > z[0] * G.T and p.x - .3 < (z[0] + 1) * G.T and p.z + .3 > z[1] * G.T and p.z - .3 < (z[1] + 1) * G.T: g = "Du stehst im Weg"
		if g == "": return {z = z, grund = "", neben = schon}
		grund = g
	return {z = L[0][0], grund = "Steht schon" if schon else grund, neben = schon}
func ziel(t: String, p: Vector3, gier: float, neig: float) -> Array: return loese(t, p, gier, neig, Vector3.ZERO, 99).z
func geht(t: String, z: Array) -> String: # "" = erlaubt, sonst Grund
	var i: int = z[0]; var j: int = z[1]; var y: int = z[2]
	if t == "w":
		var k := schl("w", i, j, y, z[3])
		if teile.has(k) or fest.raster.has(k): return "Steht schon"
	else:
		var k := _platz(t, i, j, y)
		if k != "": return "Steht schon" if not teile.has(k) or teile[k].typ == t else "Platz ist belegt"
	var x := (i + (.5 if t != "w" or z[3] == 0 else 0.0)) * G.T; var w := (j + (.5 if t != "w" or z[3] == 1 else 0.0)) * G.T; if absf(x) > Welt.RAND + 4 or absf(w) > Welt.RAND + 4: return "Außerhalb"
	var ab := y * S + (.3 if t == "b" else (1.7 if t == "d" else 3.1)); if ab < welt.hoch(x, w): return "Im Boden"
	for h in welt.haeuser: # nur echte Hindernisse im Haus: Treppenhaus und Dachstuhl
		if x < h.ort.x - .1 or x > h.ort.x + h.nx * G.T + .1 or w < h.ort.z - .1 or w > h.ort.z + h.nz * G.T + .1: continue
		if h.hat_treppe and y >= 0 and y < 6 and t in ["r", "d"] and fest.lebt("H%d:T" % h.nr) and h.loch.grow(-.1).intersects(Rect2(i * G.T - h.ort.x, j * G.T - h.ort.z, G.T, G.T)): return "Treppe im Weg"
		if y == h.et * 6 and t != "b":
			for si in 2: for q in 8: if fest.lebt("H%d:D%d%d" % [h.nr, si, q]): return "Dach im Weg"
	if _nachbar(t, i, j, y, z[3], {}): return ""
	return "" if _stuetze(t, i, j, y, z[3], {}) != "" else "Kein Anschluss"
func _nachbar(t: String, i: int, j: int, y: int, r: int, ohne: Dictionary) -> bool:
	for e in kanten(t, i, j, y, r):
		if kx.has(e): for k: String in kx[e]: if not ohne.has(k): return true
		if fest.kx.has(e): for k: String in fest.kx[e]: if not ohne.has(k): return true
	return false
func _stuetze(t: String, i: int, j: int, y: int, r: int, ohne: Dictionary, form := 0) -> String: # "!" = Boden, sonst Name des tragenden Hausteils
	var pk: Array[Vector3] = []; for e in beruehrt(t, i, j, y, r, form): if e.y == y: pk.append(Vector3(e.x * G.T * .5, y * S, e.z * G.T * .5))
	if t != "w" and form == 0: pk.append(Vector3((i + .5) * G.T, y * S, (j + .5) * G.T))
	for p in pk: if welt.hoch(p.x, p.z) >= p.y - .45: return "!"
	var raum := get_world_3d().direct_space_state
	for p in pk:
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, .4, 0), p - Vector3(0, .45, 0), 1); var aus: Array[RID] = []
		for n in 3:
			q.exclude = aus; var h := raum.intersect_ray(q); if h.is_empty(): break
			var k := Fest.was(h); if teile.has(k) or (h.collider as Object).has_meta("teil"): aus.append(h.rid); continue
			if k != "" and fest.lebt(k) and not ohne.has(k): return k if fest.st[k].typ != "O" else "!"
			break
	return ""
func setzen(t: String, z: Array, art: String, form := 0, von := 1) -> bool:
	var r: int = z[3] if t in ["w", "r"] else 0; var k := schl(t, z[0], z[1], z[2], r)
	if teile.has(k): return false
	if t != "w" and _platz(t, z[0], z[1], z[2]) != "": return false
	var b := StaticBody3D.new(); b.transform = lage(t, z[0], z[1], z[2], r); b.collision_layer = 1 | 4; b.set_meta("teil", k); add_child(b); teile[k] = {typ = t, i = int(z[0]), j = int(z[1]), y = int(z[2]), r = r, art = art, form = form, hp = LEBEN[art], max = LEBEN[art], node = b, von = von, auf = false, stufe = 0, edt = -99.0}; _ein(k); _aussehen(k)
	var m := b.get_child(0) as Node3D; m.scale = Vector3(1, .82, 1); var tw := m.create_tween(); tw.tween_property(m, "scale", Vector3.ONE, .09).set_ease(Tween.EASE_OUT); return true
func _ein(k: String) -> void:
	var t: Dictionary = teile[k]; var z := Vector2i(t.i, t.j); if not zelle.has(z): zelle[z] = {}
	zelle[z][k] = 1
	for e in beruehrt(t.typ, t.i, t.j, t.y, t.r, t.form): if not kx.has(e): kx[e] = {}
	for e in beruehrt(t.typ, t.i, t.j, t.y, t.r, t.form): kx[e][k] = 1
func _aus(k: String) -> void:
	var t: Dictionary = teile[k]; (zelle[Vector2i(t.i, t.j)] as Dictionary).erase(k)
	for e in beruehrt(t.typ, t.i, t.j, t.y, t.r, t.form): (kx[e] as Dictionary).erase(k); if kx[e].is_empty(): kx.erase(e)
func _aussehen(k: String) -> void:
	var t: Dictionary = teile[k]; var b: StaticBody3D = t.node
	for c in b.get_children(): c.free()
	if t.typ == "r": b.transform = lage("r", t.i, t.j, t.y, t.r if t.form == 0 else 0)
	var n := netz(t.typ, t.art, t.form, t.auf, t.stufe); var m := MeshInstance3D.new(); m.mesh = n[0]; m.material_overlay = Fest.riss(1.0 - t.hp / t.max); b.add_child(m); var c := CollisionShape3D.new(); c.shape = n[1]; b.add_child(c)
func umbauen(k: String, form: int, r := -1) -> void:
	if not teile.has(k): return
	_aus(k); teile[k].form = form; teile[k].auf = false
	if r >= 0 and teile[k].typ == "r": teile[k].r = r
	_ein(k); _aussehen(k)
func tuer(k: String, auf: bool) -> void:
	if teile.has(k) and teile[k].auf != auf: teile[k].auf = auf; _aussehen(k)
func leben(k: String) -> Array: # [Rest, voll, Material] oder leer
	if teile.has(k): return [teile[k].hp, teile[k].max, teile[k].art]
	if fest.lebt(k): return [fest.st[k].hp, fest.st[k].max, fest.st[k].art]
	return []
func treffer(k: String, sch: float) -> float: # Restleben; -1 = kein zerstörbares Teil
	var l := leben(k); if l.is_empty() or fest.st.has(k) and fest.st[k].stark: return -1.0
	return maxf(0.0, l[0] - sch)
func zeige(k: String, hp: float, von: Vector3) -> void: # Treffer sichtbar machen: Risse, fehlende Bretter, kurzes Nachgeben
	if fest.lebt(k): fest.zeige(k, hp, von); return
	if not teile.has(k): return
	var t: Dictionary = teile[k]; t.hp = hp; var f: float = 1.0 - hp / t.max; var st := 2 if f > .6 else (1 if f > .25 else 0)
	if st != t.stufe: t.stufe = st; _aussehen(k)
	var m := (t.node as Node3D).get_child(0) as MeshInstance3D; m.material_overlay = Fest.riss(f); var d := ((t.node as Node3D).global_position - von) * Vector3(1, 0, 1); if t.typ == "w": var n: Vector3 = (t.node as Node3D).global_basis.z; d = n * signf(d.dot(n))
	Fest.wackeln(m, (t.node as Node3D).global_basis.inverse() * (d.normalized() if d.length() > .01 else Vector3.DOWN))
func entfernen(k: String) -> void:
	if fest.lebt(k):
		var s: Dictionary = fest.st[k]; weg.emit(s.p, s.art, (s.gr as Vector3).clamp(Vector3.ONE * .4, Vector3.ONE * 5)); fest.brich(k); return
	if not teile.has(k): return
	var t: Dictionary = teile[k]; var n: Node3D = t.node; weg.emit(n.global_position + Vector3(0, 1.9 if t.typ != "b" else 0.0, 0), t.art, (n.global_basis * Vector3(4.6, 3.4 if t.typ != "b" else .2, .3 if t.typ == "w" else 4.6)).abs()); _aus(k); n.collision_layer = 0; n.queue_free(); teile.erase(k)
func _nachbarn(k: String) -> Dictionary:
	var a := {}; var l: Array = []
	if teile.has(k): var t: Dictionary = teile[k]; l = beruehrt(t.typ, t.i, t.j, t.y, t.r, t.form)
	elif fest.st.has(k): l = fest.st[k].kanten
	for e: Vector3i in l:
		if kx.has(e): a.merge(kx[e])
		if fest.kx.has(e): a.merge(fest.kx[e])
	a.erase(k); return a
func folgen(erste: Array) -> Array: # was mitfällt, wenn die ersten Teile weg sind: alles ohne Weg zum Boden
	var tot := {}; var start := {}
	for k: String in erste:
		tot[k] = 1; start.merge(_nachbarn(k))
		if fest.st.has(k): # Bauteile, die lose auf der Karte aufliegen, mitprüfen
			var c := Vector2i(floori(fest.st[k].p.x / G.T), floori(fest.st[k].p.z / G.T))
			for a in range(-2, 3): for b in range(-2, 3): if zelle.has(c + Vector2i(a, b)): start.merge(zelle[c + Vector2i(a, b)])
	return _haltlose(start, tot)
func nach_edit(k: String, vorher: Dictionary) -> Array: # nach einem Edit: Teile, die an der alten Form hingen, prüfen
	var start := vorher.duplicate(); start.merge(_nachbarn(k)); start[k] = 1; return _haltlose(start, {})
func _haltlose(start: Dictionary, tot: Dictionary) -> Array:
	var sicher := {}
	for s: String in start:
		if tot.has(s) or sicher.has(s): continue
		var offen: Array[String] = [s]; var ges := {s: 1}; var ok := false
		while offen.size() and not ok:
			var k: String = offen.pop_back()
			if sicher.has(k): ok = true; break
			if teile.has(k):
				var t: Dictionary = teile[k]; var u := _stuetze(t.typ, t.i, t.j, t.y, t.r, tot, t.form)
				if u == "!": ok = true; break
				if u != "" and not ges.has(u): ges[u] = 1; offen.append(u)
			elif fest.st[k].bod: ok = true; break
			for n: String in _nachbarn(k): if not tot.has(n) and not ges.has(n): ges[n] = 1; offen.append(n)
		if ok: sicher.merge(ges)
		else: tot.merge(ges)
	var l := tot.keys(); var i := 0
	while i < l.size(): # Möbel und Kisten fallen mit ihrem Boden
		if fest.st.has(l[i]): for o in fest.darauf(l[i]): if not tot.has(o): tot[o] = 1; l.append(o)
		i += 1
	return l
var _st := 0; var _rs := RandomNumberGenerator.new()
func fehlt() -> bool: return _rs.randf() < [0.0, .16, .38][_st]
# --- Netze: Bretter mit Lücken, Rahmen, Streben. Je Form einmal erzeugt.
func netz(t: String, art: String, form: int, auf := false, stufe := 0) -> Array:
	var k := "%s%s%d%s%d" % [t, art, form, auf, stufe]
	if netze.has(k): return netze[k]
	_st = stufe; _rs.seed = hash(t + art) + form; var b := Bauer.new(); var r := RandomNumberGenerator.new(); r.seed = hash("%s%s" % [t, art]); b.ton = Color(.5, r.randf(), .5); var T := G.T; var hz := art == "holz"; var rah := "bauholz" if hz else ("beton" if art == "ziegel" else "metall")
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
					else: _lauf(b, r, art, rah, c, T * .5, q[i][0], G.H * .5, c.y, q[i][1] == 0.0)
		"d": _dach(b, r, art, rah, form)
	var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(b.kol); netze[k] = [b.netz(), f]; return netze[k]
static var _vor: Array = []; static var _vor_i := 0
static func fertig() -> bool: return _vor.size() > 0 and _vor_i >= _vor.size()
func vorbereiten(zahl: int, us := 0) -> void: # Netze aller Editierformen auf Vorrat, damit beim Bauen und Editieren nichts stockt
	if _vor.is_empty(): for ba: String in ARTEN: for bt: String in ["w", "r", "d", "b"]: for bf in (512 if bt == "w" else (25 if bt == "r" else 15)): if bf and Formen.name(bt, bf) != "": _vor.append([bt, ba, bf])
	var t0 := Time.get_ticks_usec()
	while _vor_i < _vor.size() and (zahl > 0 or Time.get_ticks_usec() - t0 < us): var v: Array = _vor[_vor_i]; _vor_i += 1; zahl -= 1; netz(v[0], v[1], v[2])
func _platte(b: Bauer, r: RandomNumberGenerator, art: String, rah: String, c: Vector3, l: float) -> void:
	if art == "holz":
		var x := -l * .5 + .01
		while x < l * .5 - .04:
			var w := minf(r.randf_range(.18, .28), l * .5 - x); var z := r.randfn(0, .012); var hell := Color.WHITE * r.randf_range(.72, 1.0)
			if fehlt(): var kurz := l * _rs.randf_range(.15, .4); b.box("bauholz", c + Vector3(x + w * .5, .01, -l * .5 + kurz * .5), Vector3(w - .02, .045, kurz), Basis(Vector3.RIGHT, .05), 2, 0, false, hell)
			else: b.box("bauholz", c + Vector3(x + w * .5, .02, z), Vector3(w - .02, .045, l - .02), Basis.IDENTITY, 2, 0, false, hell)
			x += w
	else: _brocken(b, "ziegelwand" if art == "ziegel" else "rostblech", c, Vector3(l - .01, .1, l - .01), Basis.IDENTITY)
	for q: float in [-l * .5 + .08, 0.0, l * .5 - .08]: b.box(rah, c + Vector3(0, -.08, q), Vector3(l - .01, .14, .12), Basis.IDENTITY, 0)
	b.kbox(c + Vector3(0, -.05, 0), Vector3(l, .2, l))
func _brocken(b: Bauer, ma: String, c: Vector3, g: Vector3, bs: Basis) -> void: # Platte; beschädigt in Stücken mit Löchern
	if _st == 0: b.box(ma, c, g, bs, 2); return
	var n := 6 if g.x > 3 else 3; var q := Vector3(g.x / n, g.y, g.z / n)
	for i in n: for j in n: if not fehlt(): b.box(ma, c + bs * Vector3((i + .5) * q.x - g.x * .5, 0, (j + .5) * q.z - g.z * .5), q, bs, 2)
func _lauf(b: Bauer, r: RandomNumberGenerator, art: String, rah: String, c: Vector3, l: float, d: int, hoehe: float, y0: float, boden: bool) -> void: # Treppenlauf, steigt in Richtung d
	var D := Basis(Vector3.UP, -d * PI / 2); var P := func(x: float, y: float, z: float) -> Vector3: return Vector3(c.x, y0 + y, c.z) + D * Vector3(x, 0, z)
	var A: Vector3 = P.call(0, .02, l * .5); var E: Vector3 = P.call(0, hoehe + .02, -l * .5); var bs := D * Basis(Vector3.RIGHT, atan2(hoehe, l)); var ln := (E - A).length(); var qx := D * Vector3.RIGHT; var rd := l * .5 - .1
	for s: float in [-1.0, 1.0]: b.balken(rah, A + qx * s * rd + Vector3(0, -.12, 0), E + qx * s * rd + Vector3(0, -.12, 0), .12, .2)
	if art == "holz":
		var u := .12
		while u < ln - .05:
			var m := A.lerp(E, u / ln) + qx * r.randfn(0, .015); var g := Vector3(l - r.randf_range(.02, .12), .05, .23); var dr := bs * Basis(Vector3.UP, r.randfn(0, .008)); var hell := Color.WHITE * r.randf_range(.74, 1.0); u += .315
			if fehlt(): var k := g.x * _rs.randf_range(.15, .4); b.box("bauholz", m + qx * (k - g.x) * .5, Vector3(k, .05, .23), dr, 0, 0, false, hell)
			else: b.box("bauholz", m, g, dr, 0, 0, false, hell)
	else: _brocken(b, "ziegelwand" if art == "ziegel" else "rostblech", (A + E) * .5, Vector3(l - .02, .1, ln), bs)
	var _b := boden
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
			for z in 6: var g := (z + .5) / 6.0; if not fehlt(): b.balken("bauholz", U.lerp(S2, g) + n * .035, V.lerp(S2, g) + n * .035, .24, .03, Color.WHITE * r.randf_range(.74, 1.0))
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
					if hz:
						var u0 := z * Q + (j1 if z else .0); var u1 := e * Q - j2; var bb := br - r.randf_range(.012, .035)
						if fehlt(): # gebrochen: unten und oben bleibt ein Rest stehen
							var k1 := (u1 - u0) * _rs.randf_range(.1, .42); var k2 := (u1 - u0) * _rs.randf_range(.04, .26); b.box("bauholz", Vector3(x, u0 + k1 * .5, ab + .01), Vector3(bb, k1, .038), Basis(Vector3.BACK, dreh + _rs.randfn(0, .05)), 1, 0, false, hell); b.box("bauholz", Vector3(x, u1 - k2 * .5, ab), Vector3(bb, k2, .038), Basis(Vector3.BACK, dreh - .04), 1, 0, false, hell)
						else: b.box("bauholz", Vector3(x, (u0 + u1) * .5, ab), Vector3(bb, u1 - u0, .038), Basis(Vector3.BACK, dreh), 1, 0, false, hell)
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
			if not hz and _st: # beschädigt: einzelne Brocken fehlen
				var nx_ := (e - c) * 4
				for i in nx_:
					for j in 4:
						if fehlt(): continue
						var tg := Vector2(g.x / nx_, Q / 4); var tm := m + Vector3((i + .5) * tg.x - g.x * .5, (j + .5) * tg.y - Q * .5, 0)
						for s: float in [-1.0, 1.0]: b.face(ma, tm + Vector3(-tg.x * .5, -tg.y * .5, s * d * .5), Vector3(tg.x, 0, 0), Vector3(0, tg.y, 0), Vector3(0, 0, s), Vector2(tm.x - tg.x * .5 - (m.x - g.x * .5) + m.x, -m.y - (tm.y - m.y + Q * .5 - tg.y * .5)))
						for s: float in [-1.0, 1.0]: b.face(ma, tm + Vector3(s * tg.x * .5, -tg.y * .5, -d * .5), Vector3(0, 0, d), Vector3(0, tg.y, 0), Vector3(s, 0, 0)); b.face(ma, tm + Vector3(-tg.x * .5, s * tg.y * .5, -d * .5), Vector3(tg.x, 0, 0), Vector3(0, 0, d), Vector3(0, s, 0))
			elif not hz: for s: float in [-1.0, 1.0]: b.face(ma, m + Vector3(-g.x * .5, -g.y * .5, s * d * .5), Vector3(g.x, 0, 0), Vector3(0, g.y, 0), Vector3(0, 0, s), Vector2(m.x, -m.y))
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
