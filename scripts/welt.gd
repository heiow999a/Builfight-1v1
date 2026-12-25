class_name Welt
extends Node3D
# Karte 1920 m (spielbar 1240 m): 12 Städte, 11 weitere benannte Orte, 2 Flüsse mit Brücken. Alles liegt auf dem Raster aus G.
const GR := 1920.0
const HK := 960             # Mitte der Bodenkarte (1 Bildpunkt je Meter)
const RAND := 620.0         # spielbar von -RAND bis RAND
const ZE := 4.0
const N := 481
const KM := 650.0 # halbe Kantenlänge des Kartenbilds in Metern
var hoehe := PackedFloat32Array()
var haeuser: Array[Haus] = []
var karte: Image; var karte_tex: ImageTexture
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
	[1, 6.2, [[-190, 22], [-120, 2], [-66, -3], [-10, 2], [40, 3], [74, -4], [100, -30]]], [0, 8.0, [[100, -30], [122, -62], [133, -92], [133, -250]]], [0, 7.0, [[133, -112], [190, -112], [262, -96]]], [0, 6.0, [[133, -112], [84, -112]]],
	[1, 5.0, [[8, 2], [9, -40], [6, -66], [-20, -110], [-30, -180], [-10, -262]]], [1, 5.0, [[-26, 1], [-27, 34], [-20, 66], [4, 90], [20, 150], [60, 262]]], [1, 4.6, [[-120, 2], [-134, 40], [-132, 92], [-138, 150]]], [1, 4.6, [[74, -4], [120, 40], [160, 96], [170, 150]]], [1, 4.6, [[20, 150], [100, 140], [170, 150], [262, 170]]], [1, 4.4, [[-30, -180], [-110, -150], [-170, -140]]],
	[1, 5.4, [[-70, -235], [70, -235]]], [1, 5.4, [[-318, 12], [-265, 12], [-215, 20], [-190, 22]]], [0, 6.0, [[74, -4], [160, 8], [215, 20], [318, 20]]], [0, 6.0, [[-50, 235], [80, 235]]], [1, 5.0, [[-138, 150], [-152, 222], [-207, 227], [-214, 235], [-312, 235]]], [1, 5.0, [[170, 150], [212, 215], [212, 262], [312, 262]]], [1, 5.0, [[-170, -140], [-215, -200], [-215, -265], [-312, -265]]],
	[0, 6.0, [[-318, 12], [-360, 2], [-389.1, -20], [-389.1, -45]]], [1, 5.4, [[-389.1, -168], [-389.1, -240], [-380, -262], [-312, -265]]], [0, 7.0, [[133, -250], [130, -300], [117.8, -334]]], [1, 5.0, [[50, -394.2], [4, -350], [-10, -262]]], [0, 6.5, [[262, -96], [296, -150], [326, -189.4]]], [0, 6.5, [[394.2, -128], [394.2, 88]]], [0, 6.0, [[318, 20], [394.2, 20]]], [1, 5.0, [[394.2, 210], [380, 255], [312, 262]]], [1, 5.0, [[-50, 235], [-92, 290], [-128, 334]]], [1, 5.0, [[-60, 394.2], [20, 376], [60, 262]]],
	[1, 5.4, [[-389.1, -240], [-450, -320], [-510, -360], [-537.6, -398.8]]], [0, 6.5, [[-70, -235], [-96, -330], [-130, -420], [-153.6, -485.79999999999995]]], [0, 6.0, [[394.2, -251], [440, -320], [500, -360], [537.6, -409.0]]], [0, 6.0, [[-312, 235], [-400, 262], [-450, 300], [-485.0, 317.4]]], [1, 5.2, [[262, 262], [286, 340], [276, 410], [256.0, 465.4]]], [0, 6.5, [[394.2, 210], [440, 290], [510, 340], [542.7, 388.6]]]]
const STADT := { # zwölf Städte auf dem Raster: [Mittelzelle x, z, Häuser: vordere Reihe Nord, Süd, hintere Reihe Nord, Süd, Fassadenstil]; "-" bleibt frei, der letzte Strich wird Landeplatz
	"Hohenfels": [-76, -21, "kontor kontor backstein kontor dorfhaus kontor - kontor flach backstein - flach kontor backstein - -", "alt"],
	"Seebrück": [23, -77, "kontor backstein dorfhaus kontor - backstein dorfhaus backstein - kate kate flach - kate flach -", "kueste"],
	"Eisenau": [77, -37, "flach halle blechhaus - lager kontor flach halle - lager - flach lager - lager -", "industrie"],
	"Goldacker": [77, 29, "dorfhaus backstein kate lager kate dorfhaus - lager - kate - lager kate - lager -", "hof"],
	"Flussheim": [-25, 77, "backstein dorfhaus kontor dorfhaus backstein kontor - kate flach kate - lager kate - kate -", "alt"],
	"Waldkirch": [-105, -90, "backstein dorfhaus kate - dorfhaus kate backstein kate - huette - kate huette - kate -", "wald"],
	"Falkenhain": [-30, -107, "kontor flach kontor kontor flach kontor - kontor lager - halle flach - flach kontor -", ""],
	"Birkenau": [105, -92, "dorfhaus dorfhaus blechhaus dorfhaus dorfhaus - dorfhaus dorfhaus - dorfhaus dorfhaus - dorfhaus - dorfhaus -", ""],
	"Moosbach": [-108, 62, "blechhaus kate lager kate kate - halle blechhaus - lager - schuppen kate - lager -", "wald"],
	"Kaltenbrunn": [50, 103, "kontor backstein dorfhaus kontor backstein - - backstein kate dorfhaus - kate dorfhaus kate - -", "alt"],
	"Silberried": [106, 88, "kontor flach kontor flach flach kontor - flach halle - - kontor lager - flach -", ""]}
const TIEFE := {kontor = 3, halle = 5, lager = 4}
const FLUSS := [ # Mittellinien der beiden Flüsse
	[[-760, -230], [-600, -215], [-480, -206], [-389, -213], [-290, -205], [-232, -180], [-212, -100], [-207, -40], [-200, 60], [-190, 140], [-180, 222], [-192, 290], [-236, 335], [-264, 420], [-280, 600], [-300, 760]],
	[[760, -90], [620, -72], [480, -58], [394, -62], [320, -58], [240, -58], [208, -30], [194, 15], [184, 62], [150, 92], [116, 110], [106, 145], [108, 200], [114, 260], [100, 330], [90, 420], [110, 600], [130, 760]]]
const WASSER := -.78
static var _sl: Array = []
static func strassen() -> Array: # Landstraßen und die Straßenkreuze der Städte
	if _sl.is_empty():
		_sl = STR.duplicate()
		for n: String in STADT: var x: float = STADT[n][0] * G.T; var z: float = STADT[n][1] * G.T; _sl.append([0, 8.0, [[x - 68, z], [x + 68, z]]]); _sl.append([0, 7.0, [[x, z - 62], [x, z + 62]]])
	return _sl
static var _fl: Array = []
static func fluesse() -> Array: # weiche Mittellinien
	if _fl.is_empty():
		for l: Array in FLUSS:
			var p: Array[Vector2] = []; for q: Array in l: p.append(Vector2(q[0], q[1]))
			for n in 2:
				var o: Array[Vector2] = [p[0]]; for i in p.size() - 1: o.append(p[i].lerp(p[i + 1], .25)); o.append(p[i].lerp(p[i + 1], .75))
				o.append(p[-1]); p = o
			_fl.append(p)
	return _fl
static var _eimer := {} # Feld 32 m -> [Straßenstücke, Flussstücke] in der Nähe
static func _feld(p: Vector2) -> Array:
	if _eimer.is_empty():
		var f := func(i: int, a: Vector2, b: Vector2, br: float) -> void:
			var w := 56.0; for x in range(floori((minf(a.x, b.x) - w) / 32), floori((maxf(a.x, b.x) + w) / 32) + 1):
				for y in range(floori((minf(a.y, b.y) - w) / 32), floori((maxf(a.y, b.y) + w) / 32) + 1):
					var m := Vector2(x * 32 + 16, y * 32 + 16); if m.distance_to(Geometry2D.get_closest_point_to_segment(m, a, b)) > w + 23: continue
					var k := Vector2i(x, y); if not _eimer.has(k): _eimer[k] = [[], []]
					_eimer[k][i].append([a, b, br])
		for s_: Array in strassen(): for k in (s_[2] as Array).size() - 1: f.call(0, Vector2(s_[2][k][0], s_[2][k][1]), Vector2(s_[2][k + 1][0], s_[2][k + 1][1]), s_[1] * .5)
		for l: Array in fluesse(): for k in l.size() - 1: f.call(1, l[k], l[k + 1], 0.0)
	return _eimer.get(Vector2i(floori(p.x / 32), floori(p.y / 32)), [[], []])
static func fluss(x: float, z: float) -> float: # Abstand zur Flussmitte, höchstens 60
	var p := Vector2(x, z); var d := 60.0; for q: Array in _feld(p)[1]: d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, q[0], q[1])))
	return clampf(minf(d, Gebiete.see(x, z) + 9.0), 0.0, 60.0)

const ORTE := [["Ziegelhausen", 0, 2, 78, 66], ["Stahlwerk", 133, -122, 70, 80], ["Kornhof", -134, 100, 40, 48], ["Sonnenfeld", 172, 150, 34, 34], ["Wolfsruh", -172, -140, 26, 26],
	["Nordhafen", 0, -235, 52, 38], ["Kiesgrube", -265, 12, 46, 38], ["Tannberg", 265, 20, 50, 38], ["Südstadt", 25, 235, 52, 38], ["Altmarkt", -255, 235, 48, 38], ["Bergwacht", 260, 262, 48, 38], ["Funkturm", -265, -265, 48, 36],
	["Hohenfels", -389, -107, 70, 64], ["Seebrück", 118, -394, 70, 64], ["Eisenau", 394, -189, 70, 64], ["Goldacker", 394, 148, 70, 64], ["Flussheim", -128, 394, 70, 64],
	["Waldkirch", -538, -461, 70, 64], ["Falkenhain", -154, -548, 70, 64], ["Birkenau", 538, -471, 70, 64], ["Moosbach", -553, 317, 70, 64], ["Kaltenbrunn", 256, 527, 70, 64], ["Silberried", 543, 451, 70, 64]]
static var _hs: Array = []
static func plan() -> Array: # alle Häuser der Karte
	if _hs.is_empty():
		_hs = HS.duplicate()
		for o: Array in ORTE:
			if not Gebiete.SIEDLUNG.has(o[0]): continue
			var ci := roundi(o[1] / G.T); var cj := roundi(o[2] / G.T)
			for h: Array in Gebiete.SIEDLUNG[o[0]]: _hs.append([h[0], ci + h[1], cj + h[2], h[3], h[4]])
		for n: String in STADT:
			var li: PackedStringArray = STADT[n][2].split(" ")
			for i in li.size():
				if li[i] == "-": continue
				var t: int = TIEFE.get(li[i], 2); var nord := i / 4 % 2 == 0; var vorn := 2 if i < 8 else 7; _hs.append([li[i], STADT[n][0] + [-11, -6, 3, 8][i % 4], STADT[n][1] + (-vorn - t if nord else vorn), 2 if nord else 0, STADT[n][3]])
	return _hs
const HS := [ # [Typ, Zelle x, Zelle z, Drehung (0 Eingang Nord, 2 Süd, 3 West, 1 Ost)]
	["dorfhaus", -9, -5, 2], ["blechhaus", -4, -4, 2], ["backstein", 3, -4, 2], ["dorfhaus", 8, -5, 2], ["backstein", -10, 2, 0], ["dorfhaus", -4, 3, 0], ["kontor", 3, 3, 0], ["blechhaus", 9, 2, 0], ["kate", -8, -10, 2], ["blechhaus", 3, -10, 3], ["kate", -2, -11, 1], ["backstein", -9, 8, 0], ["kate", -3, 8, 3], ["dorfhaus", 2, 9, 0], ["kate", 9, 8, 0],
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
	var d := 60.0; var p := Vector2(x, z); for q: Array in _feld(p)[0]: d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, q[0], q[1])) - q[2])
	return d
func im_ort(x: float, z: float, rand := 0.0) -> float: # 0 innen … 1 weit draußen
	var d := 1e9
	for o: Array in ORTE: d = minf(d, maxf(absf(x - o[1]) - o[3], absf(z - o[2]) - o[4]))
	return d - rand
var _hf := {} # Feld 32 m -> Häuser
func _haus_dazu(h: Haus) -> void:
	for a in range(floori((h.ort.x - 6) / 32), floori((h.ort.x + h.nx * G.T + 6) / 32) + 1):
		for b in range(floori((h.ort.z - 6) / 32), floori((h.ort.z + h.nz * G.T + 6) / 32) + 1):
			var k := Vector2i(a, b); if not _hf.has(k): _hf[k] = []
			_hf[k].append(h)
func _haeuser_um(x: float, z: float) -> Array: return _hf.get(Vector2i(floori(x / 32), floori(z / 32)), [])
func bei_haus(x: float, z: float, r: float) -> bool: # r bis 6 m
	for h: Haus in _haeuser_um(x, z):
		if x > h.ort.x - r and x < h.ort.x + h.nx * G.T + r and z > h.ort.z - r and z < h.ort.z + h.nz * G.T + r: return true
	return false
func haus_an(p: Vector3) -> Haus:
	for h: Haus in _haeuser_um(p.x, p.z):
		if h._drin(p): return h
	return null
const RUECKEN := [[-265.0, -330.0, 120.0, 1.5], [330.0, 300.0, 110.0, 1.6], [300.0, -20.0, 90.0, 1.1], [-460.0, -180.0, 110.0, 1.1], [-200.0, -170.0, 80.0, .9]] # Mitte, Halbmesser, zusätzliche Höhe (Faktor): Wald- und Berggebiete
func hoehenzug(x: float, z: float) -> float:
	var f := 1.0; for q: Array in RUECKEN: f += float(q[3]) * smoothstep(q[2] * 1.5, q[2] * .4, Vector2(x - q[0], z - q[1]).length())
	return f
func gelaende() -> void:
	hoehe.resize(N * N)
	for j in N:
		for i in N:
			var x := i * ZE - GR * .5; var z := j * ZE - GR * .5; var rd := maxf(absf(x), absf(z)); var nah := rd < RAND + 75; var d := im_ort(x, z) if nah else 200.0; var st := strasse(x, z) if nah else 60.0; var h := nk.get_noise_2d(x, z) * 26.0 + 5.0 + nk.get_noise_2d(x * 4 + 900, z * 4) * 2.2
			h = maxf(h, -1.0) if h > 0 else h * .5; h *= smoothstep(6, 95, d) * hoehenzug(x, z); h *= lerpf(.22, 1.0, smoothstep(2, 34, st)); h += smoothstep(RAND + 14, RAND + 160, rd) * (40.0 + nk.get_noise_2d(x * 1.7, z * 1.7 + 400) * 40.0); var fl := fluss(x, z)
			if fl < 58: h *= lerpf(.03, 1.0, smoothstep(9.0, 56.0, fl)); h = minf(h, lerpf(-1.75, h, smoothstep(3.0, 10.0, fl)))
			hoehe[j * N + i] = h if d > 1 or fl < 10 else 0.0
	karte = Image.create(HK * 2, HK * 2, false, Image.FORMAT_RGBA8); karte.fill(Color(0, 0, 0, 1))
	for s: Array in strassen():
		var q: Array = s[2]
		for k in q.size() - 1:
			var a := Vector2(q[k][0], q[k][1]); var b := Vector2(q[k + 1][0], q[k + 1][1]); var br: float = s[1] * .5 + 3.0
			for x in range(maxi(0, int(minf(a.x, b.x) - br + HK)), mini(HK * 2 - 1, int(maxf(a.x, b.x) + br + HK)) + 1):
				for y in range(maxi(0, int(minf(a.y, b.y) - br + HK)), mini(HK * 2 - 1, int(maxf(a.y, b.y) + br + HK)) + 1):
					var p := Vector2(x - HK + .5, y - HK + .5); var d: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) - float(s[1]) * .5; var f := clampf(.5 - d / 2.2, 0, 1)
					if f > 0 or d < 2.5:
						var c := karte.get_pixel(x, y)
						if s[0] == 0: c.r = maxf(c.r, f); c.g = maxf(c.g, clampf(1.0 - d / 3.0, 0, .8))
						else: c.g = maxf(c.g, f)
						karte.set_pixel(x, y, c)
	for l: Array in fluesse(): # Flussbett: Schlamm, keine Straße
		for k in l.size() - 1:
			var a: Vector2 = l[k]; var b: Vector2 = l[k + 1]
			for x in range(maxi(0, int(minf(a.x, b.x) - 11 + HK)), mini(HK * 2 - 1, int(maxf(a.x, b.x) + 11 + HK)) + 1):
				for y in range(maxi(0, int(minf(a.y, b.y) - 11 + HK)), mini(HK * 2 - 1, int(maxf(a.y, b.y) + 11 + HK)) + 1):
					var p := Vector2(x - HK + .5, y - HK + .5); var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)); if d > 10.5: continue
					var c := karte.get_pixel(x, y); c.r *= smoothstep(6.5, 9.0, d); c.g = maxf(c.g, smoothstep(10.5, 7.0, d)); karte.set_pixel(x, y, c)
	for x in range(-115, 52): # Seeufer
		for z in range(-488, -260):
			var d := Gebiete.see(x, z); if absf(d) < 5: var c := karte.get_pixel(x + HK, z + HK); c.g = maxf(c.g, 1.0 - absf(d) / 5.0); karte.set_pixel(x + HK, z + HK, c)
	for f: Array in Gebiete.FELD: # Äcker: Erde mit Furchen
		for x in int(f[2]): for z in int(f[3]): var c := karte.get_pixel(int(f[0]) + x + HK, int(f[1]) + z + HK); c.g = .95 if f[4] == "brach" and x % 2 == 0 else .72; c.b = {weizen = .6, mais = 1.0, sonne = 1.0}.get(f[4], 0.0); karte.set_pixel(int(f[0]) + x + HK, int(f[1]) + z + HK, c)
	for h: Array in plan(): # Höfe und Trampelpfade um Häuser
		var sp := {halle = [3, 5], lager = [3, 4], kontor = [3, 3], kate = [2, 2], huette = [2, 1], schuppen = [1, 2]}.get(h[0], [3, 2]) as Array; var x0: float = h[1] * G.T; var z0: float = h[2] * G.T; var w: float = sp[0] * G.T; var l: float = sp[1] * G.T; var werk: bool = x0 > 75 and z0 < -70
		for x in range(int(x0) - 6, int(x0 + w) + 7):
			for z in range(int(z0) - 6, int(z0 + l) + 7):
				var dx := maxf(maxf(x0 - x, x - x0 - w), 0); var dz := maxf(maxf(z0 - z, z - z0 - l), 0); var d := sqrt(dx * dx + dz * dz); var c := karte.get_pixel(x + HK, z + HK); var f := clampf(1.0 - d / 5.5, 0, 1)
				c.g = maxf(c.g, f * .8)
				if werk: c.r = maxf(c.r, f * .75)
				c.a = clampf(.45 + d * .3, .45, 1.0) if d < 2 else c.a; karte.set_pixel(x + HK, z + HK, c)
func gelaende_netz() -> void:
	var m := ShaderMaterial.new(); m.shader = Mats.shader("gelaende")
	for k: Array in [["gc", "gras_c"], ["gn", "gras_n"], ["wc", "wald_c"], ["wn", "wald_n"], ["ec", "erde_c"], ["en", "erde_n"], ["tc", "asphalt_c"], ["tn", "asphalt_n"]]: m.set_shader_parameter(k[0], Mats.tex(k[1]))
	m.set_shader_parameter("groesse", GR); m.set_shader_parameter("rausch", Mats.rausch()); m.set_shader_parameter("fl", load("res://tex/flaechen_c.jpg")); karte_tex = ImageTexture.create_from_image(karte); m.set_shader_parameter("karte", karte_tex)
	var kc := 48 # 10 x 10 Kacheln zu 192 m: nah in voller Dichte, fern jeder vierte Punkt, Schürzen verdecken die Fugen
	for cj in (N - 1) / kc:
		for ci in (N - 1) / kc:
			var mitte := Vector3((ci + .5) * kc * ZE - GR * .5, 0, (cj + .5) * kc * ZE - GR * .5); var grenze_: float = [130.0, 150.0, 260.0][G.qual]
			for st in 2:
				var sch: int = [1, 4][st]; var nn_ := kc / sch; var v := PackedVector3Array(); var n := PackedVector3Array(); var t := PackedFloat32Array(); var ix := PackedInt32Array()
				var pk := func(i: int, j: int, tief: float) -> void:
					var a := ci * kc + i * sch; var b := cj * kc + j * sch; v.append(Vector3(a * ZE - GR * .5, hoehe[b * N + a] - tief, b * ZE - GR * .5) - mitte); var l := hoehe[b * N + maxi(a - 1, 0)]; var r := hoehe[b * N + mini(a + 1, N - 1)]; var o := hoehe[maxi(b - 1, 0) * N + a]; var u := hoehe[mini(b + 1, N - 1) * N + a]; var nn := Vector3(l - r, ZE * 2, o - u).normalized(); n.append(nn); var tg := Vector3(nn.y, -nn.x, 0).normalized(); t.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, -1.0]))
				for j in nn_ + 1: for i in nn_ + 1: pk.call(i, j, 0.0)
				for j in nn_:
					for i in nn_: var k := j * (nn_ + 1) + i; ix.append_array(PackedInt32Array([k, k + 1, k + nn_ + 1, k + 1, k + nn_ + 2, k + nn_ + 1]))
				if st:
					for s in 4:
						var b0 := v.size(); for i in nn_ + 1: pk.call([i, i, 0, nn_][s], [0, nn_, i, i][s], 5.0)
						for i in nn_:
							var a0: int = [i, nn_ * (nn_ + 1) + i, i * (nn_ + 1), i * (nn_ + 1) + nn_][s]; var a1: int = [i + 1, nn_ * (nn_ + 1) + i + 1, (i + 1) * (nn_ + 1), (i + 1) * (nn_ + 1) + nn_][s]; var q := [a0, b0 + i, a1, a1, b0 + i, b0 + i + 1]; if s in [0, 3]: q.reverse()
							ix.append_array(PackedInt32Array(q))
				var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TANGENT] = t; arr[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); am.surface_set_material(0, m); var mi := MeshInstance3D.new(); mi.mesh = am; mi.position = mitte; mi.set_meta("gr", "boden"); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
				if st: mi.visibility_range_begin = grenze_
				else: mi.visibility_range_end = grenze_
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
var _uhr := 0
func _zeit(n: String) -> void:
	var z := Time.get_ticks_msec(); if G.args.has("test"): print("  LADEZEIT ", n, " ", z - _uhr, " ms")
	_uhr = z
func bauen(fortschritt: Callable) -> void:
	_uhr = Time.get_ticks_msec()
	await fortschritt.call(.05, "Gelände"); gelaende(); _zeit("Gelände"); gelaende_netz(); _zeit("Geländenetz"); add_child(fest); var i := 0
	var arten := {}; var zahl := {}; var sicht: float = [32.0, 48.0, 75.0][G.qual]; var weit: float = [125.0, 185.0, 260.0][G.qual]
	for h: Array in plan():
		if i % 3 == 0: await fortschritt.call(.1 + .45 * i / plan().size(), "Häuser")
		var stil: String = h[4] if h.size() > 4 else ""; var key := "%s%d%s" % [h[0], h[3], stil]; zahl[key] = zahl.get(key, -1) + 1; key += "_%d" % (zahl[key] % (2 if stil == "" else 1)) # je Bauart, Drehung und Stil; der Grundstil hat zwei Varianten
		if not arten.has(key):
			var v := Haus.new(h[0], 0, 0, h[3], 100 + arten.size() * 7, false, stil); v.b.marke(""); v.fern.marke(""); arten[key] = fest.vorlage(v, [[v.b.netz(1), v.b.liste(1), v.b], [v.b.netz(2), v.b.liste(2), v.b], [v.fern.netz(), v.fern.liste(), v.fern, true]])
		var va: Dictionary = arten[key]; var hs := Haus.kopie(va.h, h[1], h[2], i); haeuser.append(hs); _haus_dazu(hs); var nz := fest.netze_kopie(va, hs.ort)
		for t in 3: var mi := MeshInstance3D.new(); mi.mesh = nz[t]; mi.set_meta("gr", ["haus_aussen", "haus_innen", "haus_loch"][t]); add_child(mi); mi.visibility_range_end = [weit, sicht + 8, weit][t]; mi.visibility_range_begin = sicht + 8 if t == 2 else 0.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if t == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fernhaus(hs); fest.aufstellen(va, hs, nz)
		for r: Array in hs.requ: req(r[0], r[1], r[2])
		for q: Vector3 in hs.beute: beute.append(q)
		kisten.append_array(hs.kisten); i += 1
	_fernhaeuser(weit)
	for key: String in arten: var v: Haus = arten[key].h; v.b.s.clear(); v.b.kol.clear(); v.b.seg.clear(); v.fern.s.clear(); v.fern.seg.clear()
	if G.args.has("test"): print("  BAUARTEN ", arten.size(), " für ", i, " Häuser")
	_zeit("Häuser"); await fortschritt.call(.6, "Straßen und Requisiten"); _strassenrand(); _bauwerke(); var gb := Gebiete.new(self); gb.bauen(); _staedte(); _gewaesser(); _hecken = gb.busch; _zeit("Straßen, Städte, Flüsse")
	await fortschritt.call(.72, "Wald"); _wald(); _zeit("Wald")
	await fortschritt.call(.88, "Requisiten"); _requisiten_netze(); _rq.clear(); for h in haeuser: h.requ.clear()
	_zeit("Requisiten"); _kraut_vorbereiten(); Fest.riss(.5); _zeit("Gras"); await fortschritt.call(.95, "Licht")
# Fernhäuser: Fassaden in ihren Grundfarben, Fenster, Dach. Alle Häuser eines Gebiets in einem Netz; der Shader blendet nahe Häuser aus
var _fh := {}
static func _fernfarbe(m: String, um := {}) -> Color:
	m = um.get(m, m); var q: Array = Mats.STOFF[m]; var g: Color = [Color(.80, .80, .80), Color(.45, .32, .22), Color(.70, .70, .70), Color(.42, .25, .19), Color(.58, .575, .56), Color(.5, .4, .3), Color(.6, .47, .33), Color(.77, .77, .77), Color(.69, .69, .69), Color(.56, .56, .54), Color(.5, .4, .3), Color(.5, .48, .45), Color(.05, .06, .09), Color(.7, .7, .7), Color(.5, .5, .5), Color(.4, .3, .25)][mini(q[0], 15)]; return g * (q[2] as Color)
func _fernhaus(h: Haus) -> void:
	var gk := Vector2i(floori(h.ort.x / 320.0), floori(h.ort.z / 320.0)); if not _fh.has(gk): _fh[gk] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array(), PackedVector2Array(), PackedVector2Array()]
	var F: Array = _fh[gk]; var W := h.nx * G.T; var L := h.nz * G.T; var y := h.et * G.H; var mitte := h.ort + Vector3(W * .5, y * .5, L * .5); var o := h.ort; var e := .15
	var fl := func(a: Vector3, u: Vector3, w: Vector3, no: Vector3, f: Color, glanz := 0.0) -> void:
		var k: int = F[0].size(); F[0].append_array(PackedVector3Array([a, a + u, a + w, a + u + w])); for i in 4: F[1].append(no); F[2].append(Color(f, 1.0 - glanz)); F[4].append(Vector2(mitte.x, mitte.z)); F[5].append(Vector2(mitte.y, 0))
		F[3].append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2] if u.cross(w).dot(no) < 0 else [k, k + 2, k + 1, k + 1, k + 2, k + 3]))
	var loecher := {}; for q: Array in h.licht_f: loecher[Vector3i((q[0] as Vector3 - o) * 4.0)] = q[3]
	for et in h.et:
		for si: String in "nswo":
			var n := h.nx if si in "ns" else h.nz
			for k in n:
				var s := h._seite(si, k); var r: Vector3 = s[1]; var no: Vector3 = -(s[2] as Vector3); var m: Vector3 = o + (s[0] as Vector3) + no * e + Vector3(0, et * G.H, 0); var of := Rect2()
				for a: String in Haus.OEFF: # Öffnung dieser Zelle an ihrem Lichtplatz erkennen
					var c: Vector3 = (s[0] as Vector3) + Vector3(0, et * G.H + (Haus.OEFF[a] as Rect2).get_center().y, 0) - no * G.D * .5; if loecher.get(Vector3i(c * 4.0), "") == a: of = Haus.OEFF[a]
				for f: Array in h._fassade(si, k, et, n, of): fl.call(m + r * (f[0] as float) + Vector3(0, -.4 if et == 0 else 0.0, 0), r * (f[1] - f[0]), Vector3(0, G.H + (.4 if et == 0 else 0.0), 0), no, _fernfarbe(f[2], h.um))
				if of.size.x > 0: fl.call(m + no * .06 + r * of.position.x + Vector3(0, of.position.y, 0), r * of.size.x, Vector3(0, of.size.y, 0), no, Color(.17, .21, .25), .9)
	var df := _fernfarbe(h.dach, h.um)
	if h.dachart in ["flach", "krag"]:
		var u := 1.15 if h.dachart == "krag" else .2; var y0 := y + (.05 if u > 1 else 0.0); var ho := .6 if u > 1 else .74; var fa := _fernfarbe("falz" if u > 1 else "putz", h.um); var A := o + Vector3(-u, y0, -u); var x := Vector3(W + 2 * u, 0, 0); var z := Vector3(0, 0, L + 2 * u); var v := Vector3(0, ho, 0)
		fl.call(A, x, v, Vector3.FORWARD, fa); fl.call(A + z, x, v, Vector3.BACK, fa); fl.call(A, z, v, Vector3.LEFT, fa); fl.call(A + x, z, v, Vector3.RIGHT, fa); fl.call(A + v, x, z, Vector3.UP, df if u > 1 else _fernfarbe("platten", h.um))
	else:
		var hallig := h.typ in ["halle", "lager"]; var quer := W >= L and not hallig; var rp := .30 if h.dachart == "schief" else .5; var ng: float = {halle = .30, sattel = .62, schief = .52 if h.et > 1 else .46}[h.dachart]; if h.typ == "schuppen": ng = .2
		var sp := L if quer else W; var lg := W if quer else L; var X := Vector3.RIGHT if quer else Vector3.BACK; var Z := Vector3.BACK if quer else Vector3.RIGHT; var hh := sp * .5 * ng; var mi := o + Vector3(W * .5, y + G.OB + .1, L * .5); var u := .5; var vz := (rp - .5) * sp * (1.0 if h.vorn in "nw" else -1.0); var gf := _fernfarbe("lamelle" if h.bauweise == "schwarz" else h.wand, h.um)
		for s: float in [-1.0, 1.0]:
			var run := sp * .5 - s * vz; var ab := Z * s * (run + u) + Vector3.DOWN * hh * (run + u) / run; var no := (Z * s * hh / run + Vector3.UP).normalized(); fl.call(mi + Vector3(0, hh, 0) + Z * vz - X * (lg * .5 + u), X * (lg + 2 * u), ab, no, df)
			var k: int = F[0].size(); var g := mi + X * s * (lg * .5 + e); F[0].append_array(PackedVector3Array([g - Z * sp * .5 - Vector3(0, .1, 0), g + Z * sp * .5 - Vector3(0, .1, 0), g + Vector3(0, hh, 0) + Z * vz])); for i in 3: F[1].append(X * s); F[2].append(gf); F[4].append(Vector2(mitte.x, mitte.z)); F[5].append(Vector2(mitte.y, 0))
			F[3].append_array(PackedInt32Array([k, k + 1, k + 2] if (F[0][k + 1] - F[0][k]).cross(F[0][k + 2] - F[0][k]).dot(X * s) < 0 else [k, k + 2, k + 1]))
func _fernhaeuser(weit: float) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/fernhaus.gdshader"); m.set_shader_parameter("weit", weit)
	for k: Vector2i in _fh:
		var F: Array = _fh[k]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = F[0]; a[Mesh.ARRAY_NORMAL] = F[1]; a[Mesh.ARRAY_COLOR] = F[2]; a[Mesh.ARRAY_INDEX] = F[3]; a[Mesh.ARRAY_TEX_UV] = F[4]; a[Mesh.ARRAY_TEX_UV2] = F[5]; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("gr", "haus_fern"); add_child(mi)
	_fh.clear()
# ---------- Städte: Laternen, Deckung auf den Straßen und in den Höfen
func _staedte() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 61
	for n: String in STADT:
		var cx: float = STADT[n][0] * G.T; var cz: float = STADT[n][1] * G.T; var b := Bauer.new(); b.ton = Color(1, 1, 1)
		for i in 6: # Laternen beidseits der Hauptstraße
			for s: float in [-1.0, 1.0]:
				var p := Vector3(cx + [-58, -35, -12, 12, 35, 58][i], 0, cz + s * 5.6); _nw += 1; b.marke("Z%d_0" % _nw); b.rohr("metall", p - Vector3(0, .3, 0), p + Vector3(0, 5.6, 0), .075, .05, 7, true); b.balken("metall", p + Vector3(0, 5.55, 0), p + Vector3(0, 5.85, -s * 1.7), .06); b.box("dunkel", p + Vector3(0, 5.85, -s * 1.85), Vector3(.24, .10, .62)); b.box("weissholz", p + Vector3(0, 5.79, -s * 1.85), Vector3(.18, .03, .5)); b.kbox(p + Vector3(0, 2.8, 0), Vector3(.18, 5.6, .18))
		for q: Array in [[-34.0, -33.5, -8.0, -33.5], [15.0, -33.5, 36.0, -33.5], [-40.0, 33.0, -18.0, 33.0], [20.0, 33.0, 44.0, 33.0], [-61.0, -20.0, -61.0, -52.0], [61.0, 18.0, 61.0, 50.0]]: # Hofmauern als Deckung
			if r.randf() < .8 and not bei_haus(cx + (q[0] + q[2]) * .5, cz + (q[1] + q[3]) * .5, 1.5) and not bei_haus(cx + q[0], cz + q[1], .6) and not bei_haus(cx + q[2], cz + q[3], .6): _mauer(b, cx + q[0], cz + q[1], cx + q[2], cz + q[3], 1.05)
		var lp := landeplatz(n); _setzen(b, 260.0); _landeplatz(lp)
		for i in 7: # Sandsäcke, Leitwände und Autos auf der Straße, versetzt
			var x: float = cx + [-50, -30, -14, 14, 27, 44, 57][i] + r.randf_range(-3, 3); var z: float = cz + (2.2 if i % 2 else -2.2)
			match i % 3:
				0: _sandwall(x, z, r.randf_range(-.4, .4) + (PI / 2 if r.randf() < .5 else 0.0), r)
				1: stell("covered_car", x, z, PI / 2 + r.randf_range(-.3, .3))
				2: for k in 2: stell("concrete_road_barrier_02", x + k * 1.9, z, r.randf_range(-.12, .12), -.03)
		for i in 4: # Querstraße
			var z: float = cz + [-44, -22, 23, 46][i] + r.randf_range(-3, 3); var x := cx + (1.9 if i % 2 else -1.9)
			if i % 2: _sandwall(x, z, r.randf_range(-.3, .3), r)
			else: stell("covered_car", x, z, r.randf_range(-.3, .3))
		for i in 18: # Höfe
			var x := cx + r.randf_range(-60, 60); var z := cz + r.randf_range(-58, 58); if strasse(x, z) < 1.5 or bei_haus(x, z, 1.2) or ist_kahl(x, z, 1.4) or zu_nah(x, z, 1.2) or lp.distance_to(Vector2(x, z)) > -1 and lp.distance_to(Vector2(x, z)) < 8.5: continue
			match i % 4:
				0: stell("wooden_crate_02", x, z, r.randf()); stell("wooden_military_crate", x + 1.1, z + .3, r.randf() * .5); stell("wooden_crate_02", x + .1, z, r.randf(), .465)
				1: for k in r.randi_range(2, 4): stell(["barrel_03", "Barrel_01"][k % 2], x + r.randf_range(-.7, .7), z + k * .75, r.randf() * TAU)
				2: for k in r.randi_range(3, 7): stell("palette", x, z, .3 + r.randfn(0, .04), k * .148)
				3: stell("old_tyre", x, z, r.randf() * 6, .02); stell("utility_box_01", x + 1.4, z)
static func landeplatz(n: String) -> Vector2: # letzter freier Bauplatz der Stadt
	var li: PackedStringArray = STADT[n][2].split(" "); var i := li.rfind("-"); var nord := i / 4 % 2 == 0; return Vector2((STADT[n][0] + [-11, -6, 3, 8][i % 4] + 1.5) * G.T, (STADT[n][1] + (4.2 if i < 8 else 9.4) * (-1 if nord else 1)) * G.T)
static var _lp: ArrayMesh
func _landeplatz(p: Vector2) -> void: # runde Betonplatte mit Randsteinen, 16 cm hoch, flache Kante zum Hinauffahren
	const LR := 6.2; const LH := .16
	if _lp == null:
		var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var t := PackedFloat32Array(); var N := 64; v.append(Vector3(0, LH, 0)); n.append(Vector3.UP); u.append(Vector2.ZERO)
		for q: Array in [[LR - .03, LH, 1.0], [LR, LH - .03, .6], [LR + .01, -.35, 0.0]]:
			for i in N: var w := TAU * i / N; var d := Vector3(cos(w), 0, sin(w)); v.append(d * q[0] + Vector3(0, q[1], 0)); n.append(d.lerp(Vector3.UP, q[2]).normalized()); u.append(Vector2(d.x, d.z) * ((q[0] as float) - (0.0 if q[1] > 0 else .3)))
		for i in N:
			var j := (i + 1) % N; ix.append_array(PackedInt32Array([0, 1 + i, 1 + j])); for k in 2: var o := 1 + k * N; ix.append_array(PackedInt32Array([o + i, o + N + i, o + j, o + j, o + N + i, o + N + j]))
		for i in v.size(): t.append_array(PackedFloat32Array([1, 0, 0, -1]))
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TANGENT] = t; a[Mesh.ARRAY_INDEX] = ix; _lp = ArrayMesh.new(); _lp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var s := ShaderMaterial.new(); s.shader = load("res://shaders/landeplatz.gdshader"); s.set_shader_parameter("c", load("res://tex/flaechen_c.jpg")); s.set_shader_parameter("n", load("res://tex/flaechen_n.jpg")); s.set_shader_parameter("rausch", Mats.rausch()); s.set_shader_parameter("rad", LR); _lp.surface_set_material(0, s)
	var m := MeshInstance3D.new(); m.mesh = _lp; m.position = Vector3(p.x, hoch(p.x, p.y), p.y); m.visibility_range_end = 260; add_child(m); kahl(Rect2(p, Vector2.ZERO).grow(LR + .12), true); var bo := StaticBody3D.new(); var cs := CollisionShape3D.new(); var f := PackedVector3Array()
	for i in 24: var a := TAU * i / 24; var b := TAU * (i + 1) / 24; var A := Vector3(cos(a), 0, sin(a)); var B := Vector3(cos(b), 0, sin(b)); var o := Vector3(0, LH, 0); f.append_array(PackedVector3Array([o, A * LR + o, B * LR + o, A * LR + o, A * (LR + .45), B * LR + o, B * LR + o, A * (LR + .45), B * (LR + .45)]))
	var co := ConcavePolygonShape3D.new(); co.backface_collision = true; co.set_faces(f); cs.shape = co; bo.add_child(cs); bo.position = m.position; add_child(bo)
var _kahl := {} # Feld 32 m -> [[Fläche, rund]]: Platten und Böden, durch die kein Gras wachsen darf
func kahl(r: Rect2, rund := false) -> void:
	for a in range(floori(r.position.x / 32), floori(r.end.x / 32) + 1):
		for b in range(floori(r.position.y / 32), floori(r.end.y / 32) + 1):
			var k := Vector2i(a, b); if not _kahl.has(k): _kahl[k] = []
			_kahl[k].append([r, rund])
var _hecken: Array[Transform3D] = []; var _sperr := {} # Feld 32 m -> [Vector3(x, z, Halbmesser)]: hier stehen Bauten, keine Bäume
func sperre(x: float, z: float, r: float) -> void:
	for a in range(floori((x - r) / 32), floori((x + r) / 32) + 1):
		for b in range(floori((z - r) / 32), floori((z + r) / 32) + 1):
			var k := Vector2i(a, b); if not _sperr.has(k): _sperr[k] = []
			_sperr[k].append(Vector3(x, z, r))
func zu_nah(x: float, z: float, r: float) -> bool:
	for a in range(floori((x - r) / 32), floori((x + r) / 32) + 1):
		for b in range(floori((z - r) / 32), floori((z + r) / 32) + 1): for q: Vector3 in _sperr.get(Vector2i(a, b), []): if Vector2(q.x - x, q.y - z).length() < q.z + r: return true
	return false
var _felder: Array[Rect2] = []
func sperre_feld(r: Rect2) -> void: _felder.append(r)
func im_feld(x: float, z: float, rand := 0.0) -> bool:
	for r in _felder: if r.grow(rand).has_point(Vector2(x, z)): return true
	return false
func ist_kahl(x: float, z: float, rand := 0.0) -> bool:
	var p := Vector2(x, z)
	for q: Array in _kahl.get(Vector2i(floori(x / 32), floori(z / 32)), []):
		var r: Rect2 = q[0]; if r.grow(rand).has_point(p) and (not q[1] or p.distance_to(r.get_center()) < r.size.x * .5 + rand): return true
	return false
func _brunnen(b: Bauer, p: Vector3) -> void: # Marktplatz mit Brunnen
	b.marke(""); b.rohr("beton", p - Vector3(0, .1, 0), p + Vector3(0, .62, 0), 3.0, 2.9, 20, true); b.rohr("dunkel", p + Vector3(0, .6, 0), p + Vector3(0, .64, 0), 2.45, 2.45, 20, true); b.rohr("beton", p + Vector3(0, .5, 0), p + Vector3(0, 2.3, 0), .34, .22, 10, true); b.rohr("beton", p + Vector3(0, 2.0, 0), p + Vector3(0, 2.35, 0), .35, 1.1, 14, true); b.kbox(p + Vector3(0, .3, 0), Vector3(4.6, .66, 4.6)); b.kbox(p + Vector3(0, 1.4, 0), Vector3(.6, 1.9, .6))
	for i in 4: var w := TAU * i / 4 + .4; b.box("altholz", p + Vector3(cos(w) * 5.2, .42, sin(w) * 5.2), Vector3(1.7, .07, .42), Basis(Vector3.UP, -w + PI / 2), 0, 0, true); for s: float in [-.6, .6]: b.box("metall", p + Basis(Vector3.UP, -w) * Vector3(5.2, .2, s), Vector3(.08, .42, .36), Basis(Vector3.UP, -w))
# ---------- Flüsse: Wasserband und Brücken an jeder Straße
func _gewaesser() -> void:
	var sh := Shader.new(); sh.code = "shader_type spatial;\nuniform sampler2D r:repeat_enable,filter_linear_mipmap;\nvoid fragment(){ vec2 u=UV*vec2(.10,.055); float a=texture(r,u+vec2(0.,-TIME*.030)).r, b=texture(r,u*2.6+vec2(.3,-TIME*.052)).g, c=texture(r,u*vec2(5.,2.)+vec2(0.,-TIME*.085)).b; float ran=smoothstep(4.6,7.4,abs(UV.x)+b*1.2); NORMAL_MAP=vec3(.5+(a-.5)*.30+(c-.5)*.16,.5+(b-.5)*.30,1.); ALBEDO=mix(vec3(.030,.075,.075),vec3(.105,.135,.100),clamp(ran+a*.35-.1,0.,1.)); ALBEDO=mix(ALBEDO,vec3(.62,.68,.66),smoothstep(.70,.80,c*.6+b*.45)*(.25+.5*ran)); ROUGHNESS=.10; SPECULAR=.65; }"; var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("r", Mats.rausch())
	for l: Array in fluesse():
		for st in range(0, l.size() - 1, 8): # in Abschnitten, damit nur Sichtbares gezeichnet wird
			var v := PackedVector3Array(); var n := PackedVector3Array(); var t := PackedFloat32Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var weg := 0.0; for i in st: weg += (l[i] as Vector2).distance_to(l[i + 1])
			for i in range(st, mini(st + 9, l.size())):
				var p: Vector2 = l[i]; var d := ((l[mini(i + 1, l.size() - 1)] as Vector2) - (l[maxi(i - 1, 0)] as Vector2)).normalized(); var q := Vector2(-d.y, d.x); if i > st: weg += p.distance_to(l[i - 1])
				for s: float in [-1.0, 1.0]: v.append(Vector3(p.x + q.x * s * 8.6, WASSER, p.y + q.y * s * 8.6)); n.append(Vector3.UP); t.append_array(PackedFloat32Array([q.x, 0, q.y, 1.0])); uv.append(Vector2(s * 8.6, weg))
				if i > st: var k := v.size() - 4; ix.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2] if Vector3(v[k + 1] - v[k]).cross(v[k + 2] - v[k]).y < 0 else [k, k + 2, k + 1, k + 1, k + 2, k + 3]))
			var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TANGENT] = t; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var sp := PackedVector2Array(); var mi := Vector2.ZERO; for q: Vector2 in Gebiete.SEE: mi += q / Gebiete.SEE.size()
	for q: Vector2 in Gebiete.SEE: sp.append(q + (q - mi).normalized() * 3.0)
	var ti := Geometry2D.triangulate_polygon(sp); var sv := PackedVector3Array(); var sn := PackedVector3Array(); var su := PackedVector2Array(); var st2 := PackedFloat32Array(); for q in sp: sv.append(Vector3(q.x, WASSER, q.y)); sn.append(Vector3.UP); su.append(Vector2((q.x - mi.x) * .02, q.y)); st2.append_array(PackedFloat32Array([1, 0, 0, 1]))
	for i in range(0, ti.size(), 3): if (sp[ti[i + 1]] - sp[ti[i]]).cross(sp[ti[i + 2]] - sp[ti[i]]) < 0: var z := ti[i + 1]; ti[i + 1] = ti[i + 2]; ti[i + 2] = z
	var sa := []; sa.resize(Mesh.ARRAY_MAX); sa[Mesh.ARRAY_VERTEX] = sv; sa[Mesh.ARRAY_NORMAL] = sn; sa[Mesh.ARRAY_TEX_UV] = su; sa[Mesh.ARRAY_TANGENT] = st2; sa[Mesh.ARRAY_INDEX] = ti; var sm := ArrayMesh.new(); sm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sa); var sk := MeshInstance3D.new(); sk.mesh = sm; var sw := ShaderMaterial.new(); sw.shader = load("res://shaders/see.gdshader"); sw.set_shader_parameter("r", Mats.rausch()); sk.material_override = sw; sk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sk)
	for s: Array in strassen():
		for k in (s[2] as Array).size() - 1:
			var a := Vector2(s[2][k][0], s[2][k][1]); var b := Vector2(s[2][k + 1][0], s[2][k + 1][1])
			for l: Array in fluesse():
				for i in l.size() - 1:
					var p: Variant = Geometry2D.segment_intersects_segment(a, b, l[i], l[i + 1]); if p == null: continue
					var d := (b - a).normalized(); var f := ((l[i + 1] as Vector2) - (l[i] as Vector2)).normalized(); _bruecke(p, d, minf(17.0, 10.5 / maxf(.5, absf(d.cross(f)))), float(s[1]) + 1.6)
var bruecken: Array = []
func _bruecke(p: Vector2, d: Vector2, hl: float, br: float) -> void: # Betonplatte auf Pfeilern mit Geländer
	bruecken.append(p); var A := p - d * hl; var B := p + d * hl; var ya := hoch(A.x, A.y); var yb := hoch(B.x, B.y); var a := Vector3(A.x, maxf(ya, -.05) + .06, A.y); var b3 := Vector3(B.x, maxf(yb, -.05) + .06, B.y); var X := (b3 - a).normalized(); var Z := X.cross(Vector3.UP).normalized(); var bs := Basis(X, Z.cross(X).normalized(), Z); var l := a.distance_to(b3); var mi := (a + b3) * .5; var b := Bauer.new(); b.ton = Color(1, 1, 1); b.marke("")
	b.box("beton", mi - bs.y * .20, Vector3(l, .40, br), bs, 0, 0, true); b.box("dunkel", mi - bs.y * .62, Vector3(l * .86, .46, br * .55), bs, 0)
	for s: float in [-1.0, 1.0]:
		b.box("beton", mi + bs * Vector3(0, .12, s * (br * .5 - .17)), Vector3(l, .26, .34), bs, 0, 0, true); b.kbox(mi + bs * Vector3(0, .62, s * (br * .5 - .17)), Vector3(l, .9, .10), bs)
		for i in 9: var o := mi + bs * Vector3((i / 8.0 - .5) * (l - .4), .2, s * (br * .5 - .17)); b.box("metall", o + bs.y * .42, Vector3(.07, .86, .07), bs)
		for h: float in [.55, 1.02]: b.balken("metall", mi + bs * Vector3(-l * .5, h, s * (br * .5 - .17)), mi + bs * Vector3(l * .5, h, s * (br * .5 - .17)), .06)
		for i: float in [-.26, .26]: b.box("beton", mi + bs * Vector3(l * i, -1.5, s * br * .32), Vector3(.7, 2.4, .7), bs, 1, 0, true)
	_setzen(b, 300.0)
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
	for li: Array in [[[126, -56], [138.6, -90], [138.9, -126], [138.9, -164], [139, -204]], [[138.9, -126], [176, -118], [214, -111]]]:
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
func _setzen(b: Bauer, bis := 0.0) -> void: # Mauern, Zäune, Masten: jedes Feld einzeln zerstörbar
	b.marke(""); var m := MeshInstance3D.new(); m.mesh = b.netz(); m.visibility_range_end = bis; add_child(m); var d := {}
	for k: String in b.seg: d[k] = {typ = "O", art = {M = "holz", Z = "metall", W = "metall"}.get(k[0], "ziegel"), hp = {M = 300.0, Z = 120.0, W = 1200.0}.get(k[0], 200.0)}
	fest.bauer(b, [[m.mesh, b.liste(), b]], d); b.s.clear()
func _mauer(b: Bauer, x0: float, z0: float, x1: float, z1: float, h: float) -> void: # Gartenzaun: Sichtbetonpfeiler, waagrechte Holzlatten
	var A := Vector3(x0, 0, z0); var B := Vector3(x1, 0, z1); var l := A.distance_to(B); var n := maxi(1, roundi(l / 2.56)); var w := atan2(B.x - A.x, B.z - A.z); var bs := Basis(Vector3.UP, w); h += .12
	_nw += 1; var nr := _nw
	for i in n + 1: b.marke("P%d_%d" % [nr, mini(i, n - 1)]); var p := A.lerp(B, float(i) / n); p.y = hoch(p.x, p.z); b.box("beton", p + Vector3(0, h * .5 - .1, 0), Vector3(.26, h + .3, .26), bs, 1, 8, true, Color(.88, .88, .88)); b.box("rahmen", p + Vector3(0, h + .065, 0), Vector3(.30, .035, .30), bs)
	for i in n:
		b.marke("P%d_%d" % [nr, i]); var p := A.lerp(B, (i + .5) / n); p.y = hoch(p.x, p.z); b.kbox(p + Vector3(0, h * .5 - .1, 0), Vector3(.12, h + .1, l / n - .2), bs); b.box("beton", p + Vector3(0, .05, 0), Vector3(.16, .30, l / n - .26), bs, 2, 0b111000, false, Color(.72, .72, .72))
		for k in 5: b.box("latte", p + Vector3(0, .32 + k * (h - .32) / 5.0, 0), Vector3(.035, (h - .32) / 5.0 - .035, l / n - .26), bs, 2, 0b110000)
func _zaun(b: Bauer, x0: float, z0: float, x1: float, z1: float) -> void:
	var A := Vector3(x0, 0, z0); var B := Vector3(x1, 0, z1); var l := A.distance_to(B); var n := maxi(1, roundi(l / 2.8)); var d := (B - A) / l; var qn := d.cross(Vector3.UP); var bs := Basis(Vector3.UP, atan2(d.x, d.z))
	_nw += 1; var nr := _nw
	for i in n + 1:
		b.marke("Z%d_%d" % [nr, mini(i, n - 1)]); var p := A.lerp(B, float(i) / n); p.y = hoch(p.x, p.z); b.rohr("rahmen", p + Vector3(0, -.3, 0), p + Vector3(0, 2.15, 0), .04, .04, 6, true); b.balken("rostblech", p + Vector3(0, 2.12, 0), p + Vector3(0, 2.5, 0) + qn * .28, .04)
		if i < n: var q := A.lerp(B, float(i + 1) / n); q.y = hoch(q.x, q.z); b.kbox((p + q) * .5 + Vector3(0, 1.05, 0), Vector3(.1, 2.1, l / n), bs); b.face("zaun", p + Vector3(0, .04, 0), q - p, Vector3(0, 2.0, 0), qn, Vector2(0, 0), 1, 1, Color(1, 1, 1)); b.balken("rostblech", p + Vector3(0, 2.06, 0), q + Vector3(0, 2.06, 0), .035); b.balken("rostblech", p + Vector3(0, .1, 0), q + Vector3(0, .1, 0), .02); for s: float in [.33, .66, 1.0]: b.balken("draht", p + Vector3(0, 2.12 + .38 * s, 0) + qn * .28 * s, q + Vector3(0, 2.12 + .38 * s, 0) + qn * .28 * s, .014)
var _felder128 := {}
func _bauwerke() -> void:
	var fe := {}; var b := func(x: float, z: float) -> Bauer: # je 128-m-Feld ein Netz, sonst wird immer die ganze Karte gezeichnet
		var q := Vector2i(floori(x / 128.0), floori(z / 128.0)); if not fe.has(q): fe[q] = Bauer.new()
		return fe[q]
	for z: Array in [[100, -44, 100, -98], [100, -98, 80, -98], [80, -98, 80, -192], [80, -192, 128, -192], [139, -192, 200, -192], [200, -192, 200, -118], [200, -106, 200, -72], [200, -72, 140, -72], [100, -44, 112, -40], [131, -60, 140, -72]]: _zaun(b.call((z[0] + z[2]) * .5, (z[1] + z[3]) * .5), z[0], z[1], z[2], z[3])
	for m: Array in [[-50, -7, -44, -7], [-28, -7, -21, -7], [-3, -6.5, 5, -6.5], [14, -7, 16, -7], [31, -7, 41, -7], [-50, -7, -50, -28], [-28, -7, -28, -21], [14, -7, 14, -24], [36, -7, 36, -28], [58, -9, 58, -28], [-52, 8, -52, 30], [-30, 13, -30, 24], [-4, 13, 13, 13], [-4, 13, -4, 30], [38, 12, 38, 30], [64, 9, 64, 26], [-58, 9, -52, 8], [33, 9, 45, 9], [-50, -28, -24, -28], [14, -30, 40, -30], [-22, 28, -4, 30], [13, 30, 38, 30]]: if not bei_haus((m[0] + m[2]) * .5, (m[1] + m[3]) * .5, .5): _mauer(b.call((m[0] + m[2]) * .5, (m[1] + m[3]) * .5), m[0], m[1], m[2], m[3], 1.05)
	_wasserturm(b.call(-58, -36), Vector3(-58, 0, -36)); _wasserturm(b.call(178, -160), Vector3(178, 0, -160)); _wasserturm(b.call(-306, -292), Vector3(-306, 0, -292)); _wasserturm(b.call(300, 44), Vector3(300, 0, 44))
	_felder128 = fe # Gebiete bauen in dieselben Netze, das spart Zeichenaufrufe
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
func _platzfrei(x: float, z: float) -> bool: # Landeplätze bleiben frei von Bäumen
	for n: String in STADT: if landeplatz(n).distance_to(Vector2(x, z)) < 13.5: return true
	return false
func _wald() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 21; var arten := []
	arten = Natur.arten()
	for a: Array in arten: baum_netze.append(a[0])
	var b1 := [Natur.busch(1, 1.9, 1.55), Natur.krautnetz()]; var kr := {}
	var ka := {}; var fe := {}; var baeume: Array = []; var wn := FastNoiseLite.new(); wn.seed = 3; wn.frequency = .011
	var lege := func(art: int, x: float, z: float, k: float) -> void:
		var y := hoch(x, z); var tr := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randfn(0, .02)) * k, Vector3(x, y - .1, z)); var key := Vector3i(floori(x / 56.0), art, floori(z / 56.0)); if not ka.has(key): ka[key] = []
		(ka[key] as Array).append(tr); var nr: int = ka[key].size() - 1; var fk := Vector2i(floori(x / 240.0), floori(z / 240.0))
		if art < 100:
			if not fe.has(fk): fe[fk] = []
			(fe[fk] as Array).append([tr * Transform3D(Basis.from_scale(Vector3(arten[art][2], arten[art][3], arten[art][2])), Vector3.ZERO), arten[art][1]])
		if art < 100 and absf(x) < RAND + 25 and absf(z) < RAND + 25: var ck := Vector2i(floori(x / 16.0), floori(z / 16.0)); if not baum_ort.has(ck): baum_ort[ck] = []
		if art < 100 and absf(x) < RAND + 25 and absf(z) < RAND + 25:
			baum_ort[Vector2i(floori(x / 16.0), floori(z / 16.0))].append(Vector3(x, y, z)); var s := CylinderShape3D.new(); s.radius = .24 * k; s.height = 7.0; var bn := "T%d" % baeume.size(); var ob := fest.objekt(bn, Vector3(x, y, z), "holz", 220.0, s, Transform3D(Basis.IDENTITY, Vector3(x, y + 3, z))); ob.tr = tr; ob.netz = arten[art][0]; baeume.append([bn, key, nr, fk, fe[fk].size() - 1, tr])
	var st := 5.4; var n := int(GR / st)
	for j in n:
		for i in n:
			var x := (i + r.randf()) * st - GR * .5; var z := (j + r.randf()) * st - GR * .5; var u := r.randf(); var v := r.randf(); var k := r.randf_range(.78, 1.2); var rd := maxf(absf(x), absf(z)); if rd > RAND + 180: continue
			var d := im_ort(x, z); var s := strasse(x, z); var w := wn.get_noise_2d(x, z) + .10 + smoothstep(RAND - 16, RAND + 74, rd) * .5 + smoothstep(40, 0, absf(d - 18.0)) * .10
			if rd > RAND + 40 and u > .42 + .22 * v: continue
			if fluss(x, z) < 8.5: continue
			if Vector2(x - 20, z - 6).length() < 13: continue # Platz vor der Lobby-Kamera bleibt hell und frei
			if Vector2(x + 150, z - 56).length() < 21 and u < .885: continue # Lichtung für das Intro
			if s < 2.2 or (d < 3 and bei_haus(x, z, 3.2)): continue
			if d < 0 and _platzfrei(x, z): continue
			if ist_kahl(x, z, 1.6) or zu_nah(x, z, 1.8) or im_feld(x, z, 1.5): continue
			if d < 0:
				if u < .085 and s > 2.6: lege.call([5, 6, 7, 8, 5, 3][r.randi() % 6], x, z, k * .85)
				elif u < .16: lege.call(100, x, z, r.randf_range(.30, .55))
				continue
			if w > .16 and u < clampf((w - .1) * 2.4, .12, .74): lege.call((r.randi() % 5) if v < .86 else 5 + r.randi() % 4, x, z, k)
			elif s < 14 and u < .16: lege.call([5, 6, 7, 3, 0, 2][r.randi() % 6], x, z, k * .95)
			elif u < .035: lege.call(r.randi() % 9, x, z, k)
			elif u > .885: lege.call(100 if u > .925 else 101, x, z, r.randf_range(.5, 1.1))
			elif u > .872 and rd < RAND + 20: stell("namaqualand_boulder_05", x, z, r.randf() * TAU, -.1, r.randf_range(.8, 3.4))
			elif u > .868 and rd < RAND + 20: stell("dead_tree_trunk", x, z, r.randf() * TAU, 0, r.randf_range(1.0, 1.8))
	for q in _hecken: # Hecken und Beete
		var kx := Vector3i(floori(q.origin.x / 56.0), 100, floori(q.origin.z / 56.0)); if not ka.has(kx): ka[kx] = []
		(ka[kx] as Array).append(q)
	for a: Array in [[116.0, -74.0, 3], [112.0, -80.0, 0], [118.5, -88.0, 3], [111.0, -90.0, 1], [146.0, -84.0, 5], [147.0, -104.0, 5], [123.0, -94.0, 5]]: lege.call(a[2], a[0], a[1], 1.0)
	var mk := {}
	for k: Vector3i in ka:
		var li: Array = ka[k]; var mitte := Vector3((k.x + .5) * 56, 0, (k.z + .5) * 56)
		if k.y == 100: _mm(b1[0], li, mitte, 0, [55.0, 85.0, 130.0][G.qual], false, true); continue
		if k.y == 101: # Farn und Kraut, je Pflanze ein Bild
			var bi := []; for q: Transform3D in li: var u := Natur.uv(["farn0", "farn1", "farn0", "kraut0", "kraut1", "farn1", "kraut3"][posmod(int(q.origin.x * 7.3 + q.origin.z * 3.1), 7)]); bi.append(Color(u.position.x, u.position.y, u.size.x, u.size.y))
			_mm(b1[1], li, mitte, 0, [36.0, 52.0, 80.0][G.qual], false, true, [], bi); continue
		var nah: float = [34.0, 52.0, 78.0][G.qual]; mk[k] = _mm(arten[k.y][0], li, mitte, 0, nah + 40, true, true)
	var mf := {}; var fn := Natur.fernnetz()
	for k: Vector2i in fe:
		var li := []; var cu := []; for q: Array in fe[k]: li.append(q[0]); var u := Natur.uv(q[1]); cu.append(Color(u.position.x, u.position.y, u.size.x, u.size.y))
		mf[k] = _mm(fn, li, Vector3((k.x + .5) * 240, 0, (k.y + .5) * 240), 0, 0, false, true, [], cu)
	for k in mk: mk[k].set_meta("gr", "baum_nah")
	for k in mf: mf[k].set_meta("gr", "baum_fern")
	_fernb = mf.values(); _fern_weit(false)
	for b: Array in baeume:
		for q: Array in [[mk[b[1]], b[2]], [mf[b[3]], b[4]]]: var t: Transform3D = b[5] if q[0] == mk[b[1]] else fe[b[3]][b[4]][0]; t.origin -= (q[0] as Node3D).position; fest.st[b[0]].obj.append([(q[0] as MultiMeshInstance3D).multimesh, q[1], t])
	Natur.mat(true, .4, .92, .3).set_shader_parameter("von", [34.0, 52.0, 78.0][G.qual])
func _mm(m: Mesh, li: Array, mitte: Vector3, von: float, bis: float, schatten: bool, farbe := false, lichtw: Array = [], bild: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = farbe; mm.use_custom_data = bild.size() > 0; mm.mesh = m; mm.instance_count = li.size(); mitte.y = (li[0] as Transform3D).origin.y
	for i in li.size():
		var t: Transform3D = li[i]; t.origin -= mitte; mm.set_instance_transform(i, t); if bild.size(): mm.set_instance_custom_data(i, bild[i])
		if farbe: var l: float = lichtw[i] if lichtw.size() else .86 + .28 * fposmod(t.origin.x * 1.7 + t.origin.z * 2.3, 1.0); mm.set_instance_color(i, Color(l, l * (1.0 if lichtw.size() else .97), l * (1.0 if lichtw.size() else .9)))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = mitte; n.visibility_range_begin = von; n.visibility_range_end = bis; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schatten else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
static func mm_knoten(m: Mesh, li: Array, bild: Array = []) -> MultiMeshInstance3D: # freies Bündel gleicher Netze, Lage bezogen auf den Elternknoten
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = bild.size() > 0; mm.mesh = m; mm.instance_count = li.size()
	for i in li.size(): var t: Transform3D = li[i]; mm.set_instance_transform(i, t); var l := .86 + .28 * fposmod(t.origin.x * 1.7 + t.origin.z * 2.3, 1.0); mm.set_instance_color(i, Color(l, l * .97, l * .9)); if bild.size(): mm.set_instance_custom_data(i, bild[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; return n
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
	if Modelle.fremd(n): return Modelle.netz(n)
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
	var fest_ := {concrete_road_barrier_02 = 1, wooden_military_crate = 1, wooden_crate_02 = 1, barrel_03 = 1, Barrel_01 = 1, covered_car = 1, utility_box_01 = 1, namaqualand_boulder_05 = 1, palette = 1, dead_tree_trunk = 1}
	for n: String in _rq:
		var m := requisit(n); var bb := m.get_aabb(); var gross := bb.size.length() > 1.4
		for k: Vector2i in _rq[n]:
			var li: Array = _rq[n][k]; var tr := []; var l := []
			for e: Array in li: tr.append(e[0]); l.append(clampf(e[1], .12, 1.0))
			var mn := _mm(m, tr, Vector3((k.x + .5) * 48, 0, (k.y + .5) * 48), 0, ([70.0, 110.0, 160.0] if gross else [38.0, 55.0, 80.0])[G.qual], gross, true, l)
			mn.set_meta("gr", "requisiten")
			for i in li.size():
				var t: Transform3D = li[i][0]; var stk: String = li[i][2]; var gk := t.basis.get_scale().x
				if stk == "":
					stk = "O%s_%d_%d_%d" % [n, k.x, k.y, i]; var s: BoxShape3D = null; var stoff := "metall" if n in ["barrel_03", "Barrel_01", "covered_car", "barrel_stove", "utility_box_01", "metal_jerrycan_green", "old_bed_frame", "Shelf_01"] else ("ziegel" if n in ["concrete_road_barrier_02", "namaqualand_boulder_05", "cement_bag"] else "holz"); var hp: float = {covered_car = 400.0, concrete_road_barrier_02 = 300.0, namaqualand_boulder_05 = 220.0 * gk, dead_tree_trunk = 150.0}.get(n, 90.0)
					if fest_.has(n): s = BoxShape3D.new(); s.size = bb.size * gk * .94
					var ob := fest.objekt(stk, t.origin, stoff, hp, s, Transform3D(t.basis.orthonormalized(), t * bb.get_center())); ob.gr = bb.size * gk; ob.stark = n == "namaqualand_boulder_05" and gk > 3.2
				t.origin -= mn.position; fest.st[stk].obj.append([mn.multimesh, i, t])
# --- Gras folgt der Kamera in Kacheln
const GK := 16.0
var _gmat: ShaderMaterial
func _kraut_vorbereiten() -> void: _gras_n = [Natur.grasnetz()]; _gmat = (_gras_n[0] as ArrayMesh).surface_get_material(0)
func _gdichte(k: Vector2i, c: Vector2i) -> float: var r := maxi(absi(k.x - c.x), absi(k.y - c.y)); return [1.0, 1.0, .62, .42, .30, .24, .2][mini(r, 6)] # weiter weg genügen weniger Büschel
var _job := {} # Kachel, die gerade über mehrere Bilder entsteht
func gras_weite() -> int: return maxi(1, [2, 3, 3 if G.mobil else 4][G.qual] - (G.sparen + 1) / 2)
var _fernb: Array = []; var _oben := false
func _fern_weit(oben: bool) -> void: # am Boden enden die Fernbäume hinter Dunst und Hügeln, aus der Luft sieht man alle
	_oben = oben; for n: MultiMeshInstance3D in _fernb: n.visibility_range_end = 0.0 if oben else [420.0, 500.0, 900.0][G.qual]
func gras_um(p: Vector3, alles := false) -> void:
	var hoch_ := p.y - hoch(p.x, p.z); if (hoch_ > 28.0) != _oben and absf(hoch_ - 28.0) > 4.0: _fern_weit(hoch_ > 28.0)
	if _gras_n.is_empty(): return
	if alles: # nur für Aufnahmen
		while _job.size(): _gras_weiter(100000)
	elif _job.size(): _gras_weiter(600); return
	var R := gras_weite(); var c := Vector2i(floori(p.x / GK), floori(p.z / GK))
	if c != _gmitte or R != _gr:
		_gmitte = c; _gr = R; _gfertig = false; _gmat.set_shader_parameter("weit", GK * R + 4.0)
		for k: Vector2i in _gras: for n: MultiMeshInstance3D in _gras[k]: n.multimesh.visible_instance_count = int(n.multimesh.instance_count * _gdichte(k, c))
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
	var x0 := k.x * GK; var z0 := k.y * GK; _gras[k] = []; if maxi(absi(int(x0)), absi(int(z0))) >= int(RAND) + 50 and Vector2(x0 + GK * .5, z0 + GK * .5 - Auftakt.ORT.z).length() > Auftakt.R + 6: return
	var r := RandomNumberGenerator.new(); r.seed = k.x * 7349 + k.y * 9151 + 5; var mh: Array = []
	for h: Haus in haeuser: if h.ort.x < x0 + GK + 6 and h.ort.x + h.nx * G.T > x0 - 6 and h.ort.z < z0 + GK + 6 and h.ort.z + h.nz * G.T > z0 - 6: mh.append(h)
	_job = {k = k, r = r, li = [], fa = [], cu = [], mh = mh, q = 0, n = [380, 820, 2000][G.qual], x0 = x0, z0 = z0}
func _gras_weiter(us: int) -> void: # so lange rechnen, wie das Zeitbudget reicht
	var bis := Time.get_ticks_usec() + us; var r: RandomNumberGenerator = _job.r; var x0: float = _job.x0; var z0: float = _job.z0
	while _job.q < _job.n:
		if Time.get_ticks_usec() > bis: return
		_job.q += 1; var x := x0 + r.randf() * GK; var z := z0 + r.randf() * GK; var c := karte.get_pixel(clampi(int(x + HK), 0, HK * 2 - 1), clampi(int(z + HK), 0, HK * 2 - 1)) if z < 1100 else Insel.maske(x, z); var u := r.randf(); var v := r.randf(); var fl := nk.get_noise_2d(x * 9, z * 9); var g := r.randf_range(.72, 1.15) * (1.0 + fl * .4); var drin := false
		for h: Haus in _job.mh:
			if x > h.ort.x - 1.25 and x < h.ort.x + h.nx * G.T + 1.25 and z > h.ort.z - 1.25 and z < h.ort.z + h.nz * G.T + 1.25: drin = true; break
			for q: Array in h.tueren: # Plattenweg vor der Tür frei halten
				var tv: Vector3 = q[0] - q[1]; var td := tv.normalized(); var dx := Vector3(x, 0, z) - (q[0] as Vector3); var la := dx.dot(td); if la > -1.0 and la < 4.0 and absf(dx.x * td.z - dx.z * td.x) < 1.2: drin = true
		if z < 1100 and im_feld(x, z): # Saat in Reihen
			var fr := Gebiete.feld(x, z); if fr in ["", "brach"]: continue
			x = snappedf(x, .5 if fr == "weizen" else .85) + r.randf_range(-.06, .06); var gf: float = {weizen = 1.75, mais = 3.3, sonne = 2.9}[fr] * r.randf_range(.86, 1.1); _job.li.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(gf * (.62 if fr != "weizen" else .85), gf, gf * (.62 if fr != "weizen" else .85))), Vector3(x, hoch(x, z), z))); _job.fa.append((Color(1.5, 1.22, .80) if fr == "weizen" else (Color(.72, .98, .55) if fr == "mais" else Color(1.25, 1.12, .52))) * (.85 + .3 * v)); _job.cu.append(Color(1, 1, 0, 0) if fr == "weizen" else Color(r.randi() % 2, r.randi() % 2, 0, 0)); continue
		if drin or c.r > .36 or hoch(x, z) < -.45 or ist_kahl(x, z, .08): continue
		if c.g > .62: # Trampelpfad: nur einzelne, niedrige Halme
			if u > .12: continue
			g *= .55
		elif c.g > .25:
			g *= .78
			if u > .60: continue
		elif fl < -.28 and u > .6: continue
		var w := .5 + .5 * nk.get_noise_2d(x * 3.1 + 70, z * 3.1); if G.qual == 2 and c.g < .2: g *= 1.0 + .55 * smoothstep(.45, .8, .5 + .5 * nk.get_noise_2d(x * 5.3 + 210, z * 5.3)) # hohe Wiesenstücke
		var ton := Color(.82, .92, .80).lerp(Color(.92, .88, .70), clampf(w * 1.3 - .25, 0, 1)) * (.86 + .24 * v)
		_job.li.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(g * 1.05, g * r.randf_range(.62, .95), g * 1.05)), Vector3(x, hoch(x, z), z))); _job.fa.append(ton); _job.cu.append(Color(r.randi() % 2, r.randi() % 2, 0, 0))
	if (_job.li as Array).size():
		var li: Array = _job.li; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = _gras_n[0]; mm.instance_count = li.size(); var mi := Vector3(x0 + GK * .5, (li[0] as Transform3D).origin.y, z0 + GK * .5)
		for i in li.size(): var t: Transform3D = li[i]; t.origin -= mi; mm.set_instance_transform(i, t); mm.set_instance_color(i, _job.fa[i]); mm.set_instance_custom_data(i, _job.cu[i])
		mm.visible_instance_count = int(li.size() * _gdichte(_job.k, _gmitte)); var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = mi; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.set_meta("gr", "gras"); add_child(n); _gras[_job.k].append(n)
	_job = {}
