class_name Haus
# Moderne Häuser auf dem Baugitter, vier Bauweisen mit eigenen Baustoffen:
#   1 Stadtvilla  (dorfhaus)         weißer Putz, Holzlamellen, Stehfalz-Turm, Glasbalkon, Kragdach mit Solar, Klimagerät
#   2 Satteldach  (backstein)        heller Putz, Holzfeld, große dunkle Fenster, Stehfalz-Satteldach
#   3 Schwarzhaus (blechhaus, kate)  dunkle Stehfalzfassade, Holzfeld, asymmetrisches Dach
#   4 Kubus       (kontor, flach)    Klinker und Sichtbeton, breite Verglasung, Flachdach mit Terrasse
# dazu Gewerbe (halle, lager, schuppen) und Gartenhaus (huette).
# Wände je Zelle: w zu, f Fenster, g breites Fenster, h hohes Fenster, d Tür, t Tor, b Bandfenster
const T := G.T
const H := G.H
const D := G.D
const OEFF := {f = Rect2(-.95, 1.0, 1.9, 1.5), g = Rect2(-1.5, .55, 3.0, 2.1), h = Rect2(-.75, .45, 1.5, 2.45), d = Rect2(-.8535, 0, 1.707, 2.56), t = Rect2(-2.0, 0, 4.0, 3.55), b = Rect2(-1.95, 2.3, 3.9, .95)}
const HELL := {f = 2.9, g = 5.0, h = 3.3, d = 4.4, t = 14.0, b = 4.6}
const SPEC := { # Zellen x, z, Etagen, Bauweise, Wand, Dachart, Dachstoff
	dorfhaus = [3, 2, 2, "villa", "putz", "krag", "falz"], backstein = [3, 2, 2, "sattel", "putz", "sattel", "falz"], blechhaus = [3, 2, 2, "schwarz", "falz", "schief", "falz"], kate = [2, 2, 1, "schwarz", "putz_dunkel", "schief", "falz"], huette = [2, 1, 1, "garten", "lamelle_dunkel", "schief", "falz"],
	kontor = [3, 3, 2, "kubus", "beton", "flach", "platten"], flach = [3, 2, 1, "kubus", "klinker", "flach", "platten"], halle = [3, 5, 2, "gewerbe", "trapez", "halle", "trapez"], lager = [3, 4, 2, "gewerbe", "klinker", "halle", "trapez"], schuppen = [1, 2, 1, "gewerbe", "lamelle_dunkel", "halle", "trapez"]}
# Fassadenstile der Gebiete: gleiche Häuser, andere Baustoffe
const STIL := {
	"alt": {putz = "putz_gelb", putz_warm = "putz_gelb", falz = "ziegeldach", lamelle = "klinker_sand", lamelle_hell = "klinker_sand", beton = "klinker", lamelle_dunkel = "klinker"},
	"hof": {putz = "klinker", putz_warm = "klinker", putz_dunkel = "putz_warm", falz = "ziegeldach", lamelle = "lamelle_rot", lamelle_hell = "altholz", klinker = "lamelle_rot", lamelle_dunkel = "lamelle_rot", trapez = "trapez_rot"},
	"kueste": {putz = "putz_blau", putz_warm = "putz_blau", putz_dunkel = "holz_weiss", falz = "falz_grau", lamelle = "holz_weiss", lamelle_hell = "holz_weiss", lamelle_dunkel = "holz_blau", klinker = "holz_weiss", trapez = "trapez_blau"},
	"wald": {putz = "bohlen", putz_warm = "bohlen", putz_dunkel = "bohlen", lamelle_dunkel = "bohlen", beton = "fels", klinker = "bohlen", lamelle = "altholz", lamelle_hell = "altholz", trapez = "bohlen", falz = "falz_gruen"},
	"industrie": {putz = "beton", putz_warm = "beton", falz = "trapez", lamelle = "trapez_gelb", lamelle_dunkel = "trapez", lamelle_hell = "trapez_gelb"}}
var um := {}; var stil := ""
var b := Bauer.new()
var ort: Vector3; var nx: int; var nz: int; var et: int; var typ: String
var licht_f: Array = []   # Fenster/Türen: [Mitte, Normale nach innen, Fläche, Art]
var fern := Bauer.new()   # spiegelnde Scheiben, wenn das Innenleben ausgeblendet ist
var requ: Array = []      # [Name, Transform3D, Licht]
var beute: Array = []     # Plätze für Ausrüstung
var rng := RandomNumberGenerator.new()
var wand: String; var dach: String; var dachart: String; var innen := "innen"; var boden := "dielen"; var bauweise: String; var vorn := "n"; var variante := 0
var loch := Rect2(); var hat_treppe := false
var nr := 0; var gi := 0; var gj := 0; var stk := {}   # Stücke: Name -> {typ, i, j, y, r, art, hp, tor, kanten, bod}
var moebel: Array = []    # [Mitte, Halbmesser] für freie Plätze

func _stk(k: String, d: Dictionary) -> void: # ab hier alles diesem Stück zuordnen
	if d.size() and not stk.has(k): stk[k] = d
	b.marke(k); fern.marke(k)
func _raster(t: String, i: int, j: int, y: int, r: int, art: String, hp: float, tor := false) -> String:
	var k := "H%d:%s" % [nr, Bauten.schl(t, i, j, y, r)]; _stk(k, {typ = t, i = i, j = j, y = y, r = r, art = art, hp = hp, tor = tor, kanten = Bauten.kanten(t, i, j, y, r), bod = y == 0}); return k
func _wk(si: String, k: int, e: int) -> Array: return [gi + (k if si in "ns" else (0 if si == "w" else nx)), gj + (k if si in "wo" else (0 if si == "n" else nz)), e * 6, 0 if si in "ns" else 1]
func _bk(x: float, z: float, e: int) -> void: # zum Boden unter diesem Punkt
	b.marke("H%d:%s" % [nr, Bauten.schl("b", gi + clampi(floori(x / T), 0, nx - 1), gj + clampi(floori(z / T), 0, nz - 1), e * 6, 0)])
static func kopie(v: Haus, i: int, j: int, n: int) -> Haus: # gleiche Bauart an anderer Stelle: nur Orte verschieben
	var h := Haus.new(v.typ, i, j, 0, 100 + n * 7, true, v.stil); var o := h.ort - v.ort; h.hat_treppe = v.hat_treppe; h.loch = v.loch; h.innen = v.innen; h.wand = v.wand; h.variante = v.variante; h.vorn = v.vorn; h.boden = v.boden
	for q: Array in v.licht_f: h.licht_f.append([q[0] + o, q[1], q[2], q[3]])
	for q: Array in v.tueren: h.tueren.append([q[0] + o, q[1] + o])
	for q: Array in v.kisten: h.kisten.append([q[0] + o, q[1]])
	for q: Vector3 in v.beute: h.beute.append(q + o)
	for q: Array in v.requ: h.requ.append([q[0], Transform3D((q[1] as Transform3D).basis, (q[1] as Transform3D).origin + o), q[2]])
	return h
func _init(t: String, i: int, j: int, drehung: int, seed_: int, leer := false, stil_ := "") -> void:
	stil = stil_; um = STIL.get(stil, {}); b.um = um; fern.um = um
	typ = t; rng.seed = seed_; ort = Vector3(i * T, 0, j * T); nr = (seed_ - 100) / 7; gi = i; gj = j; variante = nr % 2
	var s: Array = SPEC[t]; nx = s[0]; nz = s[1]; et = s[2]; bauweise = s[3]; wand = s[4]; dachart = s[5]; dach = s[6]
	if variante and t in ["dorfhaus", "backstein"]: wand = "putz_warm" if t == "backstein" else "putz"
	if variante and t == "flach": wand = "putz"
	vorn = "n" if drehung == 0 else ("s" if drehung == 2 else ("w" if drehung == 3 else "o"))
	if leer: return
	var hallig := t in ["halle", "lager", "schuppen"]
	if t in ["halle", "schuppen"]: innen = "innen_blech"
	if hallig: boden = "betonboden"
	elif t == "flach" or t == "kontor": boden = "fliesen"
	b.licht = _licht; b.ton = Color.WHITE
	var W := nx * T; var L := nz * T; var tuer_x := drehung % 2; var hint := {n = "s", s = "n", w = "o", o = "w"}[vorn] as String; var plan := []
	for e in et: # Wandplan: Nord(-z), Süd(+z), West(-x), Ost(+x)
		var r := {}
		for si: String in "nswo":
			var n := nx if si in "ns" else nz; var z := ""
			for k in n:
				if hallig: z += ("b" if e == 1 or t == "schuppen" else "w")
				elif si == vorn: z += {villa = "fhg", sattel = "ghg", schwarz = "gfh", kubus = "ggg", garten = "gg"}[bauweise][k % 3 if bauweise != "garten" else k % 2]
				elif si == hint: z += "g" if (k + e) % 2 == 0 else "f"
				else: z += ("h" if k == 0 else "f") if rng.randf() < .8 else "w"
			r[si] = z
		plan.append(r)
	var p0: Dictionary = plan[0]
	if t == "halle" or t == "lager": p0["n"] = "wtw"; p0["s"] = "wtw"; p0["w"][1] = "d"; p0["o"][nz - 2] = "d"
	else:
		var n1 := (p0[vorn] as String).length(); p0[vorn][n1 / 2 if n1 != 2 else tuer_x] = "d"; p0[hint][0] = "d"
		if bauweise == "villa": plan[1][vorn][n1 - 1] = "d" # Balkontür
	if t == "schuppen": p0["n"] = "d"; p0["s"] = "w"
	for e in et:
		for si: String in "nswo":
			for k in (plan[e][si] as String).length():
				var a: String = plan[e][si][k]
				if a == "w": continue
				var q := _seite(si, k); licht_f.append([ort + q[0] + Vector3(0, e * H + (OEFF[a] as Rect2).get_center().y, 0) + q[2] * D * .5, q[2], HELL[a], a])
	if et == 2 and not hallig: hat_treppe = true; loch = Rect2(W - .15 - 2.62, .15, 2.62, 4.62)
	for e in et:
		for si: String in "nswo":
			for k in (plan[e][si] as String).length(): _wand(si, k, e, plan[e][si][k], (plan[e][si] as String).length())
	b.marke(""); _decken(W, L, hallig)
	match dachart:
		"halle": _satteldach(W, L, dach, .30 if t != "schuppen" else .2, true, .5)
		"sattel": _satteldach(W, L, dach, .62, false, .5)
		"schief": _satteldach(W, L, dach, .52 if et > 1 else .46, false, .30)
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
			for z: Array in moebel: var o: Vector3 = z[0]; if absf(o.y - y) < 1.5: frei = minf(frei, minf(Vector2(o.x - p.x, o.z - p.z).length() - z[1] + .55, Vector2(o.x - vorn.x, o.z - vorn.z).length() - z[1] + .75))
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
# Fassade einer Zelle: [von, bis, Baustoff, Tönung, Vorsprung]. Hier liegt der Unterschied zwischen den vier Bauweisen.
func _fassade(si: String, k: int, e: int, n: int, o: Rect2) -> Array:
	var h := T * .5; var w := wand; var voll := func(m: String, vor := 0.0) -> Array: return [[-h, h, m, vor]]
	var feld := func(m: String, u: float) -> Array: var a := (o.position.x if o.size.x > 0 else -.9) - u; var z := (o.end.x if o.size.x > 0 else .9) + u; return [[-h, a, w, 0.0], [a, z, m, .045], [z, h, w, 0.0]]
	match bauweise:
		"villa":
			if si == vorn: return [voll.call(w), feld.call("lamelle", .42), voll.call("lamelle") if e else voll.call(w)][k % 3]
			if k == (0 if si in "we" else n - 1) and si in "wo": return voll.call("falz") # Treppenturm
			if k == n - 1 and e: return voll.call("lamelle")
		"sattel":
			if si == vorn and k == n / 2: return feld.call("lamelle_hell", .85)
			if si in "wo" and k == 0: return feld.call("lamelle_hell", .25)
		"schwarz":
			if si == vorn and k == n - 1 or si in "wo" and k == (n - 1 if vorn == "s" else 0): return voll.call("lamelle")
			if si not in "wo" and k == 0 and e: return feld.call("lamelle", .3)
		"kubus":
			if typ == "kontor": return voll.call("klinker_sand" if e == 0 else ("putz" if variante else "beton"))
			if si == vorn and k == n - 1 or si not in "ns" and k == 0: return voll.call("lamelle_dunkel" if variante else "beton")
		"gewerbe":
			if typ == "lager" and e: return voll.call("trapez_hell")
			if typ == "halle" and e: return voll.call("trapez_hell" if k % 3 == 1 else "trapez")
	return voll.call(w)
func _wand(si: String, k: int, e: int, art: String, n: int) -> void:
	var gk := _wk(si, k, e); var stoff := "metall" if typ in ["halle", "schuppen"] else "ziegel"; _raster("w", gk[0], gk[1], gk[2], gk[3], stoff, 320.0 if stoff == "metall" else 300.0, art in "dt" and e == 0)
	var q := _seite(si, k); var m: Vector3 = ort + q[0] + Vector3(0, e * H, 0); var r: Vector3 = q[1]; var inn: Vector3 = q[2]; var aus := -inn; var y0 := -.6 if e == 0 else 0.0; var h := T * .5; var ecke := D * .5
	var o: Rect2 = OEFF.get(art, Rect2()); var teile: Array[Rect2] = []; var links := k == 0; var rechts := k == n - 1
	if o.size.x == 0: teile = [Rect2(-h, y0, T, H - y0)]
	else:
		teile = [Rect2(-h, y0, o.position.x + h, H - y0), Rect2(o.end.x, y0, h - o.end.x, H - y0), Rect2(o.position.x, o.end.y, o.size.x, H - o.end.y)]
		if o.position.y > y0: teile.append(Rect2(o.position.x, y0, o.size.x, o.position.y - y0))
	var fas := _fassade(si, k, e, n, o); var uv := k * T + (17.0 if si in "wo" else 0.0)
	if e == 0: # Sockel und Kiesstreifen
		var s0 := -h - (.21 if links else 0.0); var s1 := h + (.21 if rechts else 0.0)
		for t: Array in ([[s0, o.position.x], [o.end.x, s1]] if art in "dt" else [[s0, s1]]):
			b.face("beton", m + aus * .20 + r * t[0] + Vector3(0, -.6, 0), r * (t[1] - t[0]), Vector3(0, .88, 0), aus, Vector2(uv + t[0], 0), 1, 1, Color(.62, .63, .64)); b.face("beton", m + aus * .15 + r * t[0] + Vector3(0, .28, 0), r * (t[1] - t[0]), aus * .05, Vector3.UP, Vector2.ZERO, 1, 1, Color(.62, .63, .64))
			if art != "t": b.face("kies", m + aus * .20 + r * t[0] + Vector3(0, .045, 0), r * (t[1] - t[0]), aus * .75, Vector3.UP, Vector2(uv + t[0], 0), 1, 1); b.box("beton", m + aus * .98 + r * (t[0] + t[1]) * .5 + Vector3(0, .02, 0), Vector3((t[1] - t[0]) if r.x > .5 else .07, .13, .07 if r.x > .5 else (t[1] - t[0])), Basis.IDENTITY, 0 if r.x > .5 else 2, 8, false, Color(.85, .85, .85))
	for s: float in [-1.0, 1.0]: b.face(wand, m + r * s * h - inn * D * .5 + Vector3(0, y0, 0), inn * D, Vector3(0, H - y0, 0), r * s) # Stirnseiten, sichtbar wenn das Nachbarfeld fehlt
	b.face(wand, m - r * h - inn * D * .5 + Vector3(0, H, 0), r * T, inn * D, Vector3.UP); if e > 0: b.face(wand, m - r * h - inn * D * .5, r * T, inn * D, Vector3.DOWN)
	for t: Rect2 in teile:
		if t.size.x <= .001 or t.size.y <= .001: continue
		b.kbox(m + r * t.get_center().x + Vector3(0, t.get_center().y, 0), Vector3(t.size.x if r.x > .5 else D, t.size.y, D if r.x > .5 else t.size.x))
		var x0 := t.position.x; var x1 := t.end.x
		for f: Array in fas: # außen, je Fassadenfeld
			var a := maxf(x0, f[0]); var z := minf(x1, f[1]); if z - a < .005: continue
			if a < -h + .01 and links: a -= ecke
			if z > h - .01 and rechts: z += ecke
			var yy := maxf(t.position.y, 0.0) if e == 0 else t.position.y; var hh := t.end.y - yy; if hh <= 0: continue
			b.face(f[2], m + r * a + aus * (D * .5 + f[3]) + Vector3(0, yy, 0), r * (z - a), Vector3(0, hh, 0), aus, Vector2(uv + a, -(e * H + yy)), 1, 2 if e == 0 and hh > 2 else 1)
		var yi := maxf(t.position.y, 0.0) if e == 0 else t.position.y; var hi := t.end.y - yi # innen
		if hi > 0:
			if links and absf(x0 + h) < .01: x0 += ecke
			if rechts and absf(x1 - h) < .01: x1 -= ecke
			b.face("innen2" if bauweise != "gewerbe" and si == {n = "s", s = "n", w = "o", o = "w"}[vorn] else innen, m + r * x0 + inn * D * .5 + Vector3(0, yi, 0), r * (x1 - x0), Vector3(0, hi, 0), inn, Vector2(uv + x0 + 9, -(e * H + yi)), maxi(1, ceili((x1 - x0) / 1.3)), maxi(1, ceili(hi / 1.3)))
	for f: Array in fas: # Kanten vorspringender Felder
		if f[3] > 0: for s in 2: b.face(f[2], m + r * f[s] + aus * D * .5 + Vector3(0, maxf(y0, 0), 0), aus * f[3], Vector3(0, H, 0), r * (1.0 if s else -1.0), Vector2(uv, 0))
	if o.size.x > 0:
		_leibung(m, r, inn, o, art, si, e); fern.face("fenster", m + r * o.position.x + inn * .02 + Vector3(0, o.position.y, 0), r * o.size.x, Vector3(0, o.size.y, 0), aus)
	if e == et - 1 and rechts and bauweise != "gewerbe": var fr := m + r * (h + .02) + aus * .21; b.rohr("rahmen", Vector3(fr.x, .05, fr.z), Vector3(fr.x, et * H, fr.z), .045, .045, 6) # Fallrohr
	if e == 0 and bauweise in ["villa", "kubus"] and si == vorn and k == n - 1: _klima(m + r * 2.0 + aus * .62, r, aus)
	if e == 1 and bauweise == "villa" and si == vorn and k == n - 1: _balkon(m, r, aus, 4.7, 1.55)
func _klima(p: Vector3, r: Vector3, aus: Vector3) -> void: # Split-Klimagerät auf Betonklotz
	var bs := Basis(r, Vector3.UP, r.cross(Vector3.UP)); b.box("beton", p + Vector3(0, .09, 0), Vector3(1.15, .18, .46), bs, 0, 8); b.box("weissholz", p + Vector3(0, .60, 0), Vector3(1.0, .80, .36), bs, 1, 8, true); var c := p + Vector3(0, .60, 0) + aus * .182 - r * .14
	b.rohr("rahmen#", c, c + aus * .012, .31, .31, 18, true); b.rohr("dunkel#", c, c + aus * .02, .27, .27, 18, true); b.rohr("metall#", c, c + aus * .03, .07, .07, 10, true)
	for i in 3: var w := PI * i / 3; b.box("metall#", c + aus * .024, Vector3(.56, .012, .012), bs * Basis(Vector3.BACK, w), 0)
	b.box("m_metall", p + Vector3(0, .60, 0) + aus * .183 + r * .33, Vector3(.24, .5, .008), bs)
func _balkon(m: Vector3, r: Vector3, aus: Vector3, w: float, tief: float) -> void: # Kragplatte mit Glasbrüstung
	var bs := Basis(r, Vector3.UP, r.cross(Vector3.UP)); var c := m + aus * (D * .5 + tief * .5); b.box("putz", c + Vector3(0, -.06, 0), Vector3(w, .24, tief), bs, 0, 0, true); b.face("lamelle", c - r * w * .5 - aus * tief * .5 + Vector3(0, -.185, 0), r * w, aus * tief, Vector3.DOWN); b.face("platten", c - r * w * .5 - aus * tief * .5 + Vector3(0, .065, 0), r * w, aus * tief, Vector3.UP)
	for z: Array in [[-r * (w * .5 - .04) + aus * -tief * .5, -r * (w * .5 - .04) + aus * (tief * .5 - .04)], [-r * (w * .5 - .04) + aus * (tief * .5 - .04), r * (w * .5 - .04) + aus * (tief * .5 - .04)], [r * (w * .5 - .04) + aus * (tief * .5 - .04), r * (w * .5 - .04) + aus * -tief * .5]]:
		var A: Vector3 = c + z[0]; var B: Vector3 = c + z[1]; var l := A.distance_to(B); var g := (A + B) * .5; var d := (B - A) / l; b.balken("metall", A + Vector3(0, 1.10, 0), B + Vector3(0, 1.10, 0), .05, .04); var q := Basis(d, Vector3.UP, d.cross(Vector3.UP)); b.box("glas", g + Vector3(0, .60, 0), Vector3(l - .06, .86, .012), q, 1, 0b1111); b.kbox(g + Vector3(0, .58, 0), Vector3(l, 1.06, .07), q)
		for i in maxi(2, int(l / 1.4) + 1): b.box("metall", A.lerp(B, float(i) / (maxi(2, int(l / 1.4) + 1) - 1)) + Vector3(0, .58, 0), Vector3(.045, 1.05, .045), q, 1, 12)
func _leibung(m: Vector3, r: Vector3, inn: Vector3, o: Rect2, art: String, _si: String, e: int) -> void:
	var z := inn * D * .5; var vor := inn * (D * .5 + .05); var a := m + r * o.position.x + Vector3(0, o.position.y, 0); var c := m + r * o.end.x + Vector3(0, o.position.y, 0); var up := Vector3(0, o.size.y, 0); var mt := "rahmen" if art != "t" else "metall"
	b.face(mt, a - vor, vor + z, up, r); b.face(mt, c - vor, vor + z, up, -r); b.face(mt, a - vor + up, vor + z, r * o.size.x, Vector3.DOWN); b.face(mt if art != "d" else "platten", a - vor, vor + z, r * o.size.x, Vector3.UP)
	var fr := "rahmen"; var w := .07; var bs := Basis(r, Vector3.UP, r.cross(Vector3.UP)); var mi := m + r * o.get_center().x + Vector3(0, o.get_center().y, 0) - inn * .02; var g := o.size; var aus := -inn
	if art == "t":
		for s: float in [-1.0, 1.0]: b.box("metall", mi + r * s * (g.x * .5 + .02), Vector3(.12, g.y, D + .1), bs); b.box("trapez_hell", mi + r * s * (g.x * .5 + 1.02) - inn * (.24), Vector3(2.0, g.y + .1, .05), bs, 1, 0, true)
		b.box("metall", mi - inn * .24 + Vector3(0, g.y * .5 + .12, 0), Vector3(T + 3.0, .1, .08), bs, 0); return
	for s: float in [-1.0, 1.0]: b.box(fr, mi + r * s * (g.x * .5 - w * .5), Vector3(w, g.y, .10), bs, 1, 0b1100)
	b.box(fr, mi + Vector3(0, g.y * .5 - w * .5, 0), Vector3(g.x - w * 2, w, .10), bs, 0, 0b0011)
	if art == "d":
		if e == 0: # Eingang: Vordach, Stufe, Weg aus Platten, Leuchten, offenes Türblatt
			b.box("platten", mi + aus * .72 + Vector3(0, -g.y * .5 - .12, 0), Vector3(g.x + .7, .25, 1.15), bs, 0, 0, true); b.face("platten", m + aus * 1.29 - r * 1.05 + Vector3(0, .05, 0), r * 2.1, aus * 4.2, Vector3.UP, Vector2.ZERO, 1, 1, Color(.96, .95, .93))
			if bauweise != "gewerbe": b.box("putz" if bauweise != "schwarz" else "rahmen", mi + aus * .70 + Vector3(0, g.y * .5 + .30, 0), Vector3(g.x + 1.3, .13, 1.15), bs, 0, 0, true)
			for s: float in [-1.0, 1.0]: b.box("rahmen", mi + aus * (D * .5 + .13) + r * s * (g.x * .5 + .36) + Vector3(0, .55, 0), Vector3(.09, .26, .11), bs); b.box("lampe", mi + aus * (D * .5 + .13) + r * s * (g.x * .5 + .36) + Vector3(0, .405, 0), Vector3(.07, .03, .09), bs, 1, 4)
		var tb := bs * Basis(Vector3.UP, (1.5 if (bs * Vector3.BACK).dot(inn) < 0 else -1.5)); var an := mi - r * (g.x * .5 - .05) + inn * .10; b.box("m_dunkel" if e == 0 else "glas", an + tb * Vector3(g.x * .46, -.02, 0), Vector3(g.x * .92, g.y - .14, .045), tb); if e == 0: b.box("metall#", an + tb * Vector3(g.x * .84, -.15, .05), Vector3(.03, .5, .03), tb)
		return
	b.box(fr, mi + Vector3(0, -g.y * .5 + w * .5, 0), Vector3(g.x - w * 2, w, .10), bs, 0, 0b0011)
	b.box(fr, m + r * o.get_center().x + aus * (D * .5 + .07) + Vector3(0, o.position.y - .02, 0), Vector3(g.x + .12, .035, .16), bs, 0) # Fensterbank
	if art == "b":
		for i in range(1, 4): b.box(fr, mi + r * (-g.x * .5 + g.x * i / 4.0), Vector3(.05, g.y - w, .06), bs, 1, 0b1100)
	else: b.box(fr, mi + r * (0.0 if art != "g" else -.5), Vector3(.075, g.y - w * 2, .08), bs, 1, 0b1100); b.box("putz#", m + r * o.get_center().x + inn * (D * .5 + .06) + Vector3(0, o.position.y - .02, 0), Vector3(g.x + .16, .04, .16), bs, 0)
	b.box("glas", mi, Vector3(g.x - w * 2, g.y - w * 2, .012), bs, 1, 0b1111)

func _decken(W: float, L: float, hallig: bool) -> void:
	var q := T / 3.0; var fl: bool = dachart in ["flach", "krag"]
	for e in range(0, 1 if hallig else et + 1):
		var holzig := e > 0 or boden == "dielen"; var ma := boden if e == 0 else "dielen"
		for ci in nx:
			for cj in nz:
				_raster("b", gi + ci, gj + cj, e * 6, 0, "holz" if holzig else "ziegel", 250.0); var zr := Rect2(ci * T, cj * T, T, T); var offen := e == 1 and hat_treppe and loch.intersects(zr)
				for i in 3:
					for j in 3:
						var r := Rect2(ci * T + i * q, cj * T + j * q, q, q); var st: Array[Rect2] = [r]
						if offen and loch.intersects(r): st = _schnitt(r, loch)
						for s: Rect2 in st:
							var o := ort + Vector3(s.position.x, e * H, s.position.y); var uv := s.position
							pass
							b.face(ma, o + Vector3(0, G.OB, 0), Vector3(s.size.x, 0, 0), Vector3(0, 0, s.size.y), Vector3.UP, Vector2(uv.x, -uv.y), 1, 1)
							if e > 0:
								b.face("decke", o + Vector3(0, -G.UB, 0), Vector3(s.size.x, 0, 0), Vector3(0, 0, s.size.y), Vector3.DOWN, Vector2(uv.x, -uv.y))
								if offen: b.kbox(o + Vector3(s.size.x * .5, (G.OB - G.UB) * .5, s.size.y * .5), Vector3(s.size.x, G.OB + G.UB, s.size.y))
				var c := ort + Vector3((ci + .5) * T, e * H, (cj + .5) * T)
				if e == 0: b.kbox(c + Vector3(0, -.27, 0), Vector3(T, .66, T))
				elif not offen: b.kbox(c + Vector3(0, (G.OB - G.UB) * .5, 0), Vector3(T, G.OB + G.UB, T))
				if e > 0: # Schnittkanten der Decke
					for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
						var qr := Vector3.UP.cross(d); var mk := c + d * T * .5
						if not (offen and loch.grow(-.05).intersects(Rect2(mk.x - ort.x - absf(qr.x) * T * .5 - .01, mk.z - ort.z - absf(qr.z) * T * .5 - .01, absf(qr.x) * T + .02, absf(qr.z) * T + .02))): b.face("putz#", mk - qr * T * .5 + Vector3(0, -G.UB, 0), qr * T, Vector3(0, G.OB + G.UB, 0), d)
				if fl and e == et: _flachdach(ci, cj)
static func _schnitt(r: Rect2, l: Rect2) -> Array[Rect2]:
	var a: Array[Rect2] = []; var i := r.intersection(l)
	if i.position.x > r.position.x + .001: a.append(Rect2(r.position, Vector2(i.position.x - r.position.x, r.size.y)))
	if i.end.x < r.end.x - .001: a.append(Rect2(i.end.x, r.position.y, r.end.x - i.end.x, r.size.y))
	if i.position.y > r.position.y + .001: a.append(Rect2(i.position.x, r.position.y, i.size.x, i.position.y - r.position.y))
	if i.end.y < r.end.y - .001: a.append(Rect2(i.position.x, i.end.y, i.size.x, r.end.y - i.end.y))
	return a
# Zweiläufige Treppe: Holzstufen, weiße Wangen, dunkler Handlauf. 2 x 8 Stufen zu 24 cm
func _treppe(p0: Vector3) -> void:
	_stk("H%d:T" % nr, {typ = "T", i = gi, j = gj, y = 0, r = 0, art = "holz", hp = 300.0, tor = false, kanten = [], bod = true})
	var x9 := loch.position.x; var z9 := loch.end.y; b.box("m_weiss", ort + Vector3(x9 - .04, H - .03, loch.get_center().y), Vector3(.1, .34, loch.size.y), Basis.IDENTITY, 2); b.box("m_weiss", ort + Vector3(loch.get_center().x, H - .03, z9 + .04), Vector3(loch.size.x, .34, .1), Basis.IDENTITY, 0)
	var o := ort + p0; var bw := 1.24; var n := 8; var au := .37; var st := H * .5 / n; var pod := 1.40; var z0 := pod; var lauf := n * au
	for l in 2:
		var x := bw * .5 + l * (bw + .1); var yb := l * H * .5 + G.OB
		for i in n:
			var z := z0 + (lauf - (i + .5) * au if l == 0 else (i + .5) * au); var y := yb + (i + 1) * st; var ri := 1.0 if l == 0 else -1.0
			b.box("m_holz", o + Vector3(x, y - .022, z + ri * .015), Vector3(bw + .02, .05, au + .045), Basis.IDENTITY, 0); b.box("m_weiss", o + Vector3(x, y - st * .5 - .02, z + ri * (au * .5 - .02)), Vector3(bw - .04, st, .025), Basis.IDENTITY, 0, 0b001111)
		var za := z0 + (lauf if l == 0 else 0.0); var ze := z0 + (0.0 if l == 0 else lauf); var A := o + Vector3(x, yb + .02, za); var E := o + Vector3(x, yb + H * .5 + .02, ze)
		for s: float in [-1.0, 1.0]: b.balken("m_weiss", A + Vector3(s * (bw * .5 - .025), -.04, 0), E + Vector3(s * (bw * .5 - .025), -.04, 0), .06, .36)
		b.balken("m_weiss", A + Vector3(0, -.2, 0), E + Vector3(0, -.2, 0), bw - .08, .03)
		var m := (A + E) * .5; var ln := (E - A).length(); var bs := Basis(Vector3.RIGHT, atan2(H * .5, lauf) * (1.0 if l == 0 else -1.0)); b.kbox(m + bs * Vector3(0, -.055, 0), Vector3(bw, .15, ln + .1), bs)
		for s: float in ([-1.0, 1.0] if l == 0 else [-1.0]):
			var u := Vector3(x + s * (bw * .5 - .04), 0, 0); var hh := .95
			for h: float in [.25, .48, .71]: b.balken("m_metall", o + u + Vector3(0, yb + h, za), o + u + Vector3(0, yb + H * .5 + h, ze), .018)
			b.balken("m_dunkel", o + u + Vector3(0, yb + hh, za), o + u + Vector3(0, yb + H * .5 + hh, ze), .06, .05)
			for f: float in [0.0, .5, 1.0]: b.box("m_metall", o + u + Vector3(0, yb + f * H * .5 + hh * .5, lerpf(za, ze, f)), Vector3(.045, hh, .045), Basis.IDENTITY, 1, 12)
	var py := H * .5 + G.OB; var pb := bw * 2 + .1
	b.box("m_holz", o + Vector3(pb * .5, py - .03, pod * .5), Vector3(pb, .06, pod), Basis.IDENTITY, 0, 0, true); b.box("m_weiss", o + Vector3(pb * .5, py - .2, pod - .04), Vector3(pb, .28, .07), Basis.IDENTITY, 0)
	_r("wooden_crate_02", p0 + Vector3(bw + .1 + bw * .5, .0, pod * .5), rng.randf_range(-.1, .1))
	var yy := H + G.OB; var L := loch.size.y; var x1 := -.06; var zz := L + .04 # Glasbrüstung um das Treppenauge
	for a: Array in [[Vector3(x1, yy, .1), Vector3(x1, yy, zz)], [Vector3(x1, yy, zz), Vector3(bw + .06, yy, zz)]]:
		var P: Vector3 = o + a[0]; var Q: Vector3 = o + a[1]; var l := P.distance_to(Q); var d := (Q - P) / l; b.balken("m_dunkel", P + Vector3(0, .96, 0), Q + Vector3(0, .96, 0), .06, .05); b.box("glas", (P + Q) * .5 + Vector3(0, .49, 0), Vector3(l - .05, .82, .012), Basis(d, Vector3.UP, d.cross(Vector3.UP)), 1, 0b1111)
		for i in 3: b.box("m_metall", P.lerp(Q, i * .5) + Vector3(0, .48, 0), Vector3(.045, .96, .045), Basis.IDENTITY, 1, 12)
		b.kbox((P + Q) * .5 + Vector3(0, .5, 0), Vector3(absf(P.x - Q.x) + .06, 1.0, absf(P.z - Q.z) + .06))
func _trennwand(_W: float, _L: float) -> void: # Querwand mit Türöffnung
	var x := T; var bs := Basis(Vector3.UP, PI / 2)
	for e in et:
		for j in nz:
			var y := e * H; var c := ort + Vector3(x, y, (j + .5) * T); var tuer := j == (nz - 1 if e == 0 else 0); var h := H - G.UB - G.OB; var d := .16
			_raster("w", gi + 1, gj + j, e * 6, 1, "ziegel", 200.0, tuer); var teile: Array[Rect2] = [Rect2(-T * .5, G.OB, T, h)]
			if tuer: teile = [Rect2(-T * .5, G.OB, T * .5 - .55, h), Rect2(.55, G.OB, T * .5 - .55, h), Rect2(-.55, 2.3, 1.1, h - 2.3 + G.OB)]
			for t: Rect2 in teile:
				b.kbox(c + Vector3(0, t.get_center().y, t.get_center().x), Vector3(d, t.size.y, t.size.x))
				for s: float in [-1.0, 1.0]: b.face(innen if s > 0 else "innen2", c + Vector3(s * d * .5, t.position.y, t.position.x), Vector3(0, 0, t.size.x), Vector3(0, t.size.y, 0), Vector3(s, 0, 0), Vector2(40 * s + j * T + t.position.x, -y - t.position.y), maxi(1, ceili(t.size.x / 1.3)), maxi(1, ceili(t.size.y / 1.3)))
			if tuer:
				for s: float in [-1.0, 1.0]: b.box("m_weiss", c + Vector3(0, 1.18, s * .55), Vector3(.09, 2.3, d + .05), bs, 1, 12)
				b.box("m_weiss", c + Vector3(0, 2.33, 0), Vector3(1.2, .1, d + .05), bs, 0)
func _satteldach(W: float, L: float, mt: String, neig: float, offen: bool, rp: float) -> void: # je Feld und Seite ein eigenes Stück; rp = Lage des Firsts (.5 mittig)
	var y := et * H; var quer := W >= L and not (typ in ["halle", "lager"]); var sp := L if quer else W; var lg := W if quer else L; var u := .55 if not offen else .45; var hh := sp * .5 * neig; var gr := G.OB + .02; var n9 := nx if quer else nz; var stoff := "metall"
	var X := Vector3.RIGHT if quer else Vector3.BACK; var Z := Vector3.BACK if quer else Vector3.RIGHT; var mi := ort + Vector3(W * .5, y + gr, L * .5); var vz := (rp - .5) * sp * (1.0 if vorn in "nw" else -1.0)
	for si in 2:
		var s := 1.0 if si else -1.0; var run := sp * .5 - s * vz; var wk := atan(hh / run); var sl := (run + u) / cos(wk); var first := mi + Vector3(0, hh, 0) + Z * vz; var ab := (Z * s * cos(wk) + Vector3.DOWN * sin(wk)) * sl; var n := (Z * s * sin(wk) + Vector3.UP * cos(wk)); var bs := Basis(X, n, X.cross(n))
		for q in n9:
			var ka: Array[Vector3i] = [Vector3i(2 * (gi + q) + 1, et * 6, 2 * (gj + (nz if si else 0))) if quer else Vector3i(2 * (gi + (nx if si else 0)), et * 6, 2 * (gj + q) + 1), Vector3i(100000 + nr * 100 + q, et * 6, 0)]
			if q > 0: ka.append(Vector3i(200000 + nr * 100 + q, si, 0))
			if q < n9 - 1: ka.append(Vector3i(200000 + nr * 100 + q + 1, si, 0))
			_stk("H%d:D%d%d" % [nr, si, q], {typ = "D", i = gi + (q if quer else 0), j = gj + (0 if quer else q), y = et * 6, r = 0, art = stoff, hp = 220.0, tor = false, kanten = ka, bod = false})
			var x0 := -lg * .5 + q * T - (u if q == 0 else 0.0); var x1 := -lg * .5 + (q + 1) * T + (u if q == n9 - 1 else 0.0); var o := first + X * x0; var br := X * (x1 - x0); var uv := Vector2(x0 + lg * .5 + u, 0)
			b.face(mt, o + n * .12, br, ab, n, uv); b.face("lamelle" if not offen else "dach_innen", o - n * .06, br, ab, -n, uv); b.face("rahmen", o + ab - n * .06, br, n * .18, ab.normalized())
			for e2: float in [-1.0, 1.0]: if e2 < 0 and q == 0 or e2 > 0 and q == n9 - 1: b.face("rahmen", first + X * (x0 if e2 < 0 else x1) - n * .06, ab, n * .18, X * e2)
			b.kbox(o + br * .5 + ab * .5 + n * .04, Vector3(x1 - x0, .14, sl), bs)
			if not offen: b.balken("rahmen", o + ab + ab.normalized() * .06 + n * .02, o + br + ab + ab.normalized() * .06 + n * .02, .12, .10) # Rinne
			b.balken("rahmen", mi + Z * vz + Vector3(0, hh + .11 - si * .01, 0) + X * x0, mi + Z * vz + Vector3(0, hh + .11 - si * .01, 0) + X * x1, .26, .07)
			b.box(wand, mi + Z * s * sp * .5 + X * (-lg * .5 + (q + .5) * T) + Vector3(0, .02 - gr, 0), (X * T + Z * D).abs() + Vector3(0, .24, 0))
			if si == (1 if vorn in "sw" else 0) and not offen and et > 1 and q < 2:
				for z in 3: _solar(o + X * (1.3 + u * float(q == 0) + z * 1.12) + ab.normalized() * sl * .42 + n * .17, bs)
			if si and q == n9 - 1 and not offen: var sc := first + X * lg * .30 + ab * .35; b.rohr("rahmen", sc, sc + Vector3(0, 1.35, 0), .11, .11, 8, true)
	for e2: float in [-1.0, 1.0]: # Giebel
		var kg: Array[Vector3i] = []
		for k in (nz if quer else nx): kg.append(Vector3i(2 * (gi + (0 if e2 < 0 else nx)), et * 6, 2 * (gj + k) + 1) if quer else Vector3i(2 * (gi + k) + 1, et * 6, 2 * (gj + (0 if e2 < 0 else nz))))
		_stk("H%d:G%d" % [nr, int(e2 > 0)], {typ = "G", i = gi, j = gj, y = et * 6, r = 0, art = "metall" if typ == "halle" else "ziegel", hp = 220.0, tor = false, kanten = kg, bod = false})
		var gm := "lamelle" if bauweise == "schwarz" else ("trapez_hell" if bauweise == "gewerbe" and typ != "schuppen" else wand)
		for f: float in [1.0, -1.0]:
			var c := mi + X * e2 * (lg * .5 + D * .5 * f) - Vector3(0, gr, 0); var a := c - Z * (sp * .5 + .15); var d := c + Z * (sp * .5 + .15); var t := c + Vector3(0, hh + gr, 0) + Z * vz
			b.tri(gm if f > 0 else innen, a, d, t, X * e2 * f, Vector2(0, -y), Vector2(sp, -y), Vector2(sp * .5 + vz, -y - hh))
			if f > 0 and hh > 1.5 and not offen: var gb := (Z * 1.5 + X * .06).abs(); b.box("rahmen", c + Z * vz + Vector3(0, hh * .34, 0), gb + Vector3(0, .8, 0)); b.box("fenster", c + Z * vz + Vector3(0, hh * .34, 0) + X * e2 * .02, gb * .92 + Vector3(0, .68, 0))
		b.kol.append_array(PackedVector3Array([mi + X * e2 * lg * .5 - Z * sp * .5, mi + X * e2 * lg * .5 + Z * sp * .5, mi + X * e2 * lg * .5 + Vector3(0, hh, 0) + Z * vz]))
func _solar(p: Vector3, bs: Basis) -> void: # Modul 1,05 x 1,75 m
	b.face("solar", p - bs.x * .52 + bs.z * .87, bs.x * 1.05, -bs.z * 1.75, bs.y); b.box("rahmen", p - bs.y * .025, Vector3(1.05, .04, 1.75), bs, 0, 4)
func _flachdach(ci: int, cj: int) -> void: # Dachfläche und Rand gehören zum Deckenfeld
	var y := et * H; var c := ort + Vector3((ci + .5) * T, y, (cj + .5) * T); var l := ci == 0; var r := ci == nx - 1; var v := cj == 0; var h := cj == nz - 1
	if dachart == "krag": # auskragende Platte mit Stehfalz-Blende, Untersicht aus Holz
		var u := 1.0; var x0 := -T * .5 - (u if l else 0.0); var x1 := T * .5 + (u if r else 0.0); var z0 := -T * .5 - (u if v else 0.0); var z1 := T * .5 + (u if h else 0.0); var m := c + Vector3((x0 + x1) * .5, .33, (z0 + z1) * .5); var g := Vector3(x1 - x0, .56, z1 - z0); b.kbox(m, g)
		b.face("falz_grau", m + Vector3(-g.x * .5, .28, -g.z * .5), Vector3(g.x, 0, 0), Vector3(0, 0, g.z), Vector3.UP, Vector2(c.x + x0, 0)); b.face("lamelle", m + Vector3(-g.x * .5, -.28, -g.z * .5), Vector3(g.x, 0, 0), Vector3(0, 0, g.z), Vector3.DOWN, Vector2(c.x + x0, 0))
		for a: Array in [[l, Vector3.LEFT, g.x, g.z], [r, Vector3.RIGHT, g.x, g.z], [v, Vector3.FORWARD, g.z, g.x], [h, Vector3.BACK, g.z, g.x]]:
			if a[0]: var n: Vector3 = a[1]; var q := Vector3.UP.cross(n); b.face("falz", m + n * (a[2] as float) * .5 - q * (a[3] as float) * .5 + Vector3(0, -.28, 0), q * a[3], Vector3(0, .64, 0), n, Vector2(3, 0)); b.box("rahmen", m + n * ((a[2] as float) * .5 - .08) + Vector3(0, .36, 0), (q * a[3] + n * .18).abs() + Vector3(0, .05, 0))
		if not (l and h): for z in 3: _solar(m + Vector3(-1.2 + z * 1.15, .62, .1), Basis(Vector3.RIGHT, .30 if vorn != "n" else -.30)); b.box("metall", m + Vector3(-1.2 + z * 1.15, .45, .1), Vector3(.06, .3, 1.2))
		return
	b.face("platten", c + Vector3(-T * .5, G.OB + .01, -T * .5), Vector3(T, 0, 0), Vector3(0, 0, T), Vector3.UP, Vector2(ci * T, -cj * T))
	for a: Array in [[v, Vector3(0, .32, -T * .5), 0], [h, Vector3(0, .32, T * .5), 0], [l, Vector3(-T * .5, .32, 0), 2], [r, Vector3(T * .5, .32, 0), 2]]:
		if not a[0]: continue
		var g := Vector3(T + .3, .76, .34) if a[2] == 0 else Vector3(.34, .76, T + .3); b.box("putz" if variante or typ == "flach" else "beton", c + a[1], g, Basis.IDENTITY, a[2], 0, true); b.box("rahmen", c + a[1] + Vector3(0, .41 + (.004 if a[2] else 0.0), 0), g * Vector3(1, 0, 1) + Vector3(.12, .07, .12), Basis.IDENTITY, a[2])
		b.balken("metall", c + a[1] + (Vector3(-T * .5, .74, 0) if a[2] == 0 else Vector3(0, .74, -T * .5)), c + a[1] + (Vector3(T * .5, .74, 0) if a[2] == 0 else Vector3(0, .74, T * .5)), .045)
		for q in 4: b.box("metall", c + a[1] + (Vector3((q + .5) * T / 4 - T * .5, .57, 0) if a[2] == 0 else Vector3(0, .57, (q + .5) * T / 4 - T * .5)), Vector3(.035, .34, .035), Basis.IDENTITY, 1, 12)
	if ci == nx - 1 and cj == nz / 2: b.box("trapez_hell", c + Vector3(0, .6, 0), Vector3(1.5, 1.0, 1.1), Basis.IDENTITY, 1, 0, true); b.rohr("rahmen", c + Vector3(0, 1.08, 0), c + Vector3(0, 1.16, 0), .36, .36, 14, true)
	elif ci == 0: for z in 2: _solar(c + Vector3(-.6 + z * 1.15, .45, 0), Basis(Vector3.RIGHT, .30))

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
	var cm := ort + Vector3(W - 2.0, G.OB, L * .5); b.box("trapez", cm + Vector3(0, 1.2, 0), Vector3(2.2, 2.4, 5.6), Basis.IDENTITY, 1, 0, true, Color(1, 1, 1))
func _r(n: String, p: Vector3, w: float, k := 1.0, kipp := 0.0) -> void:
	var tr := Transform3D(Basis(Vector3.UP, w) * Basis(Vector3.RIGHT, kipp) * k, ort + p); requ.append([n, tr, raum(ort + p + Vector3(0, .4, 0)) * 1.25 + .05])
# Möbel aus denselben Baustoffen: kein eigenes Netz, kein eigener Zeichenaufruf. Ursprung hinten Mitte am Boden, +z zeigt in den Raum
const MOEBEL := {sofa = [2.1, .95], regal = [1.3, .36], tisch = [1.7, 1.5], bett = [1.7, 2.1], kueche = [2.5, .62], schrank = [1.6, .6], tv = [1.9, .45], pult = [1.5, .7]}
func _moebel(art: String, p: Vector3, w: float) -> void:
	var bs := Basis(Vector3.UP, w); var o := ort + p; var q := func(m: String, x: float, y: float, z: float, a: float, h: float, l: float, fest := false) -> void: b.box(m, o + bs * Vector3(x, y, z), Vector3(a, h, l), bs, 0 if a >= l else 2, 0, fest)
	match art:
		"sofa":
			var s: String = ["m_grau", "m_stoff", "m_blau"][rng.randi() % 3]; q.call(s, 0, .26, .48, 2.1, .30, .92); q.call(s, 0, .60, .12, 2.1, .50, .22); for x: float in [-.97, .97]: q.call(s, x, .44, .48, .18, .42, .92)
			for x: float in [-.42, .42]: q.call(s, x, .46, .55, .80, .14, .70)
			b.kbox(o + bs * Vector3(0, .35, .48), Vector3(2.1, .7, .92), bs); q.call("m_holz", 0, .36, 1.55, 1.0, .04, .5); for x: float in [-.42, .42]: q.call("m_metall", x, .17, 1.55, .04, .34, .44)
		"regal":
			for x: float in [-.63, .63]: q.call("m_metall", x, .95, .18, .035, 1.9, .34)
			for i in 5: q.call("m_holz", 0, .08 + i * .44, .18, 1.24, .035, .34)
			for i in 4: for z in 3: q.call(["m_weiss", "m_blau", "m_grau", "m_dunkel"][(i * 2 + z) % 4], -.45 + z * .4 + rng.randf_range(-.05, .05), .22 + i * .44, .17, rng.randf_range(.10, .28), rng.randf_range(.16, .28), .2)
			b.kbox(o + bs * Vector3(0, .95, .18), Vector3(1.3, 1.9, .36), bs)
		"tisch":
			q.call("m_holz", 0, .75, .75, 1.6, .045, .85, true); for x: float in [-.7, .7]: q.call("m_metall", x, .37, .75, .05, .73, .7)
			for x: float in [-.4, .4]: for z: float in [.12, 1.38]: q.call("m_dunkel", x, .45, z, .42, .04, .40); q.call("m_dunkel", x, .74, z + (.19 if z > 1 else -.19), .42, .5, .03); q.call("m_metall", x, .22, z, .34, .43, .03)
		"bett":
			q.call("m_holz", 0, .18, 1.05, 1.7, .26, 2.1); q.call("m_weiss", 0, .40, 1.07, 1.6, .20, 2.0); q.call("m_dunkel", 0, .60, .04, 1.8, 1.1, .08); q.call(["m_grau", "m_blau"][rng.randi() % 2], 0, .47, 1.42, 1.66, .10, 1.34); for x: float in [-.4, .4]: q.call("m_stoff", x, .54, .36, .62, .12, .38)
			b.kbox(o + bs * Vector3(0, .26, 1.05), Vector3(1.7, .52, 2.1), bs)
		"kueche":
			q.call("m_weiss", 0, .46, .31, 2.5, .84, .58); q.call("m_dunkel", 0, .90, .31, 2.54, .045, .63); q.call("m_schirm", .7, .925, .32, .56, .01, .48); q.call("m_metall", -.55, .93, .30, .5, .012, .38); q.call("m_weiss", 0, 1.86, .17, 2.5, .68, .33); for i in 4: q.call("m_metall", -.94 + i * .625, .78, .605, .22, .02, .02); q.call("m_metall", -.94 + i * .625, 1.56, .34, .22, .02, .02)
			b.kbox(o + bs * Vector3(0, .46, .31), Vector3(2.5, .92, .62), bs)
		"schrank":
			q.call(["m_weiss", "m_holz"][rng.randi() % 2], 0, 1.08, .29, 1.6, 2.12, .56, true); for x: float in [-.03, .03]: q.call("m_metall", x, 1.05, .58, .015, .5, .02)
			q.call("m_metall", 0, 1.08, .572, .008, 2.08, .004)
		"tv":
			q.call("m_dunkel", 0, .24, .22, 1.9, .36, .42, true); q.call("m_schirm", 0, 1.02, .06, 1.35, .78, .035); q.call("m_metall", 0, .58, .10, .3, .3, .04)
		"pult":
			q.call("m_holz", 0, .74, .36, 1.5, .04, .7, true); for x: float in [-.7, .7]: q.call("m_metall", x, .36, .36, .04, .72, .66)
			q.call("m_schirm", 0, 1.06, .20, .62, .37, .03); q.call("m_metall", 0, .82, .2, .06, .14, .12); q.call("m_grau", 0, .48, 1.0, .5, .08, .5); q.call("m_grau", 0, .84, 1.24, .48, .6, .06); q.call("m_metall", 0, .22, 1.0, .06, .44, .06)
	moebel.append([p + bs * Vector3(0, 0, MOEBEL[art][1] * .5), (maxf(MOEBEL[art][0], MOEBEL[art][1])) * .5])
func _einrichten(W: float, L: float, hallig: bool, plan: Array) -> void:
	for e in (1 if hallig else et):
		var y := e * H + G.OB
		if hallig:
			for i in 6 if typ != "schuppen" else 1: var p := Vector3(rng.randf_range(1.0, 4.4) if i % 2 else (rng.randf_range(W - 4.6, W - 1.0) if absf(L * i / 6.0 - L * .5) > 4 else 1.2), y, clampf(L * (i + .5) / 6.0, 1, L - 1)); _r("palette", p, rng.randf_range(-.2, .2)); _r(["wooden_crate_02", "wooden_military_crate", "wooden_crate_02", "barrel_03"][rng.randi() % 4], p + Vector3(0, .15, 0), rng.randf() * TAU); if rng.randf() < .5: _r("wooden_crate_02", p + Vector3(.1, .62, 0), rng.randf() * .5)
			for i in 3: _r("barrel_03", Vector3(rng.randf_range(.7, 1.6), y, rng.randf_range(1, L - 1)), rng.randf() * TAU)
			beute.append_array([ort + Vector3(W * .3, y, L * .3), ort + Vector3(W * .4, y, L * .75)]); continue
		var unten := ["kueche", "tisch", "sofa", "tv", "regal", "pult"]; var oben := ["bett", "schrank", "pult", "regal", "bett", "sofa"]; var li: Array = unten if e == 0 else oben; var z := rng.randi() % li.size(); var gesetzt := 0
		for si: String in "nswo": # Möbel an die Wände, nie vor Türen
			for k in (plan[e][si] as String).length():
				if plan[e][si][k] == "d" or gesetzt >= nx * nz + 1: continue
				var art: String = li[z % li.size()]; if plan[e][si][k] in "gh" and art in ["schrank", "regal", "kueche"]: z += 1; art = li[z % li.size()]
				if plan[e][si][k] in "gh" and art in ["schrank", "regal", "kueche"]: art = "sofa" if e == 0 else "pult"
				var q := _seite(si, k); var inn: Vector3 = q[2]; var r: Vector3 = q[1]; var g: Array = MOEBEL[art]; var p: Vector3 = q[0] + inn * (D * .5 + .03) + r * rng.randf_range(-.7, .7); var mitte := p + inn * (g[1] as float) * .5; var hb := maxf(g[0], g[1]) * .5; var len := W if si in "ns" else L
				var ql := p.x if si in "ns" else p.z; if ql < (g[0] as float) * .5 + .25 or ql > len - (g[0] as float) * .5 - .25: p = q[0] + inn * (D * .5 + .03); mitte = p + inn * (g[1] as float) * .5
				if hat_treppe and loch.grow(1.0 + hb * .4).has_point(Vector2(mitte.x, mitte.z)): continue
				if hat_treppe and Rect2(loch.position + Vector2(0, loch.size.y), Vector2(loch.size.x, 2.4)).has_point(Vector2(mitte.x, mitte.z)): continue
				if nx == 3 and absf(mitte.x - T) < ((g[0] if si in "ns" else g[1]) as float) * .5 + .15: continue
				var frei := true
				for x: Array in moebel: if absf((x[0] as Vector3).y - y) < 1 and Vector2((x[0] as Vector3).x - mitte.x, (x[0] as Vector3).z - mitte.z).length() < x[1] + hb + .3: frei = false
				for t: Array in tueren: if e == 0 and Vector2((t[1] as Vector3).x - ort.x - mitte.x, (t[1] as Vector3).z - ort.z - mitte.z).length() < hb + .9: frei = false
				if not frei: continue
				p.y = y; _bk(mitte.x, mitte.z, e); _moebel(art, p, atan2(inn.x, inn.z)); z += 1; gesetzt += 1
		for i in 2 if rng.randf() < .6 else 1: # wenige lose Kisten
			var p := Vector3(rng.randf_range(.9, W - .9), y, rng.randf_range(.9, L - .9)); if hat_treppe and loch.grow(1.4).has_point(Vector2(p.x, p.z)) or nx == 3 and absf(p.x - T) < 1.2: continue
			var frei := true; for x: Array in moebel: if absf((x[0] as Vector3).y - y) < 1 and Vector2((x[0] as Vector3).x - p.x, (x[0] as Vector3).z - p.z).length() < x[1] + .8: frei = false
			for t: Array in tueren: if Vector2((t[1] as Vector3).x - ort.x - p.x, (t[1] as Vector3).z - ort.z - p.z).length() < 1.6: frei = false
			if frei: _r(["cardboard_box_01", "wooden_military_crate", "ammo_box"][rng.randi() % 3], p, rng.randf() * TAU)
		for i in 2: beute.append(ort + Vector3(rng.randf_range(1.2, T - 1.2) if i else rng.randf_range(T + 1.0, W - 3.2 if W > 11 else W - 1.0), y, rng.randf_range(1.2, L - 1.2)))
