class_name Akteur
extends CharacterBody3D
# Spielfigur: eigene, Mitspieler oder Bot. Leben und Schild verwaltet der Gastgeber.
var id := 1; var anzeige := ""; var team := 0; var lokal := false; var bot := false
var hp := 100.0; var sch := 0.0; var lebt := true; var abschuesse := 0
var gier := 0.0; var neig := 0.0; var ducken := false; var zielen := false; var sprint := false; var modus := "boden" # fall, gleit, boden
var waffe := "hacke"; var platz := 0; var stufe := 0; var magazin := {}; var vorrat := {leicht = 0, mittel = 0, schwer = 0, schrot = 0}; var slots: Array = [{}, {}, {}, {}, {}]; var mat := {holz = 0, ziegel = 0, metall = 0}
var takt := 0.0; var ladezeit := 0.0; var heilzeit := 0.0; var heilart := ""; var streu := 0.0; var wunsch := Vector2.ZERO; var spr := false
var sol: Soldat; var form := CollisionShape3D.new(); var kap := CapsuleShape3D.new(); var netz_ziel := Vector3.ZERO; var netz_v := Vector3.ZERO; var stumm := 0.0; var hoch_ := false; var schritt_t := 0.0
var ki := {}; var luft_t := 0.0; var tempo_f := 1.0; var sprung_f := 1.0; var flug := false; var geist := false
func sl() -> Dictionary: return slots[platz - 1] if platz > 0 else {} # aktiver Platz
func _init(f := Color.WHITE, kit: Array = ["", "", ""]) -> void:
	sol = Soldat.new(f, kit[0], kit[2], kit[1]); add_child(sol); kap.radius = .36; kap.height = 1.82; form.shape = kap; form.position.y = .92; add_child(form); collision_layer = 2; collision_mask = 1; floor_max_angle = deg_to_rad(52); floor_snap_length = .45; up_direction = Vector3.UP; max_slides = 4
var g0 := Vector3.INF; var g1 := Vector3.ZERO; var gier_a := 0.0; var gier_v := 0.0
func merk() -> void: # Lage je Rechenschritt merken, dazwischen wird für jedes Bild gemittelt
	g0 = g1 if g0 != Vector3.INF else global_position; g1 = global_position; if g0.distance_to(g1) > 2.5: g0 = g1
func glatt() -> Vector3: return g0.lerp(g1, Engine.get_physics_interpolation_fraction()) if g0 != Vector3.INF and g1.distance_to(global_position) < 2.5 else global_position
func kopf() -> Vector3: return global_position + Vector3(0, 1.62 if not ducken else 1.22, 0)
func blick() -> Vector3: return Basis(Vector3.UP, gier) * (Basis(Vector3.RIGHT, neig) * Vector3.FORWARD)
func laufen(dt: float, boden: float) -> void:
	var b := Basis(Vector3.UP, gier); var w := b * Vector3(wunsch.x, 0, wunsch.y); var v := 4.3
	if modus == "flug": return
	if modus == "fall" or modus == "gleit":
		luft_t += dt; var auf := modus == "gleit"; var st := smoothstep(-.45, -1.15, neig); var sink := lerpf(6.0, 13.0, st) if auf else lerpf(27.0, 46.0, st); var vor := lerpf(16.0, 9.0, st) if auf else lerpf(17.0, 9.0, st); var zv := w * vor
		if auf and wunsch.length() < .1: zv = b * Vector3(0, 0, -6.5)
		velocity = velocity.lerp(Vector3(zv.x, -sink, zv.z), minf(1, dt * (2.4 if auf else 1.5))); move_and_slide(); var hoehe := global_position.y - boden
		if not auf and (hoehe < 58 or spr and hoehe < 400 and luft_t > .8): modus = "gleit"; velocity.y *= .35; sol.schirm_auf(true)
		if is_on_floor() or hoehe < .15: modus = "boden"; sol.landung = 1.0; sol.schirm_auf(false); velocity.y = 0; luft_t = 0
		return
	if flug: # Admin: Fliegen, Springen hoch, Ducken runter
		var z3 := w * 13.0 * tempo_f * (1.35 if sprint else 1.0) + Vector3(0, ((1.0 if hoch_ else 0.0) - (1.0 if ducken else 0.0)) * 10.0, 0); velocity = velocity.lerp(z3, minf(1, dt * 10)); collision_mask = 0 if geist else 1; move_and_slide(); global_position.y = maxf(global_position.y, boden - (3.0 if geist else 0.0)); return
	collision_mask = 1
	if ducken: v = 2.3
	elif zielen: v = 2.7
	elif sprint and wunsch.y < -.3: v = 6.3
	if heilzeit > 0: v = minf(v, 2.2)
	var z := w * v * tempo_f; var a := 12.0 if is_on_floor() else 3.0; velocity.x = lerpf(velocity.x, z.x, minf(1, a * dt)); velocity.z = lerpf(velocity.z, z.z, minf(1, a * dt)); velocity.y -= 21.0 * dt
	if spr and is_on_floor(): velocity.y = 7.4 * sqrt(sprung_f); ducken = false
	if eng > 0:
		eng -= dt
		if eng <= 0 and not _passt(global_position + Vector3(0, .12, 0), 1.80): eng = .08
	var vor := global_position; var am := is_on_floor(); var soll := Vector3(velocity.x, 0, velocity.z) * dt; move_and_slide()
	if am and velocity.y <= .5 and soll.length() > .02: _stufe(vor, soll)
	if global_position.y < boden - 1.5: global_position.y = boden + .1; velocity.y = 0
var roll := 0.0; var nick := 0.0
var eng := 0.0 # läuft gerade geduckt unter einer Kante durch
func _passt(p: Vector3, h: float) -> bool:
	var k := CapsuleShape3D.new(); k.radius = .33; k.height = h - .06; var q := PhysicsShapeQueryParameters3D.new(); q.shape = k; q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, h * .5 + .04, 0)); q.collision_mask = 1; q.exclude = [get_rid()]; return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func _stufe(vor: Vector3, soll: Vector3) -> void: # kleine Absätze bis 55 cm einfach hochlaufen statt hängen bleiben
	var weg := global_position - vor; weg.y = 0; if weg.dot(soll.normalized()) > soll.length() * .5: return
	if not ducken and eng <= 0 and not _passt(global_position + soll.normalized() * .10, kap.height) and _passt(global_position + soll.normalized() * .30 + Vector3(0, .24, 0), 1.10): # Kopf stößt an eine Kante: einziehen
		eng = .3; kap.height = 1.12; form.position.y = .57; global_position += soll * .5; return
	var ri := soll.normalized() * maxf(soll.length(), .14); var o := global_transform; if test_move(o, Vector3(0, .57, 0)): return
	o.origin.y += .57; if test_move(o, ri): return
	o.origin += ri; var k := KinematicCollision3D.new(); if not test_move(o, Vector3(0, -.6, 0), k): return
	var h := .57 + k.get_travel().y; if h < .03 or h > .56 or k.get_normal().angle_to(Vector3.UP) > floor_max_angle: return
	global_position += Vector3(0, h + .01, 0) + soll
func folgen(dt: float) -> void: # Mitspieler: Lage aus dem Netz glätten
	stumm += dt; netz_ziel += netz_v * dt * (1.0 if stumm < .3 else 0.0); global_position = global_position.lerp(netz_ziel, minf(1, dt * 12)) if global_position.distance_to(netz_ziel) < 6 else netz_ziel; velocity = netz_v
func zeigen(dt: float, l: float) -> void:
	kap.height = 1.12 if eng > 0 else lerpf(kap.height, 1.25 if ducken else 1.82, minf(1, dt * 12)); form.position.y = kap.height * .5 + .01; rotation.y = gier; sol.tempo = velocity; sol.neig = neig; sol.ducken = lerpf(sol.ducken, 1.0 if ducken or eng > 0 else 0.0, minf(1, dt * 10)); sol.zielen = lerpf(sol.zielen, 1.0 if zielen else 0.0, minf(1, dt * 12)); sol.am_boden = modus == "boden"; sol.nimm(waffe); sol.ruecken_art = _andere(); sol.hell(l); sol.anlegen = lerpf(sol.anlegen, 0.0 if heilzeit > 0 else 1.0, minf(1, dt * 8)); var qv := global_basis.inverse() * velocity; gier_v = lerpf(gier_v, clampf(angle_difference(gier_a, gier) / maxf(dt, .004), -4, 4), minf(1, dt * 6)); gier_a = gier; sol.kurve = lerpf(sol.kurve, clampf(-qv.x / 13.0 + gier_v * .38, -1, 1) if modus in ["gleit", "fall"] else 0.0, minf(1, dt * 3.6)); sol.sturz = lerpf(sol.sturz, smoothstep(-.45, -1.15, neig), minf(1, dt * 5)); visible = modus != "flug"; sol.gleit = 1.0 if modus == "gleit" else (0.0 if modus == "boden" else .55); sol.laden = clampf(1 - ladezeit / float(Waffen.W[waffe].get("laden", 1.0) * Waffen.STUFE[stufe][3]), 0.01, 1) if ladezeit > 0 else 0.0
	if modus == "gleit" and (sol.schirm == null or not sol.schirm.visible): sol.schirm_auf(true)
	elif modus != "gleit" and sol.schirm and sol.schirm.visible: sol.schirm_auf(false)
	if not lebt: sol.tot = minf(1, sol.tot + dt * 2.4); sol.rotation.x = -sol.tot * 1.5; sol.position = Vector3(0, sol.tot * .22, 0)
	else:
		sol.tot = 0; var gl := modus == "gleit"; roll = lerpf(roll, sol.kurve * .50 if gl else 0.0, minf(1, dt * 5)); nick = lerpf(nick, -.32 * sol.sturz - .05 if gl else 0.0, minf(1, dt * 3)); var B := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, nick); var P := Vector3(0, 2.3, 0); sol.basis = B; sol.position = P - B * P if gl or absf(roll) + absf(nick) > .01 else Vector3.ZERO # Gleiter legt sich mit in die Kurve
	sol.position += global_basis.inverse() * (glatt() - global_position)
	sol.schritt(dt)
func _andere() -> String:
	for i in slots.size(): if i != platz - 1 and slots[i].size() and Waffen.ist_waffe(slots[i].art) and slots[i].art != waffe: return slots[i].art
	return ""
func muendung() -> Vector3:
	var l: float = {gewehr = .55, flinte = .64, praezision = .84, smg = .30, pistole = .2}.get(waffe, .3); return sol.waffe.global_position + sol.global_basis * (Basis(Vector3.RIGHT, neig) * Vector3(0, .06, -l))
