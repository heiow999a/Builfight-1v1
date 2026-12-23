class_name Bauer
# Sammelt Flächen je Material und macht daraus Netze; "kol" sind die Kollisionsdreiecke.
var s := {}
var kol := PackedVector3Array()
var licht := Callable()      # func(p, n) -> float: vorberechneter Himmelsanteil
var ton := Color(.5, .5, .5) # r Schaden, g Zufall, b Helligkeit (Mischmaterial) bzw. Tönung
var stk := ""; var seg := {}; var _mz := {}; var _kz := 0 # Stücke: Name -> {v: {Material: [[von, bis, Index von, bis]]}, k: [[von, bis]]}
func marke(k: String) -> void: # alles ab hier gehört zu Stück k ("" = unzerstörbar)
	for m: String in s:
		var d: Dictionary = s[m]; var a: Array = _mz.get(m, [0, 0]); var n: int = d.v.size()
		if n > a[0]:
			if stk != "":
				if not seg.has(stk): seg[stk] = {v = {}, k = []}
				if not seg[stk].v.has(m): seg[stk].v[m] = []
				seg[stk].v[m].append([a[0], n, a[1], d.i.size()])
			_mz[m] = [n, d.i.size()]
	if kol.size() > _kz:
		if stk != "":
			if not seg.has(stk): seg[stk] = {v = {}, k = []}
			seg[stk].k.append([_kz, kol.size()])
		_kz = kol.size()
	stk = k
func liste(teil := 0) -> Array: # Materialien in der Reihenfolge der Netzflächen
	var a := []; for m: String in s: if not (teil and (m.ends_with("#") or m == "glas") != (teil == 2)): a.append(m)
	return a
var um := {} # Fassadenstil: Baustoff -> anderer Baustoff
var sk := Vector2.ONE; var l2 := Vector2.ZERO; var tn := Color.WHITE # Skalierung, Lage und Tönung des gerade benutzten Baustoffs
func _s(m: String) -> Dictionary:
	if um.size(): m = um.get(m, m)
	var q: Variant = Mats.STOFF.get(m.trim_suffix("#")); if q == null: sk = Vector2.ONE; l2 = Vector2.ZERO; tn = Color.WHITE
	else: sk = q[1]; l2 = Vector2(q[0], 0.0 if (q as Array).size() < 4 else (q[3] if licht.is_valid() else .22)); tn = q[2]; m = Mats.gruppe(m)
	if not s.has(m): s[m] = {w = PackedVector2Array(), v = PackedVector3Array(), n = PackedVector3Array(), t = PackedFloat32Array(), u = PackedVector2Array(), c = PackedColorArray(), i = PackedInt32Array()}
	return s[m]
# Rechteck: Ecke o, Kanten u/v, Normale n; UV in Metern ab uv0; Unterteilung für das vorberechnete Licht
func face(m: String, o: Vector3, u: Vector3, v: Vector3, n: Vector3, uv0 := Vector2.ZERO, nu := 1, nv := 1, farbe := Color(-1, 0, 0)) -> void:
	var d := _s(m); var b: int = d.v.size(); var lu := u.length(); var lv := v.length(); var tg := u / maxf(lu, .0001); var f := tn if farbe.r < 0 else (tn * farbe).clamp()
	var w := 1.0 if n.cross(tg).dot(v) < 0 else -1.0
	for j in nv + 1:
		for i in nu + 1:
			var a := float(i) / nu; var e := float(j) / nv; var p := o + u * a + v * e
			d.v.append(p); d.n.append(n); d.t.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, w])); d.u.append(Vector2(uv0.x + a * lu, uv0.y - e * lv) * sk); d.w.append(l2); f.a = licht.call(p, n) if licht.is_valid() else 1.0; d.c.append(f)
	var cw := u.cross(v).dot(n) < 0
	for j in nv:
		for i in nu:
			var k := b + j * (nu + 1) + i; var q := k + nu + 1
			d.i.append_array(PackedInt32Array([k, k + 1, q, k + 1, q + 1, q] if cw else [k, q, k + 1, k + 1, q, q + 1]))
func tri(m: String, a: Vector3, b: Vector3, c: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	var d := _s(m); var k: int = d.v.size(); var tg := (b - a).normalized(); var ps := [a, b, c]; var us := [ua, ub, uc]
	for i in 3:
		d.v.append(ps[i]); d.n.append(n); d.t.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, 1.0])); d.u.append(us[i] * sk); d.w.append(l2); var f := tn; f.a = licht.call(ps[i], n) if licht.is_valid() else 1.0; d.c.append(f)
	d.i.append_array(PackedInt32Array([k, k + 1, k + 2] if (b - a).cross(c - a).dot(n) < 0 else [k, k + 2, k + 1]))
# Quader (Mitte, Größe, Drehung). laengs: Achse, der die Holzmaserung folgt (0 x, 1 y, 2 z)
func box(m: String, c: Vector3, g: Vector3, b := Basis.IDENTITY, laengs := 1, weg := 0, fest := false, farbe := Color(-1, 0, 0)) -> void:
	var h := g * .5; var X := b.x * h.x; var Y := b.y * h.y; var Z := b.z * h.z; var ax := [X, Y, Z]; var uz := Vector2(fposmod(c.x * 1.7 + c.y, 3.0), fposmod(c.z * 1.3 + c.y * .7, 3.0))
	for a in 3:
		for sg: float in [1.0, -1.0]:
			if weg & (1 << (a * 2 + (0 if sg > 0 else 1))): continue
			var n: Vector3 = (ax[a] as Vector3).normalized() * sg; var p := (a + 1) % 3; var q := (a + 2) % 3
			if q == laengs or (a == laengs and q == 1): pass
			elif p == laengs: var z := p; p = q; q = z
			var P: Vector3 = ax[p]; var Q: Vector3 = ax[q]
			face(m, c + (ax[a] as Vector3) * sg - P - Q, P * 2, Q * 2, n, uz, 1, 1, farbe)
	if fest: kbox(c, g, b)
func kbox(c: Vector3, g: Vector3, b := Basis.IDENTITY) -> void:
	var h := g * .5; var e: Array[Vector3] = []
	for i in 8: e.append(c + b * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	for f: Array in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]: kol.append_array(PackedVector3Array([e[f[0]], e[f[1]], e[f[2]], e[f[0]], e[f[2]], e[f[3]]]))
func balken(m: String, a: Vector3, b: Vector3, w: float, h := -1.0, farbe := Color(-1, 0, 0)) -> void:
	var d := b - a; var l := d.length(); var z := d / l; var x := z.cross(Vector3.UP); x = Vector3.RIGHT if x.length() < .01 else x.normalized(); var y := x.cross(z)
	box(m, (a + b) * .5, Vector3(w, h if h > 0 else w, l), Basis(x, y, -z), 2, 0, false, farbe)
func rohr(m: String, a: Vector3, b: Vector3, r1: float, r2: float, seiten := 8, deckel := false) -> void:
	var z := (b - a).normalized(); var x := z.cross(Vector3.UP); x = Vector3.RIGHT if x.length() < .01 else x.normalized(); var y := z.cross(x); var d := _s(m); var k: int = d.v.size(); var l := (b - a).length()
	for i in seiten + 1:
		var t := TAU * i / seiten; var n := x * cos(t) + y * sin(t); var tg := -x * sin(t) + y * cos(t)
		for e in 2:
			d.v.append((a if e == 0 else b) + n * (r1 if e == 0 else r2)); d.n.append(n); d.t.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, 1.0])); d.u.append(Vector2(t * (r1 + r2) * .5, -l * e) * sk); d.w.append(l2); var f := tn; f.a = licht.call(d.v[-1], n) if licht.is_valid() else 1.0; d.c.append(f)
	for i in seiten: var q := k + i * 2; d.i.append_array(PackedInt32Array([q, q + 1, q + 2, q + 2, q + 1, q + 3]))
	if deckel:
		for i in seiten:
			var t := TAU * i / seiten; var t2 := TAU * (i + 1) / seiten; var p := x * cos(t) * r2 + y * sin(t) * r2; var q := x * cos(t2) * r2 + y * sin(t2) * r2
			tri(m, b, b + p, b + q, z, Vector2.ZERO, Vector2(p.dot(x), p.dot(y)), Vector2(q.dot(x), q.dot(y)))
func netz(teil := 0) -> ArrayMesh: # 0 alles, 1 Hülle, 2 Innenleben
	var am := ArrayMesh.new()
	for m: String in s:
		if teil and (m.ends_with("#") or m == "glas") != (teil == 2): continue
		var d: Dictionary = s[m]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = d.v; a[Mesh.ARRAY_NORMAL] = d.n; a[Mesh.ARRAY_TANGENT] = d.t; a[Mesh.ARRAY_TEX_UV] = d.u; a[Mesh.ARRAY_TEX_UV2] = d.w; a[Mesh.ARRAY_COLOR] = d.c; a[Mesh.ARRAY_INDEX] = d.i
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); am.surface_set_material(am.get_surface_count() - 1, Mats.hol(m.trim_suffix("#")))
	return am
func koerper() -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(kol); c.shape = f; b.add_child(c); return b
