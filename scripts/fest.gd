class_name Fest
extends Node3D
# Alles Zerstörbare der Karte: Hausteile auf dem Baugitter, Bäume, Möbel, Mauern, Fahrzeuge. Jedes Stück hat eigene Haltbarkeit.
const F := 48.0
var st := {}                 # Name -> Stück
var raster := {}             # Rasterplatz (wie Bauteile) -> Name
var kx := {}                 # Kante -> {Name: 1}
var zelle := {}              # Zelle -> [Namen] nur Hausteile
var feld := {}               # 48-m-Feld -> {body, liste, stuecke}
var kaputt := {}             # beschädigte oder zerstörte Stücke, für den Neustart
var formen: Array = []
var karte: Array = []        # kurz gemerkte Netzdaten: [Netz, {Fläche: Arrays}]
static var _riss: Array[ShaderMaterial] = []
func _exit_tree() -> void:
	for c in get_children(): if c is StaticBody3D: PhysicsServer3D.body_clear_shapes((c as StaticBody3D).get_rid())
static func was(s: Dictionary) -> String: # Name des getroffenen Teils
	if s.is_empty(): return ""
	var c: Object = s.collider
	if c == null: return ""
	if c.has_meta("teil"): return c.get_meta("teil")
	if c.has_meta("liste"): var l: Array = c.get_meta("liste"); return l[s.shape] if s.shape < l.size() else ""
	return ""
func neu(k: String, d: Dictionary) -> Dictionary:
	var s := {typ = "O", i = 0, j = 0, y = 0, r = 0, art = "holz", hp = 100.0, tor = false, kanten = [], bod = true, p = Vector3.ZERO, vis = [], obj = [], rid = RID(), shp = -1, weg = false, node = null, alt = [], knoten = null, stark = false, gr = Vector3.ONE, netz = null, zeit = 0.0}
	s.merge(d, true); s.max = s.hp; st[k] = s; return s
func _body() -> StaticBody3D: var b := StaticBody3D.new(); b.set_meta("liste", []); add_child(b); return b
func _form(b: StaticBody3D, f: Shape3D, tr: Transform3D, k: String) -> int:
	formen.append(f); var l: Array = b.get_meta("liste"); PhysicsServer3D.body_add_shape(b.get_rid(), f.get_rid(), tr); l.append(k); return l.size() - 1
func ort_feld(p: Vector3) -> Dictionary:
	var k := Vector2i(floori(p.x / F), floori(p.z / F)); if not feld.has(k): feld[k] = {body = _body(), stuecke = []}
	return feld[k]
# Netz eines Bauers übernehmen: Stücke bekommen Kollision und ihre Eckpunktbereiche
func bauer(b: Bauer, netze: Array, daten: Dictionary) -> void: # netze: [[Netz, Materialliste, Bauer]]
	b.marke(""); var body := _body(); var frei := PackedVector3Array(); var bis := 0
	for k: String in daten:
		var d: Dictionary = daten[k]; var s := neu(k, d); var v := PackedVector3Array()
		if b.seg.has(k): for a: Array in b.seg[k].k: v.append_array(b.kol.slice(a[0], a[1]))
		if v.size():
			var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(v); s.shp = _form(body, f, Transform3D.IDENTITY, k); s.rid = body.get_rid(); var bx := AABB(v[0], Vector3.ZERO); for q in v: bx = bx.expand(q)
			s.p = bx.get_center(); s.gr = bx.size
		for n: Array in netze:
			var q: Bauer = n[2]; if not q.seg.has(k): continue
			for m: String in q.seg[k].v:
				var fl: int = (n[1] as Array).find(m); if fl < 0: continue
				for a: Array in q.seg[k].v[m]: s.vis.append([n[0], fl, a[0], a[1], a[2], a[3], n.size() > 3])
		if s.p == Vector3.ZERO and s.typ != "O": s.p = Vector3((s.i + .5) * G.T, s.y * .64 + 1, (s.j + .5) * G.T)
	var alle: Array = []; for k: String in b.seg: for a: Array in b.seg[k].k: alle.append(a)
	alle.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for a: Array in alle:
		if a[0] > bis: frei.append_array(b.kol.slice(bis, a[0]))
		bis = maxi(bis, a[1])
	if b.kol.size() > bis: frei.append_array(b.kol.slice(bis))
	if frei.size(): var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(frei); _form(body, f, Transform3D.IDENTITY, "")
func haus(h: Haus, netze: Array) -> void:
	h.fern.marke(""); bauer(h.b, netze, h.stk)
	for k: String in h.stk: _an(k)
# Bauart einmal zerlegen, danach beliebig oft aufstellen. Formen werden geteilt, Netze verschoben kopiert.
func vorlage(h: Haus, netze: Array) -> Dictionary: # netze wie bei bauer()
	h.b.marke(""); h.fern.marke(""); var li := []; var b := h.b
	for k: String in h.stk:
		var v := PackedVector3Array(); var q := {k = k, d = h.stk[k], f = null, p = Vector3.ZERO, gr = Vector3.ONE, vis = []}
		if b.seg.has(k): for a: Array in b.seg[k].k: v.append_array(b.kol.slice(a[0], a[1]))
		if v.size():
			var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(v); q.f = f; var bx := AABB(v[0], Vector3.ZERO); for x in v: bx = bx.expand(x)
			q.p = bx.get_center(); q.gr = bx.size
		for n in netze.size():
			var bn: Bauer = netze[n][2]; if not bn.seg.has(k): continue
			for m: String in bn.seg[k].v:
				var fl: int = (netze[n][1] as Array).find(m); if fl < 0: continue
				for a: Array in bn.seg[k].v[m]: q.vis.append([n, fl, a[0], a[1], a[2], a[3], netze[n].size() > 3])
		li.append(q)
	var alle: Array = []; for k: String in b.seg: for a: Array in b.seg[k].k: alle.append(a)
	alle.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0]); var frei := PackedVector3Array(); var bis := 0
	for a: Array in alle:
		if a[0] > bis: frei.append_array(b.kol.slice(bis, a[0]))
		bis = maxi(bis, a[1])
	if b.kol.size() > bis: frei.append_array(b.kol.slice(bis))
	var ff: ConcavePolygonShape3D = null; if frei.size(): ff = ConcavePolygonShape3D.new(); ff.backface_collision = true; ff.set_faces(frei)
	var fl := []
	for n: Array in netze:
		var m: ArrayMesh = n[0]; var x := []; for i in m.get_surface_count(): x.append([n[2].s[n[1][i]], m.surface_get_material(i)])
		fl.append(x)
	return {h = h, li = li, frei = ff, netze = fl}
func netze_kopie(v: Dictionary, o: Vector3) -> Array[ArrayMesh]:
	var l: Array[ArrayMesh] = []; var t := Transform3D(Basis.IDENTITY, o)
	for x: Array in v.netze:
		var m := ArrayMesh.new()
		for q: Array in x: var d: Dictionary = q[0]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = t * (d.v as PackedVector3Array); a[Mesh.ARRAY_NORMAL] = d.n; a[Mesh.ARRAY_TANGENT] = d.t; a[Mesh.ARRAY_TEX_UV] = d.u; a[Mesh.ARRAY_TEX_UV2] = d.w; a[Mesh.ARRAY_COLOR] = d.c; a[Mesh.ARRAY_INDEX] = d.i; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(m.get_surface_count() - 1, q[1])
		l.append(m)
	return l
func aufstellen(v: Dictionary, h: Haus, netze: Array[ArrayMesh]) -> void:
	var o: Vector3 = h.ort - (v.h as Haus).ort; var body := _body(); var tr := Transform3D(Basis.IDENTITY, o); var di := h.gi; var dj := h.gj; var dn: int = (h.nr - (v.h as Haus).nr) * 100
	for q: Dictionary in v.li:
		var d: Dictionary = (q.d as Dictionary).duplicate(); d.i += di; d.j += dj; var ka: Array[Vector3i] = []
		for e: Vector3i in q.d.kanten: ka.append(Vector3i(e.x + 2 * di, e.y, e.z + 2 * dj) if e.x < 50000 else Vector3i(e.x + dn, e.y, e.z))
		d.kanten = ka; var k: String = "H%d:%s" % [h.nr, Bauten.schl(d.typ, d.i, d.j, d.y, d.r) if d.typ in ["w", "b"] else (q.k as String).get_slice(":", 1)]; var s := neu(k, d)
		if q.f: s.shp = _form(body, q.f, tr, k); s.rid = body.get_rid(); s.p = q.p + o; s.gr = q.gr
		for a: Array in q.vis: s.vis.append([netze[a[0]], a[1], a[2], a[3], a[4], a[5], a[6]])
		if s.p == Vector3.ZERO: s.p = Vector3((s.i + .5) * G.T, s.y * .64 + 1, (s.j + .5) * G.T)
		_an(k)
	if v.frei: _form(body, v.frei, tr, "")
func _an(k: String) -> void:
	var s: Dictionary = st[k]
	if s.typ in ["w", "b"]: raster[Bauten.schl(s.typ, s.i, s.j, s.y, s.r)] = k
	for e: Vector3i in s.kanten:
		if not kx.has(e): kx[e] = {}
		kx[e][k] = 1
	if s.typ != "O":
		var z := Vector2i(s.i, s.j); if not zelle.has(z): zelle[z] = []
		if not k in zelle[z]: zelle[z].append(k)
func _ab(k: String) -> void:
	var s: Dictionary = st[k]
	if s.typ in ["w", "b"]: raster.erase(Bauten.schl(s.typ, s.i, s.j, s.y, s.r))
	for e: Vector3i in s.kanten: if kx.has(e): kx[e].erase(k)
# Einzelobjekt (Baum, Kiste, Felsen) mit Bildern in MultiMeshes
func objekt(k: String, p: Vector3, art: String, hp: float, form: Shape3D, tr: Transform3D) -> Dictionary:
	var s := neu(k, {p = p, art = art, hp = hp}); var f := ort_feld(p); (f.stuecke as Array).append(k)
	if form: s.shp = _form(f.body, form, tr, k); s.rid = (f.body as StaticBody3D).get_rid()
	return s
func lebt(k: String) -> bool: return st.has(k) and not st[k].weg
# ---------- Schaden zeigen
static func riss(f: float) -> Material: # f: 0 heil … 1 fast zerstört
	if f < .01: return null
	if _riss.is_empty():
		var n := FastNoiseLite.new(); n.noise_type = FastNoiseLite.TYPE_CELLULAR; n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB; n.frequency = .035; n.fractal_type = FastNoiseLite.FRACTAL_NONE; n.domain_warp_enabled = true; n.domain_warp_amplitude = 14; n.domain_warp_frequency = .03
		var im := n.get_seamless_image(256, 256); im.generate_mipmaps(); var t := ImageTexture.create_from_image(im); var sh: Shader = load("res://shaders/riss.gdshader")
		for i in 5: var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("r", t); m.set_shader_parameter("z", Mats.rausch()); m.set_shader_parameter("s", (i + 1) / 5.0); _riss.append(m)
	return _riss[clampi(int(f * 5.0), 0, 4)]
func _daten(n: ArrayMesh, fl: int) -> Array: # Netzdaten einer Fläche, für das zuletzt benutzte Haus gemerkt
	if karte.is_empty() or karte[0] != n: karte = [n, {}]
	if not karte[1].has(fl): karte[1][fl] = n.surface_get_arrays(fl)
	return karte[1][fl]
func _loesen(k: String) -> void: # beschädigtes Hausteil bekommt ein eigenes Netz, damit es wackeln und reißen kann
	var s: Dictionary = st[k]; if s.node or s.vis.is_empty(): return
	var je := {}
	for v: Array in s.vis:
		if v[6]: continue
		var key := [v[0], v[1]]; if not je.has(key): je[key] = []
		je[key].append(v)
	var am := ArrayMesh.new()
	for key: Array in je:
		var d: Array = _daten(key[0], key[1]); var a := []; a.resize(Mesh.ARRAY_MAX); var V := PackedVector3Array(); var N := PackedVector3Array(); var T := PackedFloat32Array(); var U := PackedVector2Array(); var W2 := PackedVector2Array(); var C := PackedColorArray(); var I := PackedInt32Array()
		for v: Array in je[key]:
			var o: int = V.size() - v[2]; V.append_array((d[Mesh.ARRAY_VERTEX] as PackedVector3Array).slice(v[2], v[3])); N.append_array((d[Mesh.ARRAY_NORMAL] as PackedVector3Array).slice(v[2], v[3])); T.append_array((d[Mesh.ARRAY_TANGENT] as PackedFloat32Array).slice(v[2] * 4, v[3] * 4)); U.append_array((d[Mesh.ARRAY_TEX_UV] as PackedVector2Array).slice(v[2], v[3])); W2.append_array((d[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).slice(v[2], v[3])); C.append_array((d[Mesh.ARRAY_COLOR] as PackedColorArray).slice(v[2], v[3]))
			for i in (d[Mesh.ARRAY_INDEX] as PackedInt32Array).slice(v[4], v[5]): I.append(i + o)
		a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TANGENT] = T; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = W2; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_INDEX] = I; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); am.surface_set_material(am.get_surface_count() - 1, (key[0] as ArrayMesh).surface_get_material(key[1]))
	if am.get_surface_count() == 0: return
	var m := MeshInstance3D.new(); m.mesh = am; add_child(m); s.node = m; _leeren(s, false)
func _leeren(s: Dictionary, fern: bool) -> void: # Eckpunkte des Stücks im großen Netz zusammenfallen lassen
	for v: Array in s.vis:
		if v[6] != fern: continue
		var n: ArrayMesh = v[0]; var c: int = v[3] - v[2]; var bild: PackedVector3Array = (_daten(n, v[1])[Mesh.ARRAY_VERTEX] as PackedVector3Array).slice(v[2], v[3]); s.alt.append([n, v[1], v[2], bild.to_byte_array()]); var z := PackedByteArray(); z.resize(c * 12); n.surface_update_vertex_region(v[1], v[2] * 12, z)
func _obj(s: Dictionary, tr: Transform3D, weg := false) -> void:
	for o: Array in s.obj: var t: Transform3D = o[2]; (o[0] as MultiMesh).set_instance_transform(o[1], Transform3D(Basis.from_scale(Vector3.ONE * .0001), t.origin) if weg else Transform3D(tr.basis * t.basis, t.origin + tr.origin))
func zeige(k: String, hp: float, von: Vector3) -> void: # Treffer: Risse und kurzes Nachgeben
	var s: Dictionary = st[k]; if s.weg: return
	s.hp = hp; kaputt[k] = 1; var f := clampf(1.0 - hp / s.max, 0, 1); var ri: Vector3 = (s.p - von) * Vector3(1, 0, 1); ri = ri.normalized() if ri.length() > .01 else Vector3.FORWARD
	if s.vis.size(): _loesen(k)
	var n: Node3D = s.node if s.node else s.knoten
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).material_overlay = riss(f)
		if s.typ != "T": wackeln(n, ri, s.get("ruhe", n.position))
	elif s.obj.size():
		var ax := Vector3.UP.cross(ri).normalized(); var tw := create_tween(); tw.tween_method(func(w: float) -> void: if not s.weg: _obj(s, Transform3D(Basis(ax, sin(w * 22.0) * .035 * (1.0 - w)), Vector3.ZERO)), 0.0, 1.0, .32)
static func wackeln(n: Node3D, ri: Vector3, ruhe := Vector3.ZERO) -> void:
	var tw := n.create_tween(); n.position = ruhe + ri * .055; tw.tween_property(n, "position", ruhe - ri * .025, .06); tw.tween_property(n, "position", ruhe, .09)
func brich(k: String, fallen := true) -> void:
	if not lebt(k): return
	var s: Dictionary = st[k]; s.weg = true; s.hp = 0.0; kaputt[k] = 1; _ab(k)
	if s.shp >= 0: PhysicsServer3D.body_set_shape_disabled(s.rid, s.shp, true)
	if s.node: (s.node as Node).queue_free(); s.node = null
	elif s.vis.size(): _leeren(s, false)
	_leeren(s, true)
	if s.knoten: (s.knoten as Node3D).visible = false
	if s.obj.size():
		_obj(s, Transform3D.IDENTITY, true)
		if s.netz and fallen: # Baum fällt um
			var m := MeshInstance3D.new(); m.mesh = s.netz; m.transform = s.tr; add_child(m); var w := randf() * TAU; var ax := Vector3(cos(w), 0, sin(w)); var b0: Basis = m.basis; var tw := m.create_tween(); tw.tween_method(func(q: float) -> void: m.basis = Basis(ax, q * q * 1.45) * b0, 0.0, 1.0, 1.0); tw.tween_interval(.25); tw.tween_property(m, "position:y", m.position.y - 1.5, .35); tw.tween_callback(m.queue_free)
func heil() -> void: # Karte für die nächste Runde wiederherstellen
	for k: String in kaputt:
		var s: Dictionary = st[k]
		for a: Array in s.alt: (a[0] as ArrayMesh).surface_update_vertex_region(a[1], a[2] * 12, a[3])
		s.alt = []; s.hp = s.max
		if s.node: (s.node as Node).queue_free(); s.node = null
		if s.knoten: (s.knoten as Node3D).visible = true; if s.knoten is GeometryInstance3D: (s.knoten as GeometryInstance3D).material_overlay = null
		if s.weg: s.weg = false; _an(k); if s.shp >= 0: PhysicsServer3D.body_set_shape_disabled(s.rid, s.shp, false)
		if s.obj.size(): _obj(s, Transform3D.IDENTITY)
	kaputt.clear(); karte = []
func in_der_naehe(p: Vector3) -> Array: # Objekte in den Feldern um p
	var a := []; var c := Vector2i(floori(p.x / F), floori(p.z / F))
	for i in range(-1, 2): for j in range(-1, 2): var q := c + Vector2i(i, j); if feld.has(q): a.append_array(feld[q].stuecke)
	return a
func darauf(k: String) -> Array[String]: # Gegenstände, die auf diesem Boden oder Objekt stehen
	var s: Dictionary = st[k]; var a: Array[String] = []; if not s.typ in ["b", "O"] or s.stark: return a
	var y: float = s.y * .64 if s.typ == "b" else s.p.y
	if s.typ == "b" and s.y == 0: return a
	for o: String in in_der_naehe(s.p):
		if o == k: continue
		var q: Dictionary = st[o]; if q.weg: continue
		if s.typ == "b": # zweizeilig, sonst gehört das elif darunter zum inneren if
			if q.p.x > s.i * G.T and q.p.x < (s.i + 1) * G.T and q.p.z > s.j * G.T and q.p.z < (s.j + 1) * G.T and q.p.y > y - .2 and q.p.y < y + 2.6: a.append(o)
		elif not s.netz and q.p.y > y + .08 and q.p.y < y + 1.6 and Vector2(q.p.x - s.p.x, q.p.z - s.p.z).length() < .75: a.append(o)
	return a
