class_name Haus
# Häuser auf dem Baugitter. Wände je Zelle: w zu, f Fenster, d Tür, t Tor, b Bandfenster, o offen
const T := G.T
const H := G.H
const D := G.D
var b := Bauer.new()
var ort: Vector3; var nx: int; var nz: int; var et: int; var typ: String
var licht_f: Array = []   # Fenster/Türen: [Mitte, Normale nach innen, Fläche]
var fern := Bauer.new()     # dunkle Flächen hinter Öffnungen, wenn das Innenleben ausgeblendet ist
var requ: Array = []      # [Name, Transform3D, Licht]
var beute: Array = []     # Plätze für Ausrüstung
var rng := RandomNumberGenerator.new()
var wand: String; var dach: String; var innen := "innen"; var boden := "dielen"
var loch := Rect2(); var hat_treppe := false
var nr := 0; var gi := 0; var gj := 0; var stk := {}   # Stücke: Name -> {typ, i, j, y, r, art, hp, tor, kanten, bod}
func _stk(k: String, d: Dictionary) -> void: # ab hier alles diesem Stück zuordnen
	if d.size() and not stk.has(k): stk[k] = d
	b.marke(k); fern.marke(k)
func _raster(t: String, i: int, j: int, y: int, r: int, art: String, hp: float, tor := false) -> String:
	var k := "H%d:%s" % [nr, Bauten.schl(t, i, j, y, r)]; _stk(k, {typ = t, i = i, j = j, y = y, r = r, art = art, hp = hp, tor = tor, kanten = Bauten.kanten(t, i, j, y, r), bod = y == 0}); return k
func _wk(si: String, k: int, e: int) -> Array: return [gi + (k if si in "ns" else (0 if si == "w" else nx)), gj + (k if si in "wo" else (0 if si == "n" else nz)), e * 6, 0 if si in "ns" else 1]
func _bk(x: float, z: float, e: int) -> void: # zum Boden unter diesem Punkt
	b.marke("H%d:%s" % [nr, Bauten.schl("b", gi + clampi(floori(x / T), 0, nx - 1), gj + clampi(floori(z / T), 0, nz - 1), e * 6, 0)])
static func kopie(v: Haus, i: int, j: int, n: int) -> Haus: # gleiche Bauart an anderer Stelle: nur Orte verschieben
	var h := Haus.new(v.typ, i, j, 0, 100 + n * 7, true); var o := h.ort - v.ort; h.hat_treppe = v.hat_treppe; h.loch = v.loch; h.innen = v.innen; h.boden = v.boden
	for q: Array in v.licht_f: h.licht_f.append([q[0] + o, q[1], q[2]])
	for q: Array in v.tueren: h.tueren.append([q[0] + o, q[1] + o])
	for q: Array in v.kisten: h.kisten.append([q[0] + o, q[1]])
	for q: Vector3 in v.beute: h.beute.append(q + o)
	for q: Array in v.requ: h.requ.append([q[0], Transform3D((q[1] as Transform3D).basis, (q[1] as Transform3D).origin + o), q[2]])
	return h
func _init(t: String, i: int, j: int, drehung: int, seed_: int, leer := false) -> void:
	typ = t; rng.seed = seed_; ort = Vector3(i * T, 0, j * T); nr = (seed_ - 100) / 7; gi = i; gj = j
	var spec: Dictionary = {
		dorfhaus = [3, 2, 2, "putz", "ziegeldach"], backstein = [3, 2, 2, "ziegelwand", "ziegeldach"], blechhaus = [3, 2, 2, "putz2", "dachblech"], kate = [2, 2, 1, "putz", "dachblech"], huette = [2, 1, 1, "putz2", "graudach"], kontor = [3, 3, 2, "ziegelwand", "flach"], flach = [3, 2, 1, "putz", "flach"], halle = [3, 5, 2, "rostblech", "dachblech"], lager = [3, 4, 2, "ziegelwand", "dachblech"], schuppen = [1, 2, 1, "rostblech", "dachblech"]}
	var s: Array = spec[t]; nx = s[0]; nz = s[1]; et = s[2]; wand = s[3]; dach = s[4]; if leer: return
	var hallig := t in ["halle", "lager", "schuppen"]
	if t in ["halle", "schuppen"]: innen = "rostblech_i"
	if hallig or t == "flach": boden = "betonboden"
	b.licht = _licht; b.ton = Color(.5, rng.randf(), .5)
	var W := nx * T; var L := nz * T; var tuer_x := drehung % 2
	# Wandplan: Nord(-z), Süd(+z), West(-x), Ost(+x)
	var plan := []
	for e in et:
		var r := {}
		for si: String in "nswo":
			var n := nx if si in "ns" else nz; var z := ""
			for k in n:
				if hallig: z += ("b" if e == 1 or t == "schuppen" else "w")
				else: z += "f" if rng.randf() < .8 else "w"
			r[si] = z
		plan.append(r)
	var vorn := "n" if drehung == 0 else ("s" if drehung == 2 else ("w" if drehung == 3 else "o")); var hint := {n = "s", s = "n", w = "o", o = "w"}[vorn] as String
	var p0: Dictionary = plan[0]
	if t == "halle" or t == "lager": p0["n"] = "wtw"; p0["s"] = "wtw"; p0["w"][1] = "d"; p0["o"][nz - 2] = "d"
	else:
		var n1 := (p0[vorn] as String).length(); p0[vorn][n1 / 2 if n1 != 2 else tuer_x] = "d"; p0[hint][0 if n1 > 1 else 0] = "d"
	if t == "schuppen": p0["n"] = "d"; p0["s"] = "w"
	# Lichtquellen sammeln
	for e in et:
		for si: String in "nswo":
			for k in (plan[e][si] as String).length():
				var a: String = plan[e][si][k]
				if a in "wo": continue
				var q := _seite(si, k); var g := {f = 2.2, d = 4.4, t = 14.0, b = 4.6}[a] as float; var hy := {f = 1.92, d = 1.28, t = 1.92, b = 2.9}[a] as float
				licht_f.append([ort + q[0] + Vector3(0, e * H + hy, 0) + q[2] * D * .5, q[2], g])
	# Treppe mit Podest
	if et == 2 and not hallig: hat_treppe = true; loch = Rect2(W - .15 - 2.62, .15, 2.62, 4.62)
	for e in et:
		for si: String in "nswo":
			for k in (plan[e][si] as String).length(): _wand(si, k, e, plan[e][si][k], (plan[e][si] as String).length())
	b.marke(""); _decken(W, L, hallig)
	if t == "halle" or t == "lager" or t == "schuppen": _satteldach(W, L, s[4], .30 if t != "schuppen" else .2, hallig)
	elif s[4] == "flach": pass
	else: _satteldach(W, L, s[4], .5, false)
	if hat_treppe: _treppe(Vector3(loch.position.x, 0, loch.position.y))
	if nx == 3 and not hallig: _trennwand(W, L)
	if hallig: _halleninneres(W, L)
	for si: String in "nswo": # Haustüren für die Wege der Bots: [davor, dahinter]
		for k in (plan[0][si] as String).length():
			if plan[0][si][k] in "dt": var q := _seite(si, k); tueren.append([ort + q[0] - q[2] * 1.7, ort + q[0] + q[2] * 1.3])
	_einrichten(W, L, hallig, plan); _stk("", {}); _kistenplaetze(W, L, hallig, plan)
var kisten: Array = []; var tueren: Array = []
func _kistenplaetze(W: float, L: float, hallig: bool, plan: Array) -> void: # sinnvolle Ecken: an der Wand, frei, nicht vor Tür oder Treppe
	var n := 3 if typ in ["halle", "lager"] else (2 if typ in ["kontor", "dorfhaus", "backstein", "blechhaus"] else 1); var r := RandomNumberGenerator.new(); r.seed = nr * 131 + 5
	for q in n:
		var e := 0 if hallig else (q % et); var y := e * H + G.OB; var best := -1e9; var bp := Vector3.ZERO; var bw := 0.0
		for v in 40:
			var si: String = "nswo"[r.randi() % 4]; var len := (plan[e][si] as String).length(); var k := r.randi() % len; if plan[e][si][k] in "dt": continue
			var s := _seite(si, k); var quer := absf((s[1] as Vector3).x) > .5; var p: Vector3 = s[0] + (s[2] as Vector3) * (D * .5 + .50) + (s[1] as Vector3) * r.randf_range(-1.8, 1.8); var ql := p.x if quer else p.z; if ql < 1.05 or ql > (W if quer else L) - 1.05: continue # Rücken zur Wand, Ecken frei
			var vorn: Vector3 = p + (s[2] as Vector3) * 1.3; if vorn.x < .5 or vorn.z < .5 or vorn.x > W - .5 or vorn.z > L - .5: continue
			if hat_treppe and (loch.grow(1.2).has_point(Vector2(p.x, p.z)) or loch.has_point(Vector2(vorn.x, vorn.z))) or nx == 3 and not hallig and absf(p.x - T) < 1.2: continue
			if typ in ["halle", "lager"] and p.x > W - 3.6 and absf(p.z - L * .5) < 3.6: continue
			var frei := 9.0; for z: Array in requ: var o: Vector3 = (z[1] as Transform3D).origin - ort; if absf(o.y - y) < 1.5: frei = minf(frei, minf(Vector2(o.x - p.x, o.z - p.z).length(), Vector2(o.x - vorn.x, o.z - vorn.z).length() + .35))
			for z: Array in kisten: var o: Vector3 = (z[0] as Vector3) - ort; if absf(o.y - y) < 1.5: frei = minf(frei, Vector2(o.x - p.x, o.z - p.z).length() * .3)
			if frei > best: best = frei; bp = Vector3(p.x, y, p.z); bw = atan2((s[2] as Vector3).x, (s[2] as Vector3).z)
		if best > 1.05: kisten.append([ort + bp, bw])
func _seite(si: String, k: int) -> Array: # [Mitte Unterkante, Richtung entlang, Normale nach innen]
	match si:
		"n": return [Vector3((k + .5) * T, 0, 0), Vector3.RIGHT, Vector3(0, 0, 1)]
		"s": return [Vector3((k + .5) * T, 0, nz * T), Vector3.RIGHT, Vector3(0, 0, -1)]
		"w": return [Vector3(0, 0, (k + .5) * T), Vector3.BACK, Vector3(1, 0, 0)]
	return [Vector3(nx * T, 0, (k + .5) * T), Vector3.BACK, Vector3(-1, 0, 0)]
func _drin(p: Vector3) -> bool: return p.x > ort.x + .02 and p.x < ort.x + nx * T - .02 and p.z > ort.z + .02 and p.z < ort.z + nz * T - .02 and p.y < et * H - .05
func _licht(p: Vector3, n: Vector3) -> float:
	var q := p + n * .12
	if not _drin(q): # außen: Kontaktschatten am Boden und unter dem Dachüberstand
		return clampf(.50 + p.y * .55, .5, 1.0) * (1.0 if n.y > -.5 else .55)
	return raum(q, n)
func raum(p: Vector3, n := Vector3.ZERO) -> float:
	var s := .17; var e := floori(p.y / H)
	for l: Array in licht_f:
		var w: Vector3 = l[0]; var d := w - p; var r2 := d.length_squared() + .7; var gl := floori(w.y / H) == e
		if not gl and not (typ in ["halle", "lager"]) and not (hat_treppe and loch.grow(1.5).has_point(Vector2(p.x - ort.x, p.z - ort.z))): continue
		var u := d / sqrt(r2); var c := maxf(-u.dot(l[1]), 0.0); var f := maxf(u.dot(n), 0.0) * .8 + .2 if n != Vector3.ZERO else .6
		s += l[2] * c * f / (r2 * 1.15) * (1.0 if gl else .35)
	# Raumecken dunkler
	var y := fposmod(p.y, H); var k := minf(minf(p.x - ort.x, ort.x + nx * T - p.x), minf(p.z - ort.z, ort.z + nz * T - p.z)); s *= lerpf(.62, 1.0, smoothstep(.1, 1.1, k)) * lerpf(.72, 1.0, smoothstep(0, .8, y)) * lerpf(.75, 1.0, smoothstep(0, .7, H - y))
	return clampf(pow(s, .8), .10, .95)
func _wand(si: String, k: int, e: int, art: String, n: int) -> void:
	if art == "o": return
	var gk := _wk(si, k, e); var stoff := "metall" if wand == "rostblech" else "ziegel"; _raster("w", gk[0], gk[1], gk[2], gk[3], stoff, 320.0 if stoff == "metall" else 300.0, art in "dt")
	var q := _seite(si, k); var m: Vector3 = ort + q[0] + Vector3(0, e * H, 0); var r: Vector3 = q[1]; var inn: Vector3 = q[2]; var aus := -inn; var y0 := -.6 if e == 0 else 0.0; var h := T * .5
	var o := Rect2() # Öffnung entlang/hoch
	match art:
		"f": o = Rect2(-.8535, 1.28, 1.707, 1.28)
		"d": o = Rect2(-.8535, .0, 1.707, 2.56)
		"t": o = Rect2(-2.0, .0, 4.0, 3.55)
		"b": o = Rect2(-1.95, 2.3, 3.9, .95)
	var teile: Array[Rect2] = []
	if o.size.x == 0: teile = [Rect2(-h, y0, T, H - y0)]
	else:
		teile = [Rect2(-h, y0, o.position.x + h, H - y0), Rect2(o.end.x, y0, h - o.end.x, H - y0), Rect2(o.position.x, o.end.y, o.size.x, H - o.end.y)]
		if o.position.y > y0: teile.append(Rect2(o.position.x, y0, o.size.x, o.position.y - y0))
	b.ton.r = .5
	if e == 0: # Sockel je Wandfeld
		var s0 := -h - (.19 if k == 0 else 0.0); var s1 := h + (.19 if k == n - 1 else 0.0); b.face("beton", m + aus * .19 + r * s0 + Vector3(0, -.6, 0), r * (s1 - s0), Vector3(0, .85, 0), aus, Vector2(k * T, 0), 4)
	for s: float in [-1.0, 1.0]: b.face(wand, m + r * s * h - inn * D * .5 + Vector3(0, y0, 0), inn * D, Vector3(0, H - y0, 0), r * s) # Stirnseiten, sichtbar wenn das Nachbarfeld fehlt
	b.face(wand, m - r * h - inn * D * .5 + Vector3(0, H, 0), r * T, inn * D, Vector3.UP); if e > 0: b.face(wand, m - r * h - inn * D * .5, r * T, inn * D, Vector3.DOWN)
	var ecke := D * .5
	for t: Rect2 in teile:
		if t.size.x <= .001 or t.size.y <= .001: continue
		b.kbox(m + r * t.get_center().x + Vector3(0, t.get_center().y, 0), Vector3(t.size.x if r.x > .5 else D, t.size.y, D if r.x > .5 else t.size.x))
		for a in 2: # 0 außen, 1 innen
			var x0 := t.position.x; var x1 := t.end.x
			if absf(x0 + h) < .01 and k == 0: x0 += -ecke if a == 0 else ecke
			if absf(x1 - h) < .01 and k == n - 1: x1 += ecke if a == 0 else -ecke
			var nn := aus if a == 0 else inn; var yy := t.position.y; var hh := t.size.y
			if a == 1 and e == 0: yy = maxf(yy, 0.0); hh = t.end.y - yy
			if hh <= 0: continue
			var schaden := .5 + (.16 if yy < .1 else 0.0)
			var c := b.ton; c.r = schaden
			b.face(wand if a == 0 else innen, m + r * x0 + nn * D * .5 + Vector3(0, yy, 0), r * (x1 - x0), Vector3(0, hh, 0), nn, Vector2(k * T + x0 + (17.0 if si in "wo" else 0.0) + (9.0 if a else 0.0), -(e * H + yy)), maxi(1, ceili((x1 - x0) / .9)), maxi(1, ceili(hh / .9)), c)
	if o.size.x > 0:
		_leibung(m, r, inn, o, art, si); fern.face("loch", m + r * o.position.x + inn * .12 + Vector3(0, o.position.y, 0), r * o.size.x, Vector3(0, o.size.y, 0), aus)
func _leibung(m: Vector3, r: Vector3, inn: Vector3, o: Rect2, art: String, _si: String) -> void:
	var mt := wand if typ != "halle" and typ != "schuppen" else "metall"; var z := inn * D * .5; var a := m + r * o.position.x + Vector3(0, o.position.y, 0); var c := m + r * o.end.x + Vector3(0, o.position.y, 0); var up := Vector3(0, o.size.y, 0)
	b.face(mt, a - z, z * 2, up, r); b.face(mt, c - z, z * 2, up, -r); b.face(mt, a - z + up, z * 2, r * o.size.x, Vector3.DOWN); b.face(mt if art != "d" else boden, a - z, z * 2, r * o.size.x, Vector3.UP)
	var fr := "weissholz" if typ != "halle" and typ != "schuppen" and typ != "lager" else "metall"; var w := .075; var tief := -inn * .04; var bs := Basis(r, Vector3.UP, r.cross(Vector3.UP)); var mi := m + r * o.get_center().x + Vector3(0, o.get_center().y, 0) + tief; var g := o.size
	if art == "t":
		for s: float in [-1.0, 1.0]: b.box("metall", mi + r * s * (g.x * .5 + .02), Vector3(.12, g.y, D + .1), bs); b.box("rostblech", mi + r * s * (g.x * .5 + 1.02) - inn * (.24), Vector3(2.0, g.y + .1, .05), bs, 1, 0, true)
		b.box("metall", mi - inn * .24 + Vector3(0, g.y * .5 + .12, 0), Vector3(T + 3.0, .1, .08), bs, 0); return
	# Rahmen
	for s: float in [-1.0, 1.0]: b.box(fr, mi + r * s * (g.x * .5 - w * .5), Vector3(w, g.y, .12), bs)
	b.box(fr, mi + Vector3(0, g.y * .5 - w * .5, 0), Vector3(g.x - w * 2, w, .12), bs, 0)
	if art == "d": # Zarge steht auf beiden Seiten vor
		for d2: float in [-1.0, 1.0]:
			var v := inn * d2 * (D * .5 + .012) - tief
			for s: float in [-1.0, 1.0]: b.box(fr, mi + v + r * s * (g.x * .5 + .05), Vector3(.12, g.y + .1, .03), bs)
			b.box(fr, mi + v + Vector3(0, g.y * .5 + .06, 0), Vector3(g.x + .22, .13, .03), bs, 0)
		if typ in ["dorfhaus", "backstein", "blechhaus", "kontor", "flach"]: # Vordach und Stufe
			b.box("dachblech" if typ != "kontor" else "beton", mi - inn * .62 + Vector3(0, g.y * .5 + .42, 0), Vector3(g.x + .9, .07, 1.0), Basis(bs.x, bs.y, bs.z) * Basis(Vector3.RIGHT, .14 if bs.z.dot(inn) < 0 else -.14), 2)
		b.box("beton", mi - inn * .62 + Vector3(0, -g.y * .5 - .12, 0), Vector3(g.x + .5, .26, .95), bs, 0, 0, false); return
	b.box(fr, mi + Vector3(0, -g.y * .5 + w * .5, 0), Vector3(g.x - w * 2, w, .12), bs, 0)
	if art == "f":
		b.box(fr, mi, Vector3(.06, g.y - w * 2, .08), bs); b.box(fr, mi + Vector3(0, g.y * .16, 0), Vector3(g.x - w * 2, .05, .07), bs, 0)
		b.box("beton" if fr == "metall" else fr, mi - tief + inn * (D * .5 + .05) + Vector3(0, -g.y * .5 - .02, 0), Vector3(g.x + .2, .05, .2), bs, 0); b.box("beton", mi - tief - inn * (D * .5 + .04) + Vector3(0, -g.y * .5 - .03, 0), Vector3(g.x + .2, .07, .16), bs, 0)
		for sx in 2:
			for sy in 2:
				if rng.randf() < .45: b.box("glas", mi + r * (sx - .5) * (g.x * .5) + Vector3(0, .43 if sy else -.22, 0), Vector3(g.x * .44, .36 if sy else .78, .008), bs, 1, 0b1111)
	else:
		for i in range(1, 6): b.box(fr, mi + r * (-g.x * .5 + g.x * i / 6.0), Vector3(.045, g.y - w, .05), bs)
		b.box(fr, mi, Vector3(g.x - w * 2, .045, .05), bs, 0)
		for i in 6:
			for y in 2:
				if rng.randf() < .4: b.box("glas", mi + r * (-g.x * .5 + g.x * (i + .5) / 6.0) + Vector3(0, (y - .5) * g.y * .48, 0), Vector3(g.x / 6.0 - .05, g.y * .44, .008), bs, 1, 0b1111)
func _decken(W: float, L: float, hallig: bool) -> void:
	var q := T / 4.0; var fl: bool = typ in ["kontor", "flach"]
	for e in range(0, 1 if hallig else et + 1):
		var holzig := e > 0 or boden == "dielen"; var ma := boden if e == 0 or boden == "dielen" else "dielen"
		for ci in nx:
			for cj in nz:
				_raster("b", gi + ci, gj + cj, e * 6, 0, "holz" if holzig else "ziegel", 250.0); var zr := Rect2(ci * T, cj * T, T, T); var offen := e == 1 and hat_treppe and loch.intersects(zr)
				for i in 4:
					for j in 4:
						var r := Rect2(ci * T + i * q, cj * T + j * q, q, q); var st: Array[Rect2] = [r]
						if offen and loch.intersects(r): st = _schnitt(r, loch)
						for s: Rect2 in st:
							var o := ort + Vector3(s.position.x, e * H, s.position.y); var uv := s.position
							b.ton.r = .5 + .2 * smoothstep(1.6, .2, minf(minf(s.get_center().x, W - s.get_center().x), minf(s.get_center().y, L - s.get_center().y)))
							b.face(ma, o + Vector3(0, G.OB, 0), Vector3(s.size.x, 0, 0), Vector3(0, 0, s.size.y), Vector3.UP, Vector2(uv.x, -uv.y), 1, 1)
							if e > 0:
								b.ton.r = .5; b.face("decke", o + Vector3(0, -G.UB, 0), Vector3(s.size.x, 0, 0), Vector3(0, 0, s.size.y), Vector3.DOWN, Vector2(uv.x, -uv.y))
								if offen: b.kbox(o + Vector3(s.size.x * .5, (G.OB - G.UB) * .5, s.size.y * .5), Vector3(s.size.x, G.OB + G.UB, s.size.y))
				var c := ort + Vector3((ci + .5) * T, e * H, (cj + .5) * T)
				if e == 0: b.kbox(c + Vector3(0, -.27, 0), Vector3(T, .66, T))
				elif not offen: b.kbox(c + Vector3(0, (G.OB - G.UB) * .5, 0), Vector3(T, G.OB + G.UB, T))
				if e > 0: # Schnittkanten der Decke
					for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
						var qr := Vector3.UP.cross(d); var mk := c + d * T * .5
						if not (offen and loch.grow(-.05).intersects(Rect2(mk.x - ort.x - absf(qr.x) * T * .5 - .01, mk.z - ort.z - absf(qr.z) * T * .5 - .01, absf(qr.x) * T + .02, absf(qr.z) * T + .02))): b.face("holz", mk - qr * T * .5 + Vector3(0, -G.UB, 0), qr * T, Vector3(0, G.OB + G.UB, 0), d)
				if fl and e == et: _flachdach(W, L, ci, cj)
static func _schnitt(r: Rect2, l: Rect2) -> Array[Rect2]:
	var a: Array[Rect2] = []; var i := r.intersection(l)
	if i.position.x > r.position.x + .001: a.append(Rect2(r.position, Vector2(i.position.x - r.position.x, r.size.y)))
	if i.end.x < r.end.x - .001: a.append(Rect2(i.end.x, r.position.y, r.end.x - i.end.x, r.size.y))
	if i.position.y > r.position.y + .001: a.append(Rect2(i.position.x, r.position.y, i.size.x, i.position.y - r.position.y))
	if i.end.y < r.end.y - .001: a.append(Rect2(i.position.x, i.end.y, i.size.x, r.end.y - i.end.y))
	return a
# Zweiläufige Treppe: Antritt vorn (+z) links, Podest hinten, zweiter Lauf zurück. 2 x 8 Stufen zu 24 cm
func _pfosten(m: Vector3, h: float) -> void: # Treppenpfosten: Schaft, Sockel, Halsring und Kopfplatte
	var f := Color(.88, .82, .73) * rng.randf_range(.9, 1.08); b.box("holz", m, Vector3(.13, h, .13), Basis.IDENTITY, 1, 0, false, f); b.box("holz", m + Vector3(0, -h * .5 + .11, 0), Vector3(.165, .22, .165), Basis.IDENTITY, 1, 0, false, f); b.box("holz#", m + Vector3(0, h * .5 - .13, 0), Vector3(.155, .03, .155), Basis.IDENTITY, 1, 0, false, f); b.box("holz", m + Vector3(0, h * .5 + .02, 0), Vector3(.185, .045, .185), Basis.IDENTITY, 0, 0, false, f); b.box("holz#", m + Vector3(0, h * .5 + .055, 0), Vector3(.12, .035, .12), Basis.IDENTITY, 0, 0, false, f)
func _treppe(p0: Vector3) -> void:
	_stk("H%d:T" % nr, {typ = "T", i = gi, j = gj, y = 0, r = 0, art = "holz", hp = 300.0, tor = false, kanten = [], bod = true})
	var x9 := loch.position.x; var z9 := loch.end.y; b.box("holz", ort + Vector3(x9 - .04, H - .03, loch.get_center().y), Vector3(.1, .34, loch.size.y), Basis.IDENTITY, 2); b.box("holz", ort + Vector3(loch.get_center().x, H - .03, z9 + .04), Vector3(loch.size.x, .34, .1), Basis.IDENTITY, 0)
	var o := ort + p0; var bw := 1.24; var n := 8; var au := .37; var st := H * .5 / n; var pod := 1.40; var z0 := pod; var lauf := n * au
	for l in 2:
		var x := bw * .5 + l * (bw + .1); var yb := l * H * .5 + G.OB
		for i in n:
			var z := z0 + (lauf - (i + .5) * au if l == 0 else (i + .5) * au); var y := yb + (i + 1) * st; var ri := 1.0 if l == 0 else -1.0
			b.box("altholz" if false else "holz", o + Vector3(x, y - .022, z + ri * .015), Vector3(bw + .02, .05, au + .055), Basis(Vector3.UP, rng.randfn(0, .006)), 0, 0, false, Color(1.0, .95, .86) * rng.randf_range(.82, 1.12)); b.box("holz#", o + Vector3(x, y - .058, z + ri * (au * .5 + .012)), Vector3(bw - .05, .03, .03), Basis.IDENTITY, 0, 0, false, Color(.62, .58, .52))
			b.box("holz", o + Vector3(x, y - st * .5 - .02, z + ri * (au * .5 - .02)), Vector3(bw - .04, st, .025), Basis.IDENTITY, 0, 0, false, Color(.60, .55, .49) * rng.randf_range(.85, 1.1))
		var za := z0 + (lauf if l == 0 else 0.0); var ze := z0 + (0.0 if l == 0 else lauf); var A := o + Vector3(x, yb + .02, za); var E := o + Vector3(x, yb + H * .5 + .02, ze)
		for s: float in [-1.0, 1.0]: b.balken("holz", A + Vector3(s * (bw * .5 - .025), -.04, 0), E + Vector3(s * (bw * .5 - .025), -.04, 0), .075, .38, Color(.78, .73, .66)); b.balken("holz#", A + Vector3(s * (bw * .5 + .012), .135, 0), E + Vector3(s * (bw * .5 + .012), .135, 0), .035, .05, Color(.95, .9, .8))
		for br in 6: b.balken("holz", A + Vector3((br - 2.5) * (bw - .08) / 6.0, -.215, 0), E + Vector3((br - 2.5) * (bw - .08) / 6.0, -.215, 0), (bw - .08) / 6.0 - .008, .03, Color(.80, .74, .66) * rng.randf_range(.8, 1.12))
		var m := (A + E) * .5; var ln := (E - A).length(); var bs := Basis(Vector3.RIGHT, atan2(H * .5, lauf) * (1.0 if l == 0 else -1.0)); b.kbox(m + bs * Vector3(0, -.055, 0), Vector3(bw, .15, ln + .1), bs)
		# Geländer an der Innenseite, beim ersten Lauf auch außen
		for s: float in ([-1.0, 1.0] if l == 0 else [-1.0]):
			var gx := x + s * (bw * .5 - .04); var u := Vector3(gx, 0, 0); var hh := .95
			for i in n * 2 + 4: var f := (i + .5) / (n * 2.0 + 4.0); var pz := lerpf(za, ze, f); var py := yb + f * H * .5; b.box("holz", o + u + Vector3(0, py + hh * .5, pz), Vector3(.042, hh, .042), Basis.IDENTITY, 1, 0, false, Color(.92, .86, .76) * rng.randf_range(.85, 1.1))
			b.balken("holz", o + u + Vector3(0, yb + hh, za), o + u + Vector3(0, yb + H * .5 + hh, ze), .095, .07, Color(1.05, .98, .86)); b.balken("holz#", o + u + Vector3(0, yb + hh - .055, za), o + u + Vector3(0, yb + H * .5 + hh - .055, ze), .06, .045, Color(.8, .75, .66))
			for pf: Array in [[yb + .60, za, 1.28], [yb + H * .5 + .52, ze, 1.34]]: _pfosten(o + u + Vector3(0, pf[0], pf[1]), pf[2])
	var py := H * .5 + G.OB; var pb := bw * 2 + .1
	b.box("holz", o + Vector3(pb * .5, py - .03, pod * .5), Vector3(pb, .06, pod), Basis.IDENTITY, 0, 0, true, Color(1.15, 1.1, 1.0)); b.box("holz", o + Vector3(pb * .5, py - .2, pod - .04), Vector3(pb, .28, .07), Basis.IDENTITY, 0)
	for x: float in [.07, bw + .05, pb - .07]: b.box("holz", o + Vector3(x, py * .5 - .1, pod - .06), Vector3(.15, py - .1, .15), Basis.IDENTITY, 1, 0, false, Color(.8, .75, .68))
	_r("wooden_crate_02", p0 + Vector3(bw + .1 + bw * .5, .0, pod * .5), rng.randf_range(-.1, .1))
	# Brüstung um das Treppenauge
	var yy := H + G.OB; var L := loch.size.y; var x1 := -.06; var zz := L + .04
	for a: Array in [[Vector3(x1, yy, .1), Vector3(x1, yy, zz)], [Vector3(x1, yy, zz), Vector3(bw + .06, yy, zz)]]:
		var P: Vector3 = o + a[0]; var Q: Vector3 = o + a[1]; var c := int((Q - P).length() / .15)
		for i in c: b.box("holz", P.lerp(Q, (i + .5) / c) + Vector3(0, .46, 0), Vector3(.042, .92, .042), Basis.IDENTITY, 1, 0, false, Color(.92, .86, .76) * rng.randf_range(.85, 1.1))
		b.balken("holz", P + Vector3(0, .94, 0), Q + Vector3(0, .94, 0), .095, .07, Color(1.05, .98, .86)); _pfosten(Q + Vector3(0, .56, 0), 1.18); b.kbox((P + Q) * .5 + Vector3(0, .5, 0), Vector3(absf(P.x - Q.x) + .06, 1.0, absf(P.z - Q.z) + .06))
	if rng.randf() < .8: # Sandsäcke neben dem Antritt, Kisten unter dem Podest
		for i in 9: _r("sack", Vector3(p0.x - .42 + rng.randf_range(-.05, .05), G.OB + .06 + (i / 3) * .13, p0.z + 2.2 + (i % 3) * .55 + (i / 3) * .12), PI / 2 + rng.randf_range(-.15, .15))
	_r("wooden_military_crate", p0 + Vector3(.75, G.OB, .45), .1); _r("ammo_box", p0 + Vector3(.7, G.OB + .46, .4), .7); _r("metal_jerrycan_green", p0 + Vector3(1.75, G.OB, .4), .4)
func _trennwand(W: float, _L: float) -> void: # Querwand mit Türöffnung
	var x := T; var bs := Basis(Vector3.UP, PI / 2)
	for e in et:
		for j in nz:
			var y := e * H; var c := ort + Vector3(x, y, (j + .5) * T); var tuer := j == (nz - 1 if e == 0 else 0); var h := H - G.UB - G.OB; var d := .16
			_raster("w", gi + 1, gj + j, e * 6, 1, "ziegel", 200.0, tuer); var teile: Array[Rect2] = [Rect2(-T * .5, G.OB, T, h)]
			if tuer: teile = [Rect2(-T * .5, G.OB, T * .5 - .55, h), Rect2(.55, G.OB, T * .5 - .55, h), Rect2(-.55, 2.3, 1.1, h - 2.3 + G.OB)]
			for t: Rect2 in teile:
				b.kbox(c + Vector3(0, t.get_center().y, t.get_center().x), Vector3(d, t.size.y, t.size.x))
				for s: float in [-1.0, 1.0]: b.ton.r = .56; b.face(innen, c + Vector3(s * d * .5, t.position.y, t.position.x), Vector3(0, 0, t.size.x), Vector3(0, t.size.y, 0), Vector3(s, 0, 0), Vector2(40 * s + j * T + t.position.x, -y - t.position.y), maxi(1, ceili(t.size.x / .9)), maxi(1, ceili(t.size.y / .9)))
			b.ton.r = .5
			if tuer:
				for s: float in [-1.0, 1.0]: b.box("weissholz", c + Vector3(0, 1.18, s * .55), Vector3(.09, 2.3, d + .07), bs)
				b.box("weissholz", c + Vector3(0, 2.33, 0), Vector3(1.2, .1, d + .07), bs, 0)
	var _u := W
func _satteldach(W: float, L: float, mt: String, neig: float, offen: bool) -> void: # je Feld und Seite ein eigenes Stück
	var y := et * H; var quer := W >= L and not (typ in ["halle", "lager"]) # First entlang x bei breiten Häusern
	var sp := L if quer else W; var lg := W if quer else L; var u := .45; var hh := sp * .5 * neig; var wk := atan(neig); var sl := (sp * .5 + u) / cos(wk); var gr := G.OB + .02; var n9 := nx if quer else nz; var stoff := "metall" if mt == "dachblech" else "ziegel"
	var X := Vector3.RIGHT if quer else Vector3.BACK; var Z := Vector3.BACK if quer else Vector3.RIGHT; var mi := ort + Vector3(W * .5, y + gr, L * .5); var kamin := int(.72 * n9)
	for si in 2:
		var s := 1.0 if si else -1.0; var first := mi + Vector3(0, hh, 0); var ab := (Z * s * cos(wk) + Vector3.DOWN * sin(wk)) * sl; var n := (Z * s * sin(wk) + Vector3.UP * cos(wk)); var bs := Basis(X, n, X.cross(n))
		for q in n9:
			var ka: Array[Vector3i] = [Vector3i(2 * (gi + q) + 1, et * 6, 2 * (gj + (nz if si else 0))) if quer else Vector3i(2 * (gi + (nx if si else 0)), et * 6, 2 * (gj + q) + 1), Vector3i(100000 + nr * 100 + q, et * 6, 0)]
			if q > 0: ka.append(Vector3i(200000 + nr * 100 + q, si, 0))
			if q < n9 - 1: ka.append(Vector3i(200000 + nr * 100 + q + 1, si, 0))
			_stk("H%d:D%d%d" % [nr, si, q], {typ = "D", i = gi + (q if quer else 0), j = gj + (0 if quer else q), y = et * 6, r = 0, art = stoff, hp = 220.0, tor = false, kanten = ka, bod = false})
			var x0 := -lg * .5 + q * T - (u if q == 0 else 0.0); var x1 := -lg * .5 + (q + 1) * T + (u if q == n9 - 1 else 0.0); var o := first + X * x0; var br := X * (x1 - x0); var uv := Vector2(x0 + lg * .5 + u, 0) + (Vector2.ZERO if si else Vector2(7, 3))
			b.face(mt, o + n * .1, br, ab, n, uv, 2, 2); b.face("altholz" if not offen else "dachblech_i", o - n * .02, br, ab, -n, uv, 2, 4); b.face("holz", o + ab - n * .02, br, n * .12, ab.normalized())
			for e2: float in [-1.0, 1.0]: b.face("holz", first + X * (x0 if e2 < 0 else x1) - n * .05, ab, n * .15, X * e2)
			b.kbox(o + br * .5 + ab * .5 + n * .04, Vector3(x1 - x0, .12, sl), bs)
			if not offen:
				for i in 6: var xr := -lg * .5 + q * T + (i + .5) * T / 6.0; b.balken("altholz", first + X * xr + ab * .93 - n * .06, first + X * xr + ab - n * .06, .07, .1)
			b.balken(mt, mi + Vector3(0, hh + .1 - si * .01, 0) + X * x0, mi + Vector3(0, hh + .1 - si * .01, 0) + X * x1, .28, .09)
			b.ton.r = .5; b.box(wand, mi + Z * s * sp * .5 + X * (-lg * .5 + (q + .5) * T) + Vector3(0, .02 - gr, 0), (X * T + Z * D).abs() + Vector3(0, .24, 0))
			if si and q == kamin and not offen and typ != "schuppen": var sc := mi + X * lg * .22 + Z * sp * .14 + Vector3(0, hh * .72 + .75, 0); b.box("ziegelwand", sc, Vector3(.62, 1.9, .62), Basis.IDENTITY, 1, 0, true); b.box("beton", sc + Vector3(0, .98, 0), Vector3(.76, .09, .76)); b.box("loch", sc + Vector3(0, 1.03, 0), Vector3(.36, .03, .36))
	for e2: float in [-1.0, 1.0]: # Giebel
		var kg: Array[Vector3i] = []
		for k in (nz if quer else nx): kg.append(Vector3i(2 * (gi + (0 if e2 < 0 else nx)), et * 6, 2 * (gj + k) + 1) if quer else Vector3i(2 * (gi + k) + 1, et * 6, 2 * (gj + (0 if e2 < 0 else nz))))
		_stk("H%d:G%d" % [nr, int(e2 > 0)], {typ = "G", i = gi, j = gj, y = et * 6, r = 0, art = "metall" if wand == "rostblech" else "ziegel", hp = 220.0, tor = false, kanten = kg, bod = false})
		for f: float in [1.0, -1.0]:
			var c := mi + X * e2 * (lg * .5 + D * .5 * f) - Vector3(0, gr, 0); var a := c - Z * (sp * .5 + .15); var d := c + Z * (sp * .5 + .15); var t := c + Vector3(0, hh + gr, 0); b.ton.r = .52
			b.tri(wand if f > 0 else innen, a, d, t, X * e2 * f, Vector2(0, -y), Vector2(sp, -y), Vector2(sp * .5, -y - hh))
			if f > 0 and hh > 1.6 and not offen: b.box("loch", c + Vector3(0, hh * .38, 0), Vector3(.05, .8, .62) if quer else Vector3(.62, .8, .05)); b.box("weissholz", c + Vector3(0, hh * .38, 0) + X * e2 * .03, Vector3(.05, .84, .05) if quer else Vector3(.05, .84, .05)); b.box("weissholz", c + Vector3(0, hh * .38, 0) + X * e2 * .03, Vector3(.05, .05, .66) if quer else Vector3(.66, .05, .05), Basis.IDENTITY, 2 if quer else 0)
		b.kol.append_array(PackedVector3Array([mi + X * e2 * lg * .5 - Z * sp * .5, mi + X * e2 * lg * .5 + Z * sp * .5, mi + X * e2 * lg * .5 + Vector3(0, hh, 0)]))
func _flachdach(W: float, L: float, ci: int, cj: int) -> void: # Dachfläche und Brüstung gehören zum Deckenfeld
	var y := et * H; var c := ort + Vector3((ci + .5) * T, y, (cj + .5) * T); b.face("beton", c + Vector3(-T * .5, G.OB + .01, -T * .5), Vector3(T, 0, 0), Vector3(0, 0, T), Vector3.UP, Vector2(ci * T, -cj * T), 2, 2)
	for a: Array in [[cj == 0, Vector3(0, .32, -T * .5), 0], [cj == nz - 1, Vector3(0, .32, T * .5), 0], [ci == 0, Vector3(-T * .5, .32, 0), 2], [ci == nx - 1, Vector3(T * .5, .32, 0), 2]]:
		if a[0]: var g := Vector3(T + .3, .76, .34) if a[2] == 0 else Vector3(.34, .76, T + .3); b.box(wand, c + a[1], g, Basis.IDENTITY, 1, 0, true); b.box("beton", c + a[1] + Vector3(0, .42 + (.004 if a[2] else 0.0), 0), g * Vector3(1, 0, 1) + Vector3(.1, .1, .1), Basis.IDENTITY, a[2])
	if ci == int(.7 * nx) and cj == nz / 2: b.box("beton", c + Vector3(0, .6, 0), Vector3(1.2, 1.1, 1.4), Basis.IDENTITY, 1, 0, true)
	if ci == 0 and cj == nz - 1: b.rohr("metall", c, c + Vector3(0, 1.6, 0), .09, .09)
	var _u := W + L
func _halleninneres(W: float, L: float) -> void:
	var y := et * H
	for i in nz + 1: # Stahlbinder
		_stk("H%d:B%d" % [nr, i], {typ = "B", i = gi, j = gj + mini(i, nz - 1), y = 0, r = 0, art = "metall", hp = 400.0, tor = false, kanten = [], bod = true})
		var z := clampf(i * T, .3, L - .3); var A := ort + Vector3(.25, 0, z); var B := ort + Vector3(W - .25, 0, z)
		for p: Vector3 in [A, B]: b.box("metall", p + Vector3(0, y * .5, 0), Vector3(.18, y, .22), Basis.IDENTITY, 1, 0, true)
		var hh := W * .5 * .30; var f := ort + Vector3(W * .5, y + hh - .12, z); b.balken("metall", A + Vector3(0, y - .1, 0), B + Vector3(0, y - .1, 0), .1, .16); b.balken("metall", A + Vector3(0, y - .1, 0), f, .1, .16); b.balken("metall", B + Vector3(0, y - .1, 0), f, .1, .16); b.balken("metall", ort + Vector3(W * .5, y - .1, z), f, .07, .07)
		for s: float in [.25, .75]: b.balken("metall", ort + Vector3(W * s, y - .1, z), ort + Vector3(W * .5, y + hh - .2, z), .06, .06)
	for si: String in "wo":
		var p := ort + Vector3(.18 if si == "w" else W - .18, 0, 0)
		for k in nz:
			for h: float in [1.0, 2.15, 3.45, 5.8]:
				var gk := _wk(si, k, int(h / H)); b.marke("H%d:%s" % [nr, Bauten.schl("w", gk[0], gk[1], gk[2], gk[3])])
				if h / H < et: b.balken("metall", p + Vector3(0, h, maxf(.3, k * T)), p + Vector3(0, h, minf(L - .3, (k + 1) * T)), .08, .1)
	if typ == "schuppen": b.marke(""); return
	_stk("H%d:C" % nr, {typ = "C", i = gi + nx - 1, j = gj + nz / 2, y = 0, r = 0, art = "metall", hp = 600.0, tor = false, kanten = [], bod = true})
	# Container
	var cm := ort + Vector3(W - 2.0, G.OB, L * .5); b.box("olivlack", cm + Vector3(0, 1.2, 0), Vector3(2.2, 2.4, 5.6), Basis.IDENTITY, 1, 0, true, Color(.8, .85, .7))
	for i in 23: b.box("olivlack", cm + Vector3(-1.12, 1.2, -2.6 + i * .235), Vector3(.05, 2.2, .11), Basis.IDENTITY, 1, 0, false, Color(.75, .8, .66))
func _r(n: String, p: Vector3, w: float, k := 1.0, kipp := 0.0) -> void:
	var tr := Transform3D(Basis(Vector3.UP, w) * Basis(Vector3.RIGHT, kipp) * k, ort + p); requ.append([n, tr, raum(ort + p + Vector3(0, .4, 0)) * 1.25 + .05])
func _einrichten(W: float, L: float, hallig: bool, plan: Array) -> void:
	for e in (1 if hallig else et):
		var y := e * H + G.OB
		if hallig:
			for i in 7 if typ != "schuppen" else 1: var p := Vector3(rng.randf_range(1.0, 4.4) if i % 2 else rng.randf_range(W - 4.6, W - 1.0) if absf(L * i / 7.0 - L * .5) > 4 else 1.2, y, clampf(L * (i + .5) / 7.0, 1, L - 1)); _r("palette", p, rng.randf_range(-.2, .2)); _r(["wooden_crate_02", "wooden_military_crate", "cement_bag", "barrel_03"][rng.randi() % 4], p + Vector3(0, .15, 0), rng.randf() * TAU); if rng.randf() < .5: _r("wooden_crate_02", p + Vector3(.1, .62, 0), rng.randf() * .5)
			for i in 5: _r(["barrel_03", "Barrel_01"][rng.randi() % 2], Vector3(rng.randf_range(.7, 1.6), y, rng.randf_range(1, L - 1)), rng.randf() * TAU)
			beute.append_array([ort + Vector3(W * .3, y, L * .3), ort + Vector3(W * .4, y, L * .75)])
		else:
			# Möbel an die Wände, nie vor Türen
			var saetze := [["painted_wooden_table", .75], ["Shelf_01", .2], ["painted_wooden_cabinet", .4], ["old_bed_frame", .6], ["WoodenTable_01", .45], ["wooden_crate_02", .4], ["wooden_military_crate", .35], ["wooden_military_crate", .35], ["barrel_stove", .5], ["cardboard_box_01", .35], ["cement_bag", .45], ["cardboard_box_01", .3]]
			for si: String in "nswo":
				var n := (plan[e][si] as String).length()
				for kk in n * 2:
					var k := kk / 2
					if plan[e][si][k] == "d" or rng.randf() < .22: continue
					var q := _seite(si, k); var s: Array = saetze[rng.randi() % saetze.size()]; var p: Vector3 = q[0] + (q[2] as Vector3) * (D * .5 + s[1] + .05) + (q[1] as Vector3) * ((kk % 2 - .5) * 2.5 + rng.randf_range(-.25, .25))
					if hat_treppe and Rect2(loch.position - Vector2(1.0, 1.0), loch.size + Vector2(2.0, 3.6)).has_point(Vector2(p.x, p.z)): continue
					if nx == 3 and absf(p.x - T) < 1.1: continue
					p.y = y; var w := atan2((q[2] as Vector3).x, (q[2] as Vector3).z); _r(s[0], p, w + rng.randf_range(-.08, .08))
					if s[0] in ["painted_wooden_table", "WoodenTable_01"]: _r("ammo_box", p + Vector3(.2, .96 if s[0] == "painted_wooden_table" else .55, 0), rng.randf() * 3); _r("painted_wooden_chair_01", p + (q[2] as Vector3) * .95, w + rng.randf_range(2.6, 3.6))
			for i in 2: beute.append(ort + Vector3(rng.randf_range(1.2, T - 1.2) if i else rng.randf_range(T + 1.0, W - 3.2 if W > 11 else W - 1.0), y, rng.randf_range(1.2, L - 1.2)))
		# Schutt: Bretter, Ziegelbrocken, Putzplatten
		for i in (22 * nx * nz) if not hallig else 8 * nx * nz / 2:
			var rand_ := rng.randf() < .65; var p := Vector3(rng.randf_range(.3, W - .3), y, rng.randf_range(.3, L - .3))
			if rand_:
				match rng.randi() % 4:
					0: p.x = .25 + absf(rng.randfn(0, .35))
					1: p.x = W - .25 - absf(rng.randfn(0, .35))
					2: p.z = .25 + absf(rng.randfn(0, .35))
					3: p.z = L - .25 - absf(rng.randfn(0, .35))
			if not Rect2(.2, .2, W - .4, L - .4).has_point(Vector2(p.x, p.z)) or (e == 1 and hat_treppe and loch.grow(.1).has_point(Vector2(p.x, p.z))): continue
			_bk(p.x, p.z, e); var bs := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randfn(0, .12)); var a := rng.randf()
			if a < .3: var l := rng.randf_range(.3, 1.35); b.box("altholz#", ort + p + Vector3(0, .02, 0), Vector3(rng.randf_range(.05, .14), .022, l), bs, 2)
			elif a < .6: b.box("ziegelwand#", ort + p + Vector3(0, .03, 0), Vector3(.11, .065, rng.randf_range(.08, .22)), bs * Basis(Vector3.BACK, rng.randf()))
			else: var g := rng.randf_range(.06, .38); b.box("beton#", ort + p + Vector3(0, .015, 0), Vector3(g, rng.randf_range(.02, .07), g * rng.randf_range(.5, 1.2)), bs, 1, 0, false, Color(.8, .77, .7))
