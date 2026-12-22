class_name Tanz
# Tänze als Bewegungsabläufe: Hüfte, Oberkörper, Kopf sowie Zielpunkte für Hände und Füße. Die Gelenke folgen über IK, Standfüße bleiben am Boden.
# Felder: h Hüftversatz, hr Hüftdrehung (Gier, Nick, Roll in Grad), b Brust, k Kopf, l/r Hände, lf/rf Füße (x, Hebung, z), ly/ry Fußdrehung, w Körperlage (Transform)
const D := { # Kennung: [Name, Schläge pro Minute, Schläge je Durchlauf, Takt der Musik]
	t00 = ["Winken", 100, 4, 0], t01 = ["Straßenbounce", 96, 8, 1], t02 = ["Mondgang", 108, 8, 2], t03 = ["Blechmann", 110, 16, 3], t04 = ["Pendel", 126, 4, 4], t05 = ["Salsa", 96, 8, 5], t06 = ["Shuffle", 128, 4, 4], t07 = ["Twist", 150, 4, 6], t08 = ["Kopfnuss", 140, 4, 7], t09 = ["Discofieber", 118, 8, 2], t10 = ["Toprock", 108, 8, 1],
	t11 = ["Rückwärtssalto", 60, 3, 1], t12 = ["Liegestütze", 80, 2, 3], t13 = ["Kasatschok", 132, 4, 6], t14 = ["Armwelle", 90, 8, 3], t15 = ["Hampelmann", 126, 2, 4], t16 = ["Kniehebel", 120, 4, 1], t17 = ["Ententanz", 124, 8, 6], t18 = ["Pirouette", 72, 4, 5], t19 = ["Luftgitarre", 136, 8, 7], t20 = ["Krönung", 84, 8, 5]}
static func s(x: float) -> float: return sin(x * TAU)
static func weich(x: float) -> float: x = clampf(x, 0, 1); return x * x * (3 - 2 * x)
static func zack(x: float, n := .25) -> float: return weich(fposmod(x, 1.0) / n) + floorf(x) # Schritt je Schlag, danach halten
static func hoch(x: float) -> float: return maxf(0.0, sin(clampf(x, 0, 1) * PI))
static func V(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func ab(b: float, a: Array) -> Vector3: # weiche Bahn durch Stützpunkte, einer je Schlag, geschlossen
	var n := a.size(); var i := int(floorf(b)); var f := b - i; var p: Vector3 = a[posmod(i - 1, n)]; var q: Vector3 = a[posmod(i, n)]; var r: Vector3 = a[posmod(i + 1, n)]; var t: Vector3 = a[posmod(i + 2, n)]; return q.cubic_interpolate(r, p, t, f)
static func schritt(b: float, a: Array, h := .10) -> Vector3: # Fuß steht je Schlag auf einem Punkt (x, z) und hebt nur beim Wechsel ab
	var n := a.size(); var i := int(floorf(b)); var f := b - i; var q: Vector2 = a[posmod(i, n)]; var r: Vector2 = a[posmod(i + 1, n)]; var g := weich((f - .35) / .6); var p := q.lerp(r, g); return Vector3(p.x, sin(g * PI) * h * minf(1.0, q.distance_to(r) * 6), p.y)
static func pose(n: String, t: float) -> Dictionary:
	var d: Array = D.get(n, D.t00); var b := fposmod(t * d[1] / 60.0, d[2]); var p := {h = Vector3.ZERO, hr = Vector3.ZERO, b = Vector3.ZERO, k = Vector3.ZERO, l = V(-.29, 1.03, .02), r = V(.29, 1.03, .02), lf = V(-.13, 0, .03), rf = V(.13, 0, .03), ly = 14.0, ry = -14.0, lp = V(-.8, -.4, .5), rp = V(.8, -.4, .5), w = Transform3D.IDENTITY}
	var f := fposmod(b, 1.0); var f2 := fposmod(b * .5, 1.0); var auf := absf(sin(b * PI)) # auf: 0 auf dem Schlag, 1 dazwischen
	match n:
		"t00":
			p.h = V(.03, -.01, 0); p.b = V(0, 0, 4); p.k = V(-6, 0, 6 * s(b * .5)); p.r = V(.42 + .13 * s(b), 1.80 - .02 * absf(s(b)), -.14); p.rp = V(1, -.5, .2); p.hr = V(0, 0, 2 * s(b * .5)); p.l = V(-.30, 1.03, .04)
		"t01": # Seitschritt: Gewicht rechts, Tipp links, Gewicht links, Tipp rechts, Arme schwingen mit
			var x := .13 * -cos(b * PI * .5); p.h = V(x, -.075 + .05 * auf, 0); p.hr = V(-x * 90, 4, x * 40); p.b = V(x * 160, 6 - 6 * auf, -x * 50); p.k = V(-x * 60, 8 - 14 * auf, 0)
			p.lf = schritt(b + .5, [Vector2(-.30, .02), Vector2(-.02, -.06), Vector2(-.30, .02), Vector2(-.30, .02)]); p.rf = schritt(b + .5, [Vector2(.30, .02), Vector2(.30, .02), Vector2(.30, .02), Vector2(.02, -.06)]); var a := s(b * .25 + .25); p.l = V(-.33 + .10 * a, 1.20 + .10 * auf, -.26 - .14 * a); p.r = V(.33 + .10 * a, 1.20 + .10 * auf, -.26 + .14 * a)
		"t02": # Mondgang: ein Fuß gleitet flach zurück, der andere steht auf der Spitze
			var u := fposmod(b * .5, 1.0); var v := fposmod(u + .5, 1.0); var gl := func(q: float) -> Vector3: return V(0, 0, lerpf(-.24, .26, weich(q * 2))) if q < .5 else V(0, .055 * hoch((q - .5) * 2), lerpf(.26, -.24, weich((q - .5) * 2)))
			p.lf = V(-.10, 0, 0) + (gl.call(u) as Vector3); p.rf = V(.10, 0, 0) + (gl.call(v) as Vector3); p.lt = 34.0 * hoch((u - .5) * 2) if u > .5 else 0.0; p.rt = 34.0 * hoch((v - .5) * 2) if v > .5 else 0.0; p.h = V(0, -.055 + .012 * s(b), .02); p.b = V(7 * s(b * .5), 9, 0); p.k = V(0, 6 + 6 * s(b), 0); p.l = V(-.30, 1.10, -.10 - .15 * s(b * .5)); p.r = V(.30, 1.10, -.10 + .15 * s(b * .5)); p.ly = 4.0; p.ry = -4.0
		"t03": # Roboter: ruckartige Haltungen, dazwischen Stillstand
			var L := [V(-.42, 1.22, -.22), V(-.42, 1.62, -.22), V(-.42, 1.62, -.22), V(-.42, .98, -.10), V(-.20, 1.30, -.38), V(-.45, 1.30, -.30), V(-.45, 1.30, -.30), V(-.32, 1.05, .0)]; var R := [V(.42, 1.62, -.22), V(.42, 1.22, -.22), V(.42, .98, -.10), V(.42, 1.62, -.22), V(.45, 1.30, -.30), V(.20, 1.30, -.38), V(.45, 1.62, -.10), V(.32, 1.05, .0)]
			var q := zack(b * .5, .16); var i := int(q); var g := q - i; p.l = (L[i % 8] as Vector3).lerp(L[(i + 1) % 8], g); p.r = (R[i % 8] as Vector3).lerp(R[(i + 1) % 8], g); var B := [0.0, 22.0, 0.0, -22.0, 0.0, 30.0, -30.0, 0.0]; var y := lerpf(B[i % 8], B[(i + 1) % 8], g); p.b = V(y, 4 if i % 2 else 0, 0); p.k = V(-y * 1.3, 0, 10.0 if i % 4 == 1 else 0.0); p.h = V(0, -.02 - .015 * hoch(g), 0); p.lp = V(-1, -.1, .2); p.rp = V(1, -.1, .2)
		"t04": # Pendel: Arme gestreckt um die Hüfte, Hüfte dagegen
			var a := s(b * .5); var c := s(b * .5 + .06); p.h = V(-.075 * a, -.035 - .02 * absf(a), 0); p.hr = V(0, 0, 7 * a); p.b = V(0, 3, -6 * a); p.k = V(0, 0, 4 * a); var vorn := 1.0 if fposmod(b * .5, 2.0) < 1.0 else -1.0; vorn = lerpf(-vorn, vorn, weich(fposmod(b * .5, 1.0) * 6)); p.l = V(-.20 + .34 * c, 1.02 + .05 * absf(a), -.20 * vorn - .04); p.r = V(.20 + .34 * c, 1.02 + .05 * absf(a), .20 * vorn - .04); p.lf = V(-.17, 0, .02); p.rf = V(.17, 0, .02)
		"t05": # Salsa: vor, Mitte, Pause, zurück, Mitte, Pause
			p.lf = schritt(b + .4, [Vector2(-.10, .0), Vector2(-.10, -.26), Vector2(-.10, .0), Vector2(-.10, .0), Vector2(-.10, .0), Vector2(-.10, .0), Vector2(-.10, .0), Vector2(-.10, .0)], .06); p.rf = schritt(b + .4, [Vector2(.10, .0), Vector2(.10, .0), Vector2(.10, .0), Vector2(.10, .0), Vector2(.10, .0), Vector2(.10, .28), Vector2(.10, .0), Vector2(.10, .0)], .06)
			var x := .055 * s(b * .5); p.h = V(x, -.05 + .015 * auf, -.05 * s(b / 8.0)); p.hr = V(12 * s(b * .5), 0, 9 * s(b * .5)); p.b = V(-14 * s(b * .5), 3, -7 * s(b * .5)); p.k = V(6 * s(b * .5), 0, 0); p.l = V(-.33, 1.24 + .04 * s(b), -.22 - .13 * s(b * .5)); p.r = V(.33, 1.24 - .04 * s(b), -.22 + .13 * s(b * .5)); if b > 6: var q := weich((b - 6) * 1.0) - weich((b - 7)); p.r = p.r.lerp(V(.22, 1.92, -.05), q); p.k.y = -8 * q
		"t06": # Laufender Mann: Knie hoch, Standbein rutscht zurück
			var u := fposmod(b * .5, 1.0); var v := fposmod(u + .5, 1.0); var fu := func(q: float, x: float) -> Vector3: return V(x, .26 * sin(q * 2 * PI), lerpf(.24, -.18, weich(q * 2))) if q < .5 else V(x, 0, lerpf(-.18, .24, (q - .5) * 2))
			p.lf = fu.call(u, -.10); p.rf = fu.call(v, .10); p.h = V(0, -.06 + .05 * absf(s(b * .5)), -.01); p.b = V(12 * s(b * .5), 9, 0); p.k = V(0, 3 * s(b), 0); p.l = V(-.27, 1.20 - .05 * s(b * .5), -.18 + .22 * s(b * .5)); p.r = V(.27, 1.20 + .05 * s(b * .5), -.18 - .22 * s(b * .5)); p.ly = 3.0; p.ry = -3.0
		"t07": # Twist: Fußballen drehen am Ort, Oberkörper gegenläufig, langsam tiefer und wieder hoch
			var a := s(b * .5); var tief := .10 + .09 * (1 - cos(b * PI * .5)) * .5; p.h = V(.03 * a, -tief, .03); p.hr = V(34 * a, 0, 0); p.b = V(-56 * a, 10, 3 * a); p.k = V(20 * a, -6, 0); p.lf = V(-.15, 0, .0); p.rf = V(.15, 0, .0); p.ly = 34 * a + 6; p.ry = 34 * a - 6; p.lt = 12.0; p.rt = 12.0; p.l = V(-.30 + .10 * a, 1.16, -.26 + .13 * a); p.r = V(.30 + .10 * a, 1.16, -.26 - .13 * a)
		"t08": # Kopfnicken mit gespreizten Beinen
			var g := pow(auf, .7); p.lf = V(-.30, 0, .06); p.rf = V(.30, 0, -.06); p.h = V(0, -.14 + .03 * g, .05); p.b = V(0, 34 - 26 * g, 0); p.k = V(5 * s(b * .5), 42 - 58 * g, 0); p.l = V(-.36, .92 + .06 * g, -.20); p.r = V(.36, .92 + .06 * g, -.20); p.lp = V(-1, .2, .3); p.rp = V(1, .2, .3); p.ly = 26.0; p.ry = -26.0
			if fposmod(b, 4.0) > 2: p.r = V(.34, 1.86 - .08 * (1 - g), -.10)
		"t09": # Disco: Zeigefinger hoch und quer runter, Seitenwechsel nach vier Schlägen
			var sei := 1.0 if b < 4 else -1.0; var g := weich(fposmod(b, 2.0) * 1.6) - weich((fposmod(b, 2.0) - 1.0) * 1.6); var o := V(.46 * sei, 1.92, -.10).lerp(V(-.16 * sei, 1.00, -.28), g); var u := V(-.30 * sei, 1.08, -.05); p.h = V(.05 * sei * (1 - 2 * g), -.05 - .03 * g, 0); p.hr = V(0, 0, -5 * sei * (1 - 2 * g)); p.b = V(-20 * sei * g + 8 * sei, 4 + 6 * g, -6 * sei * (1 - 2 * g)); p.k = V(-18 * sei * (1 - g), -14 * (1 - g) + 6 * g, 0); p.lf = V(-.20, 0, .02); p.rf = V(.20, 0, .02)
			if sei > 0: p.r = o; p.l = u; p.rp = V(1, -.6, .1); p.lt = 22.0 * (1 - g)
			else: p.l = o; p.r = u; p.lp = V(-1, -.6, .1); p.rt = 22.0 * (1 - g)
		"t10": # Toprock: Kreuzschritt nach vorn, zurück, andere Seite, Arme öffnen und kreuzen
			p.lf = schritt(b + .45, [Vector2(-.18, .05), Vector2(-.18, .05), Vector2(-.18, .05), Vector2(-.18, .05), Vector2(-.18, .05), Vector2(.12, -.28), Vector2(-.18, .05), Vector2(-.18, .05)], .12); p.rf = schritt(b + .45, [Vector2(.18, .05), Vector2(-.12, -.28), Vector2(.18, .05), Vector2(.18, .05), Vector2(.18, .05), Vector2(.18, .05), Vector2(.18, .05), Vector2(.18, .05)], .12)
			var c := absf(s(b * .25)); var se := s(b / 8.0); p.h = V(-.07 * se, -.10 + .05 * auf, -.05 * c); p.hr = V(-22 * s(b * .25) * signf(se), 6, 0); p.b = V(16 * s(b * .25) * signf(se), 8, 0); p.k = V(0, 2, 0); p.l = V(-.52 + .42 * c, 1.32, -.16 - .16 * c); p.r = V(.52 - .42 * c, 1.36, -.16 - .20 * c)
		"t11": # Salto rückwärts: Ausholen, Absprung, Hocke, Landung
			var u := b / 3.0; var zeit := (u - .27) / .36; if u < .27: var g := weich(u / .20) - weich((u - .20) / .07); p.h = V(0, -.34 * g, .05 * g); p.b = V(0, 34 * g, 0); p.k = V(0, -14 * g, 0); p.l = V(-.30, 1.03 - .05 * g, .02 + .36 * g); p.r = V(.30, 1.03 - .05 * g, .02 + .36 * g); if u > .20: var q := weich((u - .20) / .07); p.l = p.l.lerp(V(-.22, 1.95, -.10), q); p.r = p.r.lerp(V(.22, 1.95, -.10), q); p.lt = 30.0 * q; p.rt = 30.0 * q
			if zeit >= 0 and zeit <= 1:
				var ho := 4.0 * zeit * (1 - zeit) * 1.02; var win := -TAU * lerpf(zeit, weich(zeit), .55); var ein := sin(PI * clampf(zeit * 1.15 - .05, 0, 1)); p.w = Transform3D(Basis(Vector3.LEFT, win), Vector3(0, ho, 0)); p.b = V(0, 38 * ein, 0); p.k = V(0, 24 * ein, 0); p.lf = V(-.12, .52 * ein, .03 - .26 * ein); p.rf = V(.12, .52 * ein, .03 - .26 * ein); p.lt = 30.0; p.rt = 30.0; p.l = V(-.22, 1.95, -.10).lerp(V(-.24, 1.02, -.36), ein) if zeit < .5 else V(-.42, 1.35, -.18).lerp(V(-.24, 1.02, -.36), ein); p.r = p.l * V(-1, 1, 1)
			if u > .63: var g := (1 - weich((u - .63) / .24)); g *= weich((u - .60) / .06); p.h = V(0, -.30 * g, .03 * g); p.b = V(0, 26 * g, 0); p.l = V(-.42, 1.35, -.18).lerp(V(-.29, 1.03, .02), weich((u - .66) / .2)); p.r = p.l * V(-1, 1, 1)
		"t12": # Liegestütze: gestreckter Körper, Hände und Fußspitzen fest
			var g := .5 - .5 * cos(b * PI); var win := deg_to_rad(76.0 + 6.0 * g); var hue := V(0, .50 - .20 * g, .10); p.h = hue - V(0, 1.076, 0); p.hr = V(0, rad_to_deg(win), 0); p.b = V(0, -4, 0); p.k = V(0, -30, 0); p.l = V(-.30, .06, -.36); p.r = V(.30, .06, -.36); p.lf = V(-.10, .06, .98); p.rf = V(.10, .06, .98); p.lt = 76.0; p.rt = 76.0; p.ly = 0.0; p.ry = 0.0; p.lp = V(-1, .3, .8); p.rp = V(1, .3, .8); p.flach = 1.0
		"t13": # Kasatschok: tiefe Hocke, Beine abwechselnd nach vorn, Arme verschränkt
			var u := fposmod(b, 2.0); var li := u < 1; var g := sin(clampf(f * 1.1, 0, 1) * PI); p.h = V(0, -.50 + .07 * g, .12); p.b = V(0, 16 - 6 * g, 0); p.k = V(0, -10, 0); p.lf = V(-.13, .02, -.02); p.rf = V(.13, .02, -.02); p.lt = 26.0; p.rt = 26.0
			if li: p.lf = V(-.13, .02 + .22 * g, -.02 - .60 * g); p.lt = 26.0 - 50.0 * g; p.h.x = .06
			else: p.rf = V(.13, .02 + .22 * g, -.02 - .60 * g); p.rt = 26.0 - 50.0 * g; p.h.x = -.06
			p.l = V(.13, .90 + .07 * g, -.32); p.r = V(-.13, .95 + .07 * g, -.30); p.lp = V(-1, .1, -.2); p.rp = V(1, .1, -.2)
		"t14": # Armwelle: läuft von der linken Hand über die Brust zur rechten
			var q := b / 8.0 * 1.6 - .3; var g := func(o: float) -> float: return exp(-pow((q - o) * 6.0, 2))
			p.l = V(-.64, 1.49 + .22 * g.call(.0) - .10 * g.call(.14), .02); p.r = V(.64, 1.49 + .22 * g.call(1.0) - .10 * g.call(.86), .02); p.lp = V(-.2, 1.0 if g.call(.22) > .3 else -1.0, .2); p.lp = V(-.2, -1 + 2 * g.call(.24), .15); p.rp = V(.2, -1 + 2 * g.call(.76), .15); p.b = V(0, -8 * g.call(.5), 12 * (g.call(.35) - g.call(.65))); p.k = V(34 * (.5 - clampf(q, 0, 1)), 0, 0); p.h = V(.04 * (g.call(.65) - g.call(.35)), -.03 - .04 * g.call(.5), 0)
		"t15": # Hampelmann
			var g := .5 - .5 * cos(b * PI); var sp := hoch(fposmod(b, 1.0)); p.h = V(0, -.05 + .13 * sp, 0); p.lf = V(-.11 - .22 * g, .09 * sp, .02); p.rf = V(.11 + .22 * g, .09 * sp, .02); p.lt = 24.0 * sp; p.rt = 24.0 * sp; var w := lerpf(-1.25, 1.25, g); p.l = V(-.21 - .47 * cos(w), 1.49 + .47 * sin(w), -.03); p.r = V(.21 + .47 * cos(w), 1.49 + .47 * sin(w), -.03); p.lp = V(-.3, 0, 1); p.rp = V(.3, 0, 1)
		"t16": # Kniehebel mit Armzug
			var li := fposmod(b, 2.0) < 1; var g := sin(f * PI); var a := 1.0 if li else -1.0; p.h = V(.07 * a * minf(1, g * 1.6), -.04 + .05 * g, 0); p.hr = V(0, -4 * g, 5 * a * g); p.b = V(-12 * a * g, 10 * g, 0); p.k = V(0, 4 * g, 0)
			if li: p.lf = V(-.11, .46 * g, .03 - .26 * g); p.lt = 18.0 * g
			else: p.rf = V(.11, .46 * g, .03 - .26 * g); p.rt = 18.0 * g
			p.l = V(-.27, 1.78 - .52 * g, -.20 - .06 * g); p.r = V(.27, 1.78 - .52 * g, -.20 - .06 * g)
		"t17": # Ententanz: Schnabel, Flügel, Schwanz, Klatschen
			var q := int(b) / 2; var a := absf(sin(b * TAU)); p.h = V(0, -.06, 0); p.lf = V(-.14, 0, 0); p.rf = V(.14, 0, 0)
			if q == 0: p.l = V(-.24, 1.50, -.36 + .03 * a); p.r = V(.24, 1.50, -.36 + .03 * a); p.lp = V(-1, .2, .2); p.rp = V(1, .2, .2); p.k = V(0, 8 * a, 0)
			elif q == 1: p.l = V(-.28, 1.42, -.02); p.r = V(.28, 1.42, -.02); p.lp = V(-1, .9 * a - .2, .2); p.rp = V(1, .9 * a - .2, .2); p.b = V(0, 6, 0)
			elif q == 2: var w := s(b * 2); p.h = V(.06 * w, -.16 - .07 * (b - 4) * .5, .05); p.hr = V(0, 0, 12 * w); p.b = V(0, 12, -9 * w); p.l = V(-.28, 1.18, -.16); p.r = V(.28, 1.18, -.16)
			else: p.l = V(-.05 - .20 * a, 1.34, -.36); p.r = V(.05 + .20 * a, 1.34, -.36); p.h.y = -.05 + .03 * a; p.k = V(0, -4, 0)
		"t18": # Pirouette: Ausholen, zwei Drehungen auf dem Standbein, Ausfallschritt
			var u := b / 4.0; var ein := weich((u - .12) / .12) * (1 - weich((u - .74) / .14)); var dr := weich((u - .14) / .66) * 720.0; p.w = Transform3D(Basis(Vector3.UP, deg_to_rad(dr)), Vector3.ZERO); p.h = V(-.10 * ein, .045 * ein - .09 * (1 - ein) * hoch(u * 6 if u < .16 else (u - .8) * 5), 0); p.lf = V(-.10, .0, .03).lerp(V(0, .0, .02), ein); p.lt = 42.0 * ein; p.rf = V(.16, 0, .05).lerp(V(.12, .44, -.02), ein); p.rt = 40.0 * ein; p.ry = -14.0 - 50.0 * ein; p.h.x = -.02 * ein; p.l = V(-.46, 1.28, -.22).lerp(V(-.10, 1.94, -.10), ein); p.r = V(.50, 1.34, -.16).lerp(V(.10, 1.94, -.10), ein); p.b = V(0, -4 * ein, 0); p.k = V(0, -8 * ein, 0); p.lp = V(-1, -.1, .1); p.rp = V(1, -.1, .1)
		"t19": # Luftgitarre
			var g := pow(auf, .8); p.lf = V(-.26, 0, -.08); p.rf = V(.26, 0, .12); p.ly = 30.0; p.ry = -24.0; p.h = V(.03 * s(b * .25), -.13 + .03 * g, .04); p.hr = V(-14, -6, 0); p.b = V(-6, -4 + 16 * (1 - g), 4 * s(b * .25)); p.k = V(0, 26 - 36 * g, 6 * s(b * .5)); p.l = V(-.50 + .06 * s(b * .25), 1.34 + .05 * s(b * .5), -.22); p.r = V(.12, 1.06 + .11 * s(b), -.25); p.lp = V(-.5, -1, .1); p.rp = V(1, -.1, .4)
			if b > 6: var q := weich((b - 6) * 2) - weich((b - 7.5) * 2); p.r = p.r.lerp(V(.30, 1.94, -.05), q); p.h.y -= .05 * q; p.k.y -= 14 * q
		_: # Krönung: Krone aufsetzen, Arme ausbreiten, Verbeugung
			var q := func(a: float, e: float) -> float: return weich((b - a) / .7) - weich((b - e) / .7)
			var kr: float = q.call(.3, 2.6); var br: float = q.call(2.8, 5.0); var ve: float = q.call(5.2, 7.2); p.l = p.l.lerp(V(-.13, 1.87 - .04 * hoch((b - 1.6) / .6), -.04), kr).lerp(V(-.58, 1.62, -.10), br).lerp(V(-.36, 1.10, .20), ve); p.r = p.r.lerp(V(.13, 1.87 - .04 * hoch((b - 1.6) / .6), -.04), kr).lerp(V(.58, 1.62, -.10), br).lerp(V(.02, 1.02, -.28), ve); p.lp = V(-1, -.2, .1); p.rp = V(1, -.2, .1); p.k = V(0, -10 * kr - 14 * br + 22 * ve, 0); p.b = V(0, -5 * br + 38 * ve, 0); p.h = V(0, -.02 - .04 * ve, .07 * ve); p.lf = V(-.13, 0, .03); p.rf = schritt(clampf(b - 5.0, 0, 3), [Vector2(.13, .03), Vector2(.10, .20), Vector2(.10, .20), Vector2(.13, .03)], .05)
	return p
# Feste Haltungen
static func fallen(t: float, sturz: float, kurve := 0.0, seit := 0.0) -> Dictionary: # Freier Fall in Bauchlage; Sturzflug Kopf voran, Arme angelegt
	var p := pose("t00", 0); var z1 := sin(t * 11.0) * .5 + sin(t * 17.3 + 1.0) * .5; var z2 := sin(t * 12.7 + 2.0) * .5 + sin(t * 19.1) * .5; var lang := sin(t * 1.7); var f := weich(sturz); var ruhig := 1.0 - f * .6
	var auf := exp(-seit * 3.2); var a := lerpf(80.0 + 5.0 * lang, 128.0, f) - 42.0 * auf # direkt nach dem Absprung noch aufrecht, kippt dann nach vorn
	p.w = Transform3D(Basis(Vector3.UP, kurve * .25) * Basis(Vector3.BACK, kurve * lerpf(.75, .5, f)) * Basis(Vector3.RIGHT, -deg_to_rad(a)), Vector3.ZERO); p.hr = Vector3.ZERO; p.h = Vector3.ZERO; p.b = V(0, lerpf(-26.0, -4.0, f), 10.0 * kurve); p.k = V(8.0 * kurve, lerpf(-44.0, -26.0, f), 0)
	# Arme: im Ellbogen gebeugt neben dem Kopf, der Fahrtwind drückt sie nach oben; in der Kurve geht eine Hand tiefer
	p.l = V(-.66, 1.60 + .06 * kurve, .16 - .16 * kurve + .022 * z1 * ruhig).lerp(V(-.30, .92, .22 + .01 * z1), f); p.r = V(.66, 1.60 - .06 * kurve, .16 + .16 * kurve + .022 * z2 * ruhig).lerp(V(.30, .92, .22 + .01 * z2), f); p.lp = V(-.5, -1.0, .25).lerp(V(-.7, .1, .7), f); p.rp = V(.5, -1.0, .25).lerp(V(.7, .1, .7), f)
	# Beine: Knie gebeugt, Unterschenkel stehen im Wind
	p.lf = V(-.30, .34 + .03 * kurve, .46 + .02 * z2 * ruhig).lerp(V(-.10, .02, .10 + .012 * z2), f); p.rf = V(.30, .30 - .03 * kurve, .50 + .02 * z1 * ruhig).lerp(V(.09, .05, .13 + .012 * z1), f); p.lt = lerpf(62.0, 58.0, f); p.rt = lerpf(66.0, 58.0, f); p.ly = 16.0; p.ry = -16.0; return p
static func haengen(t: float, lag: float, lagv: float, vor: float, seit := 9.0) -> Dictionary: # am Gleiter: Hände bleiben an der Stange, der Körper pendelt darunter nach
	var p := pose("t00", 0); var w := sin(t * 1.6); var w2 := sin(t * 2.3 + .7); var ruck := exp(-seit * 3.0) * cos(seit * 9.0); var P := V(0, 1.95, 0); var mi := V(0, 1, 0)
	var B := Basis(Vector3.BACK, clampf(lag, -.8, .8) + .035 * w) * Basis(Vector3.RIGHT, -(.16 + .26 * vor) - clampf(lagv, -.6, .6) - .35 * ruck + .03 * w2); var m2 := P + B * (mi - P); p.w = Transform3D(B, m2 - mi); var iv := B.inverse()
	p.l = mi + iv * (V(-.27, 1.925, .02) - m2); p.r = mi + iv * (V(.27, 1.925, .02) - m2); p.lp = V(-1, -.35, .05); p.rp = V(1, -.35, .05); p.h = V(0, .02, .02); p.b = V(0, 4 + 6 * vor, -8 * lag); p.k = V(0, -16 * vor + 6, 0)
	p.lf = V(-.11 - lag * .10, .11 + .02 * w2, .12 + .20 * vor + .035 * w + .12 * ruck); p.rf = V(.12 - lag * .10, .20 - .02 * w2, .22 + .22 * vor - .035 * w + .16 * ruck); p.lt = 34.0 + 14 * vor; p.rt = 46.0 + 14 * vor; p.ly = 8.0; p.ry = -8.0; p.stange = true; return p
