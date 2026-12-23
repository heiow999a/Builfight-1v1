class_name Kartensicht
extends RefCounted
# Ausschnitt der großen Karte: Zoom, Verschieben, Grenzen und die Unterscheidung Tippen gegen Ziehen. Ohne Bild, damit prüfbar (--test=karte).
const W := 632.0 # halbe Kartenbreite in Metern
const NAH := 7.0 # größte Vergrößerung
const TIPP_WEG := 14.0; const TIPP_ZEIT := 600 # weiter gezogen oder länger gehalten ist kein Tippen
var feld := Rect2(0, 0, 100, 100); var mitte := Vector2.ZERO; var zoom := 1.0; var S := 1.0
var ziel := 1.0; var anker := Vector2.ZERO # sanft nachlaufender Zoom (Mausrad, Knöpfe) um diesen Bildpunkt
var finger := {} # Nummer -> [Startort, jetziger Ort, Startzeit]
var gezogen := false # seit dem ersten Finger geschoben oder mit zwei Fingern gezoomt
func zurueck(p := Vector2.ZERO, z := 1.0) -> void: zoom = clampf(z, 1.0, NAH); ziel = zoom; mitte = p; finger.clear(); gezogen = false; begrenze()
func mass() -> float: return feld.size.x / (2.0 * W) * zoom # Bildpunkte je Meter
func zu_bild(p: Vector2) -> Vector2: return feld.get_center() + (p - mitte) * mass()
func zu_welt(q: Vector2) -> Vector2: return mitte + (q - feld.get_center()) / mass()
func begrenze() -> void: var r := W - W / zoom; mitte = mitte.clamp(Vector2(-r, -r), Vector2(r, r))
func auf_karte(p: Vector2) -> bool: return absf(p.x) <= W and absf(p.y) <= W
func setze_zoom(z: float, q: Vector2) -> void: # der Ort unter q bleibt stehen
	var o := zu_welt(q); zoom = clampf(z, 1.0, NAH); mitte = o - (q - feld.get_center()) / mass(); begrenze()
func stufe(f: float, q: Vector2) -> void: ziel = clampf(ziel * f, 1.0, NAH); anker = q
func schiebe(d: Vector2) -> void: mitte -= d / mass(); begrenze()
func takt(dt: float) -> void:
	if absf(ziel - zoom) < .002: return
	setze_zoom(lerpf(zoom, ziel, minf(1.0, dt * 14.0)), anker)
func ab(i: int, q: Vector2, zeit: int) -> void:
	if finger.is_empty(): gezogen = false
	finger[i] = [q, q, zeit]
	if finger.size() > 1: gezogen = true
func zug(i: int, q: Vector2) -> void:
	if not finger.has(i): return
	var alt: Vector2 = finger[i][1]
	if finger.size() == 1:
		if not gezogen and q.distance_to(finger[i][0]) > TIPP_WEG * S: gezogen = true; alt = finger[i][0]
		finger[i][1] = q
		if gezogen: schiebe(q - alt)
		return
	var k := finger.keys(); if not i in [k[0], k[1]]: finger[i][1] = q; return
	var o: Vector2 = finger[k[1] if i == k[0] else k[0]][1]; var m0 := (alt + o) * .5; var m1 := (q + o) * .5; var d0 := maxf(20.0, alt.distance_to(o)); var d1 := maxf(20.0, q.distance_to(o)); finger[i][1] = q
	schiebe(m1 - m0); setze_zoom(zoom * d1 / d0, m1); ziel = zoom
func los(i: int, zeit: int) -> bool: # wahr: es war ein Tippen
	if not finger.has(i): return false
	var f: Array = finger[i]; finger.erase(i); return finger.is_empty() and not gezogen and zeit - int(f[2]) <= TIPP_ZEIT
static func rasterfeld(p: Vector2) -> String: # Spalte A bis G, Zeile 1 bis 7
	return "%s%d" % ["ABCDEFG"[clampi(int((p.x + W) / (2 * W) * 7), 0, 6)], clampi(int((p.y + W) / (2 * W) * 7), 0, 6) + 1]
