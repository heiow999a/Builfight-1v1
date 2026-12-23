class_name Soldat
extends Node3D
# Figur: eigenes Netz auf dem Laufskelett. Gehen/Rennen aus Bewegungsdaten, Waffenhaltung über Zwei-Knochen-IK.
static var SK: Dictionary; static var NM := {}; static var ART := {}
static var BI := {}; static var PAR := PackedInt32Array(); static var RP0: Array[Vector3] = []; static var RQ: Array[Quaternion] = []; static var KL := {}
var sk := Skeleton3D.new(); var waffe := MeshInstance3D.new(); var m1 := MeshInstance3D.new(); var m2 := MeshInstance3D.new(); var schirm: MeshInstance3D
var tempo := Vector3.ZERO      # Geschwindigkeit in Weltachsen
var neig := 0.0; var ducken := 0.0; var zielen := 0.0; var gleit := 0.0; var am_boden := true; var phase := 0.0; var geh := 0.0; var renn := 0.0; var rueck := 0.0; var schlag := 0.0; var laden := 0.0; var anlegen := 1.0; var tot := 0.0; var ax := 0.0; var az := 0.0
var w_art := ""; var lr: Array[Quaternion] = []; var gp: Array[Vector3] = []; var gq: Array[Quaternion] = []; var _takt := randi() % 12; var _hist := 0.0; var licht := 1.0; var haut1: ShaderMaterial; var haut2: ShaderMaterial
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
	return _mit_ruhe(a)
static func _mit_ruhe(a: Array) -> ArrayMesh: # Ort in der Ruhehaltung mitgeben, daran haften die Skin-Effekte
	a[Mesh.ARRAY_CUSTOM0] = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array().to_float32_array(); var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return am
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
		"praezision": return teil("sniper")
		"smg": return teil("smg")
		"pistole": return Welt.requisit("service_pistol")
	return teil(n) if n.length() == 3 else null
func netz_fuer(n: String) -> Mesh: return teil(hacke_id) if n == "hacke" and hacke_id != "" else waffennetz(n)
static func skelett() -> void:
	if BI.size(): return
	_ruhig.clear(); SK = (load("res://modelle/skelett.json") as JSON).data; var i := 0
	for b: Array in SK.bones: BI[b[0]] = i; PAR.append(int(b[1])); _ruhig.append(b[0] in ["Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "RightShoulder"]); RP0.append(Vector3(b[2][0], b[2][1], b[2][2])); RQ.append(Quaternion(b[3][0], b[3][1], b[3][2], b[3][3]).normalized()); i += 1
	for c: String in SK.clips:
		var t := {}; var kl: Dictionary = SK.clips[c].t
		for b: String in kl:
			if not BI.has(b): continue
			var q: Array = kl[b]; var o: Array[Quaternion] = []
			for k in q.size() / 4: o.append(Quaternion(q[k * 4], q[k * 4 + 1], q[k * 4 + 2], q[k * 4 + 3]).normalized())
			t[BI[b]] = o
		KL[c] = {d = float(SK.clips[c].d), t = t}
var ersatz := ""; var farbe := Color.WHITE; var skin_id := ""; var hacke_id := ""; var gleiter_id := ""
func _init(f_ := Color.WHITE, skin_ := "", hacke_ := "", gleiter_ := "") -> void:
	farbe = f_; hacke_id = hacke_; gleiter_id = gleiter_; skelett(); RP = RP0; add_child(sk); var n := PAR.size()
	for i in n: sk.add_bone(SK.bones[i][0])
	for i in n:
		if PAR[i] >= 0: sk.set_bone_parent(i, PAR[i])
		sk.set_bone_rest(i, Transform3D(Basis(RQ[i]), RP[i])); sk.set_bone_pose_position(i, RP[i]); sk.set_bone_pose_rotation(i, RQ[i])
	var skin := sk.create_skin_from_rest_transforms(); lr.resize(n); gp.resize(n); gq.resize(n)
	for e: Array in [[m1, "soldat", 0.0, 22.0], [m2, "soldat_fern", 22.0, 260.0]]:
		var mi: MeshInstance3D = e[0]; mi.skin = skin; mi.visibility_range_begin = e[2]; mi.visibility_range_end = e[3]; mi.custom_aabb = AABB(Vector3(-1.5, -.5, -1.5), Vector3(3, 3.2, 3)); sk.add_child(mi); mi.skeleton = NodePath("..")
	kleide(skin_)
	add_child(waffe); waffe.visibility_range_end = 120; add_child(ruecken); ruecken.visibility_range_end = 45
static var RPS := {} # Modell -> Knochenlagen
var RP: Array[Vector3] = []
func knochen(id: String) -> void: # gescannte Soldaten haben echte Körpermaße, die übrigen Skins das alte Skelett
	if not RPS.has(id):
		var l: Array[Vector3] = RP0; var p := "res://teile/%s.json" % id
		if FileAccess.file_exists(p): l = []; for q: Array in JSON.parse_string(FileAccess.get_file_as_string(p)): l.append(Vector3(q[0], q[1], q[2]))
		RPS[id] = l
	var neu: Array[Vector3] = RPS[id]; if neu == RP and m1.skin: return
	RP = neu; for i in RP.size(): sk.set_bone_rest(i, Transform3D(Basis(RQ[i]), RP[i])); sk.set_bone_pose_position(i, RP[i])
	var bind := sk.create_skin_from_rest_transforms(); m1.skin = bind; m2.skin = bind
func kleide(id: String) -> void: Skins.anwenden(self, id) # "" ist der Rekrut
func geraet(h: String, g: String) -> void: # Hacke und Gleiter wechseln
	if h != hacke_id:
		hacke_id = h
		if w_art == "hacke": waffe.mesh = netz_fuer("hacke")
	if g != gleiter_id:
		gleiter_id = g
		if schirm: schirm.queue_free(); schirm = null; offen = false
static func teil(id: String) -> Mesh: # eigenes Modell (Skin, Hacke, Gleiter, Waffe)
	if NM.has(id): return NM[id]
	var roh := FileAccess.get_file_as_bytes("res://teile/%s.dat" % id); var d := roh.slice(4).decompress(roh.decode_s32(0), FileAccess.COMPRESSION_DEFLATE); var nv := d.decode_s32(0); var ni := d.decode_s32(4); var hs := d.decode_s32(8); var o := 12; var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_NORMAL] = d.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_TANGENT] = d.slice(o, o + nv * 16).to_float32_array(); o += nv * 16; a[Mesh.ARRAY_TEX_UV] = d.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8; a[Mesh.ARRAY_INDEX] = d.slice(o, o + ni * 4).to_int32_array(); o += ni * 4
	if hs: a[Mesh.ARRAY_BONES] = d.slice(o, o + nv * 16).to_int32_array(); o += nv * 16; a[Mesh.ARRAY_WEIGHTS] = d.slice(o, o + nv * 16).to_float32_array()
	var am := _mit_ruhe(a); NM[id] = am
	if not hs: am.surface_set_material(0, Skins.material(id))
	return am
func nimm(n: String) -> void:
	if n == ziel_art: return
	ziel_art = n; laden = 0
	if w_art == "": w_art = n; waffe.mesh = netz_fuer(n); return
	wechsel = maxf(wechsel, .55) if wechsel > 0 else 1.0
var ziel_art := ""; var wechsel := 0.0; var pump := 0.0; var ruecken := MeshInstance3D.new(); var ruecken_art := "" # Waffe auf dem Rücken
const WZEIT := .38
func _wechseln(dt: float) -> void: # erste Hälfte: alte Waffe wegstecken, zweite: neue ziehen und anlegen
	pump = maxf(0, pump - dt * 2.6); if wechsel <= 0: return
	var vor := wechsel; wechsel = maxf(0, wechsel - dt / WZEIT)
	if vor > .5 and wechsel <= .5 or w_art != ziel_art and wechsel <= .5: w_art = ziel_art; waffe.mesh = netz_fuer(w_art)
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
func _tragen(_sichtbar: bool) -> void: ruecken.visible = false # nur die Waffe in der Hand ist zu sehen
func hell(l: float) -> void: # Raumlicht auf die Figur
	licht = lerpf(licht, l, .12); Skins.beleuchten(self, licht)
func fk_ab(a: int, b: int) -> void: # nur die Knochen a bis b nachrechnen (Eltern stehen immer davor)
	for i in range(a, b): var p := PAR[i]; gq[i] = gq[p] * lr[i]; gp[i] = gp[p] + gq[p] * RP[i]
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
	if G.qual == 0 and e > 400: alle += 1
	if e > 130 and e < 900 and dt < .02: alle = 2 # ab 11 m genügen 30 Haltungen je Sekunde
	if dt < .011 and e > 60: alle *= 2 # bei hoher Bildrate rechnen entfernte Figuren jedes zweite Bild
	if e > 90 and kam and not kam.is_position_in_frustum(global_position + Vector3(0, 1, 0)): alle = maxi(alle, 6) # hinter der Kamera bleibt nur der Schatten
	if not _neu and _takt % alle: return # die allererste Haltung wird immer gerechnet, sonst steht die Figur einige Bilder lang in der T-Pose
	dt = _hist; _hist = 0; _dt = dt; if e > 62500 and not _neu: return
	var v := global_basis.inverse() * tempo; var sp := Vector2(v.x, v.z).length(); var g: float = smoothstep(.2, 1.6, sp) * (1.0 if am_boden else .3); geh = lerpf(geh, g, minf(1, dt * 10)); renn = lerpf(renn, smoothstep(2.6, 5.2, sp), minf(1, dt * 8)); phase += dt * sp * lerpf(.68, .335, renn) * (1.0 - .85 * sprung) * (-1.0 if v.z > .3 and sp > .3 else 1.0); rueck = maxf(0, rueck - dt * 9); schlag = maxf(0, schlag - dt / HDAUER); bereit = maxf(.8 if rueck > .55 else 0.0, bereit - dt)
	_wechseln(dt); _uhr += dt; var hal := {}; pv += ((kurve - pend) * 16.0 - pv * 2.6) * minf(dt, .05); pend += pv * minf(dt, .05); var vz := clampf(-v.z / 14.0, -1, 1); pzv += ((vz - pendz) * 12.0 - pzv * 2.4) * minf(dt, .05); pendz += pzv * minf(dt, .05); pendv = (pendz - vz) * .8; _federn(dt)
	if tanz != "": hal = Tanz.pose(tanz, _uhr - tanz_ab)
	elif gleit > .9: hal = Tanz.haengen(_uhr, (pend - kurve) * .9, pendv, clampf(-v.z / 14.0, 0, 1), _uhr - luft_ab)
	elif not am_boden: hal = Tanz.fallen(_uhr, sturz, kurve, _uhr - luft_ab)
	var art := "s" if sitz.size() else tanz if tanz != "" else ("g" if gleit > .9 else ("f" if not am_boden else ""))
	if _neu: _neu = false; _hart = art; luft_ab = _uhr - (1.0 if art == "f" else 0.0) # taucht schon fliegend oder sitzend auf: nichts, wovon man überblenden könnte
	if art != _hart: _hart = art; luft_ab = _uhr; _von = lr.duplicate(); _vonw = _wurzel; _ueb = 1.0
	_ueb = maxf(0, _ueb - dt / (.28 if tanz != "" or am_boden else .45))
	if sitz.size(): _frei = true; _sitzen(); waffe.visible = false; ruecken.visible = false; _setzen(); return
	if _frei and hal.is_empty(): # Hände waren am Lenker, an der Stange oder beim Tanz: Waffe wieder vom Rücken ziehen statt einblenden
		_frei = false; w_art = ziel_art
		if w_art != "": waffe.mesh = netz_fuer(w_art); wechsel = .5
	if hal.size():
		_frei = true
		_haltung(hal); waffe.visible = false; ruecken.visible = false; _setzen(); return
	var dk := ducken; ducken = maxf(ducken, _feder); var hl: Array = _hieb_lage() if w_art == "hacke" else RUHE; ducken = maxf(ducken, float(hl[4]))
	var I: Dictionary = KL.Idle; var W: Dictionary = KL.Walk; var R: Dictionary = KL.Run; var ti: float = Time.get_ticks_msec() * .001 / float(I.d) + float(get_instance_id() % 97) * .1
	for i in PAR.size(): # nur die Abläufe abtasten, die gerade zählen
		var q := RQ[i]
		if geh < .99: q = probe(I, ti, i)
		if geh > .01:
			var l := probe(R, phase, i) if renn > .99 else probe(W, phase, i)
			if renn > .01 and renn <= .99: l = l.slerp(probe(R, phase, i), renn)
			q = q.slerp(l, geh) if geh < .99 else l
		if _ruhig[i] and geh > .01: q = q.slerp(RQ[i].slerp(q, .24), geh) # beide Hände halten die Waffe: Rumpf und Kopf bleiben ruhig, nur die Beine rennen
		if i == 0 and sprung > .01: q = q.slerp(RQ[0], sprung * .85) # im Sprung zeigt die Hüfte nach vorn
		lr[i] = q
	var hoc := ducken * .40; _wurzel = Vector3(0, -hoc - _hub, -.04 * renn * geh + .05 * ducken); var h: int = BI.Hips
	# Hüfte folgt der Laufrichtung, Oberkörper bleibt am Ziel
	var lauf := 0.0
	if sp > .4: var vv := v if v.z < .3 else -v; lauf = clampf(atan2(-vv.x, -vv.z), -1.0, 1.0)
	ax = lerpf(ax, lauf * geh, minf(1, dt * 9)); var stand := (1 - geh) * anlegen * (1 - gleit) * .38 * (1 - sprung); fk(); dreh(h, Quaternion(Vector3.UP, ax - stand)); fk()
	if geh > .3 and renn > .3: _ausgreifen(renn * geh * (1 - sprung))
	if ducken > .01 or gleit > .01 or stand > .05: _beine(stand)
	_aufsetzen(dt)
	abs_t += dt; if sprung > .01: _sprungbeine()
	var dy := -.52 * anlegen * (1 - schlag * .5) - ax + stand if w_art != "hacke" else -ax + stand; var s1: int = BI.Spine; var s2: int = BI.Spine1; var s3: int = BI.Spine2
	if gleit > .5: dy = 0
	var kd := dy + ax - stand # nur die Drehung zum Anschlag gleicht der Kopf aus, sonst schaut er beim Seitwärtslaufen weg
	var beuge := 0.0
	if w_art == "hacke" and schlag > 0: dy += hl[2]; kd += hl[2]; beuge = hl[3]
	for i: int in [s1, s2, s3]: dreh(i, Quaternion(Vector3.UP, dy / 3.0)); fk_ab(i, 7)
	var nq := Quaternion(Vector3.RIGHT, (neig * .85 - .10 * anlegen - .20 * renn * geh - .05 * geh - .24 * ducken * (1 - zielen * .6) - .12 * sprung + beuge) / 3.0 * (1 - gleit)); for i: int in [s1, s2, s3]: dreh(i, nq); fk_ab(i, 7)
	dreh(BI.Neck, Quaternion(Vector3.UP, -kd * .45) * Quaternion(Vector3.RIGHT, .09 * renn * geh)); fk_ab(4, 7); dreh(BI.Head, Quaternion(Vector3.UP, -kd * .5) * Quaternion(Vector3.RIGHT, .16 * anlegen * zielen + .10 * renn * geh)); fk_ab(1, 15); _kopf_gerade()
	if gleit > .5: _haengen()
	elif w_art == "hacke": _hacke()
	elif w_art != "": _halten()
	else: waffe.visible = false
	_tragen(gleit < .5)
	_setzen(); ducken = dk
var sprung := 0.0; var vy := 0.0; var bein := 1.0; var abs_t := 9.0 # Haltung in der Luft
func absprung() -> void: bein = -bein; abs_t = 0.0
var pend := 0.0; var pv := 0.0; var pendz := 0.0; var pzv := 0.0; var pendv := 0.0; var luft_ab := 0.0; var landung := 0.0 # Pendel am Gleiter, Abfedern beim Aufsetzen
var _neu := true; var _frei := false; var bereit := 0.0 # bereit: nach einem Schuss bleibt die Waffe auch im Rennen kurz oben
var tanz := ""; var tanz_ab := 0.0; var _uhr := 0.0; var kurve := 0.0; var sturz := 0.0; var _hart := ""; var _von: Array[Quaternion] = []; var _vonw := Vector3.ZERO; var _ueb := 0.0
func tanze(n: String) -> void: tanz = n; tanz_ab = _uhr
const GELENK := 26.0; static var _glieder: Array[int] = []; var _letzt: Array[Quaternion] = []; var _dt := .016 # höchstens rund 1500 Grad je Sekunde
func _setzen() -> void: # Haltung übernehmen, beim Wechsel weich überblenden
	var g := smoothstep(0.0, 1.0, _ueb); if g > 0 and _von.size() == lr.size(): for i in lr.size(): lr[i] = lr[i].slerp(_von[i], g)
	if g > 0: _wurzel = _wurzel.lerp(_vonw, g)
	if _glieder.is_empty(): for S: String in ["Left", "Right"]: for k: String in ["Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot"]: _glieder.append(BI[S + k])
	if _letzt.size(): # kein Gelenk dreht schneller, als ein Mensch kann: verhindert das Umklappen von Händen und Ellbogen
		var mx := _dt * GELENK
		for i in _glieder: var w := _letzt[i].angle_to(lr[i]); if w > mx: lr[i] = _letzt[i].slerp(lr[i], mx / w)
	_letzt = lr.duplicate()
	for i in PAR.size(): sk.set_bone_pose_rotation(i, lr[i])
	sk.set_bone_pose_position(0, RP[0] + _wurzel)
static func _q(e: Vector3) -> Quaternion: return Quaternion(Vector3.UP, deg_to_rad(e.x)) * Quaternion(Vector3.RIGHT, -deg_to_rad(e.y)) * Quaternion(Vector3.BACK, deg_to_rad(e.z))
func _haltung(p: Dictionary) -> void:
	_ruhe(); var W: Transform3D = p.w; var mi := Vector3(0, 1.0, 0); var R := Transform3D(W.basis, W.origin + mi - W.basis * mi); var rq := W.basis.get_rotation_quaternion()
	for i in PAR.size(): lr[i] = RQ[i]
	var hue: Vector3 = R * (RP[0] + (p.h as Vector3)); _wurzel = hue - RP[0]; fk(); dreh(0, rq * _q(p.hr)); fk()
	var bq := (rq * Quaternion.IDENTITY.slerp(_q(p.b), .34) * rq.inverse()).normalized(); for i: int in [BI.Spine, BI.Spine1, BI.Spine2]: dreh(i, bq); fk()
	var kq := (rq * Quaternion.IDENTITY.slerp(_q(p.k), .5) * rq.inverse()).normalized(); for i: int in [BI.Neck, BI.Head]: dreh(i, kq); fk()
	if p.has("stange"): # Gleiter: der Körper rückt nach, bis beide Fäuste die Stange umschließen
		for n in 8:
			var fehl := Vector3.ZERO
			for S: String in ["Left", "Right"]: var gf := _stangengriff(S); var v := _gelenk(Transform3D.IDENTITY, gf[0], gf[1], gf[2]) - gp[BI[S + "Arm"]]; var zu := v.length() - _armlang(S); if zu > 0: fehl += v.normalized() * zu * .5
			if fehl.length() < .002: break
			_wurzel += fehl * 1.1; hue += fehl * 1.1; fk()
	for S: String in ["Left", "Right"]:
		var li := S == "Left"; var sx := -1.0 if li else 1.0; var ha: Vector3 = R * (p.l if li else p.r as Vector3); var heb := smoothstep(1.45, 1.95, ((p.l if li else p.r) as Vector3).y) # Schulter hebt sich mit dem Arm
		if heb > .01: dreh(BI[S + "Shoulder"], rq * Quaternion(Vector3.BACK, sx * .38 * heb) * rq.inverse()); fk()
		var A: int = BI[S + "Arm"]; var U: int = BI[S + "ForeArm"]; var Hd: int = BI[S + "Hand"]
		if p.has("stange"): var gf := _stangengriff(S); _greif(S, Transform3D.IDENTITY, gf[0], gf[1], gf[2], Vector3(sx, -.35, .05)); _bein(p, S, li, R, rq, W); continue
		ik(A, U, Hd, ha, W.basis * (p.lp if li else p.rp as Vector3)); var fi := (gp[Hd] - gp[U]).normalized(); var ob := (gp[U] - gp[A]).normalized(); var au := fi.cross(ob); if au.length() < .12: au = W.basis * Vector3(sx, 0, .3)
		if p.has("flach"): _hand(S, W.basis * Vector3(0, 0, -1), Vector3.UP)
		else: var rk := (au.normalized() * (-1.0 if au.dot(W.basis * Vector3(sx, .3, 0)) < 0 else 1.0)); _hand(S, fi, rk)
		_bein(p, S, li, R, rq, W)
func _stangengriff(S: String) -> Array: # [Ort, Fingerrichtung, Handrücken]: Obergriff, Daumen innen
	var o := Vector3(-.27 if S == "Left" else .27, STANGE - .39, .02); var f := o - gp[BI[S + "Arm"]]; f.x = 0; f = f.normalized(); return [o, f, Vector3(0, -f.z, f.y)]
func _bein(p: Dictionary, S: String, li: bool, R: Transform3D, rq: Quaternion, W: Transform3D) -> void:
	var fz: Vector3 = p.lf if li else p.rf; var o: int = BI[S + "UpLeg"]; var u: int = BI[S + "Leg"]; var fu: int = BI[S + "Foot"]; var gi: float = p.ly if li else p.ry; var ti: float = p.get("lt" if li else "rt", 0.0); var yq := Quaternion(Vector3.UP, deg_to_rad(gi)); var kipp := deg_to_rad(ti)
	var kn := R * (fz + Vector3(0, .1525, 0) + yq * Vector3(0, .125 * sin(maxf(kipp, 0)), -.10 * (1 - cos(kipp)))); ik(o, u, fu, kn, W.basis * (yq * Vector3(0, .25, -1))); gq[fu] = rq * yq * Quaternion(Vector3.RIGHT, -kipp) * GR[fu]; lr[fu] = (gq[u].inverse() * gq[fu]).normalized()
static var _ruhig: Array[bool] = []
func _kopf_gerade() -> void: # Blick zum Ziel, ohne seitlich zu kippen
	_ruhe(); var i: int = BI.Head; var q := Quaternion(Vector3.RIGHT, neig * .75 - .06 * renn * geh - .10 * _feder) * GR[i]; gq[i] = gq[i].slerp(q, .85); lr[i] = (gq[PAR[i]].inverse() * gq[i]).normalized()
var _hub := 0.0; var _feder := 0.0; var _fkraft := 0.0; var _fzeit := 9.0; var _land_alt := 0.0
func _federn(dt: float) -> void: # Aufsetzen: in 70 ms in die Knie, dann weich wieder hoch. Normaler Sprung nur leicht, hoher Fall tief
	if landung > _land_alt: _fkraft = landung; _fzeit = 0
	landung = maxf(0, landung - dt * 2.4); _land_alt = landung; _fzeit += dt; if _fzeit > .6: _feder = 0; return
	_feder = _fkraft * _fkraft * (1.0 - .35 * geh) * (sin(_fzeit / .07 * PI * .5) if _fzeit < .07 else smoothstep(.42, .07, _fzeit))
func _ausgreifen(f: float) -> void: # Sprint: längere Schritte statt schnellerem Trippeln
	for S: String in ["Left", "Right"]: var o: int = BI[S + "UpLeg"]; var v: Vector3 = gp[BI[S + "Leg"]] - gp[o]; var ri := Vector3(-sin(ax), 0, -cos(ax)); dreh(o, Quaternion(ri.cross(Vector3.UP).normalized(), .16 * f * atan2(v.dot(ri), -v.y)))
	fk_ab(15, PAR.size())
func _aufsetzen(dt: float) -> void: # der tiefere Fuß steht auf dem Boden; die Hüfte wippt dadurch von selbst im Schritt
	var t := 9.0; for S: String in ["Left", "Right"]: t = minf(t, minf(gp[BI[S + "ToeBase"]].y - .035, gp[BI[S + "Foot"]].y - .152))
	var soll := clampf(_hub + t, -.06, .24) * geh * (1.0 - sprung); var d := (soll - _hub) * minf(1, dt * 22); _hub += d; _wurzel.y -= d; for i in gp.size(): gp[i].y -= d
func _sprungbeine() -> void: # Absprung: aus dem Lauf zieht ein Knie hoch und das andere Bein streckt nach, aus dem Stand beide leicht an; im Fallen greifen die Füße nach dem Boden
	_ruhe(); var f := smoothstep(2.0, -6.0, vy); var w := Quaternion(Vector3.UP, ax)
	for s: float in [-1.0, 1.0]:
		var S := "Left" if s < 0 else "Right"; var o: int = BI[S + "UpLeg"]; var u: int = BI[S + "Leg"]; var fu: int = BI[S + "Foot"]; var vorn := s == bein
		var auf := Vector3(s * .12, .32 if vorn else .24, -.04 if vorn else .16).lerp(Vector3(s * .11, .50, -.24) if vorn else Vector3(s * .11, .30, .42), geh); var ab := Vector3(s * .14, .20, -.10 if vorn else .06).lerp(Vector3(s * .12, .20, -.26) if vorn else Vector3(s * .12, .32, .20), geh)
		var ziel := w * auf.lerp(ab, f); var qf := gq[fu]; ik(o, u, fu, gp[fu].lerp(ziel, sprung), w * Vector3(s * .10, .1, -1)); var fw := lerpf(-.10 if vorn else lerpf(-.45, -.95, geh), .10 if vorn else -.25, f)
		gq[fu] = qf.slerp(w * Quaternion(Vector3.RIGHT, fw) * GR[fu], sprung); lr[fu] = (gq[u].inverse() * gq[fu]).normalized()
	fk_ab(15, PAR.size())
func _beine(stand: float) -> void: # Füße auf den Boden, Knie nach vorn
	for s: float in [-1.0, 1.0]:
		var S := "Left" if s < 0 else "Right"; var o: int = BI[S + "UpLeg"]; var u: int = BI[S + "Leg"]; var f: int = BI[S + "Foot"]; var z := gp[f] + Vector3(0, ducken * .40, 0)
		z = z.lerp(Vector3(s * .17, .15, .20 * s - .02 + ducken * (.12 * s)), (1 - geh) * maxf(ducken, stand * 2.4) * (1 - gleit)); if gleit > .5: z = Vector3(s * .13, .34, .30 + s * .05)
		var qf := gq[f]; ik(o, u, f, z, Vector3(s * .25, 0, -1)); var dq := Quaternion(Vector3.UP, -s * .22 - stand * .4) * Quaternion(Vector3.RIGHT, .5 * gleit); gq[f] = dq * qf; lr[f] = gq[u].inverse() * gq[f]
	fk_ab(15, PAR.size())
func _hand(S: String, finger: Vector3, ruecken: Vector3) -> void: # Handachsen ausrichten
	var i: int = BI[S + "Hand"]; var s := -1.0 if S == "Left" else 1.0; var z := (Vector3(s, 0, 0)).cross(Vector3.UP); var y := (ruecken - finger * ruecken.dot(finger)).normalized(); var q := Basis(finger, y, finger.cross(y)) * Basis(Vector3(s, 0, 0), Vector3.UP, z).inverse(); gq[i] = q.get_rotation_quaternion() * GR[i]; lr[i] = gq[PAR[i]].inverse() * gq[i]
static var GR: Array[Quaternion] = []
static func _ruhe() -> void:
	if GR.size(): return
	for i in PAR.size(): GR.append(RQ[i] if PAR[i] < 0 else GR[PAR[i]] * RQ[i])
const FAUST := Vector2(.098, .021) # Mitte der hohlen Faust: so weit vor dem Handgelenk und unter dem Handrücken
func _gelenk(tr: Transform3D, griff: Vector3, finger: Vector3, ruecken: Vector3) -> Vector3: return tr * griff - (tr.basis * finger).normalized() * FAUST.x + (tr.basis * ruecken).normalized() * FAUST.y
func _armlang(S: String) -> float: return RP[BI[S + "ForeArm"]].length() + RP[BI[S + "Hand"]].length() - .012
func _heran(tr: Transform3D, greifer: Array) -> Transform3D: # Gegenstand so weit an den Körper holen, dass jede Hand ihn wirklich fassen kann. greifer: [[Seite, Griff, Finger, Handrücken]]
	for n in 10:
		var fehl := Vector3.ZERO
		for h: Array in greifer: var v := _gelenk(tr, h[1], h[2], h[3]) - gp[BI[h[0] + "Arm"]]; var zu := v.length() - _armlang(h[0]); if zu > 0: fehl -= v.normalized() * zu
		if fehl.length() < .002: break
		tr.origin += fehl * .8
	return tr
func _faust(S: String, tr: Transform3D, griff: Vector3) -> float: # Abstand der Faustmitte zum Griff, für die Prüfung
	var i: int = BI[S + "Hand"]; var s := -1.0 if S == "Left" else 1.0; var q := gq[i] * GR[i].inverse(); return (gp[i] + q * Vector3(s, 0, 0) * FAUST.x - q * Vector3.UP * FAUST.y).distance_to(tr * griff)
var fasst := {} # letzte Griffpunkte je Hand: [Lage, Punkt]
func _greif(S: String, tr: Transform3D, griff: Vector3, finger: Vector3, ruecken: Vector3, pol: Vector3) -> void:
	_ruhe(); var F := (tr.basis * finger).normalized(); var R := (tr.basis * ruecken).normalized(); fasst[S] = [tr, griff]; var hg := _gelenk(tr, griff, finger, ruecken); ik(BI[S + "Arm"], BI[S + "ForeArm"], BI[S + "Hand"], hg, pol); _hand(S, F, R)
const GRIFF := {gewehr = [Vector3(0, -.035, .034), Vector3(0, .052, -.175), .0, 1.0], flinte = [Vector3(0, .03, .085), Vector3(0, .040, -.23), .0, 1.0], smg = [Vector3(0, -.032, .032), Vector3(0, .012, -.180), .0, 1.0], praezision = [Vector3(0, -.030, .030), Vector3(0, .026, -.250), .0, 1.0], pistole = [Vector3(0, -.03, .02), Vector3(0, -.05, .0), .0, 1.0]}
func _halten() -> void:
	waffe.visible = true; var g: Array = GRIFF.get(w_art, GRIFF.gewehr); var bs := Basis(Vector3.RIGHT, neig)
	var sch := gp[BI.RightArm]; var hal := gp[BI.Neck]; var pi := w_art == "pistole"
	# Anschlag: Schaft in der Schulter, Visier vor dem Auge; gesenkt beim Rennen
	var ziel := Vector3(lerpf(.115, .085, zielen), hal.y + lerpf(-.075, .0, zielen), hal.z - .33 - (.12 if pi else 0.0)); ziel += bs * Vector3(0, 0, .035 * rueck) + (bs * Vector3(0, 0, -.10) - Vector3(0, 0, -.10)) * 1.0; ziel.y += neig * .06
	var tr := Transform3D(bs * Basis(Vector3.UP, .02) * Basis(Vector3.RIGHT, .03 * rueck), ziel); var tief := maxf(renn * geh * (1 - zielen) * (1.0 - smoothstep(0.0, .35, bereit)), 1 - anlegen) * (1.0 if ducken < .5 else .5)
	if tief > .02: var t2 := Transform3D(Basis(Vector3.UP, .62) * Basis(Vector3.RIGHT, -.42), Vector3(.13, hal.y - .26, hal.z - .30)); tr = tr.interpolate_with(t2, tief)
	if laden > 0: var l := sin(clampf(laden, 0, 1) * PI); tr = tr * Transform3D(Basis(Vector3.BACK, -.35 * l) * Basis(Vector3.RIGHT, .22 * l), Vector3(0, -.05 * l, 0))
	_ruhe(); if _zug() <= 0 and laden <= 0: tr = _heran(tr, [["Right", g[0], Vector3(0, .1, -1), Vector3(1, .0, 0)], ["Left", g[1], Vector3(.2, .1, -1) if pi else Vector3(.80, .40, -.45), Vector3(-1, 0, 0) if pi else Vector3(.12, -1, -.05)]])
	tr = _ziehen(tr); waffe.transform = tr * _korr(); _greif("Right", tr, g[0], Vector3(0, .1, -1), Vector3(1, .0, 0), Vector3(.75, -1, .25)); var gl: Vector3 = g[1]; if pump > 0 and w_art == "flinte": gl.z += .10 * sin(clampf(pump * 1.6, 0, 1) * PI)
	if laden > 0: gl = gl.lerp(Vector3(-.02, -.16, -.08), sin(clampf(laden * 1.3, 0, 1) * PI))
	var zg := _zug()
	if zg > .12: # freie Hand löst sich und hilft beim Ziehen am Riemen
		_ruhe(); var hier := (tr * gl).lerp(Vector3(-.13, gp[BI.Neck].y - .22, gp[BI.Neck].z - .27), smoothstep(.12, .6, zg)); ik(BI.LeftArm, BI.LeftForeArm, BI.LeftHand, hier, Vector3(-.75, -1, .1)); _hand("Left", Vector3(.75, .55, -.35).normalized(), Vector3(-.2, .3, -1)); return
	if pi: _greif("Left", tr, gl, Vector3(.2, .1, -1), Vector3(-1, 0, 0), Vector3(-.75, -1, .2))
	else: _greif("Left", tr, gl, Vector3(.80, .40, -.45), Vector3(.12, -1, -.05), Vector3(-.65, -1, .1))
func _korr() -> Transform3D: return _korr_fuer(w_art)
func _korr_fuer(w: String) -> Transform3D: # Fremdmodelle auf unsere Achsen (Lauf nach -Z, Ursprung am Griff)
	if w == "pistole": return Transform3D(Basis(Vector3.UP, PI * 1.5), Vector3(0, -.12, -.06))
	return Transform3D.IDENTITY
# Hieb: Ausholen über die rechte Schulter, der Kopf der Hacke eilt den Händen nach und schnappt erst kurz vor dem Einschlag durch.
# Lage: [Griffort zum Hals, Stielrichtung, Drehung im Rumpf, Vorbeuge, Knie, Schneidenrichtung, obere Hand am Stiel]
const HDAUER := .86; const OBEN := {h02 = -.015, h06 = .022, h07 = .10, h13 = .10, h16 = .07, h17 = .08, h18 = .11} # höchster Griffpunkt: darüber beginnt Klinge, Parierstange oder Korpus
const RUHE := [Vector3(.17, -.44, -.30), Vector3(.30, .86, -.42), 0.0, 0.0, 0.0, Vector3(-.22, -.75, -.62), 0.0]
var hieb_n := 0; var _h0: Array = RUHE
func hieb() -> void: _h0 = _hieb_lage(); schlag = 1.0; hieb_n += 1
static func _misch(a: Array, b: Array, f: float) -> Array: return [(a[0] as Vector3).lerp(b[0], f), (a[1] as Vector3).normalized().slerp((b[1] as Vector3).normalized(), f), lerpf(a[2], b[2], f), lerpf(a[3], b[3], f), lerpf(a[4], b[4], f), (a[5] as Vector3).normalized().slerp((b[5] as Vector3).normalized(), f), lerpf(a[6], b[6], f)]
func _schwung(arm: float, stiel: float, dr: float, be: float, kn: float, hand: float) -> Array: # Lage auf der Schwungebene; Winkel 0 oben, 1.57 vorn
	var o := Vector3(.36 if hieb_n % 2 else .20, .93, 0).normalized(); var v := Vector3(-.24 if hieb_n % 2 else -.10, -.08, -1).normalized(); v = (v - o * v.dot(o)).normalized()
	return [Vector3(.06, -.21, -.05) + (o * cos(arm) + v * sin(arm)) * .46, o * cos(stiel) + v * sin(stiel), dr, be, kn, v * cos(stiel) - o * sin(stiel), hand]
func _hieb_lage() -> Array:
	if schlag <= 0: return RUHE
	var s := (1.0 - schlag) * HDAUER
	if s < .18: var f := s / .18; return _misch(_h0, _schwung(-.10, -1.30, -.60, .10, .10, 1.0), f * f * (3 - 2 * f)) # ausholen, Gewicht nach hinten
	if s < .28: var f := (s - .18) / .10; return _schwung(lerpf(-.10, 1.42, pow(f, 1.5)), lerpf(-1.30 - .32 * sin(f * PI) * (1 - f), 1.76, pow(f, 2.5)), lerpf(-.60, .40, pow(f, 1.2)), lerpf(.10, -.40, f), lerpf(.10, .46, f * f), 1 - f) # Schlag
	if s < .34: var f := (s - .28) / .06; return _schwung(1.42 + .08 * f, 1.76 + .10 * f + .035 * sin(f * 19.0) * (1 - f), .42, -.42, .46, 0.0) # sitzt fest, zittert nach
	if s < .47: var f := (s - .34) / .13; f = f * f * (3 - 2 * f); return _schwung(lerpf(1.50, 1.16, f), lerpf(1.86, 1.22, f), lerpf(.42, .24, f), lerpf(-.42, -.20, f), lerpf(.46, .16, f), 0.0) # herausziehen
	var f := (s - .47) / (HDAUER - .47); return _misch(_schwung(1.16, 1.22, .24, -.20, .16, 0.0), RUHE, f * f * (3 - 2 * f))
var sitz := {}; var kopf_g := 0.0; var kopf_n := 0.0 # Sitzhaltung im Fahrzeug: h Hüfte, f Fuß, g Griff rechts, links Griff links, b Vorbeuge; alles relativ zur Sitzmitte
func _sitzen() -> void:
	_ruhe(); for i in PAR.size(): lr[i] = RQ[i]
	_wurzel = Vector3(0, (sitz.h as Vector3).y, (sitz.h as Vector3).z) - RP[0]; fk(); var be: float = sitz.b
	for n in 6: # Oberkörper beugt sich so weit vor, bis die Hände ihre Griffe erreichen
		for i in PAR.size(): lr[i] = RQ[i]
		fk(); for i: int in [BI.Spine, BI.Spine1, BI.Spine2]: dreh(i, Quaternion(Vector3.RIGHT, -be / 3.0)); fk()
		if not sitz.has("g"): break
		var fehl := 0.0; for S: String in ["Left", "Right"]: var g := _sitzgriff(S); fehl = maxf(fehl, _gelenk(Transform3D.IDENTITY, g[0], g[1], g[2]).distance_to(gp[BI[S + "Arm"]]) - _armlang(S))
		if fehl < .004: break
		be += fehl * 2.4
	dreh(BI.Neck, Quaternion(Vector3.UP, kopf_g * .45) * Quaternion(Vector3.RIGHT, be * .45 + kopf_n * .3)); fk(); dreh(BI.Head, Quaternion(Vector3.UP, kopf_g * .55) * Quaternion(Vector3.RIGHT, be * .4 + kopf_n * .4)); fk()
	for S: String in ["Left", "Right"]:
		var sx := -1.0 if S == "Left" else 1.0; var fz: Vector3 = sitz.f; var o: int = BI[S + "UpLeg"]; var u: int = BI[S + "Leg"]; var fu: int = BI[S + "Foot"]; ik(o, u, fu, Vector3(sx * fz.x, fz.y + .1525, fz.z), Vector3(sx * .35, 1.0, -.7)); gq[fu] = Quaternion(Vector3.UP, -sx * .12) * GR[fu]; lr[fu] = (gq[u].inverse() * gq[fu]).normalized(); fk()
	for S: String in ["Left", "Right"]:
		var g := _sitzgriff(S); var sx := -1.0 if S == "Left" else 1.0; _greif(S, Transform3D.IDENTITY, g[0], g[1], g[2], Vector3(sx * .8, -.6, .35)); fk()
func _sitzgriff(S: String) -> Array:
	var sx := -1.0 if S == "Left" else 1.0
	if S == "Left" and sitz.has("links"): return sitz.links
	if sitz.has("g"): var g: Array = sitz.g; return g if sx > 0 or sitz.has("links") else [(g[0] as Vector3) * Vector3(-1, 1, 1), (g[1] as Vector3) * Vector3(-1, 1, 1), (g[2] as Vector3) * Vector3(-1, 1, 1)]
	var kn: Vector3 = gp[BI[S + "Leg"]]; return [kn + Vector3(0, .095, .13), Vector3(-sx * .15, -.25, -1), Vector3(sx * .2, 1, -.25)] # Hände ruhen auf den Oberschenkeln
func _hacke() -> void:
	waffe.visible = true; var hal := gp[BI.Neck]; var q := _hieb_lage(); var s := (1.0 - schlag) * HDAUER; var frei_ := 1.0 if schlag <= 0 else smoothstep(.55, HDAUER, s); var wipp := sin(phase * TAU * 2) * .018 * geh * frei_; var quer := sin(phase * TAU) * .03 * geh * frei_
	var u: Vector3 = (q[1] as Vector3 + Vector3(quer * 1.5, 0, -.35 * renn * geh * frei_)).normalized(); var o := hal + (q[0] as Vector3) + Vector3(quer, wipp - .05 * renn * geh * frei_, 0); var sch: Vector3 = q[5]; var z := -(sch - u * sch.dot(u)).normalized(); var x := u.cross(z).normalized()
	var ob := minf(.02 + .15 * float(q[6]), OBEN.get(hacke_id, .17)); var un := minf(-.21, ob - .115) if ob > -.12 else -.21; _ruhe(); var tr := Transform3D(Basis(x, u, z), o)
	if _zug() <= 0: tr = _heran(tr, [["Right", Vector3(0, ob, 0), Vector3(-.25, 0, -1), Vector3(1, 0, -.2)], ["Left", Vector3(0, un, 0), Vector3(.4, 0, -1), Vector3(-1, 0, -.3)]])
	tr = _ziehen(tr); waffe.transform = tr; _greif("Right", tr, Vector3(0, ob, 0), Vector3(-.25, 0, -1), Vector3(1, 0, -.2), Vector3(.9, -.9, .25)); _greif("Left", tr, Vector3(0, un, 0), Vector3(.4, 0, -1), Vector3(-1, 0, -.3), Vector3(-.9, -.9, .25))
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
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var m := StandardMaterial3D.new(); m.albedo_color = Color(.22, .23, .17); m.emission_enabled = true; m.emission = Color(.045, .047, .034); m.vertex_color_use_as_albedo = true; m.roughness = .8; m.metallic_specular = .3; m.cull_mode = BaseMaterial3D.CULL_DISABLED; am.surface_set_material(0, m)
	var b2 := Bauer.new(); b2.ton = Color(1, 1, 1)
	for k in range(0, K + 1): # Rippen vorn offen, Leinen
		var u := -1.0 + 2.0 * k / K; var s := -1.0 if u < 0 else 1.0; var o: Vector3 = P.call(u, .0, false); var un: Vector3 = P.call(u, .0, true); b2.balken("draht", o, un, .02)
		if k % 2 == 0 or k == K:
			for w: float in [.06, .42, .85]: b2.balken("draht", P.call(u, w, true), Vector3(s * .34, 2.385, .02), .009)
	b2.rohr("metall", Vector3(-.385, 2.383, .02), Vector3(.385, 2.383, .02), .019, .019, 10, true) # Griffstange, am selben Ort wie bei allen anderen Gleitern
	for s: float in [-1.0, 1.0]: b2.rohr("dunkel", Vector3(s * .19, 2.383, .02), Vector3(s * .35, 2.383, .02), .025, .025, 10, true)
	var bn := b2.netz(); for i in bn.get_surface_count(): am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bn.surface_get_arrays(i)); am.surface_set_material(am.get_surface_count() - 1, bn.surface_get_material(i))
	return am
func _schirmnetz() -> Mesh:
	if gleiter_id != "" and Nachlader.da(gleiter_id): return teil(gleiter_id)
	if gleiter_id != "": Nachlader.anfordern(gleiter_id)
	if not NM.has("schirm"): NM["schirm"] = schirmnetz()
	return NM["schirm"]
const STANGE := 2.383 # Höhe der Griffstange in jedem Gleitermodell
func _entfalten(f: float) -> void: # Flügel klappt auf, die Stange bleibt dabei in den Händen
	if schirm == null or not is_instance_valid(schirm): return
	var k := Vector3(lerpf(.74, 1.0, f), lerpf(.32, 1.0, f), lerpf(.35, 1.0, f)); schirm.scale = k; schirm.position = Vector3(0, STANGE - .39 - STANGE * k.y, 0)
var offen := false; var _klapp: Tween
func _abwerfen(f: float) -> void: # Stange loslassen: der Flügel fällt zusammen und weht nach hinten oben weg
	if schirm == null or not is_instance_valid(schirm): return
	_entfalten(1.0 - f); schirm.position += Vector3(0, 1.7 * f, 1.5 * f); schirm.scale *= 1.0 - .75 * f * f
func schirm_auf(an: bool) -> void:
	if an and schirm == null: schirm = MeshInstance3D.new(); schirm.mesh = _schirmnetz(); add_child(schirm); schirm.set_meta("g", gleiter_id); schirm.visible = false # erst unsichtbar, damit auch das erste Öffnen die Stange an die Hände setzt
	if schirm and an != offen:
		offen = an; if _klapp: _klapp.kill()
		_klapp = schirm.create_tween()
		if an: schirm.visible = true; _entfalten(0.0); _klapp.tween_method(_entfalten, 0.0, 1.0, .6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) # aufklappen, kurz überschwingen
		else: _klapp.tween_method(_abwerfen, 0.0, 1.0, .42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); _klapp.tween_callback(schirm.hide)
	gleit = 1.0 if an else 0.0
