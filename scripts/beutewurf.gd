class_name Beutewurf
extends Node3D
# Bewegt Beute: Wurfparabel aus der Truhe mit kleinem Aufsetzer, danach Sog zum Spieler beim Aufheben. Eine Schleife statt eines Tweens je Gegenstand.
const FALL := 11.0; const SPERRE := .40 # Sekunden nach dem Aufsetzen, bis man etwas aufheben kann
const HUPF := .16; const SOGZEIT := .26
var sp: Spiel; var flug: Array[Dictionary] = []; var sog: Array[Dictionary] = []; var dreher: Array[Node3D] = []
func _init(s: Spiel) -> void: sp = s
static func dauer(von: Vector3, p: Vector3) -> float: return clampf(.62 + von.distance_to(p) * .12, .62, 1.0)
static func bahn(von: Vector3, p: Vector3, T: float, t: float) -> Vector3: # Wurf mit Schwerkraft, der nach T Sekunden genau in p endet
	var q := von.lerp(p, t / T); q.y = von.y + ((p.y - von.y) / T + .5 * FALL * T) * t - .5 * FALL * t * t; return q
func wirf(n: Node3D, von: Vector3, p: Vector3, warte := 0.0) -> float: # liefert, nach wie vielen Sekunden der Gegenstand aufgehoben werden darf
	var T := dauer(von, p); n.position = von; n.visible = warte <= 0; flug.append({n = n, von = von, p = p, T = T, t = -warte, w = 5.0 + 3.0 * float(flug.size() % 3), ring = n.find_child("ring", false, false)})
	if flug[-1].ring: flug[-1].ring.visible = false
	return warte + T + SPERRE
func zieh(n: Node3D, wer: Akteur) -> void: # aufgehoben: gleitet zum Spieler und verschwindet
	for i in range(flug.size() - 1, -1, -1): if flug[i].n == n: flug.remove_at(i)
	var r := n.find_child("ring", false, false) as Node3D; if r: r.visible = false
	sog.append({n = n, wer = wer, o = n.position, t = 0.0})
func verschiebe(n: Node3D, p: Vector3) -> bool: # Boden bricht weg, während der Gegenstand noch fliegt
	for f in flug: if f.n == n: f.p = p; return true
	return false
func _process(dt: float) -> void:
	for i in range(flug.size() - 1, -1, -1):
		var f := flug[i]; if not is_instance_valid(f.n): flug.remove_at(i); continue
		var n: Node3D = f.n; f.t += dt; if f.t < 0: continue
		n.visible = true; var bild := n.get_child(0) as Node3D; var T: float = f.T
		if f.t < T:
			n.position = bahn(f.von, f.p, T, f.t)
			if bild: bild.rotation.x = f.w * (1.0 - f.t / T) * (1.0 - f.t / T)
		elif f.t < T + HUPF: # einmal kurz aufsetzen
			if not f.has("da"):
				f.da = true; if bild: bild.rotation.x = 0
				if sp.kam.global_position.distance_squared_to(f.p) < 900: sp.staub(f.p, .3); sp.ton.da("laden", f.p, -9)
			n.position = f.p + Vector3(0, sin((f.t - T) / HUPF * PI) * .07, 0)
		else:
			n.position = f.p; if f.ring: f.ring.visible = true
			flug.remove_at(i)
	for i in range(sog.size() - 1, -1, -1):
		var f := sog[i]; if not is_instance_valid(f.n): sog.remove_at(i); continue
		f.t += dt; var u: float = f.t / SOGZEIT
		if u >= 1 or not is_instance_valid(f.wer): (f.n as Node).queue_free(); sog.remove_at(i); continue
		var z: Vector3 = (f.wer as Akteur).glatt() + Vector3(0, .95, 0); (f.n as Node3D).position = (f.o as Vector3).lerp(z, u * u) + Vector3(0, sin(u * PI) * .22, 0); (f.n as Node3D).scale = Vector3.ONE * (1.0 - .7 * u * u)
	var kp := sp.kam.global_position
	for i in range(dreher.size() - 1, -1, -1): # schwebende Waffen drehen sich, aber nur, wo man sie sieht
		if not is_instance_valid(dreher[i]): dreher.remove_at(i); continue
		if dreher[i].global_position.distance_squared_to(kp) < 2500: dreher[i].rotation.y = fposmod(dreher[i].rotation.y + dt * 1.25, TAU)
