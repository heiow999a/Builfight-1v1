class_name Formen
# Gültige Editierformen wie in Fortnite. Wand 3x3 (0-2 unten, 3-5 Mitte, 6-8 oben), Boden und Dach 2x2, Treppe als gezogener Weg über 3x3.
const WF := [["Fenster", "4", ""], ["Seitenfenster", "3", "m"], ["Doppelfenster", "35", ""], ["Breites Fenster", "34", "m"], ["Breite Öffnung", "345", ""], ["Tür", "14", ""], ["Seitentür", "03", "m"], ["Tür und Fenster", "035", "m"], ["Bogen", "0124", ""], ["Halber Bogen", "0134", "m"], ["Dreieck unten", "013", "m"], ["Dreieck oben", "367", "m"], ["Schräge", "034678", "m"], ["Oben offen", "678", ""], ["Niedrige Wand", "345678", ""], ["Obere Öffnung", "3467", "m"], ["Seite offen", "036", "m"], ["Schmale Wand", "013467", "m"], ["Halbe Wand mit Tür", "03678", "m"], ["Tür mit Oberlicht", "147", ""], ["Türen", "0325", ""]]
const BODEN := ["", "L-Form", "L-Form", "Halber Boden", "L-Form", "Halber Boden", "Diagonale", "Viertel", "L-Form", "Diagonale", "Halber Boden", "Viertel", "Halber Boden", "Viertel", "Viertel"]
const DACH := ["", "Eckspitze", "Eckspitze", "Rampe", "Eckspitze", "Rampe", "Zelt", "Umgekehrte Ecke", "Eckspitze", "Zelt", "Rampe", "Umgekehrte Ecke", "Rampe", "Umgekehrte Ecke", "Umgekehrte Ecke"]
# Dreiecksfelder: Maske -> [Feld, Ecke rechts, Ecke oben]
const CUT := {11: [[6, 1, 1], [4, 1, 1], [2, 1, 1]], 38: [[8, 0, 1], [4, 0, 1], [0, 0, 1]], 200: [[0, 1, 0], [4, 1, 0], [8, 1, 0]], 416: [[2, 0, 0], [4, 0, 0], [6, 0, 0]], 473: [[1, 1, 0], [5, 1, 0]], 500: [[1, 0, 0], [3, 0, 0]], 23: [[3, 0, 1], [5, 1, 1]]}
const POST := {23: [0, 2], 56: [3, 5]}
# Türblatt je Maske: Spalten, in denen eine Tür hängt
const TUER := {18: [1], 9: [0], 36: [2], 41: [0], 44: [2], 457: [0], 484: [2], 45: [0, 2]}
static var W := {}
static func wand() -> Dictionary:
	if W.is_empty():
		for f: Array in WF:
			var a := 0; var b := 0
			for c: String in f[1]: var i := int(c); a |= 1 << i; b |= 1 << (i - i % 3 + 2 - i % 3)
			W[a] = f[0]
			if f[2] == "m": W[b] = f[0]
	return W
static func name(t: String, m: int) -> String:
	if m == 0: return "Ganz"
	if m < 0: return ""
	match t:
		"w": return wand().get(m, "")
		"b": return BODEN[m] if m < 15 else ""
		"d": return DACH[m] if m < 15 else ""
		"r": return ["Halbe Treppe", "L-Treppe", "U-Treppe"][(m - 1) >> 3] if m <= 24 else ""
	return ""
# --- Treppen: Viertel 0 (-x,-z), 1 (+x,-z), 2 (-x,+z), 3 (+x,+z); Richtung 0 -z, 1 +x, 2 +z, 3 -x
const QS := [0, 1, 3, 2]
static func dirq(a: int, b: int) -> int: var dx := (b & 1) - (a & 1); var dz := (b >> 1) - (a >> 1); return 0 if dz < 0 else (1 if dx > 0 else (2 if dz > 0 else 3))
static func weg(code: int) -> Array:
	var c := code - 1; var q := []
	for i in 2 + (c >> 3): q.append(QS[((c & 3) + (-i if c & 4 else i) + 8) & 3])
	return q
static func treppe(code: int) -> Dictionary: # {viertel: [Richtung (-1 Podest), Höhe]}, exit
	var q := weg(code); var n := q.size(); var o := {q[0]: [dirq(q[0], q[1]), 0.0]}
	for i in range(1, n - 1): o[q[i]] = [-1, .5]
	o[q[n - 1]] = [dirq(q[n - 2], q[n - 1]), .5]; o["exit"] = dirq(q[n - 2], q[n - 1]); return o
# Richtung dieses Schemas <-> Drehzahl der Bauteile (0 -z, 1 -x, 2 +z, 3 +x)
static func zu_r(d: int) -> int: return [0, 3, 2, 1][d]
const RING := [0, 1, 2, 5, 8, 7, 6, 3]
const CQ := {0: 0, 2: 1, 6: 2, 8: 3}
const OPP := {71: 0, 35: 1, 17: 2, 53: 3}
static func schritt(L: Array, t: int) -> void: # ein weiteres Feld berührt: Lücken füllen, Zurückziehen nimmt Felder weg
	if t == 4 or L.size() and L[-1] == t: return
	var k := L.rfind(t)
	if k >= 0:
		if L.size() - k <= 4: L.resize(k + 1)
		return
	if L.is_empty(): L.append(t); return
	var l: int = L[-1]
	if OPP.has(l * 10 + t): L.append(4); L.append(t); return
	var a := RING.find(l); var b := RING.find(t); if a < 0: return
	var n := ((b - a + 12) & 7) - 4
	if n == -4:
		var p := RING.find(L[-2]) if L.size() > 1 else -1
		if p < 0: L.clear(); L.append(t); return
		n = 4 if ((a - p + 8) & 7) == 1 else -4
	for i in range(1, absi(n) + 1): var q: int = RING[(a + signi(n) * i + 8) & 7]; if not L.has(q): L.append(q)
static func pfad(L0: Array) -> Array: # [Maske, Drehzahl] oder leer
	var L := L0.duplicate(); var n := L.size()
	if n >= 3 and L[n - 2] == 4 and OPP.has(L[n - 3] * 10 + L[n - 1]): return [0, zu_r(OPP[L[n - 3] * 10 + L[n - 1]])]
	if n < 2 or L.has(4): return []
	var dir := 1 if ((RING.find(L[1]) - RING.find(L[0]) + 8) & 7) == 1 else -1; var ecken := func() -> int: return L.filter(func(i: int) -> bool: return CQ.has(i)).size()
	if not CQ.has(L[0]):
		if ecken.call() >= 2 or L.size() > 2: L.pop_front()
		else: L.push_front(RING[(RING.find(L[0]) - dir + 8) & 7])
	if not CQ.has(L[-1]):
		if ecken.call() >= 2: L.pop_back()
		else: L.append(RING[(RING.find(L[-1]) + dir + 8) & 7])
	var c := []; for i: int in L: if CQ.has(i): c.append(CQ[i])
	if c.size() < 2 or c.size() > 4: return []
	var s := QS.find(c[0]); var code := 1 + s + (0 if QS[(s + 1) & 3] == c[1] else 4) + 8 * (c.size() - 2); return [code, zu_r(treppe(code).exit)]
static func felder(m: int, r: int) -> Array: # beleuchtete Felder der Treppenform
	if m <= 0: return RING.duplicate()
	var CT := [0, 2, 6, 8]; var o := []; var q := weg(m)
	for i in q.size():
		o.append(CT[q[i]]); if i: o.append((CT[q[i - 1]] + CT[q[i]]) / 2)
	var _r := r; return o
# --- Dach: angehobene Ecken
const DIAG := {1: 0, 2: 1, 4: 2, 8: 3, 14: 0, 13: 1, 11: 2, 7: 3, 9: 0, 6: 1, 3: 0, 12: 0, 5: 0, 10: 0}
static func dachhoehe(m: int, u: float, v: float) -> float:
	match m:
		0: return minf(1 - 2 * absf(u - .5), 1 - 2 * absf(v - .5))
		3: return 1 - v
		12: return v
		5: return 1 - u
		10: return u
		9: return 1 - absf(u - v)
		6: return 1 - absf(u + v - 1)
	var k: int = DIAG[m]; var a := absf(u - (k & 1)); var b := absf(v - (k >> 1)); return 1 - maxf(a, b) if m == 1 << k else maxf(a, b)
