class_name Fahrzeug
extends CharacterBody3D
# Quad und Hubschrauber. Wer fährt, rechnet die Bewegung auf seinem Gerät und schickt sie den anderen.
# Quad: vier gefederte Räder, Antrieb und Seitenführung je nach Untergrund. Hubschrauber: Drehzahl, Schub, Neigung nach Beschleunigung.
const ARTEN := {
	quad = {name = "Quad", hp = 400.0, sitze = [ # Sitzlage im Fahrzeug: Hüfte, Füße, Hände [Ort, Finger, Handrücken] für die rechte Seite
		{h = Vector3(0, .96, .26), f = Vector3(.30, .30, -.02), g = [Vector3(.35, 1.062, -.302), Vector3(0, -.3, -1), Vector3(0, 1, -.3)], b = .34},
		{h = Vector3(0, 1.02, .70), f = Vector3(.30, .30, .20), g = [Vector3(.33, .83, .90), Vector3(0, -1, 0), Vector3(1, 0, 0)], b = .10}]},
	kopter = {name = "Hubschrauber", hp = 700.0, sitze = [
		{h = Vector3(-.40, 1.09, -.36), f = Vector3(.13, .64, -.98), g = [Vector3(0, 1.0, -.90), Vector3(-.35, -.1, -1), Vector3(1, .1, -.35)], links = [Vector3(-.27, .97, -.52), Vector3(.1, -.2, -1), Vector3(-1, 0, -.1)], b = .06},
		{h = Vector3(.40, 1.09, -.36), f = Vector3(.13, .64, -.98), b = .02}, {h = Vector3(-.34, 1.09, .96), f = Vector3(.13, .64, .40), b = .02}, {h = Vector3(.34, 1.09, .96), f = Vector3(.13, .64, .40), b = .02}]}}
var nr := 0; var art := "quad"; var sp: Spiel; var sitze: Array = []; var hp := 400.0; var herr := 1 # herr: wessen Gerät rechnet
var gier := 0.0; var hoch := Vector3.UP; var hv := Vector3.ZERO; var lenk := 0.0; var gas := 0.0; var steig := 0.0; var stick := Vector2.ZERO; var bremse := false; var dreh := 0.0; var bild := Node3D.new(); var raeder: Array[Node3D] = []; var rotor: Node3D; var heck: Node3D; var scheibe: MeshInstance3D; var ton := AudioStreamPlayer3D.new(); var roll := 0.0; var am_grund := 0; var ruhe := 0.0; var a_v := Vector3.ZERO; var g0 := Transform3D(); var g1 := Transform3D(); var ziel := Transform3D(); var ziel_v := Vector3.ZERO; var stumm := 9.0; var treff := 0.0; var fed := [0.0, 0.0, 0.0, 0.0]; var gier_v := 0.0
const RAD := [Vector3(-.50, 0, -.66), Vector3(.50, 0, -.66), Vector3(-.50, 0, .66), Vector3(.50, 0, .66)]
func _init(s: Spiel, n: int, a: String, p: Vector3, w: float) -> void:
	sp = s; nr = n; art = a; hp = ARTEN[a].hp; gier = w; position = p; for i in (ARTEN[a].sitze as Array).size(): sitze.append(0)
	collision_layer = 1; collision_mask = 1; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; max_slides = 4; basis = Basis(Vector3.UP, w); g0 = transform; g1 = transform; ziel = transform
func _ready() -> void:
	add_child(bild); bild.top_level = true; var k := MeshInstance3D.new(); k.mesh = Soldat.teil(art); k.scale = Vector3.ONE * (2.0 if art == "quad" else 8.0); k.visibility_range_end = 420 if art == "kopter" else 230; bild.add_child(k)
	if art == "quad":
		_form(Vector3(1.0, .62, 1.75), Vector3(0, .72, 0)); _form(Vector3(1.15, .30, 1.45), Vector3(0, .55, 0))
		for r: Vector3 in RAD:
			var a := Node3D.new(); a.position = r + Vector3(0, .30, 0); bild.add_child(a); var m := MeshInstance3D.new(); m.mesh = Soldat.teil("qrad"); m.scale = Vector3.ONE * 2.0; m.visibility_range_end = 120; if r.x < 0: m.rotation.y = PI
			var d := Node3D.new(); a.add_child(d); d.add_child(m); raeder.append(a)
	else:
		rotor = Node3D.new(); heck = Node3D.new()
		_form(Vector3(1.75, 1.75, 3.9), Vector3(0, 1.28, -.15)); _form(Vector3(2.1, .30, 3.5), Vector3(0, .16, -.05)); _form(Vector3(.5, 1.0, 4.8), Vector3(0, 1.8, 4.6)); var b := Bauer.new(); b.ton = Color(1, 1, 1)
		for i in 3: var w := TAU * i / 3; b.box("dunkel", Basis(Vector3.UP, w) * Vector3(0, 0, -2.35), Vector3(.27, .035, 4.2), Basis(Vector3.UP, w) * Basis(Vector3.BACK, .06), 2); b.box("gold", Basis(Vector3.UP, w) * Vector3(0, .002, -4.3), Vector3(.272, .038, .22), Basis(Vector3.UP, w) * Basis(Vector3.BACK, .06), 2)
		b.rohr("dunkel", Vector3(0, -.10, 0), Vector3(0, .10, 0), .16, .14, 10, true); var rm := MeshInstance3D.new(); rm.mesh = b.netz(); rm.visibility_range_end = 420; rotor.add_child(rm); rotor.position = Vector3(0, 3.02, .16); bild.add_child(rotor)
		var h := Bauer.new(); h.ton = Color(1, 1, 1); for i in 2: h.box("dunkel", Vector3(0, .38 * (1 if i else -1), 0), Vector3(.02, .72, .10), Basis.IDENTITY, 1)
		var hm := MeshInstance3D.new(); hm.mesh = h.netz(); hm.visibility_range_end = 200; heck.add_child(hm); heck.position = Vector3(.32, 2.52, 7.24); bild.add_child(heck)
		var kn := Bauer.new(); kn.ton = Color(1, 1, 1); kn.rohr("dunkel", Vector3(-.67, .66, -.30), Vector3(-.67, 1.0, -.58), .014, .020, 8, true); var km := MeshInstance3D.new(); km.mesh = kn.netz(); km.visibility_range_end = 30; bild.add_child(km) # Hebel links neben dem Piloten
		scheibe = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(9.2, 9.2); scheibe.mesh = pm; var sh := Shader.new(); sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;\nuniform float st=0.;\nvoid fragment(){ vec2 p=(UV-.5)*2.; float r=length(p); float w=atan(p.y,p.x); float s=.6+.4*sin(w*3.+TIME*31.); ALBEDO=mix(vec3(.05),vec3(.75,.58,.2),smoothstep(.91,.93,r)*step(r,.98)); ALPHA=st*(.10+.10*s)*step(r,.985)*smoothstep(.02,.12,r); }"; var sm := ShaderMaterial.new(); sm.shader = sh; scheibe.material_override = sm; scheibe.position = rotor.position; scheibe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; scheibe.visible = false; bild.add_child(scheibe)
	ton.stream = sp.ton.st[art]; ton.unit_size = 7.0 if art == "quad" else 16.0; ton.max_distance = 130 if art == "quad" else 320; ton.position.y = 1; add_child(ton); bild.global_transform = transform
func _form(g: Vector3, o: Vector3) -> void: var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = g; c.shape = b; c.position = o; add_child(c)
func fahrer() -> int: return sitze[0]
func frei() -> int: return sitze.find(0)
func besetzt() -> bool:
	for x: int in sitze: if x != 0: return true
	return false
func hoehe() -> float: return global_position.y - sp.welt.hoch(global_position.x, global_position.z)
func sitzort(i: int) -> Vector3: var h: Vector3 = ARTEN[art].sitze[i].h; return global_transform * Vector3(h.x, h.y - .80, h.z)
func ausstieg(i: int) -> Vector3: # freier Platz neben dem Fahrzeug
	var w := get_world_3d().direct_space_state; var s := -1.0 if i % 2 == 0 else 1.0; var b := Basis(Vector3.UP, gier)
	for r: Vector3 in [Vector3(s * 1.7, 0, 0), Vector3(-s * 1.7, 0, 0), Vector3(0, 0, 2.6), Vector3(0, 0, -2.8), Vector3(s * 2.4, 0, 1.4)]:
		var p := global_position + b * r + Vector3(0, 1.2, 0); var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.4, 0), p, 1, [get_rid()]); if w.intersect_ray(q): continue
		q = PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 3.5, 0), 1, [get_rid()]); var h := w.intersect_ray(q); return (h.position as Vector3) + Vector3(0, .08, 0) if h else p - Vector3(0, 1.0, 0)
	return global_position + Vector3(0, 2.6, 0)
# ---------- Bewegung (nur auf dem Gerät, das rechnet)
func takt(dt: float) -> void:
	g0 = g1; if ruhe > 1.0 and dreh <= 0 and velocity == Vector3.ZERO and herr == Netz.ich() and not besetzt(): return # steht und schläft, bis jemand einsteigt
	treff = maxf(0, treff - dt); _wach = true
	if herr != Netz.ich(): # Lage aus dem Netz glätten
		stumm += dt; if stumm < .35: ziel.origin += ziel_v * dt
		if global_position.distance_to(ziel.origin) > 12: global_transform = ziel
		else: global_position = global_position.lerp(ziel.origin, minf(1, dt * 12)); global_basis = Basis(global_basis.get_rotation_quaternion().slerp(ziel.basis.get_rotation_quaternion(), minf(1, dt * 11)).normalized())
		velocity = ziel_v; gier = global_basis.get_euler().y
	else:
		if fahrer() == 0: gas = 0; stick = Vector2.ZERO; steig = 0; bremse = true
		var still := not besetzt() and velocity.length() < .12 and ruhe > 1.0
		if still: velocity = Vector3.ZERO
		else:
			var vor := velocity
			if art == "quad": _quad(dt)
			else: _kopter(dt)
			ruhe = ruhe + dt if velocity.length() < .12 and not besetzt() else 0.0; _anprall(vor)
			a_v = a_v.lerp((velocity - vor) / dt, minf(1, dt * 6))
	g1 = global_transform; for i in sitze.size(): var a: Akteur = sp.akt.get(sitze[i]); if a: a.global_position = sitzort(i); a.netz_ziel = a.global_position; a.velocity = velocity; if not a.bot and a.lokal: a.neig = clampf(a.neig, -1.2, .6)
func _strahl(o: Vector3, l: float) -> Dictionary: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - Vector3(0, l, 0), 1, [get_rid()]))
func _quad(dt: float) -> void:
	var b := global_basis; var pk: Array[Vector3] = []; var e := 0.0; am_grund = 0; var steil := Vector3.UP
	for i in 4: # jedes Rad fühlt den Boden: e > 0 heißt eingefedert
		var o: Vector3 = global_position + b * (RAD[i] as Vector3); var h := _strahl(o + Vector3(0, .85, 0), 1.45); var y := -.30
		if h: y = (h.position as Vector3).y - o.y
		if y > -.16: am_grund += 1; e += clampf(y, -.16, .5)
		fed[i] = lerpf(fed[i], clampf(y, -.14, .12), minf(1, dt * 22)); pk.append(Vector3(o.x, o.y + maxf(y, -.30), o.z))
	var n := (pk[1] - pk[2]).cross(pk[0] - pk[3]).normalized(); if n.y < 0: n = -n
	var tr := am_grund / 4.0; var v := velocity; var fw := (Basis(Vector3.UP, gier) * Vector3.FORWARD); fw = (fw - n * fw.dot(n)).normalized(); var re := fw.cross(n).normalized(); var fs := v.dot(fw); var ls := v.dot(re)
	var w := sp.welt; var gx := global_position.x; var gz := global_position.z; var c := w.karte.get_pixel(clampi(int(gx) + Welt.HK, 0, Welt.HK * 2 - 1), clampi(int(gz) + Welt.HK, 0, Welt.HK * 2 - 1)); var nass := global_position.y < Welt.WASSER - .25; var vmax := 7.0 if nass else lerpf(16.5, 23.0, clampf(c.r * 1.2 + c.g * .5, 0, 1)); var halt := lerpf(5.0, 8.5, c.r)
	if am_grund > 0:
		e /= am_grund; var steigv := Vector3(v.x, 0, v.z).dot(Vector3(-n.x, 0, -n.z)) / maxf(.3, n.y); velocity.y += (e * 150.0 - (v.y - steigv) * 15.0) * dt * tr; velocity.y -= 24.0 * (1 - tr) * dt
		var a := 0.0
		if bremse: a = -signf(fs) * minf(absf(fs) / dt, 9.0 - 4.0 * absf(lenk)); halt *= .28
		elif gas > .05 and fs > -.5: a = gas * 12.0 * maxf(0.0, 1.0 - fs / vmax)
		elif gas < -.05 and fs < .5: a = gas * 7.0 * maxf(0.0, 1.0 + fs / 6.5)
		elif absf(gas) > .05: a = gas * 13.5
		else: a = -signf(fs) * minf(absf(fs) / dt, 2.2)
		if fs > vmax: a -= (fs - vmax) * 2.5
		a -= fs * absf(fs) * .006; var hang := Vector3(n.x, 0, n.z) * 9.0 if besetzt() or n.y < .9 else Vector3.ZERO; velocity += (fw * a + hang * .5) * dt * tr; velocity -= re * ls * minf(1, halt * dt) * tr
		var d := lerpf(.52, .11, clampf(absf(fs) / 20.0, 0, 1)) * lenk; var gw := fs * tan(d) / 1.32; var grenze := (11.0 + 5.0 * c.r) / maxf(absf(fs), 2.0) * (1.5 if bremse else 1.0) * (1.0 - .9 * smoothstep(.62, 1.05, absf(atan2(ls, maxf(absf(fs), .5))) * float(signf(ls * lenk) < 0))); gier_v = lerpf(gier_v, clampf(gw, -grenze, grenze), minf(1, dt * 9))
	else: velocity.y -= 24.0 * dt; gier_v = lerpf(gier_v, lenk * .5, minf(1, dt * 1.5)); n = hoch
	gier -= gier_v * dt; var zn := (n - fw * clampf(a_v.dot(fw), -14, 14) * .007 + re * clampf(fs * gier_v, -16, 16) * -.009).normalized() if am_grund > 0 else hoch # nickt beim Bremsen, neigt sich in der Kurve nach außen
	if am_grund > 1 and absf(ls) > 4.0 and Engine.get_physics_frames() % 5 == 0: sp.staub(global_position - fw * .7 + re * randf_range(-.5, .5) + Vector3(0, .1, 0), clampf(absf(ls) * .13, .5, 1.3)) # Reifen rutschen: Staub am Heck
	hv += ((zn - hoch) * 95.0 - hv * 12.0) * dt; hoch = (hoch + hv * dt).normalized(); if hoch.y < .35: hoch = Vector3(hoch.x, .35, hoch.z).normalized()
	_lage(); roll += fs * dt / .30; move_and_slide()
	var bo := w.hoch(global_position.x, global_position.z); if global_position.y < bo - .5: global_position.y = bo + .1; velocity.y = 0
	_rand()
func _lage() -> void: # Blickrichtung und Neigung zu einer Lage verbinden
	var f := Basis(Vector3.UP, gier) * Vector3.FORWARD; var x := f.cross(hoch).normalized(); global_basis = Basis(x, hoch, x.cross(hoch)).orthonormalized()
func _rand() -> void: var R := Welt.RAND + 6; var p := global_position; if absf(p.x) > R or absf(p.z) > R: global_position = Vector3(clampf(p.x, -R, R), p.y, clampf(p.z, -R, R)); velocity.x *= .5; velocity.z *= .5
func is_on_floor_nah() -> bool: var h := _strahl(global_position + Vector3(0, .5, 0), .62); return h.size() > 0
func _kopter(dt: float) -> void:
	dreh = move_toward(dreh, 1.0 if fahrer() != 0 else 0.0, dt / (1.7 if fahrer() != 0 else 4.0)); var h := _strahl(global_position + Vector3(0, .5, 0), 1.2); am_grund = 1 if h and (h.position as Vector3).y > global_position.y - .22 else 0; var b := Basis(Vector3.UP, gier); var v := velocity
	if dreh > .9 and fahrer() != 0:
		var zv := b * Vector3(stick.x * 15.0, 0, stick.y * (27.0 if stick.y < 0 else 13.0)); var auf := steig * (8.5 if steig > 0 else 7.0); if am_grund and steig <= .05: zv = Vector3.ZERO; auf = -1.0
		if hoehe() > 135 and auf > 0: auf = 0.0
		var hz := Vector3(v.x, 0, v.z).move_toward(zv, (9.5 if zv.length() > .5 else 6.5) * dt); velocity = Vector3(hz.x, move_toward(v.y, auf, 11.0 * dt), hz.z)
		var a: Akteur = sp.akt.get(fahrer()); if a and not (am_grund and steig <= .05): var zu := angle_difference(gier, a.gier); gier_v = lerpf(gier_v, clampf(zu * 2.6, -1.5, 1.5), minf(1, dt * 4)); gier += gier_v * dt
		else: gier_v = 0
	else:
		velocity.y = maxf(v.y - 9.8 * (1.15 - dreh * .6) * dt, -9.0 if dreh > .2 else -26.0); if am_grund: velocity.x *= 1 - minf(1, dt * 5); velocity.z *= 1 - minf(1, dt * 5); velocity.y = maxf(velocity.y, -1.0)
		if am_grund and dreh <= 0 and fahrer() == 0 and Vector2(velocity.x, velocity.z).length() < .15 and is_on_floor_nah(): velocity = Vector3.ZERO; g1 = global_transform; return # steht auf den Kufen und darf schlafen
	var ab := b.inverse() * a_v; var vb := b.inverse() * velocity; var nick := clampf(vb.z * .011 + ab.z * .022, -.42, .42); var ro := clampf(-vb.x * .014 - ab.x * .022 + gier_v * Vector2(vb.x, vb.z).length() * .012, -.45, .45); if am_grund: nick = 0; ro = 0
	var zb := b * Basis(Vector3.RIGHT, nick) * Basis(Vector3.BACK, ro); hoch = hoch.lerp(zb.y, minf(1, dt * 3.4)).normalized(); var vo := b * Vector3.FORWARD; var x := vo.cross(hoch).normalized(); global_basis = Basis(global_basis.get_rotation_quaternion().slerp(Basis(x, hoch, x.cross(hoch)).orthonormalized().get_rotation_quaternion(), minf(1, dt * 9)).normalized()); move_and_slide(); _rand()
	if dreh > .8 and hoehe() < 7 and Engine.get_physics_frames() % 9 == 0: var w := randf() * TAU; var l := randf_range(2.5, 6.0); var p := global_position + Vector3(cos(w) * l, 0, sin(w) * l); p.y = sp.welt.hoch(p.x, p.z) + .1; sp.staub(p, 1.1)
func _anprall(vor: Vector3) -> void: # Zusammenstoß: Schaden am Hindernis, am Fahrzeug und an Gegnern
	for i in get_slide_collision_count():
		var k := get_slide_collision(i); var st := -vor.dot(k.get_normal()); if st < 5.0 or treff > 0 or k.get_normal().y > .7 and st < 11: continue
		treff = .25; var kn := k.get_normal(); hv += Vector3(kn.x, 0, kn.z) * minf(st, 14.0) * .10; gier_v += clampf((Basis(Vector3.UP, gier) * Vector3.RIGHT).dot(kn) * st * .10, -1.6, 1.6); velocity += kn * st * .22 # Aufbau schaukelt, Heck bricht aus, Fahrzeug prallt ab
		sp.fx.funken(k.get_position(), kn, clampi(int(st), 4, 14)); if sp.ich.fz == self: sp.fx.stoss(clampf(st * .055, .25, .8))
		var s := {collider = k.get_collider(), shape = k.get_collider_shape_index(), position = k.get_position()}; var t := Fest.was(s); sp.staub(k.get_position(), 1.5); sp.ton.da("bruch", k.get_position(), minf(4, st * .3 - 4)); if t != "": Netz.chef(["teilsch", t, st * 26.0])
		if t != "" and st > 7 and absf(k.get_normal().y) < .5: velocity = velocity.lerp(vor * .55, .8) # Kleines wird umgefahren, der Schwung bleibt zum Teil
		if st > 9: Netz.chef(["fzsch", nr, (st - 9) * (9.0 if art == "quad" else 16.0)])
	if velocity.length() > 6.5 and treff <= 0:
		for a in sp.gegner(): if a.modus == "boden" and a.global_position.distance_to(global_position + velocity.normalized() * .7) < (1.45 if art == "quad" else 2.0): treff = .5; Netz.chef(["schaden", a.id, velocity.length() * 4.2]); a.velocity += velocity * .8 + Vector3(0, 4, 0); sp.ton.da("bruch", a.global_position, -4)
# ---------- Bild, Räder, Rotor, Klang
var qualm: CPUParticles3D; var russ: StandardMaterial3D; var _stufe := 0
func _zustand() -> void: # Schadensstufen: 1 grauer Rauch, 2 schwarzer Rauch und Ruß, 3 Flammen unter der Haube
	var f: float = hp / float(ARTEN[art].hp); var st := 3 if f < .2 else (2 if f < .42 else (1 if f < .68 else 0)); if st == _stufe: return
	_stufe = st; if qualm: qualm.queue_free(); qualm = null
	var netz := bild.get_child(0) as MeshInstance3D
	if russ == null: russ = StandardMaterial3D.new(); russ.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; russ.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	russ.albedo_color = Color(.02, .02, .02, [0.0, .12, .34, .5][st]); netz.material_overlay = russ if st else null
	if st == 0: return
	qualm = Effekte.wolke([0, 7, 11, 14][st], 1.5, .75 if art == "quad" else 1.5, [Color.WHITE, Color(.50, .50, .50, .5), Color(.10, .10, .10, .55), Color(1, .42, .10, .75)][st], st == 3); qualm.one_shot = false; qualm.explosiveness = 0; qualm.spread = 16; qualm.initial_velocity_min = 1.0; qualm.initial_velocity_max = 2.2; qualm.gravity = Vector3(0, 1.2, 0); qualm.visibility_range_end = 130; qualm.position = Vector3(0, .95, -.45) if art == "quad" else Vector3(0, 2.4, 1.2); if st == 3: qualm.lifetime = .7
	bild.add_child(qualm); qualm.emitting = true
var _wach := true
func zeigen(dt: float) -> void:
	_zustand(); if not _wach: return
	_wach = ruhe <= 1.0 or besetzt() or dreh > 0 or herr != Netz.ich() # noch ein letztes Mal zeigen, dann Ruhe
	var f := Engine.get_physics_interpolation_fraction(); bild.global_transform = g0.interpolate_with(g1, f) if g0.origin.distance_to(g1.origin) < 3 else g1; var laut := fahrer() != 0 or dreh > .1
	if art == "quad":
		var fs := velocity.dot(-global_basis.z); if herr != Netz.ich(): roll += fs * dt / .30
		for i in 4: raeder[i].position.y = .30 + fed[i]; raeder[i].rotation.y = lerpf(raeder[i].rotation.y, -lenk * .48 if i < 2 else 0.0, minf(1, dt * 12)); (raeder[i].get_child(0) as Node3D).rotation.x = -fposmod(roll, TAU)
		ton.pitch_scale = clampf(.62 + absf(fs) / 23.0 * 1.15 + absf(gas) * .22, .5, 2.4); ton.volume_db = -9.0 + absf(gas) * 4
	else:
		if herr != Netz.ich(): dreh = move_toward(dreh, 1.0 if fahrer() != 0 else 0.0, dt / 2.0)
		rotor.rotation.y = fposmod(rotor.rotation.y + dt * dreh * 34.0, TAU); heck.rotation.x = fposmod(heck.rotation.x + dt * dreh * 90.0, TAU); rotor.visible = dreh < .97 or Engine.get_frames_drawn() % 2 == 0; scheibe.visible = dreh > .35; if scheibe.visible: (scheibe.material_override as ShaderMaterial).set_shader_parameter("st", smoothstep(.35, 1.0, dreh))
		ton.pitch_scale = clampf(.35 + dreh * .65 + velocity.length() * .004 + maxf(0, velocity.y) * .008, .3, 1.4); ton.volume_db = linear_to_db(maxf(.01, dreh)) - 2
	if laut and not ton.playing: ton.play()
	elif not laut and ton.playing: ton.stop()
func lage() -> PackedFloat32Array: var q := global_basis.get_rotation_quaternion(); var p := global_position; return PackedFloat32Array([nr, p.x, p.y, p.z, velocity.x, velocity.y, velocity.z, q.x, q.y, q.z, q.w, lenk, gas])
func netz_lage(d: PackedFloat32Array) -> void: ziel = Transform3D(Basis(Quaternion(d[7], d[8], d[9], d[10]).normalized()), Vector3(d[1], d[2], d[3])); ziel_v = Vector3(d[4], d[5], d[6]); lenk = d[11]; gas = d[12]; stumm = 0
