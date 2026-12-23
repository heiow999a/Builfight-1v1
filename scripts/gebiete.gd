class_name Gebiete
# Eigenes Gesicht je Ort: Bauplan, Fassadenstil (Haus.STIL), Landmarke, Deckung, Felder, Plätze. Alles aus Bauer-Teilen im gemeinsamen Baustoff, dadurch kaum zusätzliche Zeichenaufrufe.
#   Stadtkern: Ziegelhausen, Hohenfels, Altmarkt · Küste und Hafen: Seebrück, Nordhafen · Industrie: Stahlwerk, Eisenau, Falkenhain, Kiesgrube
#   Bauernland: Kornhof, Sonnenfeld, Goldacker · Villen: Südstadt, Birkenau · Wald und Höhen: Funkturm, Bergwacht, Tannberg, Wolfsruh, Moosbach, Waldkirch · Kur und Technik: Kaltenbrunn, Silberried, Flussheim
const SIEDLUNG := { # kleine Orte: [Typ, Zelle x, Zelle z, Drehung, Stil] um die Ortsmitte, Straße verläuft dazwischen
	"Nordhafen": [["lager", 1, -6, 2, "kueste"], ["huette", 6, -3, 2, "kueste"], ["halle", -9, 2, 3, "kueste"], ["schuppen", -4, 2, 0, "kueste"], ["kate", 0, 2, 0, "kueste"], ["flach", 4, 2, 0, "kueste"]],
	"Kiesgrube": [["lager", -8, -6, 2, "industrie"], ["schuppen", -3, -4, 2, ""], ["huette", -8, 2, 0, "wald"], ["flach", -4, 2, 0, "industrie"]],
	"Tannberg": [["huette", -8, -3, 2, "wald"], ["kate", -4, -4, 2, "wald"], ["blechhaus", 1, -4, 2, "wald"], ["huette", 6, -3, 2, "wald"], ["kate", -8, 2, 0, "wald"], ["huette", -4, 3, 0, "wald"], ["huette", 2, 3, 0, "wald"]],
	"Südstadt": [["dorfhaus", -9, -4, 2, ""], ["dorfhaus", -4, -4, 2, ""], ["blechhaus", 2, -4, 2, ""], ["dorfhaus", 7, -4, 2, ""], ["dorfhaus", -9, 2, 0, ""], ["kontor", -4, 2, 0, ""], ["dorfhaus", 4, 2, 0, ""]],
	"Altmarkt": [["kontor", -9, -5, 2, "alt"], ["backstein", -4, -4, 2, "alt"], ["backstein", 2, -4, 2, "alt"], ["dorfhaus", 7, -4, 2, "alt"], ["backstein", -9, 2, 0, "alt"], ["kontor", 6, 2, 0, "alt"]],
	"Bergwacht": [["blechhaus", -8, -4, 2, "wald"], ["huette", -3, -3, 2, "wald"], ["kate", 3, -4, 2, "wald"], ["huette", -8, 2, 0, "wald"], ["schuppen", -4, 2, 0, "wald"]],
	"Funkturm": [["flach", -9, -4, 2, "industrie"], ["schuppen", 7, -4, 2, "industrie"], ["lager", -9, 2, 0, "industrie"], ["huette", 5, 2, 0, "wald"]]}
# Felder: [x, z, Breite, Tiefe, Frucht]; Weizen und Mais wachsen im Grasnetz, "brach" ist gepflügt
const FELD := [[-186, 82, 26, 52, "weizen"], [-186, 138, 26, 34, "brach"], [-100, 96, 32, 46, "mais"], [-104, 146, 38, 30, "weizen"], [204, 118, 40, 24, "sonne"], [204, 146, 40, 22, "weizen"], [130, 166, 26, 34, "sonne"], [322, 176, 34, 40, "weizen"], [318, 92, 36, 36, "mais"], [424, 214, 40, 30, "weizen"], [340, 222, 40, 24, "brach"]]
# See zwischen Seebrück, Falkenhain und Nordhafen
const SEE := [Vector2(-66, -282), Vector2(-46, -271), Vector2(-24, -274), Vector2(-14, -296), Vector2(-13, -330), Vector2(-14, -362), Vector2(6, -388), Vector2(32, -402), Vector2(42, -424), Vector2(38, -452), Vector2(10, -468), Vector2(-40, -474), Vector2(-86, -460), Vector2(-104, -430), Vector2(-92, -390), Vector2(-80, -340), Vector2(-76, -304)]
static func see(x: float, z: float) -> float: # Abstand zum Seeufer, innen negativ; weit weg 60
	if x < -170 or x > 105 or z < -540 or z > -205: return 60.0
	var p := Vector2(x, z); var d := 1e9; for i in SEE.size(): d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, SEE[i], SEE[(i + 1) % SEE.size()])))
	return -d if Geometry2D.is_point_in_polygon(p, PackedVector2Array(SEE)) else minf(d, 60.0)
static func feld(x: float, z: float) -> String:
	for f: Array in FELD: if absf(x - f[0] - f[2] * .5) <= f[2] * .5 and absf(z - f[1] - f[3] * .5) <= f[3] * .5: return f[4]
	return ""
# ---------- Werkzeug
var w: Welt; var b: Bauer; var weit := Bauer.new(); var r := RandomNumberGenerator.new(); var busch: Array[Transform3D] = []; var dreher: Array = []
var _fe := {}
func _init(welt: Welt) -> void: w = welt; _fe = welt._felder128; r.seed = 4711; weit.ton = Color(1, 1, 1)
func hier(x: float, z: float) -> void: # Bauteile landen im Netz des 128-m-Felds
	var q := Vector2i(floori(x / 128.0), floori(z / 128.0)); if not _fe.has(q): _fe[q] = Bauer.new(); _fe[q].ton = Color(1, 1, 1)
	b = _fe[q]; b.marke("")
var _wf := {}
func dort(o: Vector3) -> void: # Landmarken je 256-m-Feld, weit sichtbar
	var q := Vector2i(floori(o.x / 256.0), floori(o.z / 256.0)); if not _wf.has(q): _wf[q] = Bauer.new(); _wf[q].ton = Color(1, 1, 1)
	weit = _wf[q]; weit.marke("")
func P(x: float, z: float, y := 0.0) -> Vector3: return Vector3(x, w.hoch(x, z) + y, z)
func frei(x: float, z: float, k := 1.5) -> bool: return not w.bei_haus(x, z, minf(k, 5.9)) and w.strasse(x, z) > k * .6 and Welt.fluss(x, z) > 9.5 and not w.ist_kahl(x, z, k * .4)
func viereck(m: String, p: Vector3, q: Vector3, s: Vector3, t: Vector3, n: Vector3) -> void: var l := p.distance_to(q); var h := p.distance_to(t); b.tri(m, p, q, s, n, Vector2(0, h), Vector2(l, h), Vector2(l, 0)); b.tri(m, p, s, t, n, Vector2(0, h), Vector2(l, 0), Vector2(0, 0))
func platz(x: float, z: float, bx: float, bz: float, m := "platten", kante := true) -> void: # gepflasterte Fläche, grasfrei
	var y := w.hoch(x + bx * .5, z + bz * .5) + .05; b.face(m, Vector3(x, y, z), Vector3(bx, 0, 0), Vector3(0, 0, bz), Vector3.UP, Vector2(x, z), 1, 1, Color(.86, .86, .86)); w.kahl(Rect2(x, z, bx, bz))
	if kante: for q: Array in [[bx * .5, -.06, bx + .24, .12], [bx * .5, bz + .06, bx + .24, .12], [-.06, bz * .5, .12, bz], [bx + .06, bz * .5, .12, bz]]: b.box("beton", Vector3(x + q[0], y - .06, z + q[1]), Vector3(q[2], .20, q[3]), Basis.IDENTITY, 0 if q[2] > q[3] else 2)
func drehb(a: float) -> Basis: return Basis(Vector3.UP, a)
# ---------- Bausteine
func ersatz(id: String, o: Vector3, a: float) -> bool: # fertiges CC0-Modell aus modelle/cc0 statt der Bauteile (docs/ASSETS.md)
	if not Modelle.fremd(id): return false
	var k := Modelle.knoten(id, 500.0); k.transform = Transform3D(drehb(a), o); w.add_child(k); var bo := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = k.mesh.create_trimesh_shape(); bo.add_child(cs); k.add_child(bo); return true
func container(x: float, z: float, a: float, farbe: String, y := 0.0) -> void:
	if ersatz("container", P(x, z, y), a): return
	var o := P(x, z, y) + Vector3(0, 1.30, 0); var B := drehb(a); b.box(farbe, o, Vector3(2.40, 2.52, 6.0), B, 1, 0, true); for s: float in [-1.0, 1.0]: for t: float in [-1.0, 1.0]: b.box("rahmen", o + B * Vector3(s * 1.2, 0, t * 3.0), Vector3(.12, 2.6, .12), B); b.box("rahmen", o + B * Vector3(s * 1.2, t * 1.26, 0), Vector3(.12, .12, 6.0), B, 2)
	for q: float in [-.55, -.2, .2, .55]: b.rohr("metall", o + B * Vector3(q, -1.15, 3.04), o + B * Vector3(q, 1.15, 3.04), .025, .025, 6)
	if y < .5: w.kahl(Rect2(x, z, 0, 0).grow(1.2))
func silo(x: float, z: float, rr: float, h: float, m := "trapez_hell") -> void:
	if ersatz("silo", P(x, z), 0.0): return
	var o := P(x, z); dort(o); weit.rohr("beton", o - Vector3(0, .3, 0), o + Vector3(0, .5, 0), rr + .25, rr + .25, 20, true); weit.rohr(m, o + Vector3(0, .5, 0), o + Vector3(0, h, 0), rr, rr, 22); weit.rohr("dachblech", o + Vector3(0, h, 0), o + Vector3(0, h + rr * .55, 0), rr + .12, .25, 22, true); for k in int(h / 1.6): weit.rohr("metall", o + Vector3(0, 1.4 + k * 1.6, 0), o + Vector3(0, 1.46 + k * 1.6, 0), rr + .03, rr + .03, 22)
	for s: float in [-.22, .22]: weit.balken("metall", o + Vector3(s, .5, rr + .16), o + Vector3(s, h + .6, rr + .16), .04)
	for k in int(h / .45): weit.balken("metall", o + Vector3(-.22, .7 + k * .45, rr + .16), o + Vector3(.22, .7 + k * .45, rr + .16), .025)
	weit.kbox(o + Vector3(0, h * .5, 0), Vector3(rr * 1.8, h, rr * 1.8)); weit.kbox(o + Vector3(0, h * .5, 0), Vector3(rr * 1.8, h, rr * 1.8), drehb(PI / 4))
func schornstein(x: float, z: float, h: float, rr := 1.5) -> void:
	if ersatz("schornstein", P(x, z), 0.0): return
	var o := P(x, z); dort(o); weit.box("beton", o + Vector3(0, .4, 0), Vector3(rr * 3, 1.2, rr * 3), Basis.IDENTITY, 0, 0, true); var n := 6
	for k in n: var f := float(k) / n; var g := float(k + 1) / n; weit.rohr("klinker" if k < 4 else ("weissholz" if k % 2 == 0 else "lack_rot"), o + Vector3(0, .9 + (h - .9) * f, 0), o + Vector3(0, .9 + (h - .9) * g, 0), lerpf(rr, rr * .62, f), lerpf(rr, rr * .62, g), 18)
	for k in 3: weit.rohr("metall", o + Vector3(0, h * (.35 + k * .3), 0), o + Vector3(0, h * (.35 + k * .3) + .12, 0), rr * 1.02, rr * 1.0, 18)
	weit.rohr("beton", o + Vector3(0, h, 0), o + Vector3(0, h + .4, 0), rr * .70, rr * .70, 18, true); weit.kbox(o + Vector3(0, h * .5, 0), Vector3(rr * 1.7, h, rr * 1.7))
func funkmast(x: float, z: float, h: float) -> void: # Gittermast rot-weiß mit Richtfunk und Abspannung
	if ersatz("funkmast", P(x, z), 0.0): return
	var o := P(x, z); dort(o); var n := int(h / 3.4); var hb := func(f: float) -> float: return lerpf(2.1, .42, pow(f, .8))
	for q in 4: var e := Vector3(1 if q % 2 else -1, 0, 1 if q / 2 else -1); weit.box("beton", o + e * 2.1 + Vector3(0, .1, 0), Vector3(1.1, .9, 1.1), Basis.IDENTITY, 0, 0, true)
	for k in n:
		var y0 := .5 + (h - .5) * k / n; var y1 := .5 + (h - .5) * (k + 1) / n; var a: float = hb.call(float(k) / n); var c: float = hb.call(float(k + 1) / n); var m := "lack_rot" if k / 2 % 2 == 0 else "weissholz"; var E := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
		for q in 4: var A: Vector3 = o + E[q] * a + Vector3(0, y0, 0); var B: Vector3 = o + E[q] * c + Vector3(0, y1, 0); var C: Vector3 = o + E[(q + 1) % 4] * a + Vector3(0, y0, 0); var D: Vector3 = o + E[(q + 1) % 4] * c + Vector3(0, y1, 0); weit.balken(m, A, B, .14); weit.balken(m, A, D, .06); weit.balken(m, C, B, .06); weit.balken(m, B, D, .07)
		if k < 3: weit.kbox(o + Vector3(0, (y0 + y1) * .5, 0), Vector3(a * 1.9, y1 - y0, a * 1.9))
	for q: Array in [[.52, .4, 1.1], [.60, 2.6, .9], [.72, 4.4, 1.0], [.80, 1.4, .7]]: var y: float = h * q[0]; var d := Vector3(cos(q[1]), 0, sin(q[1])); var s := o + Vector3(0, y, 0) + d * (float(hb.call(q[0])) + .35); weit.rohr("weissholz", s, s + d * .5, q[2] * .75, q[2] * .8, 16, true); weit.balken("metall", o + Vector3(0, y, 0), s, .10)
	for k in 6: var a := TAU * k / 6; weit.box("weissholz", o + Vector3(cos(a) * .9, h - 3.0, sin(a) * .9), Vector3(.30, 2.0, .14), drehb(-a + PI / 2))
	weit.rohr("metall", o + Vector3(0, h, 0), o + Vector3(0, h + 5.0, 0), .07, .03, 6); weit.rohr("lampe_rot", o + Vector3(0, h + 5.0, 0), o + Vector3(0, h + 5.35, 0), .14, .10, 8, true)
	for k in 4: var a := TAU * k / 4 + PI / 4; for f: float in [.55, .92]: var e := P(x + cos(a) * 17, z + sin(a) * 17); weit.balken("draht", o + Vector3(cos(a) * .6, h * f, sin(a) * .6), e, .035); if f > .9: weit.box("beton", e, Vector3(.9, .6, .9), drehb(a), 0, 0, true)
func leuchtturm(x: float, z: float) -> void:
	if ersatz("leuchtturm", P(x, z), 0.0): return
	var o := P(x, z); dort(o); weit.rohr("fels", o - Vector3(0, 2.2, 0), o + Vector3(0, .7, 0), 5.2, 4.2, 14, true); weit.kbox(o + Vector3(0, -.6, 0), Vector3(6.8, 2.6, 6.8)); var H := [0.7, 4.4, 8.1, 11.8, 15.5]; for k in 4: weit.rohr("weissholz" if k % 2 == 0 else "lack_rot", o + Vector3(0, H[k], 0), o + Vector3(0, H[k + 1], 0), 2.3 - k * .22, 2.08 - k * .22, 22)
	weit.box("altholz", o + Vector3(0, 1.75, 2.22), Vector3(1.0, 2.1, .2)); for k in 3: weit.box("fenster", o + Vector3(0, 5.6 + k * 3.4, 2.05 - k * .20), Vector3(.5, .8, .2))
	weit.rohr("beton", o + Vector3(0, 15.5, 0), o + Vector3(0, 15.8, 0), 2.2, 2.2, 22, true); weit.rohr("fenster", o + Vector3(0, 15.8, 0), o + Vector3(0, 17.8, 0), 1.05, 1.05, 12); weit.rohr("lampe", o + Vector3(0, 16.4, 0), o + Vector3(0, 17.3, 0), 1.07, 1.07, 12); weit.rohr("lack_rot", o + Vector3(0, 17.8, 0), o + Vector3(0, 19.0, 0), 1.4, .12, 16, true)
	for k in 14: var a := TAU * k / 14; var c := TAU * (k + 1) / 14; var A := o + Vector3(cos(a) * 2.1, 15.8, sin(a) * 2.1); var B := o + Vector3(cos(c) * 2.1, 15.8, sin(c) * 2.1); weit.balken("metall", A, A + Vector3(0, 1, 0), .04); weit.balken("metall", A + Vector3(0, 1, 0), B + Vector3(0, 1, 0), .04)
	weit.kbox(o + Vector3(0, 8, 0), Vector3(3.6, 16, 3.6))
func turmkirche(x: float, z: float, a: float) -> void: # Kirche: Schiff mit Ziegeldach, Turm mit Uhr und Spitze
	if ersatz("kirche", P(x, z), a): return
	var o := P(x, z); var B := drehb(a); dort(o); var q := func(m: String, c: Vector3, g: Vector3, f := false) -> void: weit.box(m, o + B * c, g, B, 1, 0, f)
	q.call("putz_warm", Vector3(0, 3.0, 3), Vector3(8.4, 6.6, 15), true); q.call("beton", Vector3(0, .1, 3), Vector3(8.8, .8, 15.4)); q.call("putz_warm", Vector3(0, 7.5, -6.6), Vector3(4.6, 15.6, 4.6), true); q.call("beton", Vector3(0, .1, -6.6), Vector3(5.0, .9, 5.0)); q.call("beton", Vector3(0, 11.4, -6.6), Vector3(4.9, .22, 4.9)); q.call("beton", Vector3(0, 15.3, -6.6), Vector3(5.0, .3, 5.0))
	for s: float in [-1.0, 1.0]:
		var n := B * Vector3(s * .80, .60, 0).normalized(); var X := B * Vector3(0, 0, 1); var A := o + B * Vector3(0, 9.6, -4.8); weit.face("ziegeldach", A, X * 15.6, B * Vector3(s * 4.7, -3.55, 0), n); weit.face("altholz", A - n * .12, X * 15.6, B * Vector3(s * 4.7, -3.55, 0), -n)
		for k in 4: q.call("fenster", Vector3(s * 4.22, 3.3, -1.6 + k * 3.4), Vector3(.1, 3.0, 1.0)); q.call("beton", Vector3(s * 4.25, 1.7, -1.6 + k * 3.4), Vector3(.2, .14, 1.3))
	for s: float in [-4.5, 10.5]: weit.tri("putz_warm", o + B * Vector3(-4.2, 6.3, s), o + B * Vector3(4.2, 6.3, s), o + B * Vector3(0, 9.5, s), B * Vector3(0, 0, 1 if s > 0 else -1), Vector2(0, 0), Vector2(8.4, 0), Vector2(4.2, -3.2))
	for k in 4: var c := B * drehb(k * PI / 2); var m := o + B * Vector3(0, 0, -6.6); weit.tri("falz", m + c * Vector3(-2.6, 15.4, 2.6), m + c * Vector3(2.6, 15.4, 2.6), m + Vector3(0, 23.5, 0), (c * Vector3(0, .3, .95)).normalized(), Vector2(0, 0), Vector2(5.2, 0), Vector2(2.6, -8.4)); weit.rohr("weissholz", m + c * Vector3(0, 13.4, 2.31), m + c * Vector3(0, 13.4, 2.36), .95, .95, 20, true); weit.balken("dunkel", m + c * Vector3(0, 13.4, 2.40), m + c * Vector3(.0, 14.1, 2.40), .09); weit.balken("dunkel", m + c * Vector3(0, 13.4, 2.40), m + c * Vector3(.45, 13.2, 2.40), .09); weit.box("dunkel", m + c * Vector3(0, 9.6, 2.31), Vector3(1.3, 2.0, .08), c)
	q.call("altholz", Vector3(0, 1.5, -8.95), Vector3(1.8, 2.8, .16)); var sp := o + B * Vector3(0, 23.3, -6.6); weit.balken("lack_gelb", sp, sp + Vector3(0, 1.7, 0), .08); weit.balken("lack_gelb", sp + B * Vector3(-.45, 1.15, 0), sp + B * Vector3(.45, 1.15, 0), .08); w.kahl(Rect2(o.x, o.z, 0, 0).grow(5.0))
func uhrturm(x: float, z: float) -> void: # Rathausturm am Stadtplatz
	if ersatz("uhrturm", P(x, z), 0.0): return
	var o := P(x, z); dort(o); weit.box("beton", o + Vector3(0, .3, 0), Vector3(5.4, 1.2, 5.4), Basis.IDENTITY, 0, 0, true); weit.box("klinker", o + Vector3(0, 7.5, 0), Vector3(4.2, 14.4, 4.2), Basis.IDENTITY, 1, 0, true); for y: float in [4.6, 9.2, 14.6]: weit.box("beton", o + Vector3(0, y, 0), Vector3(4.5, .3, 4.5))
	for k in 4: var c := drehb(k * PI / 2); weit.box("fenster", o + c * Vector3(0, 6.9, 2.1), Vector3(1.1, 2.2, .1), c); weit.rohr("weissholz", o + c * Vector3(0, 12.2, 2.1), o + c * Vector3(0, 12.2, 2.18), 1.25, 1.25, 22, true); weit.balken("dunkel", o + c * Vector3(0, 12.2, 2.22), o + c * Vector3(.55, 12.9, 2.22), .10); weit.balken("dunkel", o + c * Vector3(0, 12.2, 2.22), o + c * Vector3(-.1, 13.2, 2.22), .07); weit.tri("falz", o + c * Vector3(-2.5, 14.7, 2.5), o + c * Vector3(2.5, 14.7, 2.5), o + Vector3(0, 18.6, 0), (c * Vector3(0, .5, .85)).normalized(), Vector2.ZERO, Vector2(5, 0), Vector2(2.5, -4.6)); weit.box("altholz", o + c * Vector3(0, 1.9, 2.1), Vector3(1.4, 2.4, .12), c)
	weit.rohr("metall", o + Vector3(0, 18.4, 0), o + Vector3(0, 21.5, 0), .06, .03, 6); b.box("lack_rot", o + Vector3(.75, 20.6, 0), Vector3(1.5, .9, .03))
func windrad(x: float, z: float, h: float) -> void:
	if ersatz("windrad", P(x, z), 0.0): return
	var o := P(x, z); dort(o); weit.rohr("beton", o - Vector3(0, .4, 0), o + Vector3(0, .5, 0), 2.6, 2.4, 16, true); weit.rohr("weissholz", o + Vector3(0, .5, 0), o + Vector3(0, h, 0), 1.25, .7, 18); weit.box("weissholz", o + Vector3(0, h + .55, -.6), Vector3(1.7, 1.7, 4.4)); weit.rohr("weissholz", o + Vector3(0, h + .55, 1.6), o + Vector3(0, h + .55, 2.6), .85, .35, 14, true); weit.kbox(o + Vector3(0, h * .5, 0), Vector3(2, h, 2)); weit.box("altholz", o + Vector3(0, 1.6, 1.18), Vector3(.8, 2.0, .12))
	var f := Bauer.new(); f.ton = Color(1, 1, 1); for k in 3: var c := Basis(Vector3.BACK, TAU * k / 3); for e in 4: var y0 := .4 + e * 3.1; var br: float = [1.15, .95, .68, .42][e]; f.box("lack_rot" if e == 3 else "weissholz", c * Vector3(0, y0 + 1.55, 0), Vector3(br, 3.12, .16 - e * .03), c * Basis(Vector3.UP, .30 - e * .06))
	var m := MeshInstance3D.new(); m.mesh = f.netz(); m.position = o + Vector3(0, h + .55, 2.2); m.visibility_range_end = 700; w.add_child(m); m.create_tween().set_loops().tween_property(m, "rotation:z", -TAU, 9.0).from(0.0)
func portalkran(x: float, z: float, a: float, sp: float, h: float) -> void:
	if ersatz("portalkran", P(x, z), a): return
	var o := P(x, z); var B := drehb(a); dort(o)
	for s: float in [-1.0, 1.0]:
		for t: float in [-2.6, 2.6]: weit.balken("lack_gelb", o + B * Vector3(s * sp * .5, 0, t), o + B * Vector3(s * sp * .5, h, t * .45), .42, .42); weit.box("dunkel", o + B * Vector3(s * sp * .5, .3, t), Vector3(.7, .7, 1.3), B, 0, 0, true)
		weit.balken("lack_gelb", o + B * Vector3(s * sp * .5, h * .42, -2.0), o + B * Vector3(s * sp * .5, h * .42, 2.0), .26); weit.kbox(o + B * Vector3(s * sp * .5, h * .5, 0), Vector3(.6, h, 4), B)
	for t: float in [-.9, .9]: weit.balken("lack_gelb", o + B * Vector3(-sp * .5 - 5, h + .3, t), o + B * Vector3(sp * .5 + 5, h + .3, t), .5, .9)
	for k in int(sp / 2.0) + 5: var u := -sp * .5 - 4.6 + k * 2.0; weit.balken("lack_gelb", o + B * Vector3(u, h + .3, -.9), o + B * Vector3(u + 1.0, h + .3, .9), .12)
	weit.box("dunkel", o + B * Vector3(sp * .18, h - .4, 0), Vector3(2.0, 1.0, 2.4), B); weit.box("fenster", o + B * Vector3(-sp * .38, h - 1.3, 0), Vector3(1.9, 1.9, 1.7), B); for t: float in [-.6, .6]: weit.balken("draht", o + B * Vector3(sp * .18, h - .8, t), o + B * Vector3(sp * .18, h * .45, t), .05)
	weit.box("lack_gelb", o + B * Vector3(sp * .18, h * .44, 0), Vector3(2.5, .4, 1.4), B)
func boot(x: float, z: float, a: float, l: float, farbe: String, kabine := false) -> void: # liegt im Wasser
	if ersatz("boot", Vector3(x, Welt.WASSER, z), a): return
	var B := drehb(a); var o := Vector3(x, Welt.WASSER + .06, z); var st := [[-.5, .30, .60], [-.30, .46, .52], [.05, .50, .50], [.32, .36, .58], [.46, .14, .70], [.5, .01, .74]]; b.marke("")
	for i in st.size() - 1:
		var p: Array = st[i]; var q: Array = st[i + 1]
		for s: float in [-1.0, 1.0]:
			var A := o + B * Vector3(s * p[1] * l * .36, p[2] * l * .20, -p[0] * l); var C := o + B * Vector3(s * q[1] * l * .36, q[2] * l * .20, -q[0] * l); var D := o + B * Vector3(s * q[1] * l * .20, -.28, -q[0] * l * .92); var E := o + B * Vector3(s * p[1] * l * .22, -.32, -p[0] * l * .96); var n := B * Vector3(s * .9, .1, -.25).normalized(); viereck(farbe, A, C, D, E, n); viereck("altholz", A - n * .06, C - n * .06, D - n * .06, E - n * .06, -n); b.balken("altholz", A, C, .09, .07)
	b.box("altholz", o + B * Vector3(0, -.08, .06 * l), Vector3(l * .26, .06, l * .78), B, 2, 0, true); for k in 3: b.box("altholz", o + B * Vector3(0, l * .055, l * (.30 - k * .24)), Vector3(l * .30, .05, .28), B, 0)
	b.face(farbe, o + B * Vector3(-.30 * l * .36, l * .12, .5 * l), B * Vector3(.60 * l * .36, 0, 0), Vector3(0, -l * .12 - .28, 0), B * Vector3(0, 0, 1))
	if kabine: b.box("weissholz", o + B * Vector3(0, l * .19, -.08 * l), Vector3(l * .24, l * .22, l * .24), B, 0, 0, true); b.box("fenster", o + B * Vector3(0, l * .225, -.08 * l), Vector3(l * .245, l * .08, l * .245), B); b.box(farbe, o + B * Vector3(0, l * .31, -.08 * l), Vector3(l * .27, .08, l * .28), B)
	b.kbox(o + B * Vector3(0, .1, 0), Vector3(l * .32, .7, l * .8), B)
func steg(A: Vector2, C: Vector2, br := 2.2) -> void: # Holzsteg auf Pfählen
	var d := (C - A).normalized(); var l := A.distance_to(C); var a := atan2(d.x, d.y); var B := drehb(a); var y := .10; b.marke(""); var n := int(l / .30)
	for k in n: var p := A + d * (k + .5) * .30; b.box("altholz", Vector3(p.x, y + r.randf_range(-.008, .008), p.y), Vector3(br, .07, .27), B, 0, 0b110000 if k % 3 else 0)
	for s: float in [-.38, .38]: b.balken("altholz", Vector3(A.x, y - .16, A.y) + B * Vector3(s * br, 0, 0), Vector3(C.x, y - .16, C.y) + B * Vector3(s * br, 0, 0), .16, .20)
	for k in int(l / 3.2) + 1: for s: float in [-.5, .5]: var p := A + d * minf(l, k * 3.2); var q := Vector3(p.x, 0, p.y) + B * Vector3(s * br, 0, 0); b.rohr("altholz", q - Vector3(0, 2.4, 0), q + Vector3(0, .95 if k % 2 == 0 else .3, 0), .12, .11, 7, true)
	b.kbox(Vector3((A.x + C.x) * .5, y - .07, (A.y + C.y) * .5), Vector3(br, .22, l), B); w.kahl(Rect2(A, Vector2.ZERO).expand(C).grow(br * .5))
func laterne(p: Vector3, d: Vector3) -> void:
	if ersatz("laterne", p, atan2(d.x, d.z)): return
	b.marke(""); b.rohr("metall", p - Vector3(0, .3, 0), p + Vector3(0, 4.4, 0), .07, .045, 7, true); b.balken("metall", p + Vector3(0, 4.35, 0), p + Vector3(0, 4.5, 0) + d * .9, .05); b.box("dunkel", p + Vector3(0, 4.48, 0) + d * 1.05, Vector3(.42, .09, .42)); b.box("lampe", p + Vector3(0, 4.42, 0) + d * 1.05, Vector3(.32, .04, .32)); b.kbox(p + Vector3(0, 2.2, 0), Vector3(.16, 4.4, .16))
func bank(x: float, z: float, a: float) -> void: var o := P(x, z); var B := drehb(a); for k in 3: b.box("latte", o + B * Vector3(0, .46, -.16 + k * .16), Vector3(1.8, .05, .13), B, 0)
func bank2(x: float, z: float, a: float) -> void: # Bank mit Lehne
	if ersatz("bank", P(x, z), a): return
	bank(x, z, a); var o := P(x, z); var B := drehb(a); for k in 2: b.box("latte", o + B * Vector3(0, .68 + k * .17, -.27), Vector3(1.8, .13, .05), B * Basis(Vector3.RIGHT, -.15), 0)
	for s: float in [-.75, .75]: b.box("metall", o + B * Vector3(s, .24, 0), Vector3(.07, .46, .42), B); b.box("metall", o + B * Vector3(s, .68, -.26), Vector3(.05, .46, .05), B)
	b.kbox(o + Vector3(0, .35, 0), Vector3(1.8, .6, .5), B)
func beet(x: float, z: float, bx: float, bz: float) -> void: # Hochbeet mit Sträuchern
	var o := P(x, z); for q: Array in [[0, -bz * .5, bx, .16], [0, bz * .5, bx, .16], [-bx * .5, 0, .16, bz], [bx * .5, 0, .16, bz]]: b.box("beton", o + Vector3(q[0], .22, q[1]), Vector3(q[2], .56, q[3]), Basis.IDENTITY, 0 if q[2] > q[3] else 2, 0, true)
	b.face("erde", o + Vector3(-bx * .5, .40, -bz * .5), Vector3(bx, 0, 0), Vector3(0, 0, bz), Vector3.UP); for k in maxi(2, int(maxf(bx, bz) / 1.1)): var f := (k + .5) / maxi(2, int(maxf(bx, bz) / 1.1)) - .5; busch.append(Transform3D(drehb(r.randf() * TAU) * r.randf_range(.34, .52), o + Vector3(f * bx if bx > bz else r.randf_range(-.2, .2), .36, f * bz if bz >= bx else r.randf_range(-.2, .2))))
func hecke(x0: float, z0: float, x1: float, z1: float) -> void: var l := Vector2(x0, z0).distance_to(Vector2(x1, z1)); for k in int(l / .95) + 1: var f := k * .95 / maxf(l, .1); var x := lerpf(x0, x1, f); var z := lerpf(z0, z1, f); if frei(x, z, .8): busch.append(Transform3D(drehb(r.randf() * TAU) * Basis.from_scale(Vector3(.60, .72, .60)), P(x, z)))
func marktstand(x: float, z: float, a: float, farbe: String) -> void:
	if ersatz("marktstand", P(x, z), a): return
	var o := P(x, z); var B := drehb(a); for sx: float in [-1.4, 1.4]: for sz: float in [-1.0, 1.0]: b.box("bauholz", o + B * Vector3(sx, 1.2, sz), Vector3(.08, 2.4 + (.35 if sz < 0 else 0.0), .08), B)
	for k in 8: b.face(farbe if k % 2 else "weissholz", o + B * Vector3(-1.72 + k * .43, 2.72, -1.35), B * Vector3(.43, 0, 0), B * Vector3(0, -.62, 2.75), (B * Vector3(0, .97, .22)).normalized()); b.face(farbe if k % 2 else "weissholz", o + B * Vector3(-1.72 + k * .43, 2.70, -1.35), B * Vector3(.43, 0, 0), B * Vector3(0, -.62, 2.75), -(B * Vector3(0, .97, .22)).normalized()); b.face(farbe if k % 2 else "weissholz", o + B * Vector3(-1.72 + k * .43, 2.10, 1.40), B * Vector3(.43, 0, 0), B * Vector3(0, -.26, 0), B * Vector3(0, 0, 1))
	b.box("bauholz", o + B * Vector3(0, .5, .55), Vector3(2.8, 1.0, .8), B, 0, 0, true); for k in 4: b.box("altholz", o + B * Vector3(-1.02 + k * .68, 1.10, .55), Vector3(.56, .22, .6), B, 0); b.box(["lack_rot", "gruen", "stroh", "lack_gelb"][k], o + B * Vector3(-1.02 + k * .68, 1.20, .55), Vector3(.48, .10, .52), B)
func holzstapel(x: float, z: float, a: float, l: float, n: int, rr := .24) -> void: # Stämme mit hellen Schnittflächen
	var o := P(x, z); var B := drehb(a); b.marke("")
	for y in 4:
		for k in n - y: var c := o + B * Vector3((k - (n - y - 1) * .5) * rr * 2.05, rr + y * rr * 1.78, 0); var s := r.randf_range(-.18, .18); b.rohr("borke", c + B * Vector3(0, 0, -l * .5 + s), c + B * Vector3(0, 0, l * .5 + s), rr, rr * .92, 8); for t: float in [-1.0, 1.0]: b.rohr("bauholz", c + B * Vector3(0, 0, (l * .5) * t + s - t * .02), c + B * Vector3(0, 0, (l * .5) * t + s), rr * .96, rr * .96, 8, true)
	b.kbox(o + Vector3(0, rr * 3.0, 0), Vector3(n * rr * 1.7, rr * 6.4, l), B); w.kahl(Rect2(x, z, 0, 0).grow(minf(l, n * rr * 2) * .5))
func ballen(x: float, z: float, a: float, y := 0.0) -> void: var o := P(x, z, .68 + y); var d := Vector3(cos(a), 0, sin(a)); b.rohr("stroh", o - d * .62, o + d * .62, .68, .68, 16, true); b.rohr("stroh", o + d * .60, o - d * .62, .68, .68, 16, true); b.kbox(o, Vector3(1.2, 1.3, 1.2), drehb(-a))
func koppel(x0: float, z0: float, x1: float, z1: float) -> void: # Weidezaun
	var l := Vector2(x0, z0).distance_to(Vector2(x1, z1)); var n := maxi(1, roundi(l / 2.6)); 
	for k in n + 1:
		var f := float(k) / n; var p := P(lerpf(x0, x1, f), lerpf(z0, z1, f)); if not frei(p.x, p.z, 1.0) or k < n and not frei(lerpf(x0, x1, f + 1.0 / n), lerpf(z0, z1, f + 1.0 / n), 1.0): continue
		b.marke(""); b.box("altholz", p + Vector3(0, .55, 0), Vector3(.13, 1.4, .13)); if k < n: var g := float(k + 1) / n; var q := P(lerpf(x0, x1, g), lerpf(z0, z1, g)); for y: float in [.55, 1.02]: b.balken("altholz", p + Vector3(0, y, 0), q + Vector3(0, y + .03, 0), .05, .13)
func kieshaufen(x: float, z: float, rr: float, h: float, m := "kies") -> void: # Schüttkegel mit unruhigem Rand
	var o := P(x, z, -.1); b.marke(""); var n := 14; var A := []; var B := []; for k in n: var a := TAU * k / n; var u := rr * r.randf_range(.86, 1.12); A.append(o + Vector3(cos(a) * u, 0, sin(a) * u)); B.append(o + Vector3(cos(a) * u * .45, h * r.randf_range(.56, .68), sin(a) * u * .45))
	var t := o + Vector3(r.randf_range(-.3, .3), h, r.randf_range(-.3, .3)); for k in n: var j := (k + 1) % n; var no := ((A[k] as Vector3) - o + ((A[j] as Vector3) - o)).normalized() * .6 + Vector3(0, .8, 0); viereck(m, A[k], A[j], B[j], B[k], no.normalized()); b.tri(m, B[k], B[j], t, no.normalized(), Vector2(0, 0), Vector2(1, 0), Vector2(.5, 1)); b.kol.append_array(PackedVector3Array([A[k], A[j], B[j], A[k], B[j], B[k], B[k], B[j], t]))
	w.kahl(Rect2(x, z, 0, 0).grow(rr), true)
func foerderband(x: float, z: float, a: float, l: float, h: float) -> void:
	var o := P(x, z); var B := drehb(a); var A := o + B * Vector3(0, .8, 0); var C := o + B * Vector3(0, h, -l); dort(o); for s: float in [-.55, .55]: weit.balken("lack_gelb", A + B * Vector3(s, 0, 0), C + B * Vector3(s, 0, 0), .10, .34)
	weit.balken("dunkel", A + Vector3(0, .10, 0), C + Vector3(0, .10, 0), .95, .05); for f: float in [.35, .68, .95]: var p := A.lerp(C, f); for s: float in [-.55, .55]: weit.balken("lack_gelb", p + B * Vector3(s, 0, 0), Vector3(p.x, o.y, p.z) + B * Vector3(s * 1.7, 0, 0), .12)
	weit.box("lack_gelb", A + B * Vector3(0, .5, .6), Vector3(1.9, 1.5, 1.9), B, 1, 0, true); weit.kbox(A.lerp(C, .5), Vector3(1.1, .5, l), B * Basis(Vector3.RIGHT, atan2(h - .8, l)))
func tank(x: float, z: float, a: float, l: float, rr: float) -> void: var o := P(x, z, rr + .6); var B := drehb(a); b.marke(""); b.rohr("weissholz", o - B.z * l * .5, o + B.z * l * .5, rr, rr, 20); for s: float in [-1.0, 1.0]: b.rohr("weissholz", o + B.z * s * l * .5, o + B.z * s * (l * .5 + rr * .4), rr, rr * .55, 20, true); b.box("beton", o + B.z * s * l * .3 - Vector3(0, rr * .8, 0), Vector3(rr * 1.7, rr * 1.0 + .5, .5), B, 0, 0, true)
func kugeltank(x: float, z: float, rr: float) -> void:
	var o := P(x, z, rr + 1.4); dort(o); for k in 8: var a := PI * k / 8 - PI / 2; var c := PI * (k + 1) / 8 - PI / 2; weit.rohr("weissholz", o + Vector3(0, sin(a) * rr, 0), o + Vector3(0, sin(c) * rr, 0), maxf(.02, cos(a) * rr), maxf(.02, cos(c) * rr), 20)
	for k in 6: var a := TAU * k / 6; weit.rohr("metall", o + Vector3(cos(a) * rr * .92, -rr - 1.4, sin(a) * rr * .92), o + Vector3(cos(a) * rr * .92, 0, sin(a) * rr * .92), .14, .14, 8)
	weit.rohr("lack_rot", o + Vector3(0, -.12, 0), o + Vector3(0, .12, 0), rr * 1.01, rr * 1.01, 20); weit.kbox(o, Vector3(rr * 1.5, rr * 2.6, rr * 1.5))
func rohrbruecke(x0: float, z0: float, x1: float, z1: float, h := 4.6) -> void:
	var A := P(x0, z0, h); var C := P(x1, z1, h); var d := (C - A).normalized(); var q := d.cross(Vector3.UP); dort(A); for k in 3: weit.rohr(["weissholz", "lack_gelb", "metall"][k], A + q * (k - 1) * .75, C + q * (k - 1) * .75, [.30, .16, .24][k], [.30, .16, .24][k], 12)
	var n := maxi(1, int(A.distance_to(C) / 7.0)); for k in n + 1: var p := A.lerp(C, float(k) / n); for s: float in [-1.0, 1.0]: weit.balken("rostblech", p + q * s * 1.2 - Vector3(0, h, 0), p + q * s * 1.2, .20); weit.kbox(p + q * s * 1.2 - Vector3(0, h * .5, 0), Vector3(.25, h, .25))
	for k in n + 1: var p := A.lerp(C, float(k) / n); weit.balken("rostblech", p - q * 1.3 - Vector3(0, .38, 0), p + q * 1.3 - Vector3(0, .38, 0), .20)
func hochsitz(x: float, z: float, a: float, h := 4.2) -> void: # Jagdkanzel
	var o := P(x, z); var B := drehb(a); b.marke(""); for s: float in [-1.0, 1.0]: for t: float in [-1.0, 1.0]: b.balken("altholz", o + B * Vector3(s * 1.25, -.2, t * 1.25), o + B * Vector3(s * .85, h, t * .85), .14); b.kbox(o + B * Vector3(s * 1.05, h * .5, t * 1.05), Vector3(.18, h, .18), B)
	b.box("altholz", o + Vector3(0, h, 0), Vector3(2.1, .12, 2.1), B, 0, 0, true); for q: Array in [[0, 1, 2.1, .06], [-1, 0, .06, 2.1], [1, 0, .06, 2.1], [0, -1, 2.1, .06]]: b.box("altholz", o + B * Vector3(q[0], h + .5, q[1]), Vector3(q[2], 1.0, q[3]), B, 0, 0, true)
	for s: float in [-1.0, 1.0]: for t: float in [-1.0, 1.0]: b.box("altholz", o + B * Vector3(s, h + 1.0, t), Vector3(.09, 2.0, .09), B)
	b.box("falz", o + Vector3(0, h + 2.1, 0), Vector3(2.7, .08, 2.7), B * Basis(Vector3.RIGHT, .12)); for s: float in [-.25, .25]: b.balken("altholz", o + B * Vector3(s, 0, 2.6), o + B * Vector3(s, h + .1, 1.1), .07); 
	for k in 10: b.balken("altholz", (o + B * Vector3(-.25, 0, 2.6)).lerp(o + B * Vector3(-.25, h + .1, 1.1), (k + .5) / 10.0), (o + B * Vector3(.25, 0, 2.6)).lerp(o + B * Vector3(.25, h + .1, 1.1), (k + .5) / 10.0), .05)
func aussichtsturm(x: float, z: float, h: float) -> void: # Holzturm mit drei Ebenen
	var o := P(x, z); dort(o); var E := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	for k in 3:
		var y0 := h * k / 3; var y1 := h * (k + 1) / 3; var a := 2.7 - k * .35; var c := 2.7 - (k + 1) * .35
		for q in 4: var A: Vector3 = o + E[q] * a + Vector3(0, y0, 0); var B: Vector3 = o + E[q] * c + Vector3(0, y1, 0); var D: Vector3 = o + E[(q + 1) % 4] * c + Vector3(0, y1, 0); var C: Vector3 = o + E[(q + 1) % 4] * a + Vector3(0, y0, 0); weit.balken("altholz", A, B, .26); weit.balken("altholz", A, D, .13); weit.balken("altholz", C, B, .13); weit.balken("altholz", B, D, .18); weit.kbox((A + B) * .5, Vector3(.35, y1 - y0, .35))
		weit.box("altholz", o + Vector3(0, y1, 0), Vector3(c * 2.3, .14, c * 2.3), Basis.IDENTITY, 0, 0, true)
	for q in 4:
		var A: Vector3 = o + E[q] * 1.85 + Vector3(0, h, 0); var B: Vector3 = o + E[(q + 1) % 4] * 1.85 + Vector3(0, h, 0); for y: float in [.5, 1.05]: weit.balken("altholz", A + Vector3(0, y, 0), B + Vector3(0, y, 0), .09)
		weit.balken("altholz", A, A + Vector3(0, 2.6, 0), .16); weit.tri("falz", A + Vector3(0, 2.5, 0) + E[q] * .5, B + Vector3(0, 2.5, 0) + E[(q + 1) % 4] * .5, o + Vector3(0, 4.4 + h, 0), (E[q] + E[(q + 1) % 4] + Vector3(0, 1.6, 0)).normalized(), Vector2.ZERO, Vector2(4, 0), Vector2(2, -3)); weit.tri("altholz", A + Vector3(0, 2.5, 0) + E[q] * .5, B + Vector3(0, 2.5, 0) + E[(q + 1) % 4] * .5, o + Vector3(0, 4.4 + h, 0), -(E[q] + E[(q + 1) % 4] + Vector3(0, 1.6, 0)).normalized(), Vector2.ZERO, Vector2(4, 0), Vector2(2, -3))
func feuerstelle(x: float, z: float) -> void:
	var o := P(x, z); b.marke(""); w.kahl(Rect2(x, z, 0, 0).grow(1.6), true)
	for k in 9:
		var a := TAU * k / 9; b.box("fels", o + Vector3(cos(a) * .72, .10, sin(a) * .72), Vector3(.30, .26, .24), drehb(-a + r.randf_range(-.3, .3))); if k % 3: continue
		b.balken("borke", o + Vector3(cos(a) * .45, .03, sin(a) * .45), o + Vector3(-cos(a) * .1, .42, -sin(a) * .1), .11); var c := o + Vector3(cos(a) * 2.5, .24, sin(a) * 2.5); var d := Vector3(-sin(a), 0, cos(a)); b.rohr("borke", c - d * .9, c + d * .9, .24, .24, 8, true)
func pool(x: float, z: float, bx: float, bz: float) -> void: platz(x - 1.4, z - 1.4, bx + 2.8, bz + 2.8, "platten"); var y := w.hoch(x, z); b.box("beton", Vector3(x + bx * .5, y + .08, z + bz * .5), Vector3(bx + .5, .10, bz + .5)); b.box("wasser", Vector3(x + bx * .5, y + .11, z + bz * .5), Vector3(bx, .08, bz)); for k in 2: b.box("weissholz", Vector3(x + 1.0 + k * 1.3, y + .32, z - .75), Vector3(.62, .10, 1.7), Basis(Vector3.RIGHT, -.12), 2)
func solarfeld(x: float, z: float, n: int, m: int) -> void:
	for i in n:
		for j in m:
			var px := x + i * 6.4; var pz := z + j * 4.6; if not frei(px, pz, 3.0) or not frei(px + 5.4, pz, 2.0): continue
			hier(px, pz); var o := P(px, pz); var B := Basis(Vector3.RIGHT, .48)
			for q in 5: for e in 2: b.face("solar", o + Vector3(q * 1.08, 1.35, 0) + B * Vector3(0, .06, e * 1.78), Vector3(1.04, 0, 0), B * Vector3(0, 0, -1.72), B.y)
			b.box("rahmen", o + Vector3(2.7, 1.33, 0), Vector3(5.5, .05, 3.55), B, 0); b.kbox(o + Vector3(2.7, 1.33, 0), Vector3(5.5, .12, 3.5), B)
			for s: float in [.6, 4.8]: b.balken("metall", o + Vector3(s, -.2, .7), o + Vector3(s, 1.0, .7), .09); b.balken("metall", o + Vector3(s, -.2, -.9), o + Vector3(s, 1.75, -.9), .09)
			w.sperre(px + 2.7, pz, 3.0)
func tennis(x: float, z: float) -> void:
	platz(x, z, 12, 24, "sport", false); var y := w.hoch(x, z) + .07; for q: Array in [[1, 1, 10, .08], [1, 23, 10, .08], [1, 1, .08, 22], [11, 1, .08, 22], [2.4, 1, .08, 22], [9.6, 1, .08, 22], [2.4, 6, 7.2, .08], [2.4, 18, 7.2, .08], [6, 6, .08, 12]]: b.face("weissholz", Vector3(x + q[0], y, z + q[1]), Vector3(q[2], 0, 0), Vector3(0, 0, q[3]), Vector3.UP)
	b.box("zaunnetz", Vector3(x + 6, y + .5, z + 12), Vector3(11.4, .95, .03)); for s: float in [.3, 11.7]: b.rohr("metall", Vector3(x + s, y, z + 12), Vector3(x + s, y + 1.1, z + 12), .05, .05, 7, true)
func spielplatz(x: float, z: float) -> void: # Schaukel, Rutsche, Sandkasten
	platz(x, z, 12, 9, "sand", true); var o := P(x + 3, z + 3); for s: float in [-1.7, 1.7]: for t: float in [-1.0, 1.0]: b.balken("lack_rot", o + Vector3(s, 0, t), o + Vector3(s, 2.5, 0), .10)
	b.balken("lack_rot", o + Vector3(-1.8, 2.5, 0), o + Vector3(1.8, 2.5, 0), .11); for s: float in [-.8, .8]: b.box("dunkel", o + Vector3(s, .55, 0), Vector3(.5, .05, .24)); for t: float in [-.22, .22]: b.balken("draht", o + Vector3(s + t, .55, 0), o + Vector3(s + t, 2.45, 0), .02)
	var q := P(x + 9, z + 4); for s: float in [-.55, .55]: for t: float in [-.55, .55]: b.box("lack_gelb", q + Vector3(s, 1.2, t), Vector3(.1, 2.4, .1))
	b.box("latte", q + Vector3(0, 1.45, 0), Vector3(1.2, .08, 1.2), Basis.IDENTITY, 0, 0, true); b.face("lack_blau", q + Vector3(-.4, 1.5, .6), Vector3(.8, 0, 0), Vector3(0, -1.35, 2.6), Vector3(0, .89, .46)); for s: float in [-.42, .42]: b.balken("lack_blau", q + Vector3(s, 1.6, .6), q + Vector3(s, .25, 3.2), .05, .2)
func wohnmobil(x: float, z: float, a: float) -> void: var o := P(x, z); var B := drehb(a); b.marke(""); b.box("weissholz", o + B * Vector3(0, 1.5, 0), Vector3(2.1, 2.1, 5.2), B, 2, 0, true); b.box("lack_blau", o + B * Vector3(0, 1.1, 0), Vector3(2.12, .22, 5.22), B, 2); for s: float in [-1.0, 1.0]: b.box("fenster", o + B * Vector3(s * 1.05, 1.8, -.6), Vector3(.04, .7, 1.5), B); b.rohr("dunkel", o + B * Vector3(s * .92, .36, .5), o + B * Vector3(s * 1.1, .36, .5), .36, .36, 14, true)
func liste(n: String) -> Array: # freie Bauplätze einer Stadt (ohne Landeplatz): [Mitte x, Mitte z, Tiefe]
	var o := []; var li: PackedStringArray = Welt.STADT[n][2].split(" "); var letzt := li.rfind("-")
	for i in li.size(): if li[i] == "-" and i != letzt: var nord := i / 4 % 2 == 0; o.append(Vector2((Welt.STADT[n][0] + [-11, -6, 3, 8][i % 4] + 1.5) * G.T, (Welt.STADT[n][1] + (4.2 if i < 8 else 9.0) * (-1 if nord else 1)) * G.T))
	return o
func bagger(x: float, z: float, a: float) -> void: # Raupenbagger
	if ersatz("bagger", P(x, z), a): return
	var o := P(x, z); var B := drehb(a); dort(o); for s: float in [-1.05, 1.05]: weit.box("dunkel", o + B * Vector3(s, .42, 0), Vector3(.55, .84, 3.6), B, 2, 0, true)
	var C := B * drehb(.5); weit.box("lack_gelb", o + C * Vector3(0, 1.45, .4), Vector3(2.4, 1.1, 3.0), C, 0, 0, true); weit.box("fenster", o + C * Vector3(-.65, 2.4, -.5), Vector3(1.0, 1.5, 1.4), C); weit.box("lack_gelb", o + C * Vector3(-.65, 3.2, -.5), Vector3(1.1, .1, 1.5), C)
	var p1 := o + C * Vector3(.4, 1.6, -1.0); var p2 := o + C * Vector3(.4, 4.6, -3.6); var p3 := o + C * Vector3(.4, 2.6, -6.2); weit.balken("lack_gelb", p1, p2, .38, .55); weit.balken("lack_gelb", p2, p3, .30, .42); weit.box("dunkel", p3 + Vector3(0, -.4, 0), Vector3(1.2, .9, .8), C * Basis(Vector3.RIGHT, .4)); weit.balken("metall", o + C * Vector3(.4, 2.0, -1.3), p1.lerp(p2, .6), .12)
func kuppel(x: float, z: float, rr: float) -> void: # Radarkuppel auf Sockelbau
	var o := P(x, z); dort(o); weit.rohr("putz_grau", o - Vector3(0, .3, 0), o + Vector3(0, 3.6, 0), rr * .92, rr * .92, 24, true); weit.box("altholz", o + Vector3(0, 1.3, rr * .92), Vector3(1.4, 2.5, .2)); for k in 7: var a := PI * .5 * k / 7 - .35; var c := PI * .5 * (k + 1) / 7 - .35 + (.35 if k == 6 else 0.0); weit.rohr("weissholz", o + Vector3(0, 5.0 + sin(a) * rr, 0), o + Vector3(0, 5.0 + sin(c) * rr, 0), cos(a) * rr, maxf(.02, cos(c) * rr), 24)
	weit.kbox(o + Vector3(0, 3.4, 0), Vector3(rr * 1.6, 7.0, rr * 1.6)); weit.kbox(o + Vector3(0, 3.4, 0), Vector3(rr * 1.6, 7.0, rr * 1.6), drehb(PI / 4))
func such(x: float, z: float, rr: float) -> Vector2: # nächster freier Fleck; merkt ihn als belegt
	for k in 18:
		for i in maxi(1, k * 6):
			var a := TAU * i / maxi(1, k * 6); var p := Vector2(x + cos(a) * k * 2.5, z + sin(a) * k * 2.5); var gut := frei(p.x, p.y, rr) and w.strasse(p.x, p.y) > rr + .8
			for q in 8: gut = gut and frei(p.x + cos(q * PI / 4) * rr, p.y + sin(q * PI / 4) * rr, 1.0)
			if gut and not w.zu_nah(p.x, p.y, rr): w.sperre(p.x, p.y, rr); hier(p.x, p.y); return p
	return Vector2.INF
func an(x: float, z: float, rr: float, f: Callable) -> void: # f(x, z) am nächsten freien Fleck ausführen, sonst weglassen
	var p := such(x, z, rr); if p != Vector2.INF: f.call(p.x, p.y)
	elif G.args.has("test"): print("  GEBIET kein Platz bei ", x, " ", z, " r=", rr)
func laternen(x0: float, z0: float, x1: float, z1: float, n: int) -> void: # beidseits einer Straße
	var d := Vector2(x1 - x0, z1 - z0).normalized(); var q := d.orthogonal()
	for k in n:
		for s: float in [-1.0, 1.0]:
			var p := Vector2(x0, z0).lerp(Vector2(x1, z1), (k + (.25 if s > 0 else .75)) / n)
			for v in 9: # vom Straßenrand nach außen
				var o := p + q * s * (2.0 + v * .6); if w.strasse(o.x, o.y) < .7: continue
				if frei(o.x, o.y, .8): hier(o.x, o.y); laterne(P(o.x, o.y), Vector3(-q.x * s, 0, -q.y * s)); w.sperre(o.x, o.y, .6)
				break
func brunnenplatz(x: float, z: float, bx: float, bz: float) -> void: # Pflaster, Brunnen, Bänke, Beete, Laternen
	hier(x, z); platz(x - bx * .5, z - bz * .5, bx, bz); w._brunnen(b, P(x, z, .04)); for s: float in [-1.0, 1.0]: beet(x + s * (bx * .5 - 1.4), z, 1.4, bz * .5); laterne(P(x + s * (bx * .5 - .7), z - bz * .5 + .8), Vector3(-s, 0, 0)); laterne(P(x + s * (bx * .5 - .7), z + bz * .5 - .8), Vector3(-s, 0, 0))
# ---------- Die Orte
func bauen() -> void:
	for f: Array in FELD: w.sperre_feld(Rect2(f[0], f[1], f[2], f[3]))
	stadtkern(); kueste(); industrie(); land(); villen(); wald(); besonderes()
	for q: Vector2i in _fe: w._setzen(_fe[q], [150.0, 190.0, 300.0][G.qual])
	for q: Vector2i in _wf: w._setzen(_wf[q], [480.0, 640.0, 0.0][G.qual])
func stadtkern() -> void:
	# Ziegelhausen: Laternen, Bänke, kleiner Platz, Kirche am Rand
	laternen(-50, 0, 50, 3, 6); an(-16, 17, 5.5, func(x: float, z: float) -> void: brunnenplatz(x, z, 11, 11))
	an(62, -40, 12.0, func(x: float, z: float) -> void: turmkirche(x, z, 0.0)); an(40, 8, 1.2, func(x: float, z: float) -> void: bank2(x, z, PI)); an(-8, -9, 1.2, func(x: float, z: float) -> void: bank2(x, z, 0)); an(-40, 9, 3.0, func(x: float, z: float) -> void: marktstand(x, z, PI, "lack_rot")); an(-34, 10, 3.0, func(x: float, z: float) -> void: marktstand(x, z, PI, "gruen"))
	# Hohenfels: Rathausplatz
	var c := _c("Hohenfels"); var L := liste("Hohenfels"); laternen(c.x, c.y - 58, c.x, c.y + 58, 5); _uhrplatz(L[0]); _parkplatz(L[1], 14, 13); hier(L[2].x, L[2].y); spielplatz(L[2].x - 6, L[2].y - 4.5)
	for k in 3: hier(c.x + 9, c.y + 13 + k * 6.5); marktstand(c.x + 9.2, c.y + 13 + k * 6.5, -PI / 2, ["lack_rot", "lack_blau", "gruen"][k])
	# Altmarkt: Marktplatz mit Brunnen und Ständen
	c = _o("Altmarkt"); hier(c.x - 2, c.y + 24); platz(c.x - 21, c.y + 11, 44, 24); w._brunnen(b, P(c.x + 1, c.y + 23, .04)); for k in 4: marktstand(c.x - 16 + k * 11, c.y + 14.5, 0.0, ["lack_rot", "gruen", "lack_blau", "lack_gelb"][k])
	for k in 3: marktstand(c.x - 13 + k * 13, c.y + 32, PI, ["gruen", "lack_gelb", "lack_rot"][k])
	for s: float in [-1.0, 1.0]: beet(c.x + 1 + s * 9, c.y + 23, 1.4, 6); bank2(c.x + 1 + s * 7.2, c.y + 23, -s * PI / 2); laterne(P(c.x + 1 + s * 19, c.y + 13), Vector3(-s, 0, 0)); laterne(P(c.x + 1 + s * 19, c.y + 33), Vector3(-s, 0, 0))
	laternen(c.x - 46, c.y, c.x + 46, c.y, 5)
	# Flussheim: Altstadt mit Brunnen und Stadtgarten
	L = liste("Flussheim"); c = _c("Flussheim"); brunnenplatz(L[0].x, L[0].y, 14, 13); for k in 2: hier(L[1].x, L[1].y); marktstand(L[1].x - 4 + k * 7, L[1].y, 0.0, ["lack_blau", "lack_rot"][k])
	hier(L[2].x, L[2].y); spielplatz(L[2].x - 6, L[2].y - 4.5); laternen(c.x, c.y - 58, c.x, c.y + 58, 5); an(c.x + 70, c.y - 40, 6.5, func(x: float, z: float) -> void: uhrturm(x, z))
func _c(n: String) -> Vector2: return Vector2(Welt.STADT[n][0], Welt.STADT[n][1]) * G.T
func _o(n: String) -> Vector2:
	for o: Array in Welt.ORTE: if o[0] == n: return Vector2(roundi(o[1] / G.T), roundi(o[2] / G.T)) * G.T
	return Vector2.ZERO
func _uhrplatz(p: Vector2) -> void:
	hier(p.x, p.y); platz(p.x - 7.6, p.y - 8, 15.2, 16); uhrturm(p.x, p.y + 3.5); for s: float in [-1.0, 1.0]: beet(p.x + s * 5.4, p.y - 2, 1.4, 5.0); bank2(p.x + s * 3.4, p.y - 5.6, 0.0); laterne(P(p.x + s * 6.8, p.y - 7.2), Vector3(-s, 0, 0))
func _parkplatz(p: Vector2, bx: float, bz: float) -> void:
	hier(p.x, p.y); platz(p.x - bx * .5, p.y - bz * .5, bx, bz, "asphalt"); var y := w.hoch(p.x, p.y) + .06; for k in 6: b.face("weissholz", Vector3(p.x - bx * .5 + 1.0 + k * 2.6, y, p.y - 2.4), Vector3(.1, 0, 0), Vector3(0, 0, 4.8), Vector3.UP)
	for k: int in [0, 2, 4]: w.stell("covered_car", p.x - bx * .5 + 2.3 + k * 2.6, p.y, r.randf_range(-.05, .05), .05)
func kueste() -> void:
	# Seebrück: Uferpromenade, Leuchtturm, Bootsstege
	var c := _c("Seebrück"); hier(46, -430); platz(42.6, -456, 6.4, 54); for k in 19: var p := P(42.9, -455 + k * 2.9); b.balken("metall", p, p + Vector3(0, 1.05, 0), .06); if k < 18: for y: float in [.55, 1.05]: if k != 9: b.balken("metall", p + Vector3(0, y, 0), p + Vector3(0, y, 2.9), .045)
	for k in 5: laterne(P(48.4, -452 + k * 11.5), Vector3(-1, 0, 0)); bank2(47.4, -447 + k * 11.5, -PI / 2); if k < 4: beet(47.8, -442.4 + k * 11.5, 1.2, 3.2)
	hier(30, -428); steg(Vector2(43, -427.6), Vector2(17, -427.6), 2.6); steg(Vector2(19, -427), Vector2(19, -441), 2.0); steg(Vector2(30, -427), Vector2(30, -438), 1.8); boot(34, -433, .1, 5.4, "lack_blau"); boot(25.4, -434.5, PI - .1, 6.4, "weissholz", true); boot(14.8, -436, .05, 5.0, "lack_rot"); boot(24, -422.5, PI / 2, 7.4, "lack_blau", true); leuchtturm(20, -388.6); w.sperre(20, -388.6, 7)
	var L := liste("Seebrück"); for k in 2: hier(L[0].x, L[0].y); marktstand(L[0].x - 4 + k * 8, L[0].y - 2, PI, ["lack_blau", "lack_gelb"][k])
	_parkplatz(L[1], 14, 13); brunnenplatz(L[2].x, L[2].y, 13, 13); laternen(c.x + 6, c.y, c.x + 62, c.y, 3)
	# Nordhafen: Kai mit Kran, Containern, Pier
	hier(-40, -264); platz(-62, -270.4, 52, 14.4, "beton"); for k in 9: b.box("dunkel", P(-60 + k * 6, -270.6, -.2), Vector3(.35, 1.3, .25), Basis.IDENTITY, 1); b.rohr("dunkel", P(-57 + k * 6, -269.4), P(-57 + k * 6, -269.4, .45), .16, .22, 8, true)
	portalkran(-40, -263.6, 0.0, 14, 9.5); w.sperre(-40, -263.6, 9); steg(Vector2(-36, -270), Vector2(-36, -304), 3.0); steg(Vector2(-50, -303), Vector2(-24, -303), 2.4); boot(-41, -285, 0, 9.5, "lack_blau", true); boot(-30.6, -291, PI, 7.0, "lack_rot", true); boot(-46, -307.4, PI / 2, 5.2, "weissholz"); boot(-28, -298, PI / 2, 5.0, "lack_blau")
	for q: Array in [[-56, -264, 0.0, "trapez_blau", 0], [-53.3, -264.2, .02, "trapez_rot", 0], [-56, -264, 0.0, "trapez_gelb", 1], [-23, -262, PI / 2, "trapez_rot", 0], [-23, -259.2, PI / 2, "trapez_blau", 0], [-22.4, -260.6, PI / 2 + .04, "trapez_gruen", 1], [-15, -264, .1, "trapez_blau", 0]]: container(q[0], q[1], q[2], q[3], q[4] * 2.62 + .05)
	for k in 4: w.stell("wooden_crate_02", -32 + k * 1.7, -258.6 + r.randf_range(-.5, .5), r.randf(), .05)
	laternen(-66, -235, 66, -235, 5)
func industrie() -> void:
	an(118, -186, 3.4, func(x: float, z: float) -> void: schornstein(x, z, 30.0)); an(108, -186, 3.0, func(x: float, z: float) -> void: schornstein(x, z, 25.0, 1.2)); an(190, -180, 5.0, func(x: float, z: float) -> void: kugeltank(x, z, 3.8)); an(180, -182, 5.0, func(x: float, z: float) -> void: kugeltank(x, z, 3.8)); an(92, -160, 4.5, func(x: float, z: float) -> void: tank(x, z, 0.0, 6.0, 1.5))
	for q: Array in [[90, -120, 0.0, "trapez_blau"], [90, -140, .1, "trapez_rot"], [186, -100, PI / 2, "trapez_gelb"], [150, -80, .4, "trapez_gruen"]]: an(q[0], q[1], 3.4, func(x: float, z: float) -> void: container(x, z, q[2], q[3]); container(x + 2.7 * cos(q[2]), z - 2.7 * sin(q[2]), q[2] + .03, "trapez_blau"))
	rohrbruecke(92, -186, 124, -186, 5.2)
	var L := liste("Eisenau"); _hof(L[0], 15, 15); kugeltank(L[0].x - 3.6, L[0].y, 3.4); tank(L[0].x + 4.6, L[0].y, 0.0, 7.0, 1.4); _hof(L[1], 15, 15); schornstein(L[1].x - 3, L[1].y, 27.0); schornstein(L[1].x + 3.4, L[1].y + 2, 22.0, 1.2); _hof(L[2], 15, 15)
	for q: Array in [[-5, -3, 0.0, "trapez_blau", 0], [-2.3, -3, 0.0, "trapez_rot", 0], [-5, -3, 0.0, "trapez_gelb", 1], [2.5, -3.4, .03, "trapez_gruen", 0], [2.5, 4.2, PI / 2, "trapez_rot", 0], [2.5, 4.2, PI / 2, "trapez_blau", 1]]: container(L[2].x + q[0], L[2].y + q[1], q[2], q[3], q[4] * 2.62 + .05)
	_hof(L[3], 15, 15); portalkran(L[3].x, L[3].y, 0.0, 11, 8.0); container(L[3].x - 2, L[3].y, .04, "trapez_rot", .05); container(L[3].x + 2.6, L[3].y + 1, -.03, "trapez_blau", .05); rohrbruecke(L[0].x - 6, L[0].y - 9.5, L[0].x + 8, L[0].y - 9.5, 4.6)
	# Falkenhain: Gewerbepark
	L = liste("Falkenhain"); brunnenplatz(L[0].x, L[0].y, 14, 13); _parkplatz(L[1], 14, 13); hier(L[2].x, L[2].y); tennis(L[2].x - 6, L[2].y - 9); var c := _c("Falkenhain"); laternen(c.x, c.y - 58, c.x, c.y + 58, 5)
	# Kiesgrube: Halden, Förderband, Bagger
	hier(-240, -10); for q: Array in [[-250, -8, 6.5, 4.2], [-238, -14, 5.0, 3.2], [-228, -6, 4.0, 2.6], [-247, 34, 5.5, 3.6], [-233, 30, 4.2, 2.7]]: if frei(q[0], q[1], 4.0): kieshaufen(q[0], q[1], q[2], q[3]); w.sperre(q[0], q[1], q[2])
	foerderband(-250, 5.8 - 16.0 + 21.0 - 3.0 + 12.0, 0.0, 9.0, 4.4); bagger(-240, 27, -.7); w.sperre(-240, 27, 5); an(-262, 30, 3.4, func(x: float, z: float) -> void: container(x, z, .3, "trapez_gelb")); an(-272, -14, 3.4, func(x: float, z: float) -> void: container(x, z, PI / 2, "trapez_blau")); an(-232, -20, 5.0, func(x: float, z: float) -> void: w._laster(P(x, z), .5))
func _hof(p: Vector2, bx: float, bz: float) -> void: hier(p.x, p.y); platz(p.x - bx * .5, p.y - bz * .5, bx, bz, "beton", false)
func land() -> void:
	an(-112, 126, 3.0, func(x: float, z: float) -> void: silo(x, z, 2.4, 10.0)); an(-106, 126, 2.6, func(x: float, z: float) -> void: silo(x, z, 2.0, 8.0)); for k in 7: an(-150 + k * 3, 128, 1.0, func(x: float, z: float) -> void: ballen(x, z, r.randf() * TAU))
	hier(-150, 92); koppel(-158, 84, -158, 98); koppel(-158, 84, -142, 84); an(-196, 120, 2.2, func(x: float, z: float) -> void: hochsitz(x, z, -PI / 2))
	for q: Array in [[210, 136, .3], [224, 138, 1.2], [232, 170, .8], [140, 182, 2.0], [214, 172, .1]]: hier(q[0], q[1]); if frei(q[0], q[1], .8): ballen(q[0], q[1], q[2])
	an(212, 104, 3.2, func(x: float, z: float) -> void: windrad(x, z, 26.0)); an(182, 178, 2.6, func(x: float, z: float) -> void: silo(x, z, 2.0, 7.5))
	var L := liste("Goldacker"); _hof(L[0], 15, 14); silo(L[0].x - 4.2, L[0].y, 2.7, 13.0); silo(L[0].x + 1.8, L[0].y, 2.7, 13.0); silo(L[0].x + 6.2, L[0].y + 3, 1.6, 8.0); hier(L[1].x, L[1].y); for k in 9: ballen(L[1].x - 5 + k % 4 * 2.6, L[1].y - 3 + (k / 4) * 2.4 + r.randf_range(-.3, .3), PI / 2 + r.randf_range(-.2, .2), 0.0)
	hier(L[2].x, L[2].y); for q: Array in [[-7, -8, 7, -8], [7, -8, 7, 8], [7, 8, 1.5, 8], [-1.5, 8, -7, 8], [-7, 8, -7, -8]]: koppel(L[2].x + q[0], L[2].y + q[1], L[2].x + q[2], L[2].y + q[3])
	ballen(L[2].x + 3, L[2].y - 3, .4); tank(L[3].x, L[3].y, PI / 2, 6.0, 1.3); an(470, 118, 3.2, func(x: float, z: float) -> void: windrad(x, z, 30.0)); an(474, 176, 3.2, func(x: float, z: float) -> void: windrad(x, z, 30.0))
	for f: Array in FELD: hier(f[0], f[1]); if f[4] == "brach": continue # Rand mit Weidezaun an zwei Seiten
	for f: Array in FELD: hier(f[0], f[1]); if frei(f[0] - .8, f[1] + f[3] * .5, .5): koppel(f[0] - .8, f[1], f[0] - .8, f[1] + f[3])
func villen() -> void:
	var c := _o("Südstadt"); laternen(c.x - 46, c.y, c.x + 46, c.y, 5); for q: Array in [[-38, -30], [-12, -30], [20, -30], [44, -30], [-38, 30], [30, 32]]: an(c.x + q[0], c.y + q[1], 5.2, func(x: float, z: float) -> void: pool(x - 3.5, z - 2, 7, 4))
	for q: Array in [[-50, -9, -32, -9], [-22, -9, -6, -9], [8, -9, 24, -9], [34, -9, 52, -9], [-50, 9, -34, 9], [-20, 9, -4, 9], [18, 9, 36, 9]]: hecke(c.x + q[0], c.y + q[1], c.x + q[2], c.y + q[3])
	an(c.x + 5, c.y + 26, 7.0, func(x: float, z: float) -> void: spielplatz(x - 6, z - 4.5))
	c = _c("Birkenau"); var L := liste("Birkenau"); hier(L[0].x, L[0].y); pool(L[0].x - 4.5, L[0].y - 2.5, 9, 5); hier(L[1].x, L[1].y); tennis(L[1].x - 6, L[1].y - 14); hier(L[2].x, L[2].y); spielplatz(L[2].x - 6, L[2].y - 4.5); hier(L[3].x, L[3].y); pool(L[3].x - 4, L[3].y - 2, 8, 4)
	laternen(c.x - 62, c.y, c.x + 62, c.y, 6); laternen(c.x, c.y - 58, c.x, c.y + 58, 5); for s: float in [-1.0, 1.0]: for x0: float in [-58.0, -32.0, 14.0, 40.0]: hecke(c.x + x0, c.y + s * 7.6, c.x + x0 + 5.5, c.y + s * 7.6); hecke(c.x + x0 + 11, c.y + s * 7.6, c.x + x0 + 17, c.y + s * 7.6)
func wald() -> void:
	# Funkturm: Mast mit Technikhäusern, rundum Zaun; die Mitte bleibt frei
	var c := Vector2(-265, -265); funkmast(c.x + 4, c.y - 31, 54.0); w.sperre(c.x + 4, c.y - 31, 6); hier(c.x + 12, c.y - 30); w._zaun(b, c.x - 9, c.y - 44, c.x + 17, c.y - 44); w._zaun(b, c.x - 9, c.y - 44, c.x - 9, c.y - 20); w._zaun(b, c.x + 17, c.y - 44, c.x + 17, c.y - 20); w._zaun(b, c.x - 9, c.y - 20, c.x - 1, c.y - 20); container(c.x + 13, c.y - 38, 0.0, "trapez_gruen"); an(c.x + 34, c.y + 26, 3.4, func(x: float, z: float) -> void: container(x, z, .2, "trapez_gruen")); an(c.x - 24, c.y - 34, 2.5, func(x: float, z: float) -> void: holzstapel(x, z, .2, 3.0, 5)); an(c.x + 44, c.y - 22, 2.4, func(x: float, z: float) -> void: hochsitz(x, z, 2.0))
	# Bergwacht: Aussichtsturm, Feuerstelle, Flagge
	c = _o("Bergwacht"); an(c.x + 24, c.y + 22, 3.6, func(x: float, z: float) -> void: aussichtsturm(x, z, 15.0)); an(c.x + 2, c.y + 16, 3.4, func(x: float, z: float) -> void: feuerstelle(x, z)); an(c.x - 30, c.y - 34, 3.0, func(x: float, z: float) -> void: holzstapel(x, z, 0.0, 3.4, 6)); an(c.x + 40, c.y - 14, 3.2, func(x: float, z: float) -> void: wohnmobil(x, z, .5)); an(c.x + 12, c.y + 24, 2.4, func(x: float, z: float) -> void: holzstapel(x, z, PI / 2, 3.0, 4))
	# Tannberg: Hüttendorf
	c = _o("Tannberg"); an(c.x + 38, c.y - 22, 3.6, func(x: float, z: float) -> void: aussichtsturm(x, z, 12.0)); an(c.x - 8, c.y + 14, 3.4, func(x: float, z: float) -> void: feuerstelle(x, z)); for q: Array in [[-46, 30], [22, 34], [-20, -34]]: an(c.x + q[0], c.y + q[1], 3.0, func(x: float, z: float) -> void: holzstapel(x, z, r.randf() * PI, 3.4, 6))
	# Wolfsruh: Lagerplatz
	an(-186, -128, 3.4, func(x: float, z: float) -> void: feuerstelle(x, z)); an(-196, -134, 3.2, func(x: float, z: float) -> void: wohnmobil(x, z, 1.1)); an(-160, -160, 2.4, func(x: float, z: float) -> void: hochsitz(x, z, .6)); for q: Array in [[-150, -128], [-154, -118], [-190, -156]]: an(q[0], q[1], 3.0, func(x: float, z: float) -> void: holzstapel(x, z, r.randf() * PI, 3.6, 7))
	# Moosbach: Sägewerk
	var L := liste("Moosbach"); hier(L[0].x, L[0].y); for k in 3: holzstapel(L[0].x - 5 + k * 5, L[0].y, 0.0, 9.0, 8, .27)
	hier(L[1].x, L[1].y); for k in 2: holzstapel(L[1].x - 3.5 + k * 6.5, L[1].y, 0.0, 10.0, 9, .30)
	hier(L[2].x, L[2].y); kieshaufen(L[2].x + 3, L[2].y - 4, 4.2, 3.0, "saegemehl"); foerderband(L[2].x + 3, L[2].y + 5.5, 0.0, 8.0, 3.8); hier(L[3].x, L[3].y); portalkran(L[3].x, L[3].y, PI / 2, 12, 7.0); holzstapel(L[3].x, L[3].y, PI / 2, 9.0, 8, .28)
	# Waldkirch: Kirche, Friedhof, Holzlager
	L = liste("Waldkirch"); hier(L[0].x, L[0].y); platz(L[0].x - 6, L[0].y - 13.5, 12, 27, "platten"); turmkirche(L[0].x, L[0].y - 1.5, PI); hier(L[1].x, L[1].y)
	for i in 4: for j in 4: var o := P(L[1].x - 5 + i * 3.2, L[1].y - 5 + j * 3.0); b.box("fels" if (i + j) % 2 else "beton", o + Vector3(0, .45, 0), Vector3(.62, .95, .16), Basis(Vector3.UP, r.randf_range(-.06, .06)) * Basis(Vector3.RIGHT, r.randf_range(-.05, .05)), 1, 0, true); b.box("erde", o + Vector3(0, .04, .85), Vector3(.75, .12, 1.4))
	hecke(L[1].x - 7, L[1].y - 7.4, L[1].x + 7, L[1].y - 7.4); hecke(L[1].x - 7.4, L[1].y - 7, L[1].x - 7.4, L[1].y + 7); hecke(L[1].x + 7.4, L[1].y - 7, L[1].x + 7.4, L[1].y + 7); for k in 2: hier(L[2].x, L[2].y); holzstapel(L[2].x - 3 + k * 6, L[2].y, .1, 5.0, 8)
	an(L[3].x, L[3].y, 2.4, func(x: float, z: float) -> void: hochsitz(x, z, 0.0)); feuerstelle(L[3].x + 5, L[3].y + 5)
func besonderes() -> void:
	# Kaltenbrunn: Kurpark
	var L := liste("Kaltenbrunn"); brunnenplatz(L[0].x, L[0].y, 15, 14); hier(L[1].x, L[1].y); platz(L[1].x - 7, L[1].y - 7, 14, 14, "platten"); var o := P(L[1].x, L[1].y); dort(o)
	for k in 8: var a := TAU * k / 8; var q := TAU * (k + 1) / 8; var A := o + Vector3(cos(a) * 3.4, 0, sin(a) * 3.4); var B := o + Vector3(cos(q) * 3.4, 0, sin(q) * 3.4); weit.rohr("weissholz", A, A + Vector3(0, 3.0, 0), .13, .11, 10); weit.kbox(A + Vector3(0, 1.5, 0), Vector3(.26, 3, .26)); weit.balken("weissholz", A + Vector3(0, 3.0, 0), B + Vector3(0, 3.0, 0), .2); weit.tri("falz", o + Vector3(cos(a) * 4.0, 2.95, sin(a) * 4.0), o + Vector3(cos(q) * 4.0, 2.95, sin(q) * 4.0), o + Vector3(0, 5.2, 0), Vector3(cos((a + q) * .5) * .5, .86, sin((a + q) * .5) * .5), Vector2.ZERO, Vector2(3, 0), Vector2(1.5, -4)); if k % 2: beet(o.x + cos(a) * 5.6, o.z + sin(a) * 5.6, 1.6, 1.6)
	hier(L[2].x, L[2].y); tennis(L[2].x - 6, L[2].y - 13); hier(L[3].x, L[3].y); pool(L[3].x - 6, L[3].y - 3, 12, 6); var c := _c("Kaltenbrunn"); laternen(c.x - 62, c.y, c.x + 62, c.y, 6)
	# Silberried: Forschung, Solarpark, Windräder
	L = liste("Silberried"); hier(L[0].x, L[0].y); platz(L[0].x - 7.5, L[0].y - 7.5, 15, 15, "beton"); kuppel(L[0].x, L[0].y, 5.4); solarfeld(L[1].x - 7, L[1].y - 6, 2, 3); solarfeld(L[2].x - 6, L[2].y - 6, 2, 3); solarfeld(L[3].x - 6, L[3].y - 5, 2, 3); c = _c("Silberried"); an(c.x - 82, c.y - 30, 3.2, func(x: float, z: float) -> void: windrad(x, z, 34.0)); an(c.x - 84, c.y + 26, 3.2, func(x: float, z: float) -> void: windrad(x, z, 34.0)); solarfeld(c.x - 118, c.y + 40, 4, 3)
