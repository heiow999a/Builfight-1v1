class_name Akteur
extends CharacterBody3D
# Spielfigur: eigene, Mitspieler oder Bot. Leben und Schild verwaltet der Gastgeber.
var id := 1; var anzeige := ""; var team := 0; var lokal := false; var bot := false
var hp := 100.0; var sch := 0.0; var lebt := true; var abschuesse := 0
var gier := 0.0; var neig := 0.0; var ducken := false; var zielen := false; var sprint := false; var modus := "boden" # fall, gleit, boden
var waffe := "hacke"; var platz := 0; var stufe := 0; var magazin := {}; var vorrat := {leicht = 0, mittel = 0, schwer = 0, schrot = 0}; var slots: Array = [{}, {}, {}, {}, {}]; var mat := {holz = 0, ziegel = 0, metall = 0}
var takt := 0.0; var ladezeit := 0.0; var heilzeit := 0.0; var heilart := ""; var streu := 0.0; var wunsch := Vector2.ZERO; var spr := false
var sol: Soldat; var form := CollisionShape3D.new(); var kap := CapsuleShape3D.new(); var netz_ziel := Vector3.ZERO; var netz_v := Vector3.ZERO; var stumm := 0.0; var hoch_ := false; var schritt_n := 0
var ki := {}; var luft_t := 0.0; var tempo_f := 1.0; var sprung_f := 1.0; var flug := false; var geist := false
func sl() -> Dictionary: return slots[platz - 1] if platz > 0 else {} # aktiver Platz
func _init(f := Color.WHITE, kit: Array = ["", "", ""]) -> void:
	sol = Soldat.new(f, kit[0], kit[2], kit[1]); add_child(sol); kap.radius = .36; kap.height = 1.82; form.shape = kap; form.position.y = .92; add_child(form); collision_layer = 2; collision_mask = 1; floor_max_angle = deg_to_rad(52); floor_snap_length = .45; up_direction = Vector3.UP; max_slides = 4
var g0 := Vector3.INF; var g1 := Vector3.ZERO; var gier_a := 0.0; var gier_v := 0.0
func merk() -> void: # Lage je Rechenschritt merken, dazwischen wird für jedes Bild gemittelt
	if pausiert and global_position == g1: pausiert = false; seit += 1; return
	pausiert = false; seit = 0; teile = mal; mal = 1
	g0 = g1 if g0 != Vector3.INF else global_position; g1 = global_position; if g0.distance_to(g1) > 2.5: g0 = g1
var mal := 1; var teile := 1; var seit := 0; var pausiert := false; var offen := randi() % 3; var wartet := 0.0 # entfernte Bots rechnen seltener, dafür größere Schritte
func _gleiten() -> void:
	if mal == 1: move_and_slide(); return
	velocity *= mal; move_and_slide(); velocity /= mal
func glatt() -> Vector3: return g0.lerp(g1, minf(1.0, (seit + Engine.get_physics_interpolation_fraction()) / teile)) if g0 != Vector3.INF and g1.distance_to(global_position) < 2.5 else global_position
func kopf() -> Vector3: return global_position + Vector3(0, 1.62 if not ducken else 1.22, 0)
func blick() -> Vector3: return Basis(Vector3.UP, gier) * (Basis(Vector3.RIGHT, neig) * Vector3.FORWARD)
const GLEITAB := 78.0 # spätestens in dieser Höhe öffnet der Gleiter: mindestens zehn Sekunden bis zum Boden
var gefuehrt := 0.0 # läuft gerade auf vorgegebenem Weg (Einstieg)
func rutschen() -> void: rutsch_w = .35 # Wunsch bleibt kurz bestehen: wer in der Luft drückt, rutscht beim Aufkommen
func im_sprint() -> bool: return sprint and wunsch.y < -.3 and not ducken and not zielen and modus == "boden" and Vector2(velocity.x, velocity.z).length() > 5.8 * tempo_f
func laufen(dt: float, boden: float) -> void:
	var b := Basis(Vector3.UP, gier); var w := b * Vector3(wunsch.x, 0, wunsch.y); var v := 4.5 if bot else 5.6 # Laufen; Sprint siehe unten
	if modus == "flug" or modus == "fahr": return
	if modus == "fall" or modus == "gleit":
		luft_t += dt; var auf := modus == "gleit"; var st := smoothstep(-.45, -1.15, neig); var sink := lerpf(4.8, 7.4, st) if auf else lerpf(24.0, 38.0, st); var vor := lerpf(16.0, 9.0, st) if auf else lerpf(17.0, 9.0, st); var zv := w * vor
		if auf and wunsch.length() < .1: zv = b * Vector3(0, 0, -6.5)
		velocity = velocity.lerp(Vector3(zv.x, -sink, zv.z), minf(1, dt * (2.4 if auf else 1.5))); _gleiten(); var hoehe := global_position.y - boden
		if not auf and (hoehe < GLEITAB or spr and hoehe < 400 and luft_t > .8): modus = "gleit"; velocity.y *= .35; sol.schirm_auf(true)
		if is_on_floor() or hoehe < .15: modus = "boden"; sol.landung = 1.0; sol.schirm_auf(false); velocity.y = 0; luft_t = 0
		return
	if flug: # Admin: Fliegen, Springen hoch, Ducken runter
		var z3 := w * 13.0 * tempo_f * (1.35 if sprint else 1.0) + Vector3(0, ((1.0 if hoch_ else 0.0) - (1.0 if ducken else 0.0)) * 10.0, 0); velocity = velocity.lerp(z3, minf(1, dt * 10)); collision_mask = 0 if geist else 1; _gleiten(); global_position.y = maxf(global_position.y, boden - (3.0 if geist else 0.0)); return
	collision_mask = 1; var bod := is_on_floor(); var renn := sprint and wunsch.y < -.3 and not ducken and not zielen
	var tr := Vector2(velocity.x, velocity.z).length(); rutsch_p = maxf(0, rutsch_p - dt); rutsch_w = maxf(0, rutsch_w - dt)
	if rutsch_w > 0 and bod and tr > 3.4 and rutsch <= 0 and rutsch_p <= 0: rutsch = .85; rutsch_p = 1.15; rutsch_w = 0; rutscht = true; ducken = true; var sw := maxf(tr, 7.6 * tempo_f) * 1.15 / tr; velocity.x *= sw; velocity.z *= sw # Schwung beim Hinlegen
	if rutscht: # danach steht man von selbst wieder auf, außer es ist kein Platz über dem Kopf
		rutsch = maxf(0, rutsch - dt) if ducken and tr > 2.0 else 0.0
		if not ducken: rutscht = false
		elif rutsch <= 0 and _passt(global_position + Vector3(0, .12, 0), 1.80): rutscht = false; ducken = false
	renn = renn and not ducken
	if ducken: v = lerpf(3.4, 8.4, smoothstep(0.0, .75, rutsch)) if rutsch > 0 else 2.4
	elif zielen: v = 2.8
	elif renn: v = 7.2 if bot else 7.6
	if wunsch.y > .3: v *= .80 # rückwärts langsamer
	elif absf(wunsch.x) > .7: v *= .92
	if heilzeit > 0: v = minf(v, 2.2)
	if boden < Welt.WASSER - .25 and global_position.y < Welt.WASSER - .30: v *= .62 # im Fluss waten
	if schwer > 0: v *= 1.0 - .45 * minf(1, schwer / .3); schwer -= dt # nach hartem Aufkommen kurz abfangen
	var z := w * v * tempo_f; var h := Vector3(velocity.x, 0, velocity.z); var kraft := 7.0 # in der Luft nur wenig Einfluss, der Schwung bleibt
	if bod: kraft = 44.0 if z.length() < .1 else (52.0 if h.dot(z) < 0 else lerpf(34.0, 13.0, clampf(h.length() / 7.6, 0, 1))) # bremsen, umkehren, anlaufen
	if rutsch > 0: kraft = 9.0 # gleitet, statt sofort zu bremsen
	h = h.move_toward(z, kraft * dt * maxf(1, tempo_f)); velocity.x = h.x; velocity.z = h.z; velocity.y -= (18.5 if velocity.y > 0 else 25.0) * dt # beim Fallen zieht es stärker
	kojote = .10 if bod else kojote - dt; puffer = .13 if spr else puffer - dt
	if puffer > 0 and kojote > 0: velocity.y = 7.1 * sqrt(sprung_f); ducken = false; kojote = 0; puffer = 0; sol.absprung()
	if bod and not war_bod: # Landung
		if fall_v < -5.5: sol.landung = clampf(-fall_v / 13.0, .45, 1.0); if fall_v < -10: schwer = .32
	war_bod = bod; fall_v = velocity.y
	if eng > 0:
		eng -= dt
		if eng <= 0 and not _passt(global_position + Vector3(0, .12, 0), 1.80): eng = .08
	var vor := global_position; var am := is_on_floor(); var soll := Vector3(velocity.x, 0, velocity.z) * dt; _gleiten()
	if am and velocity.y <= .5 and wunsch.length() > .1:
		var zs := soll if soll.length() > .02 else w * .04
		if _stufe(vor, zs): velocity.x = h.x; velocity.z = h.z # Schwung an Kanten und Stufen behalten
	if global_position.y < boden - 1.5: global_position.y = boden + .1; velocity.y = 0
var rutsch := 0.0; var rutsch_p := 0.0; var rutsch_w := 0.0; var rutscht := false; var schwer := 0.0; var kojote := 0.0; var puffer := 0.0; var war_bod := true; var fall_v := 0.0; var luft_z := 0.0
var roll := 0.0; var nick := 0.0
var eng := 0.0 # läuft gerade geduckt unter einer Kante durch
func _passt(p: Vector3, h: float) -> bool:
	var k := CapsuleShape3D.new(); k.radius = .33; k.height = h - .06; var q := PhysicsShapeQueryParameters3D.new(); q.shape = k; q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, h * .5 + .04, 0)); q.collision_mask = 1; q.exclude = [get_rid()]; return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func _stufe(vor: Vector3, soll: Vector3) -> bool: # kleine Absätze bis 55 cm einfach hochlaufen statt hängen bleiben
	var weg := global_position - vor; weg.y = 0; if weg.dot(soll.normalized()) > soll.length() * .5: return false
	if not ducken and eng <= 0 and not _passt(global_position + soll.normalized() * .10, kap.height) and _passt(global_position + soll.normalized() * .30 + Vector3(0, .24, 0), 1.10): # Kopf stößt an eine Kante: einziehen
		eng = .3; kap.height = 1.12; form.position.y = .57; global_position += soll * .5; return true
	var ri := soll.normalized() * maxf(soll.length(), .14); var o := global_transform; if test_move(o, Vector3(0, .57, 0)): return false
	o.origin.y += .57; if test_move(o, ri): return false
	o.origin += ri; var k := KinematicCollision3D.new(); if not test_move(o, Vector3(0, -.6, 0), k): return false
	var h := .57 + k.get_travel().y; if h < .03 or h > .56 or k.get_normal().angle_to(Vector3.UP) > floor_max_angle: return false
	global_position += Vector3(0, h + .01, 0) + soll; return true
func folgen(dt: float) -> void: # Mitspieler: Lage aus dem Netz glätten
	if fz: return
	stumm += dt; netz_ziel += netz_v * dt * (1.0 if stumm < .3 else 0.0); global_position = global_position.lerp(netz_ziel, minf(1, dt * 12)) if global_position.distance_to(netz_ziel) < 6 else netz_ziel; velocity = netz_v
var fz: Fahrzeug = null; var fz_i := 0; var runter_ := false
func _im_fahrzeug(dt: float, l: float) -> void:
	if sol.sitz.is_empty(): platz_von = sol.global_transform; platz_t = 1.0 # aufsteigen statt springen
	kap.height = 1.3; form.position.y = .66; rotation.y = 0; var d: Dictionary = Fahrzeug.ARTEN[fz.art].sitze[fz_i]; sol.sitz = d; var h: Vector3 = d.h; sol.global_transform = fz.bild.global_transform * Transform3D(Basis.IDENTITY, Vector3(h.x, 0, 0)); var rel := clampf(angle_difference(fz.gier, gier), -1.25, 1.25); sol.kopf_g = lerpf(sol.kopf_g, rel, minf(1, dt * 7)); sol.kopf_n = lerpf(sol.kopf_n, clampf(neig, -.6, .5), minf(1, dt * 7)); sol.tempo = Vector3.ZERO; sol.am_boden = true; sol.gleit = 0; sol.sprung = 0; sol.hell(l); visible = true; luft_z = 0; if sol.offen: sol.schirm_auf(false)
	_ruecken_an(dt); sol.schritt(dt)
var rag: Ragdoll; var stoss := Vector3.ZERO # stoss: Wucht des letzten Treffers
func zeigen(dt: float, l: float) -> void:
	if rag:
		if not lebt: rag.folge(); return
		rag.queue_free(); rag = null; sol.waffe.visible = true; sol._letzt.clear(); sol._neu = true
	elif not lebt and sol.tot <= 0 and modus == "boden" and visible and not sol._neu and Ragdoll.moeglich(global_position, get_viewport().get_camera_3d()):
		Soldat._ruhe(); rag = Ragdoll.new(sol); add_child(rag); sol.waffe.visible = false; rag.los(velocity, stoss); return
	if fz and is_instance_valid(fz) and lebt: _im_fahrzeug(dt, l); return
	if sol.sitz.size(): platz_von = sol.global_transform; platz_t = 1.0; sol.sitz = {}; sol.transform = Transform3D.IDENTITY
	kap.height = 1.12 if eng > 0 else lerpf(kap.height, 1.25 if ducken else 1.82, minf(1, dt * 12)); form.position.y = kap.height * .5 + .01; rotation.y = gier; sol.tempo = velocity; sol.neig = neig; sol.unten = ducken; sol.ducken = lerpf(sol.ducken, 1.0 if ducken or eng > 0 else 0.0, minf(1, dt * 10)); sol.zielen = lerpf(sol.zielen, 1.0 if zielen else 0.0, minf(1, dt * 12)); sol.am_boden = modus == "boden"; sol.nimm(waffe); sol.ruecken_art = _andere(); sol.hell(l); sol.anlegen = lerpf(sol.anlegen, 0.0 if heilzeit > 0 else 1.0, minf(1, dt * 8)); var qv := global_basis.inverse() * velocity; gier_v = lerpf(gier_v, clampf(angle_difference(gier_a, gier) / maxf(dt, .004), -4, 4), minf(1, dt * 6)); gier_a = gier; sol.kurve = lerpf(sol.kurve, clampf(-qv.x / 13.0 + gier_v * .38, -1, 1) if modus in ["gleit", "fall"] else 0.0, minf(1, dt * 3.6)); sol.sturz = lerpf(sol.sturz, smoothstep(-.45, -1.15, neig), minf(1, dt * 5)); visible = modus != "flug"; sol.gleit = 1.0 if modus == "gleit" else (0.0 if modus == "boden" else .55); sol.laden = clampf(1 - ladezeit / float(Waffen.W[waffe].get("laden", 1.0) * Waffen.STUFE[stufe][3]), 0.01, 1) if ladezeit > 0 else 0.0
	if modus == "gleit" and not sol.offen: sol.schirm_auf(true)
	elif modus != "gleit" and sol.offen: sol.schirm_auf(false)
	if not lebt: # Knie geben nach, dann kippt der Körper mit Schwerkraft und federt kurz nach
		sol.tot = minf(1, sol.tot + dt * 1.35); var tf := sol.tot; var ri := -1.0 if id % 3 else 1.0; var kp := pow(smoothstep(.18, .78, tf), 1.7); if tf > .78: kp -= sin((tf - .78) / .22 * PI) * .045
		sol.ducken = sin(minf(1, tf * 1.25) * PI * .5) * .85 * (1.0 - .92 * kp); sol.anlegen = 1.0 - smoothstep(.05, .4, tf); sol.basis = Basis(Vector3.UP, .35 * kp * ri) * Basis(Vector3.RIGHT, ri * 1.50 * kp) * Basis(Vector3.BACK, .16 * kp * (1 if id % 2 else -1)); sol.position = Vector3(0, .17 * kp, 0)
	else:
		sol.tot = 0; var gl := modus == "gleit"; var hg := Vector2(velocity.x, velocity.z).length(); gefuehrt -= dt; luft_z = 0.0 if gefuehrt > 0 or modus != "boden" or bot and is_on_floor() or not bot and lokal and is_on_floor() or not bot and not lokal and absf(velocity.y) < 1.5 or bot and absf(velocity.y) < 2 else luft_z + dt; sol.sprung = lerpf(sol.sprung, 1.0 if luft_z > .05 else 0.0, minf(1, dt * (12 if luft_z > 0 else 16))); sol.vy = velocity.y; roll = lerpf(roll, sol.kurve * .50 if gl else (clampf(gier_v * hg * .012, -.12, .12) if modus == "boden" else 0.0), minf(1, dt * 5)); nick = lerpf(nick, -.32 * sol.sturz - .05 if gl else 0.0, minf(1, dt * 3)); var P := Vector3(0, 2.3 if gl or modus != "boden" else 0.0, 0); var B := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, nick); sol.basis = B; sol.position = P - B * P if gl or absf(roll) + absf(nick) > .01 else Vector3.ZERO # Gleiter legt sich mit in die Kurve
	sol.position += global_basis.inverse() * (glatt() - global_position)
	_ruecken_an(dt); sol.schritt(dt)
var platz_von := Transform3D(); var platz_t := 0.0
func _ruecken_an(dt: float) -> void: # Auf- und Absteigen: vom alten Ort in einem Drittel einer Sekunde hinüber
	if platz_t <= 0: return
	platz_t = maxf(0, platz_t - dt / .32); if platz_von.origin.distance_to(sol.global_position) > 6.0: platz_t = 0
	var f := smoothstep(0.0, 1.0, platz_t); sol.global_transform = sol.global_transform.interpolate_with(platz_von, f); sol.global_position.y += sin(f * PI) * .30
func _andere() -> String:
	for i in slots.size(): if i != platz - 1 and slots[i].size() and Waffen.ist_waffe(slots[i].art) and slots[i].art != waffe: return slots[i].art
	return ""
func muendung() -> Vector3:
	var l: float = {gewehr = .55, flinte = .64, praezision = .84, smg = .30, pistole = .2}.get(waffe, .3); return sol.waffe.global_position + sol.global_basis * (Basis(Vector3.RIGHT, neig) * Vector3(0, .06, -l))
