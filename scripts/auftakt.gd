class_name Auftakt
extends Node3D
# Beginn einer Battle-Royale-Runde: Spawninsel mit Countdown, Einstieg ins Transportflugzeug, Flug quer über die Karte, Absprung
const ORT := Vector3(0, 0, 1800); const R := 62.0; const WARTE := 10.0; const HOEHE := 265.0; const TEMPO := 40.0
const KL := 6.9; const OFFEN := .272; const ZU := -.398; const LAUF := 6.4 # Rampe: Länge, Winkel offen und zu; Lauftempo beim Einsteigen
var sp: Spiel; var phase := "insel"; var t := 0.0; var flieger := Node3D.new(); var props: Array[Node3D] = []; var a := Vector3.ZERO; var b := Vector3.ZERO; var dauer := 1.0; var insel := Node3D.new(); var gaeste: Array[Soldat] = []; var start := {}; var blende := 0.0; var klappe := Node3D.new(); var voll := -1.0; var gesprungen := false; var _alt := 11
func _init(s: Spiel, saat: int) -> void:
	sp = s; var r := RandomNumberGenerator.new(); r.seed = saat * 31 + 7; var w := r.randf() * TAU; var d := Vector3(cos(w), 0, sin(w)); var q := Vector3(-d.z, 0, d.x) * r.randf_range(-Welt.RAND * .42, Welt.RAND * .42); var l := Welt.RAND * 1.25; a = q - d * l + Vector3(0, HOEHE, 0); b = q + d * l + Vector3(0, HOEHE, 0); dauer = a.distance_to(b) / TEMPO
func platz(k: int) -> Vector3: return ORT + Vector3(-3 + k * 2.2, .1, 25)
func _ready() -> void:
	add_child(insel); insel.position = ORT; _insel(); add_child(flieger); _flieger(); flieger.position = ORT + Vector3(0, 3.55, -14)
	if G.args.has("test") and not G.args.has("auftakt"): _absprung_direkt()
func _absprung_direkt() -> void: # Prüfläufe überspringen den Vorlauf
	for id: int in sp.akt: var x: Akteur = sp.akt[id]; if x.lokal: x.global_position = a.lerp(b, .5); x.modus = "fall"; x.neig = -.5
	for id: int in sp.ferne: sp.ferne[id].erase("ab")
	_fertig()
# ---------- Bau der Insel
func _insel() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := FastNoiseLite.new(); n.seed = 4; n.frequency = .9; var N := 72; var ri := [0.0, .35, .7, .93, 1.0, 1.04, .98, .80]; var ho := [0.0, 0.0, 0.0, 0.0, -.25, -2.2, -6.0, -11.0]
	for k in ri.size():
		for i in N + 1: var w := TAU * i / N; var f := 1.0 + .10 * n.get_noise_2d(cos(w) * 1.4, sin(w) * 1.4) * minf(1, ri[k] * 1.4) + (.05 * n.get_noise_2d(cos(w) * 7, sin(w) * 7 + k * 3) if k > 3 else 0.0); var p := Vector3(cos(w) * R * ri[k] * f, ho[k], sin(w) * R * ri[k] * f); st.set_uv(Vector2(p.x, p.z) * .16 if k < 4 else Vector2(w * R * .12, ho[k] * .16)); st.set_color(Color(1, 1, 1)); st.add_vertex(p)
	for k in ri.size() - 1:
		for i in N: var o := k * (N + 1) + i; var u := o + N + 1; for x: int in [o, u, o + 1, o + 1, u, u + 1]: st.add_index(x)
	st.generate_normals(); st.generate_tangents(); var m := MeshInstance3D.new(); m.mesh = st.commit(); var sh := Shader.new(); sh.code = "shader_type spatial;\nuniform sampler2D g:source_color,repeat_enable,filter_linear_mipmap; uniform sampler2D f:source_color,repeat_enable,filter_linear_mipmap; uniform sampler2D e:source_color,repeat_enable,filter_linear_mipmap; uniform sampler2D r:repeat_enable; varying vec3 o; varying vec3 nn;\nvoid vertex(){ o=VERTEX; nn=NORMAL; }\nvoid fragment(){ vec3 a=texture(g,UV).rgb*vec3(1.,1.05,.75); float z=texture(r,o.xz*.03).r; a=mix(a,texture(e,UV).rgb,smoothstep(.5,.62,z+.25*smoothstep(48.,60.,length(o.xz)))); float s=smoothstep(.75,.55,nn.y); ALBEDO=mix(a,texture(f,UV).rgb*vec3(1.,.95,.88),s); ROUGHNESS=.95; SPECULAR=.2; }"
	var ma := ShaderMaterial.new(); ma.shader = sh; ma.set_shader_parameter("g", Mats.tex("gras_c")); ma.set_shader_parameter("f", Mats.tex("fels_c")); ma.set_shader_parameter("e", Mats.tex("erde_c")); ma.set_shader_parameter("r", Mats.rausch()); m.material_override = ma; insel.add_child(m)
	var see := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1700, 1700); see.mesh = pm; see.position.y = -4.2; var ws := Shader.new(); ws.code = "shader_type spatial;\nuniform sampler2D r:repeat_enable,filter_linear_mipmap; varying vec3 w;\nvoid vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }\nvoid fragment(){ vec2 u=w.xz*.02; float a=texture(r,u+TIME*.006).r, b=texture(r,u*2.3-TIME*.009).g; float d=length(w.xz-vec2(0.,1800.)); float s=smoothstep(82.,62.,d+a*9.); NORMAL_MAP=vec3(.5+(a-.5)*.35,.5+(b-.5)*.35,1.); ALBEDO=mix(vec3(.015,.10,.15),vec3(.10,.36,.38),smoothstep(130.,60.,d)); ALBEDO=mix(ALBEDO,vec3(.8,.88,.88),s*smoothstep(.45,.6,b)); ROUGHNESS=.12; SPECULAR=.6; }"; var wm := ShaderMaterial.new(); wm.shader = ws; wm.set_shader_parameter("r", Mats.rausch()); see.material_override = wm; insel.add_child(see)
	# Rollbahn, Beflaggung, Kisten, Bäume, wartende Mitspieler
	var bb := Bauer.new(); bb.ton = Color(1, 1, 1); bb.face("beton", Vector3(-9, .03, -58), Vector3(18, 0, 0), Vector3(0, 0, 78), Vector3.UP, Vector2.ZERO, 2, 6); for i in 9: bb.box("weissholz", Vector3(0, .045, -52 + i * 8.0), Vector3(.35, .01, 3.2), Basis.IDENTITY, 2)
	for s: float in [-1.0, 1.0]: for i in 8: bb.rohr("metall", Vector3(s * 9.6, 0, -50 + i * 9.0), Vector3(s * 9.6, .55, -50 + i * 9.0), .05, .05, 6, true); bb.box("weissholz", Vector3(s * 9.6, .6, -50 + i * 9.0), Vector3(.16, .12, .16))
	for i in 3: var x := -16.0 + i * 16.0; bb.rohr("metall", Vector3(x, 0, 47), Vector3(x, 6.4, 47), .06, .05, 8, true); bb.box(["falz", "olivlack", "dachblech"][i], Vector3(x + .95, 5.6, 47), Vector3(1.8, 1.1, .03))
	var bn := MeshInstance3D.new(); bn.mesh = bb.netz(); insel.add_child(bn); var r := RandomNumberGenerator.new(); r.seed = 12
	for q: Array in [["wooden_crate_02", -8.5, 33.0], ["wooden_military_crate", -9.6, 34.2], ["wooden_crate_02", 9.0, 31.0], ["barrel_03", 10.2, 32.0], ["Barrel_01", 10.8, 31.2], ["covered_car", -20.0, 26.0], ["wooden_crate_02", 14.0, 44.0], ["palette", 13.0, 43.0]]: var mi := MeshInstance3D.new(); mi.mesh = Welt.requisit(q[0]); mi.position = Vector3(q[1], 0, q[2]); mi.rotation.y = r.randf() * TAU; insel.add_child(mi)
	for i in sp.welt.baum_netze.size(): # Bäume am Rand
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = sp.welt.baum_netze[i]; mm.instance_count = 7
		for k in 7: var w := (i * 7 + k) * 2.399; var l := 30.0 + fposmod(k * 7.3 + i * 3.1, 23.0); var p := Vector3(cos(w) * l, -.05, sin(w) * l); if absf(p.x) < 25: p.x = 25.0 * (1 if p.x >= 0 else -1) + p.x * .8; mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, w * 3) * .8, p)); mm.set_instance_color(k, Color(.95, .95, .9))
		var mn := MultiMeshInstance3D.new(); mn.multimesh = mm; insel.add_child(mn)
	for i: int in int([5, 7, 9][G.qual]): # andere Teilnehmer vertreiben sich die Zeit
		var id := (i * 5 + int(sp.saat)) % 20 + 1; var g := Soldat.new(Color.WHITE, ["", "s21", "s22", "s23", "s24"][(i + int(sp.saat)) % 5]); insel.add_child(g); var w := -1.25 + i * 2.5 / 8.0; g.position = Vector3(sin(w) * 11.0, 0, 19 + cos(w) * 5.0 - (i % 3) * 2.4); g.rotation.y = r.randf() * TAU; g.nimm("hacke" if i % 4 == 3 else "gewehr"); if i % 4 != 3: g.tanze("t%02d" % ((i * 7 + int(sp.saat)) % 10 + 1))
		gaeste.append(g)
	var bd := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = R * 1.02; cy.height = 4; cs.shape = cy; cs.position.y = -2; bd.add_child(cs); insel.add_child(bd); var zb := StaticBody3D.new() # unsichtbarer Rand: niemand fällt ins Wasser
	for i in 24: var z := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(17, 6, 1); z.shape = bx; var w := TAU * i / 24; z.position = Vector3(sin(w) * (R - 4), 3, cos(w) * (R - 4)); z.rotation.y = w; zb.add_child(z)
	insel.add_child(zb)
func _flieger() -> void:
	var m := MeshInstance3D.new(); m.mesh = Soldat.teil("flieger"); m.scale = Vector3.ONE * 10; flieger.add_child(m); var k := StaticBody3D.new(); k.name = "Rumpf"; var c := CollisionShape3D.new(); var f := ConcavePolygonShape3D.new(); f.backface_collision = true; var v := m.mesh.get_faces(); for i in v.size(): v[i] *= 10.0
	f.set_faces(v); c.shape = f; k.add_child(c); flieger.add_child(k)
	klappe.position = Vector3(0, -1.72, 8.0); flieger.add_child(klappe); var kb := Bauer.new(); kb.ton = Color(1, 1, 1); kb.box("olivlack", Vector3(0, -.07, KL * .5), Vector3(3.24, .13, KL)); for i in 13: kb.box("dunkel", Vector3(0, .012, .45 + i * .5), Vector3(2.7, .035, .07))
	for q: float in [-1.0, 1.0]: kb.box("gold", Vector3(q * 1.5, .015, KL * .5), Vector3(.10, .03, KL - .2)); kb.box("olivlack", Vector3(q * 1.6, .05, KL * .5), Vector3(.07, .16, KL))
	var sb := Bauer.new(); sb.ton = Color(1, 1, 1); for q: float in [-1.0, 1.0]: sb.box("olivlack", Vector3(q * 1.66, .98, 12.35), Vector3(.10, 1.45, 3.0), Basis(Vector3.UP, -q * .10)) # Seitenwände am Heck
	var sm := MeshInstance3D.new(); sm.mesh = sb.netz(); flieger.add_child(sm)
	var km := MeshInstance3D.new(); km.mesh = kb.netz(); klappe.add_child(km); var ks := StaticBody3D.new(); var kc := CollisionShape3D.new(); var kx := BoxShape3D.new(); kx.size = Vector3(3.24, .14, KL); kc.shape = kx; kc.position = Vector3(0, -.07, KL * .5); ks.add_child(kc); klappe.add_child(ks); klappe.rotation.x = OFFEN
	for x: float in [-13.0, -7.2, 7.2, 13.0]: # vier Propeller
		var p := Node3D.new(); p.position = Vector3(x, 2.35, -(3.4 - .12 * absf(x)) - 4.3); flieger.add_child(p); props.append(p)
		for i in 4: var bl := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.26, 2.0, .05); bl.mesh = bm; bl.material_override = Mats.hol("dunkel"); var w := TAU * i / 4; bl.transform = Transform3D(Basis(Vector3.BACK, w), Basis(Vector3.BACK, w) * Vector3(0, 1.05, 0)); p.add_child(bl)
# ---------- Ablauf
func naehe(p: Vector3) -> float: var d := b - a; return clampf((p - a).dot(d) / d.length_squared(), 0, 1) # wo die Flugbahn diesem Ort am nächsten ist
func rest() -> float: return maxf(0, WARTE - t)
func fortschritt() -> float: return clampf(t / dauer, 0, 1)
func takt(dt: float) -> void:
	t += dt; var ich := sp.ich; blende = maxf(0, blende - dt * 1.6)
	match phase:
		"insel":
			var s := ceili(rest()); if s != _alt and s <= 5 and s > 0: sp.ton.hier("nimm", -2)
			_alt = s
			if t >= WARTE:
				phase = "einstieg"; t = 0; sp.ton.motor(.45); var i := 0
				klappe.rotation.x = OFFEN; voll = -1.0; var alle: Array = []; for g in gaeste: alle.append(g)
				for id: int in sp.akt: if not sp.akt[id].bot: alle.append(id)
				alle.sort_custom(func(p: Variant, q: Variant) -> bool: return _ort(p).z < _ort(q).z) # wer näher steht, geht zuerst
				for k: Variant in alle: # Weg: Startplatz, Rampenfuß, Kante, Sitzplatz im Laderaum
					var bahn: float = [-.95, .95, 0.0][i % 3]; var weg: Array[Vector3] = [_ort(k), ORT + Vector3(bahn, .02, 1.6), ORT + Vector3(bahn, .02, .75), ORT + Vector3(bahn, 1.86, -6.0), ORT + Vector3(bahn * 1.15, 1.86, -19.0 + (i / 3) * 1.7)]; start[k] = [weg, (i / 3) * .42 + (i % 3) * .14]; i += 1
				for g in gaeste: g.tanze(""); g.nimm("gewehr")
				ich.zielen = false; ich.ducken = false; sp.tanzen("")
				if sp.baut: sp.baut = false
		"einstieg": # alle laufen über die Rampe in den Laderaum, dann hebt die Maschine ab
			var fertig := true
			for k: Variant in start:
				var node: Node3D = sp.akt.get(k) if k is int else k
				if node == null or not is_instance_valid(node): continue
				var weg: Array[Vector3] = start[k][0]; var rest_ := maxf(0, t - float(start[k][1])) * LAUF; var ziel := weg[0]; var ri := Vector3.ZERO; var da := false
				for z in weg.size() - 1:
					var l := weg[z].distance_to(weg[z + 1]); ri = (weg[z + 1] - weg[z]) / maxf(l, .01); ziel = weg[z] + ri * minf(rest_, l); if rest_ < l: break
					rest_ -= l; da = z == weg.size() - 2
				if da: ri = Vector3.ZERO
				else: fertig = false
				if t < float(start[k][1]): ri = Vector3.ZERO
				if voll >= 0: ziel += flieger.position - (ORT + Vector3(0, 3.55, -14)) # im Flugzeug mitfahren
				node.global_position = ziel; var v := ri * LAUF
				if node is Akteur:
					var x := node as Akteur; x.gefuehrt = .1; x.netz_ziel = ziel; x.velocity = v; x.neig = 0; x.modus = "boden"
					if v.length() > .5: x.gier = lerp_angle(x.gier, atan2(-v.x, -v.z), .18)
				else:
					var g := node as Soldat; g.tempo = v
					if v.length() > .5: g.rotation.y = lerp_angle(g.rotation.y, atan2(-v.x, -v.z), .18)
				if voll >= 0 and t - voll > 1.7: node.visible = false
			if fertig and voll < 0: voll = t + .25 # erst wenn der Letzte sitzt
			if voll < 0: sp.ton.motor(clampf(.3 + t * .03, 0, .6)); _regen(dt); return
			var u := maxf(0, t - voll); klappe.rotation.x = lerpf(OFFEN, ZU, smoothstep(0.0, 1.6, u)); sp.ton.motor(clampf(.5 + u * .15, 0, 1)); u = maxf(0, u - 1.5)
			flieger.position = ORT + Vector3(0, 3.55 + maxf(0, u - 1.5) * maxf(0, u - 1.5) * 3.0, -14 - u * u * 6.5); flieger.rotation.x = clampf((u - 1.2) * .16, 0, .2)
			if u > 3.2: blende = clampf((u - 3.2) / .3, 0, 1)
			if u > 3.5: _flug()
		"flug":
			flieger.global_position = a.lerp(b, fortschritt()) + Vector3(0, sin(t * .7) * .5, 0); flieger.rotation.z = sin(t * .5) * .025
			if not gesprungen: ich.global_position = flieger.global_position + flieger.global_basis * Vector3(0, -1.0, 6); ich.netz_ziel = ich.global_position; ich.velocity = (b - a).normalized() * TEMPO
			if not gesprungen and (ich.spr and t > 1.0 or fortschritt() > .90): springen()
			if gesprungen: sp.ton.motor(clampf(1.0 - ich.global_position.distance_to(flieger.global_position) / 160.0, 0, .9))
			if fortschritt() >= 1.0: _fertig()
	_regen(dt)
func _regen(dt: float) -> void: # Beine der Mitreisenden und Propeller, in jeder Phase
	for g in gaeste: g.schritt(dt)
	for p in props: p.rotate_z(dt * (30.0 if phase != "insel" else 3.0))
func _ort(k: Variant) -> Vector3: return (sp.akt[k] as Node3D).global_position if k is int else (k as Node3D).global_position
func _flug() -> void:
	phase = "flug"; t = 0; sp.ton.motor(.7); for g in gaeste: g.queue_free()
	gaeste.clear(); start.clear(); insel.queue_free(); flieger.rotation = Vector3.ZERO; flieger.look_at_from_position(a, b); (flieger.get_node("Rumpf") as StaticBody3D).collision_layer = 0; var ich := sp.ich; ich.modus = "flug"; ich.gier = flieger.rotation.y; ich.neig = -.38; ich.velocity = Vector3.ZERO; ich.global_position = a; ich.netz_ziel = a
	for id: int in sp.akt: if not sp.akt[id].bot: sp.akt[id].visible = true; if sp.akt[id] != ich: sp.akt[id].modus = "flug"
	sp.kpos = a; sp.hud.hinweis("Schau dich um und spring, wo du landen willst", 4)
func springen() -> void:
	gesprungen = true; var ich := sp.ich; ich.global_position = flieger.global_position + flieger.global_basis * Vector3(0, -4.5, 17); ich.modus = "fall"; ich.luft_t = 0; ich.spr = false; ich.visible = true; ich.velocity = (b - a).normalized() * TEMPO * .7 + Vector3(0, -6, 0); sp.kpos = ich.kopf(); sp.ton.hier("wusch", 0)
func _fertig() -> void:
	phase = "spiel"; for id: int in sp.ferne: if sp.ferne[id].has("ab") and not sp.ferne[id].has("aus"): sp._absprung(sp.ferne[id], id)
	gaeste.clear(); flieger.visible = false; sp.ton.motor(0); if is_instance_valid(insel): insel.queue_free()
var blickw := 0.0
func kamera(dt: float) -> bool: # wahr, wenn der Auftakt die Kamera führt
	var k := sp.kam
	if phase == "einstieg":
		if voll < 0 or t - voll < 1.5: var f := smoothstep(0, 5.5, t); k.global_position = ORT + Vector3(lerpf(12, 7.5, f), lerpf(3.4, 2.6, f), lerpf(22, 12.5, f)); k.look_at(ORT + Vector3(0, 1.9, lerpf(8, -3, f)))
		else: var o := flieger.global_position; k.global_position = k.global_position.lerp(o + Vector3(26, 3 - minf(t - voll - 1.5, 2) * 1.2, 24), minf(1, dt * 1.8)); k.global_basis = k.global_basis.slerp(Basis.looking_at(o + Vector3(0, 1, 0) - k.global_position), minf(1, dt * 5)).orthonormalized()
		k.fov = 58; return true
	if phase == "flug" and not gesprungen: # frei umsehen rund um die Maschine
		var ich := sp.ich; flieger.global_position = a.lerp(b, clampf((t + Engine.get_physics_interpolation_fraction() / 60.0) / dauer, 0, 1)) + Vector3(0, sin(t * .7) * .5, 0); var bs := Basis(Vector3.UP, ich.gier) * Basis(Vector3.RIGHT, clampf(ich.neig, -1.2, .35)); k.global_position = flieger.global_position + bs * Vector3(0, 7, 46); k.global_basis = bs; k.fov = 66; return true
	return false
