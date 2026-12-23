class_name Insel
# Kulisse der Spawninsel: Boden mit Startbahn, Strand, Meer, Bergküste gegenüber, Bäume, Gerät. Nur für den Auftakt, danach alles wieder frei.
const R := Auftakt.R; const BAHN := Rect2(-9.5, -98, 19, 128) # Startbahn in Inselkoordinaten (x, z)
const HOF := Rect2(9, 2, 15, 18) # Abstellfläche neben der Bahn
static func maske(x: float, z: float) -> Color: # r Asphalt, g Erde; x, z in Weltkoordinaten
	var p := Vector2(x, z - Auftakt.ORT.z); var c := Color(0, 0, 0, 1); if p.length() > R * .93: c.g = .9
	if BAHN.grow(.35).has_point(p) or HOF.grow(.35).has_point(p): c.r = 1.0
	elif absf(absf(p.x) - 10.6) < .9 and p.y < 30: c.g = .45
	elif Vector2(p.x * .55, p.y - 30).length() < 5.0: c.g = .7
	return c
static var _bk: ImageTexture
static func _bodenkarte() -> ImageTexture:
	if _bk: return _bk
	var g := 512; var im := Image.create(g, g, false, Image.FORMAT_RGBA8); im.fill(Color(0, 0, 0, 1)); var k := g / 256.0; var re := func(r: Rect2, c: Color) -> void: im.fill_rect(Rect2i(int((r.position.x + 128) * k), int((r.position.y + 128) * k), int(r.size.x * k), int(r.size.y * k)), c)
	re.call(Rect2(-11.5, -98, 23, 129), Color(0, .45, 0, 1)); re.call(HOF.grow(1.5), Color(0, .45, 0, 1)); for i in 9: re.call(Rect2(-8 + absf(i - 4), 25.5 + i, 16 - 2 * absf(i - 4), 1), Color(0, .72, 0, 1))
	re.call(BAHN, Color(1, .2, 0, 1)); re.call(HOF, Color(1, .2, 0, 1)); _bk = ImageTexture.create_from_image(im); return _bk
static func bauen(at: Auftakt) -> void:
	var o := at.insel; var w: Welt = at.sp.welt; _boden(o); _meer(o); _berge(o, w); _geraet(o); _pflanzen(o, w)
	var bd := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = R * 1.02; cy.height = 4; cs.shape = cy; cs.position.y = -2; bd.add_child(cs); o.add_child(bd); var zb := StaticBody3D.new() # unsichtbarer Rand: niemand fällt ins Wasser
	for i in 32: var z := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(20, 6, 1); z.shape = bx; var a := TAU * i / 32; z.position = Vector3(sin(a) * (R - 5), 3, cos(a) * (R - 5)); z.rotation.y = a; zb.add_child(z)
	o.add_child(zb)
static func _netz(v: PackedVector3Array, n: PackedVector3Array, ix: PackedInt32Array, c := PackedColorArray()) -> ArrayMesh:
	var t := PackedFloat32Array(); for q in n: var g := Vector3(q.y, -q.x, 0).normalized(); t.append_array(PackedFloat32Array([g.x, g.y, g.z, -1.0]))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TANGENT] = t; a[Mesh.ARRAY_INDEX] = ix; if c.size(): a[Mesh.ARRAY_COLOR] = c
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return am
static func _ring(ri: Array, ho: Callable, N: int, farbe := Callable()) -> ArrayMesh: # Ringe um die Mitte; ho(Winkel, Ring) -> Vector2(Radius, Höhe)
	var v := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for k in ri.size(): for i in N + 1: var w := TAU * (i % N) / N; var q: Vector2 = ho.call(w, k); v.append(Vector3(cos(w) * q.x, q.y, sin(w) * q.x)); if farbe.is_valid(): c.append(farbe.call(w, k))
	var n := PackedVector3Array(); n.resize(v.size())
	for k in ri.size() - 1:
		for i in N:
			var o := k * (N + 1) + i; var u := o + N + 1
			for d: Array in [[o, o + 1, u], [o + 1, u + 1, u]]:
				ix.append_array(PackedInt32Array(d)); var f := (v[d[2]] - v[d[0]]).cross(v[d[1]] - v[d[0]]); for e: int in d: n[e] += f
	for k in ri.size(): var a := k * (N + 1); var s := n[a] + n[a + N]; n[a] = s; n[a + N] = s
	var hoch := 0.0; for q in n: hoch += q.y
	if hoch < 0: ix.reverse(); for i in n.size(): n[i] = -n[i]
	for i in n.size(): n[i] = n[i].normalized() if n[i].length() > 0 else Vector3.UP
	return _netz(v, n, ix, c)
static func _boden(o: Node3D) -> void:
	var n := FastNoiseLite.new(); n.seed = 4; n.frequency = .9; var rand := func(w: float) -> float: return 1.0 + .07 * n.get_noise_2d(cos(w) * 1.4, sin(w) * 1.4) + .025 * n.get_noise_2d(cos(w) * 5, sin(w) * 5)
	var m := ShaderMaterial.new(); m.shader = Mats.shader("gelaende"); for k: Array in [["gc", "gras_c"], ["gn", "gras_n"], ["wc", "wald_c"], ["wn", "wald_n"], ["ec", "erde_c"], ["en", "erde_n"], ["tc", "asphalt_c"], ["tn", "asphalt_n"]]: m.set_shader_parameter(k[0], Mats.tex(k[1]))
	m.set_shader_parameter("groesse", 256.0); m.set_shader_parameter("versatz", Vector2(Auftakt.ORT.x, Auftakt.ORT.z)); m.set_shader_parameter("rausch", Mats.rausch()); m.set_shader_parameter("fl", load("res://tex/flaechen_c.jpg")); m.set_shader_parameter("karte", _bodenkarte())
	var a := MeshInstance3D.new(); a.mesh = _ring([0.0, .2, .4, .6, .8, .97], func(w: float, k: int) -> Vector2: return Vector2([0.0, .2, .4, .6, .8, .97][k] * R * (lerpf(1.0, rand.call(w), minf(1, k / 4.0))), 0.0), 72); a.material_override = m; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.add_child(a)
	var ri := [.97, 1.0, 1.02, 1.05, 1.10, 1.20]; var ho := [0.0, -.10, -.75, -1.7, -3.2, -7.5]; var s := MeshInstance3D.new(); s.mesh = _ring(ri, func(w: float, k: int) -> Vector2: var z := n.get_noise_2d(cos(w) * 9 + k * 3, sin(w) * 9); return Vector2(ri[k] * R * rand.call(w) + z * 2.0 * minf(1, k * .5) * float(k > 0), ho[k] + (z * 1.1 if k in [2, 3, 4] else 0.0)), 144)
	var sh := Shader.new(); sh.code = "shader_type spatial;\nuniform sampler2D f:source_color,repeat_enable,filter_linear_mipmap_anisotropic; uniform sampler2D e:source_color,repeat_enable,filter_linear_mipmap_anisotropic; uniform sampler2D r:repeat_enable; varying vec3 o; varying vec3 nn;\nvoid vertex(){ o=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; nn=NORMAL; }\nvoid fragment(){ vec3 b=abs(nn); b/=b.x+b.y+b.z; vec3 a=texture(f,o.zy*.11).rgb*b.x+texture(f,o.xz*.11).rgb*b.y+texture(f,o.xy*.11).rgb*b.z; float z=texture(r,o.xz*.035).r; vec3 s=texture(e,o.xz*.2).rgb*vec3(1.35,1.2,.95); float k=smoothstep(.42,.58,z+.12*smoothstep(-1.,0.,o.y)); a=mix(a*vec3(1.05,1.,.93),s,k); float n=smoothstep(-3.3,-3.75,o.y); ALBEDO=a*mix(1.,.45,n); ROUGHNESS=mix(.95,.35,n); SPECULAR=.3; }"; var ma := ShaderMaterial.new(); ma.shader = sh; ma.set_shader_parameter("f", Mats.tex("fels_c")); ma.set_shader_parameter("e", Mats.tex("erde_c")); ma.set_shader_parameter("r", Mats.rausch()); s.material_override = ma; o.add_child(s)
static func _meer(o: Node3D) -> void:
	var see := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2400, 2400); see.mesh = pm; see.position.y = -4.0; see.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var ws := Shader.new(); ws.code = "shader_type spatial;\nuniform sampler2D r:repeat_enable,filter_linear_mipmap_anisotropic; uniform float rad=96.; varying vec3 w;\nvoid vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }\nvoid fragment(){ vec2 u=w.xz; float d=length(w.xz-vec2(0.,1800.)); float nah=smoothstep(260.,20.,-VERTEX.z); vec2 g=(texture(r,u*.011+TIME*vec2(.003,.005)).rg-.5)*1.1+(texture(r,u*.037-TIME*vec2(.007,.004)).gb-.5)*.9+(texture(r,u*.14+TIME*vec2(-.012,.016)).br-.5)*.7*nah; NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(g.x*.30,1.,g.y*.30)),0.)).xyz); float b=texture(r,u*.09+TIME*.01).g; float fl=smoothstep(rad*1.34,rad*1.04,d+g.x*9.); vec3 c=mix(vec3(.022,.075,.115),vec3(.075,.21,.22),fl); float s=smoothstep(rad*1.12,rad*1.03,d+sin(TIME*.55+b*3.)*1.4+(b-.5)*7.)*smoothstep(.40,.62,b); s=max(s,smoothstep(.80,.93,texture(r,u*.055+TIME*.008).r*.6+b*.5)*.35*nah); ALBEDO=mix(c,vec3(.80,.86,.87),s); ROUGHNESS=mix(.07,.7,s); SPECULAR=.75; }"; var wm := ShaderMaterial.new(); wm.shader = ws; wm.set_shader_parameter("r", Mats.rausch()); wm.set_shader_parameter("rad", R); see.material_override = wm; o.add_child(see)
static func _berge(o: Node3D, w: Welt) -> void: # Küste gegenüber: Ufer, bewaldete Hänge, Felsgipfel, im Dunst
	var n := FastNoiseLite.new(); n.seed = 23; n.frequency = 1.0; n.fractal_octaves = 4; var ri := [0, 1, 2, 3, 4, 5, 6, 7]; var luecke := func(a: float) -> float: return smoothstep(.10, .45, absf(angle_difference(a, 2.45))) * smoothstep(.06, .25, absf(angle_difference(a, -.35))) # zwei Durchblicke aufs offene Meer
	var ho := func(a: float, k: int) -> Vector2:
		var ufer := 400.0 + 95.0 * n.get_noise_2d(cos(a) * 1.7, sin(a) * 1.7); var r: float = ufer + [0.0, 7.0, 40.0, 90.0, 150.0, 215.0, 290.0, 420.0][k]; var g: float = luecke.call(a) * (.55 + .75 * maxf(0, n.get_noise_2d(cos(a) * 2.3 + 7, sin(a) * 2.3) + .35)); var z := n.get_noise_2d(cos(a) * r * .016, sin(a) * r * .016)
		return Vector2(r, -4.8 + [0.0, 2.2, 13.0, 34.0, 62.0, 92.0, 78.0, 0.0][k] * g * (1.0 + .75 * z))
	var m := MeshInstance3D.new(); m.mesh = _ring(ri, ho, 180); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new(); sh.code = "shader_type spatial;\nuniform sampler2D f:source_color,repeat_enable,filter_linear_mipmap; uniform sampler2D r:repeat_enable,filter_linear_mipmap; varying vec3 o; varying vec3 nn;\nvoid vertex(){ o=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; nn=NORMAL; }\nvoid fragment(){ float z=texture(r,o.xz*.004).r, y=texture(r,o.xz*.021+o.y*.01).g, x=texture(r,o.xz*.09).b; vec3 a=mix(vec3(.045,.085,.040),vec3(.10,.15,.065),smoothstep(.35,.65,y)); a=mix(a,vec3(.20,.22,.11),smoothstep(.56,.66,z)*.8); vec3 s=texture(f,vec2(o.x+o.z,o.y*1.6)*.02).rgb*.75; a=mix(a,s,smoothstep(.86,.70,nn.y+(y-.5)*.25)); a=mix(vec3(.42,.38,.30),a,smoothstep(-4.2,-1.8,o.y+(x-.5)*2.)); ALBEDO=a*(.75+.5*x); ROUGHNESS=.95; SPECULAR=.1; }"; var ma := ShaderMaterial.new(); ma.shader = sh; ma.set_shader_parameter("f", Mats.tex("fels_c")); ma.set_shader_parameter("r", Mats.rausch()); m.material_override = ma; o.add_child(m)
	var r := RandomNumberGenerator.new(); r.seed = 5; var li := []; var cu := [] # Waldkante als Baumbilder
	for i in 900:
		var a := r.randf() * TAU; var k := r.randi_range(1, 4); var q: Vector2 = (ho.call(a, k) as Vector2).lerp(ho.call(a, k + 1), r.randf() * .96); if q.y < -3.0: continue
		var b := r.randi() % 5; var h: float = r.randf_range(11, 19); li.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(h * .625, h, h * .625)), Vector3(cos(a) * q.x, q.y - .4, sin(a) * q.x))); var u := Natur.uv("b%d" % b); cu.append(Color(u.position.x, u.position.y, u.size.x, u.size.y))
	var mn := Welt.mm_knoten(Natur.fernnetz(), li, cu); mn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.add_child(mn)
static func _geraet(o: Node3D) -> void: # Bahnmarkierung, Leuchten, Windsack, Kisten
	var b := Bauer.new(); b.ton = Color(1, 1, 1)
	for s: float in [-1.0, 1.0]:
		b.face("weissholz", Vector3(s * 8.75 - .14, .025, -96), Vector3(.28, 0, 0), Vector3(0, 0, 124), Vector3.UP, Vector2.ZERO, 1, 1, Color(.85, .85, .82)); for i in 5: b.face("weissholz", Vector3(s * (2.2 + i * 1.25) - .32, .025, 20), Vector3(.64, 0, 0), Vector3(0, 0, 7.5), Vector3.UP, Vector2.ZERO, 1, 1, Color(.82, .82, .79)) # Schwellenstreifen
		for i in 14: var z := -92.0 + i * 9.2; var x := s * 10.2; b.rohr("lack_gelb", Vector3(x, -.1, z), Vector3(x, .62, z), .075, .075, 8, true); b.rohr("dunkel", Vector3(x, .34, z), Vector3(x, .46, z), .079, .079, 8); b.rohr("lampe", Vector3(x, .62, z), Vector3(x, .72, z), .055, .04, 8, true)
	for i in 14: b.face("weissholz", Vector3(-.16, .025, -90 + i * 8.0), Vector3(.32, 0, 0), Vector3(0, 0, 4.2), Vector3.UP, Vector2.ZERO, 1, 1, Color(.85, .85, .82))
	for q: float in [6.4, 13.6]: b.face("lack_gelb", Vector3(10, .025, q), Vector3(13, 0, 0), Vector3(0, 0, .16), Vector3.UP)
	var ws := Vector3(17, 0, -6); b.rohr("metall", ws, ws + Vector3(0, 6.2, 0), .06, .045, 8, true); for i in 4: b.rohr("latte" if i % 2 else "weissholz", ws + Vector3(.1 + i * .55, 6.0 - i * .13, 0), ws + Vector3(.65 + i * .55, 5.87 - i * .13, 0), .30 - i * .04, .26 - i * .04, 12)
	var bn := MeshInstance3D.new(); bn.mesh = b.netz(); o.add_child(bn); var r := RandomNumberGenerator.new(); r.seed = 12
	for q: Array in [["wooden_crate_02", 14.5, 5.0], ["wooden_military_crate", 15.8, 4.6], ["wooden_crate_02", 16.0, 9.2], ["barrel_03", 20.2, 12.0], ["Barrel_01", 20.9, 11.4], ["covered_car", 18.0, 17.0], ["wooden_crate_02", -14.0, 34.0], ["palette", -15.4, 33.0], ["covered_car", -20.0, 26.0], ["concrete_road_barrier_02", 24.8, 6.0], ["concrete_road_barrier_02", 24.8, 9.0]]: var mi := MeshInstance3D.new(); mi.mesh = Welt.requisit(q[0]); mi.position = Vector3(q[1], 0, q[2]); mi.rotation.y = r.randf() * TAU if q[0] != "concrete_road_barrier_02" else PI / 2; o.add_child(mi)
static func _pflanzen(o: Node3D, w: Welt) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 77
	for i in w.baum_netze.size():
		var li := []
		for k in 7:
			for v in 12: # nicht auf Bahn, Vorfeld und Startplatz, Sichtachse zum Meer (Nordwest) bleibt frei
				var a := r.randf() * TAU; var l := r.randf_range(30, R * .92); var p := Vector3(cos(a) * l, -.05, sin(a) * l); if absf(p.x) < 24 or p.x < 0 and p.z < 30 and r.randf() < .8 or p.z > 10 and absf(p.x) < 30: continue
				li.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * r.randf_range(.75, 1.05), p)); break
		if li.size(): o.add_child(Welt.mm_knoten(w.baum_netze[i], li))
	var bu := []; for i in 34: var a := r.randf() * TAU; var l := r.randf_range(24, R * .94); var p := Vector3(cos(a) * l, 0, sin(a) * l); if absf(p.x) > 13: bu.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * r.randf_range(.5, 1.1), p))
	o.add_child(Welt.mm_knoten(Natur.busch(1, 2.1, 1.75), bu))
