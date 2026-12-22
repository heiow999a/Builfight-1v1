class_name Soldat
extends Node3D
# Figur: eigenes Netz auf dem Laufskelett. Gehen/Rennen aus Bewegungsdaten, Waffenhaltung über Zwei-Knochen-IK.
static var SK: Dictionary; static var NM := {}; static var ART := {}
static var BI := {}; static var PAR := PackedInt32Array(); static var RP: Array[Vector3] = []; static var RQ: Array[Quaternion] = []; static var KL := {}
var sk := Skeleton3D.new(); var waffe := MeshInstance3D.new(); var m1 := MeshInstance3D.new(); var m2 := MeshInstance3D.new(); var schirm: MeshInstance3D
var tempo := Vector3.ZERO      # Geschwindigkeit in Weltachsen
var neig := 0.0; var ducken := 0.0; var zielen := 0.0; var gleit := 0.0; var am_boden := true; var phase := 0.0; var geh := 0.0; var renn := 0.0; var rueck := 0.0; var schlag := 0.0; var laden := 0.0; var anlegen := 1.0; var tot := 0.0; var ax := 0.0; var az := 0.0
var w_art := ""; var lr: Array[Quaternion] = []; var gp: Array[Vector3] = []; var gq: Array[Quaternion] = []; var _takt := 0; var _hist := 0.0; var licht := 1.0; var _mat: StandardMaterial3D; var _mat2: StandardMaterial3D
static func bin(n: String) -> ArrayMesh:
	var f := FileAccess.open("res://modelle/%s.bin" % n, FileAccess.READ); var nv := f.get_32(); var ni := f.get_32(); var hs := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX)
	var v3 := func(c: int) -> PackedVector3Array:
		var q := f.get_buffer(c * 12).to_float32_array(); var o := PackedVector3Array(); o.resize(c)
		for i in c: o[i] = Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2])
		return o
	a[Mesh.ARRAY_VERTEX] = v3.call(nv); a[Mesh.ARRAY_NORMAL] = v3.call(nv); a[Mesh.ARRAY_TANGENT] = f.get_buffer(nv * 16).to_float32_array(); var u := f.get_buffer(nv * 8).to_float32_array(); var uu := PackedVector2Array(); uu.resize(nv)
	for i in nv: uu[i] = Vector2(u[i * 2], u[i * 2 + 1])
	a[Mesh.ARRAY_TEX_UV] = uu; a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
	if hs: a[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array()
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return am
static func stoff(n: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://modelle/%s_c.png" % n); m.normal_enabled = true; m.normal_texture = load("res://modelle/%s_n.png" % n); m.roughness_texture = m.normal_texture; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE; m.roughness = 1.0; m.metallic_specular = .35
	if ResourceLoader.exists("res://modelle/%s_m.png" % n): m.metallic = .8; m.metallic_texture = load("res://modelle/%s_m.png" % n); m.metallic_specular = .5
	return m
static func lade_netz(n: String) -> Mesh:
	if NM.has(n): return NM[n]
	var m := bin(n); var s := stoff(n); s.vertex_color_use_as_albedo = n in ["sack", "rad"]; m.surface_set_material(0, s); NM[n] = m; return m
static func waffennetz(n: String) -> Mesh:
	match n:
		"gewehr", "flinte", "hacke": return lade_netz(n)
		"praezision": return Welt.requisit("bolt_action_rifle_7_62")
		"pistole": return Welt.requisit("service_pistol")
	return null
static func skelett() -> void:
	if BI.size(): return
	SK = (load("res://modelle/skelett.json") as JSON).data; var i := 0
	for b: Array in SK.bones: BI[b[0]] = i; PAR.append(int(b[1])); RP.append(Vector3(b[2][0], b[2][1], b[2][2])); RQ.append(Quaternion(b[3][0], b[3][1], b[3][2], b[3][3]).normalized()); i += 1
	for c: String in SK.clips:
		var t := {}; var kl: Dictionary = SK.clips[c].t
		for b: String in kl:
			if not BI.has(b): continue
			var q: Array = kl[b]; var o: Array[Quaternion] = []
			for k in q.size() / 4: o.append(Quaternion(q[k * 4], q[k * 4 + 1], q[k * 4 + 2], q[k * 4 + 3]).normalized())
			t[BI[b]] = o
		KL[c] = {d = float(SK.clips[c].d), t = t}
var farbe := Color.WHITE
func _init(f_ := Color.WHITE) -> void:
	farbe = f_; skelett(); add_child(sk); var n := PAR.size()
	for i in n: sk.add_bone(SK.bones[i][0])
	for i in n:
		if PAR[i] >= 0: sk.set_bone_parent(i, PAR[i])
		sk.set_bone_rest(i, Transform3D(Basis(RQ[i]), RP[i])); sk.set_bone_pose_position(i, RP[i]); sk.set_bone_pose_rotation(i, RQ[i])
	var skin := sk.create_skin_from_rest_transforms(); lr.resize(n); gp.resize(n); gq.resize(n)
	_mat = stoff("soldat"); _mat2 = stoff("soldat_fern"); _mat.albedo_color = farbe; _mat2.albedo_color = farbe
	for e: Array in [[m1, "soldat", _mat, 0.0, 22.0], [m2, "soldat_fern", _mat2, 22.0, 260.0]]:
		var mi: MeshInstance3D = e[0]; if not NM.has(e[1]): NM[e[1]] = bin(e[1])
		mi.mesh = NM[e[1]]; mi.material_override = e[2]; mi.skin = skin; mi.visibility_range_begin = e[3]; mi.visibility_range_end = e[4]; mi.custom_aabb = AABB(Vector3(-1.5, -.5, -1.5), Vector3(3, 3.2, 3)); sk.add_child(mi); mi.skeleton = NodePath("..")
	add_child(waffe); waffe.visibility_range_end = 120; add_child(ruecken); ruecken.visibility_range_end = 45
func nimm(n: String) -> void:
	if n == ziel_art: return
	ziel_art = n; laden = 0
	if w_art == "": w_art = n; waffe.mesh = waffennetz(n); return
	wechsel = maxf(wechsel, .55) if wechsel > 0 else 1.0
var ziel_art := ""; var wechsel := 0.0; var pump := 0.0; var ruecken := MeshInstance3D.new(); var ruecken_art := "" # Waffe auf dem Rücken
const WZEIT := .38
func _wechseln(dt: float) -> void: # erste Hälfte: alte Waffe wegstecken, zweite: neue ziehen und anlegen
	pump = maxf(0, pump - dt * 2.6); if wechsel <= 0: return
	var vor := wechsel; wechsel = maxf(0, wechsel - dt / WZEIT)
	if vor > .5 and wechsel <= .5 or w_art != ziel_art and wechsel <= .5: w_art = ziel_art; waffe.mesh = waffennetz(w_art)
func _zug() -> float: # 0 im Anschlag, 1 ganz am Rücken
	if wechsel <= 0: return 0.0
	return smoothstep(1.0, .55, wechsel) if wechsel > .5 else pow(smoothstep(0.0, .5, wechsel), 1.35)
func _ziehen(tr: Transform3D) -> Transform3D:
	var z := _zug(); if z <= 0: return tr
	var hal := gp[BI.Neck]; var hol: Transform3D
	if w_art == "pistole": hol = Transform3D(Basis(Vector3.RIGHT, -1.45), Vector3(.25, gp[BI.Hips].y - .06, gp[BI.Hips].z - .02)) # Holster am Oberschenkel
	else: hol = Transform3D(Basis(Vector3.BACK, -.30) * Basis(Vector3.RIGHT, 1.75), Vector3(.27, hal.y - .02, hal.z + .10)) # über die rechte Schulter
	var m := tr.interpolate_with(hol, z); m.origin += Vector3(.10, .05, -.14) * sin(z * PI) # Bogen um Helm und Rucksack
	if wechsel < .22: m.basis = m.basis * Basis(Vector3.RIGHT, -.10 * sin(wechsel / .22 * PI)) # kurzes Nachschwingen beim Anlegen
	return m
func _tragen(sichtbar: bool) -> void: # zweite Waffe am Rucksack
	ruecken.visible = sichtbar and ruecken_art != "" and ruecken_art != w_art and ruecken_art != "pistole"; if not ruecken.visible: return
	if ruecken.get_meta("n", "") != ruecken_art: ruecken.mesh = waffennetz(ruecken_art); ruecken.set_meta("n", ruecken_art)
	_ruhe(); var i: int = BI.Spine2; var q := (gq[i] * GR[i].inverse()).normalized(); ruecken.transform = Transform3D(Basis(q) * Basis(Vector3.BACK, .10) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.BACK, PI / 2), gp[i] + q * Vector3(.255, -.20, .15)) * _korr_fuer(ruecken_art)
func hell(l: float) -> void: # Raumlicht auf die Figur
	licht = lerpf(licht, l, .12); var k := lerpf(.42, 1.0, licht); _mat.albedo_color = Color(farbe.r * k, farbe.g * k, farbe.b * k); _mat2.albedo_color = _mat.albedo_color
func fk() -> void:
	for i in PAR.size():
		var p := PAR[i]
		if p < 0: gq[i] = lr[i]; gp[i] = RP[i] + _wurzel
		else: gq[i] = gq[p] * lr[i]; gp[i] = gp[p] + gq[p] * RP[i]
var _wurzel := Vector3.ZERO
func dreh(i: int, q: Quaternion) -> void: # Drehung im Figurenraum
	var p := PAR[i]; var e := gq[p] if p >= 0 else Quaternion.IDENTITY; lr[i] = (e.inverse() * q * e * lr[i]).normalized()
func ik(a: int, b: int, c: int, ziel: Vector3, pol: Vector3) -> void:
	var A := gp[a]; var l1 := (gp[b] - A).length(); var l2 := (gp[c] - gp[b]).length(); var d := ziel - A; var L := clampf(d.length(), .08, l1 + l2 - .004); d = d.normalized(); var co := clampf((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1); var pp := (pol - d * pol.dot(d)).normalized(); var E := A + d * l1 * co + pp * l1 * sqrt(maxf(0, 1 - co * co)); var Z := A + d * L
	_richte(a, (gp[b] - A).normalized(), (E - A).normalized()); _kette(a, b); gp[c] = gp[b] + gq[b] * RP[c]; _richte(b, (gp[c] - gp[b]).normalized(), (Z - gp[b]).normalized()); _kette(b, c)
func _richte(i: int, von: Vector3, nach: Vector3) -> void:
	if von.dot(nach) > .99999: return
	gq[i] = Quaternion(von, nach) * gq[i]; lr[i] = gq[PAR[i]].inverse() * gq[i]
func _kette(a: int, b: int) -> void: gq[b] = gq[a] * lr[b]; gp[b] = gp[a] + gq[a] * RP[b]
static func probe(c: Dictionary, t: float, i: int) -> Quaternion:
	if not c.t.has(i): return RQ[i]
	var q: Array[Quaternion] = c.t[i]; var n := q.size()
	if n == 1: return q[0]
	var f := fposmod(t, 1.0) * (n - 1); var k := int(f); return q[k].slerp(q[mini(k + 1, n - 1)], f - k)
func schritt(dt: float) -> void:
	_takt += 1; _hist += dt; var kam := get_viewport().get_camera_3d(); var e := kam.global_position.distance_squared_to(global_position) if kam else 0.0; var alle := 1 if e < 900 else (2 if e < 3600 else 5)
	if _takt % alle: return
	dt = _hist; _hist = 0; if e > 62500: return
	var v := global_basis.inverse() * tempo; var sp := Vector2(v.x, v.z).length(); var g: float = smoothstep(.2, 1.6, sp) * (1.0 if am_boden else .3); geh = lerpf(geh, g, minf(1, dt * 10)); renn = lerpf(renn, smoothstep(2.6, 5.2, sp), minf(1, dt * 8)); phase += dt * sp * lerpf(.62, .34, renn) * (-1.0 if v.z > .3 and sp > .3 else 1.0); rueck = maxf(0, rueck - dt * 9); schlag = maxf(0, schlag - dt * 2.8)
	_wechseln(dt)
	var I: Dictionary = KL.Idle; var W: Dictionary = KL.Walk; var R: Dictionary = KL.Run; var ti: float = Time.get_ticks_msec() * .001 / float(I.d) + float(get_instance_id() % 97) * .1
	for i in PAR.size():
		var q := probe(I, ti, i)
		if geh > .01: q = q.slerp(probe(W, phase, i).slerp(probe(R, phase, i), renn), geh)
		lr[i] = q
	var hoc := ducken * .36; _wurzel = Vector3(0, -hoc - .03 * geh * renn, 0); var h: int = BI.Hips
	# Hüfte folgt der Laufrichtung, Oberkörper bleibt am Ziel
	var lauf := 0.0
	if sp > .4: var vv := v if v.z < .3 else -v; lauf = clampf(atan2(-vv.x, -vv.z), -1.0, 1.0)
	ax = lerpf(ax, lauf * geh, minf(1, dt * 9)); var stand := (1 - geh) * anlegen * (1 - gleit) * .38; fk(); dreh(h, Quaternion(Vector3.UP, ax - stand)); fk()
	if ducken > .01 or gleit > .01 or stand > .05: _beine(stand)
	var dy := -.52 * anlegen * (1 - schlag * .5) - ax + stand if w_art != "hacke" else -ax + stand; var s1: int = BI.Spine; var s2: int = BI.Spine1; var s3: int = BI.Spine2
	if gleit > .5: dy = 0
	for i: int in [s1, s2, s3]: dreh(i, Quaternion(Vector3.UP, dy / 3.0)); fk()
	var nq := Quaternion(Vector3.RIGHT, (neig * .85 - .10 * anlegen - .10 * renn * geh) / 3.0 * (1 - gleit)); for i: int in [s1, s2, s3]: dreh(i, nq); fk()
	dreh(BI.Neck, Quaternion(Vector3.UP, -dy * .45)); fk(); dreh(BI.Head, Quaternion(Vector3.UP, -dy * .5) * Quaternion(Vector3.RIGHT, .16 * anlegen * zielen)); fk()
	if gleit > .5: _haengen()
	elif w_art == "hacke": _hacke()
	elif w_art != "": _halten()
	else: waffe.visible = false
	_tragen(gleit < .5)
	for i in PAR.size(): sk.set_bone_pose_rotation(i, lr[i])
	sk.set_bone_pose_position(0, RP[0] + _wurzel); var c := _mat.albedo_color; var _c := c
func _beine(stand: float) -> void: # Füße auf den Boden, Knie nach vorn
	for s: float in [-1.0, 1.0]:
		var S := "Left" if s < 0 else "Right"; var o: int = BI[S + "UpLeg"]; var u: int = BI[S + "Leg"]; var f: int = BI[S + "Foot"]; var z := gp[f] + Vector3(0, ducken * .36, 0)
		z = z.lerp(Vector3(s * .17, .15, .20 * s - .02 + ducken * (.12 * s)), (1 - geh) * maxf(ducken, stand * 2.4) * (1 - gleit)); if gleit > .5: z = Vector3(s * .13, .34, .30 + s * .05)
		var qf := gq[f]; ik(o, u, f, z, Vector3(s * .25, 0, -1)); var dq := Quaternion(Vector3.UP, -s * .22 - stand * .4) * Quaternion(Vector3.RIGHT, .5 * gleit); gq[f] = dq * qf; lr[f] = gq[u].inverse() * gq[f]
	fk()
func _hand(S: String, finger: Vector3, ruecken: Vector3) -> void: # Handachsen ausrichten
	var i: int = BI[S + "Hand"]; var s := -1.0 if S == "Left" else 1.0; var z := (Vector3(s, 0, 0)).cross(Vector3.UP); var y := (ruecken - finger * ruecken.dot(finger)).normalized(); var q := Basis(finger, y, finger.cross(y)) * Basis(Vector3(s, 0, 0), Vector3.UP, z).inverse(); gq[i] = q.get_rotation_quaternion() * GR[i]; lr[i] = gq[PAR[i]].inverse() * gq[i]
static var GR: Array[Quaternion] = []
static func _ruhe() -> void:
	if GR.size(): return
	for i in PAR.size(): GR.append(RQ[i] if PAR[i] < 0 else GR[PAR[i]] * RQ[i])
func _greif(S: String, tr: Transform3D, griff: Vector3, finger: Vector3, ruecken: Vector3, pol: Vector3) -> void:
	_ruhe(); var F := (tr.basis * finger).normalized(); var R := (tr.basis * ruecken).normalized(); var hg := tr * griff - F * .038 + R * .024 - F * .055; ik(BI[S + "Arm"], BI[S + "ForeArm"], BI[S + "Hand"], hg, pol); _hand(S, F, R)
const GRIFF := {gewehr = [Vector3(0, -.035, .034), Vector3(0, .052, -.175), .0, 1.0], flinte = [Vector3(0, .03, .085), Vector3(0, .040, -.23), .0, 1.0], praezision = [Vector3(0, .03, .10), Vector3(0, .05, -.16), .0, 1.0], pistole = [Vector3(0, -.03, .02), Vector3(0, -.05, .0), .0, 1.0]}
func _halten() -> void:
	waffe.visible = true; var g: Array = GRIFF.get(w_art, GRIFF.gewehr); var bs := Basis(Vector3.RIGHT, neig)
	var sch := gp[BI.RightArm]; var hal := gp[BI.Neck]; var pi := w_art == "pistole"
	# Anschlag: Schaft in der Schulter, Visier vor dem Auge; gesenkt beim Rennen
	var ziel := Vector3(lerpf(.115, .085, zielen), hal.y + lerpf(-.075, .0, zielen), hal.z - .33 - (.12 if pi else 0.0)); ziel += bs * Vector3(0, 0, .035 * rueck) + (bs * Vector3(0, 0, -.10) - Vector3(0, 0, -.10)) * 1.0; ziel.y += neig * .06
	var tr := Transform3D(bs * Basis(Vector3.UP, .02) * Basis(Vector3.RIGHT, .03 * rueck), ziel); var tief := maxf(renn * geh * (1 - zielen), 1 - anlegen) * (1.0 if ducken < .5 else .5)
	if tief > .02: var t2 := Transform3D(Basis(Vector3.UP, .62) * Basis(Vector3.RIGHT, -.42), Vector3(.13, hal.y - .26, hal.z - .30)); tr = tr.interpolate_with(t2, tief)
	if laden > 0: var l := sin(clampf(laden, 0, 1) * PI); tr = tr * Transform3D(Basis(Vector3.BACK, -.35 * l) * Basis(Vector3.RIGHT, .22 * l), Vector3(0, -.05 * l, 0))
	tr = _ziehen(tr); waffe.transform = tr * _korr(); _greif("Right", tr, g[0], Vector3(0, .1, -1), Vector3(1, .0, 0), Vector3(.75, -1, .25)); var gl: Vector3 = g[1]; if pump > 0 and w_art == "flinte": gl.z += .10 * sin(clampf(pump * 1.6, 0, 1) * PI)
	if laden > 0: gl = gl.lerp(Vector3(-.02, -.16, -.08), sin(clampf(laden * 1.3, 0, 1) * PI))
	var zg := _zug()
	if zg > .12: # freie Hand löst sich und hilft beim Ziehen am Riemen
		_ruhe(); var hier := (tr * gl).lerp(Vector3(-.13, gp[BI.Neck].y - .22, gp[BI.Neck].z - .27), smoothstep(.12, .6, zg)); ik(BI.LeftArm, BI.LeftForeArm, BI.LeftHand, hier, Vector3(-.75, -1, .1)); _hand("Left", Vector3(.75, .55, -.35).normalized(), Vector3(-.2, .3, -1)); return
	if pi: _greif("Left", tr, gl, Vector3(.2, .1, -1), Vector3(-1, 0, 0), Vector3(-.75, -1, .2))
	else: _greif("Left", tr, gl, Vector3(.80, .40, -.45), Vector3(.12, -1, -.05), Vector3(-.65, -1, .1))
func _korr() -> Transform3D: return _korr_fuer(w_art)
func _korr_fuer(w: String) -> Transform3D: # Fremdmodelle auf unsere Achsen (Lauf nach -Z, Ursprung am Griff)
	if w == "praezision": return Transform3D(Basis(Vector3.UP, PI * 1.5), Vector3(0, -.035, -.24))
	if w == "pistole": return Transform3D(Basis(Vector3.UP, PI * 1.5), Vector3(0, -.12, -.06))
	return Transform3D.IDENTITY
func _hacke() -> void:
	waffe.visible = true; var hal := gp[BI.Neck]; var s := schlag; var aus := sin(clampf((1 - s) * 1.6, 0, 1) * PI) if s > 0 else 0.0; var w := lerpf(-.35, 1.5, smoothstep(.55, .95, s)) if s > .55 else lerpf(-1.25, -.35, 1 - s / .55) if s > 0 else -.25
	var tr := Transform3D(Basis(Vector3.UP, .35) * Basis(Vector3.RIGHT, w), Vector3(.10, hal.y - .30 + .16 * aus, hal.z - .36 - .1 * aus)); tr = _ziehen(tr); waffe.transform = tr; _greif("Right", tr, Vector3(0, .02, 0), Vector3(-.25, 0, -1), Vector3(1, 0, -.2), Vector3(.8, -1, .2)); _greif("Left", tr, Vector3(0, -.22, 0), Vector3(.4, 0, -1), Vector3(-1, 0, -.3), Vector3(-.8, -1, .2))
func _haengen() -> void:
	waffe.visible = w_art != ""; waffe.transform = Transform3D(Basis(Vector3.BACK, 1.15) * Basis(Vector3.UP, PI * .5), gp[BI.Spine2] + Vector3(.02, -.12, .44)); _ruhe()
	for s: float in [-1.0, 1.0]: var S := "Left" if s < 0 else "Right"; var z := Vector3(s * .33, gp[BI.Neck].y + .24, -.12); ik(BI[S + "Arm"], BI[S + "ForeArm"], BI[S + "Hand"], z, Vector3(s, -.7, .2)); _hand(S, Vector3(0, .25, -1).normalized(), Vector3(s, 0, 0))
# Fallschirm: Matratzenschirm mit Kammern, Rippen und Fangleinen
static func schirmnetz() -> ArrayMesh:
	var st := {}; var am := ArrayMesh.new(); var K := 19; var SP := 7.6; var TI := 2.5; var P := func(u: float, w: float, unten: bool) -> Vector3: # u -1..1 Spannweite, w 0..1 Tiefe
		var a := u * .92; var R := SP * .5 / sin(0.92); var bl := absf(sin((u + 1) * .5 * K * PI)); var d := lerpf(.42, .22, absf(u)) * sin(PI * pow(w, .55) * .94 + .12) ; var r := R + (d * (.8 + .32 * bl) if not unten else -.03 - .03 * bl); return Vector3(sin(a) * r, cos(a) * r - R + 5.6, (w - .42) * TI * (1 - .22 * u * u) - (.0 if unten else .0))
	var _s := st; var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var nu := K * 6; var nw := 9
	for un in 2:
		var b := v.size(); var f := un == 1
		for i in nu + 1:
			for j in nw + 1: var u := -1.0 + 2.0 * i / nu; var w := float(j) / nw; var p: Vector3 = P.call(u, w, f); var q := (P.call(u + .004, w, f) as Vector3) - (P.call(u - .004, w, f) as Vector3); var r := (P.call(u, minf(w + .01, 1), f) as Vector3) - (P.call(u, maxf(w - .01, 0), f) as Vector3); var nn := r.cross(q).normalized() * (-1.0 if f else 1.0); v.append(p); n.append(nn); uv.append(Vector2(p.x, p.z)); var naht := smoothstep(.0, .22, absf(sin((u + 1) * .5 * K * PI))); var l := (.55 + .45 * naht) * (.8 if f else 1.0); c.append(Color(l, l, l))
		for i in nu:
			for j in nw: var k := b + i * (nw + 1) + j; var z := k + nw + 1; ix.append_array(PackedInt32Array([k, z, k + 1, z, z + 1, k + 1] if not f else [k, k + 1, z, z, k + 1, z + 1]))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var m := StandardMaterial3D.new(); m.albedo_color = Color(.27, .28, .19); m.vertex_color_use_as_albedo = true; m.roughness = .8; m.metallic_specular = .3; m.cull_mode = BaseMaterial3D.CULL_DISABLED; am.surface_set_material(0, m)
	var b2 := Bauer.new(); b2.ton = Color(1, 1, 1)
	for k in range(0, K + 1): # Rippen vorn offen, Leinen
		var u := -1.0 + 2.0 * k / K; var s := -1.0 if u < 0 else 1.0; var o: Vector3 = P.call(u, .0, false); var un: Vector3 = P.call(u, .0, true); b2.balken("draht", o, un, .02)
		if k % 2 == 0 or k == K:
			for w: float in [.06, .42, .85]: b2.balken("draht", P.call(u, w, true), Vector3(s * .30, 2.35, .02 + (w - .4) * .12), .009)
	for s: float in [-1.0, 1.0]: b2.balken("draht", Vector3(s * .30, 2.38, 0), Vector3(s * .19, 1.52, .06), .045, .012); b2.balken("draht", Vector3(s * .30, 2.38, .08), Vector3(s * .19, 1.52, .16), .045, .012)
	var bn := b2.netz(); for i in bn.get_surface_count(): am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bn.surface_get_arrays(i)); am.surface_set_material(am.get_surface_count() - 1, bn.surface_get_material(i))
	return am
func schirm_auf(an: bool) -> void:
	if an and schirm == null: if not NM.has("schirm"): NM["schirm"] = schirmnetz()
	if an and schirm == null: schirm = MeshInstance3D.new(); schirm.mesh = NM["schirm"]; add_child(schirm)
	if schirm: schirm.visible = an
	gleit = 1.0 if an else 0.0
