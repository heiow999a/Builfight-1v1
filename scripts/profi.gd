class_name Profi
extends RefCounted
# Der Profi-Bot: rennt mit Wänden, Tunneln und schnellen Edits auf einen Spieler zu, sperrt ihn ein und beendet es in der Box.
# Er schießt nur, wenn der Spieler eingesperrt ist. Entkommt der Spieler, setzt er sofort neu an. Läuft nur beim Gastgeber.
const ID := -777; const NAME := "Blitzedit"; const ORT := Vector3(-265, 0, -265)
const SEITEN := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const SPALTE := [73, 146, 292]
var s: Spiel; var a: Akteur; var o: Akteur; var gejagt := false; var lage := "jagd"; var q: Array = []; var zt := 0.0
var meine: Array[String] = []; var putz := 0.0; var edits := 0; var boxen := 0; var schuesse := 0; var neu_an := 0
var tor := {}; var frei := 0.0; var spalte := 1; var muster := 0; var richt := Vector2i.ZERO
var C := Vector2i.ZERO; var Y := 0; var H := 1; var yw := 0; var n := Vector2i.ZERO; var quer := .85; var zeit := 0.0; var da := 0.0; var akt := 0; var gesperrt := {}; var klettern := {}; var treppe := ""; var takt_b := 0.0; var leer_t := 0.0
var hieb_t := 0.0; var klemm := 0.0; var umweg := 0.0; var umweg_t := 0.0; var F := 1.0; var luft := 0.0; var fest_t := 0.0; var zu_t := 0.0; var probe := false
func _init(sp: Spiel) -> void: s = sp
var flucht := 0.0 # rennt der Spieler gerade weg?
func l_weg() -> float: return eben(o.global_position - a.global_position).length() if o else 0.0
# ---------- Kleine Helfer
func zelle(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / G.T), floori(p.z / G.T))
func mitte(c: Vector2i) -> Vector3: return Vector3((c.x + .5) * G.T, 0, (c.y + .5) * G.T)
func wand(c: Vector2i, v: Vector2i, y: int) -> Array: return [c.x + (1 if v.x > 0 else 0), c.y + (1 if v.y > 0 else 0), y, 1 if v.x else 0]
func schl(t: String, z: Array) -> String: return Bauten.schl(t, z[0], z[1], z[2], z[3] if t in ["w", "r"] else 0)
func eben(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
func hoch(p: Vector3) -> float: return s.welt.hoch(p.x, p.z)
func ebene(p: Vector3) -> int: # Höhenstufe der Fläche unter diesem Punkt
	var h := s.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, .6, 0), p - Vector3(0, 5, 0), 1)); if h.is_empty(): return roundi(hoch(p) / Bauten.S)
	var k := Fest.was(h); if s.bau.teile.has(k) and s.bau.teile[k].typ != "w": return s.bau.teile[k].y
	return roundi(h.position.y / Bauten.S)
func auf_boden(p: Vector3) -> bool: return p.y - hoch(p) < .7
func boden_y(c: Vector2i) -> int: # so tief, dass am Hang keine Lücke unter den Wänden bleibt
	var t := 1e9; var g := -1e9; for i in 2: for j in 2: var h := s.welt.hoch((c.x + i) * G.T, (c.y + j) * G.T); t = minf(t, h); g = maxf(g, h)
	return roundi(minf(t + .25, g) / Bauten.S) if g - t < 1.6 else roundi((t + g) * .5 / Bauten.S - .8)
func baue(t: String, z: Array) -> bool:
	if s.bau.geht(t, z) != "": return false
	s.tat_alle(["bau", t, z, "holz", ID]); meine.append(schl(t, z)); return true
func edit(k: String, m: int, d := .08, r := -1) -> void: q.append(["edit", k, m, r, d * F])
func wandlage(k: String) -> int: # 0 leer, 1 zu und meine, 2 zu und fremd, 3 offen und meine, 4 offen und fremd
	if s.bau.teile.has(k): var t: Dictionary = s.bau.teile[k]; return (1 if t.form == 0 else 3) + (0 if t.von == ID else 1)
	var f: String = s.welt.fest.raster.get(k, ""); if f != "" and s.welt.fest.lebt(f): return 4 if s.welt.fest.st[f].tor else 2
	return 0
func _schlag(k: String) -> void: # fremdes Teil wegschlagen und selbst übernehmen
	if hieb_t > 0: return
	var f: String = s.welt.fest.raster.get(k, k) if not s.bau.teile.has(k) else k; hieb_t = .17 * F; s.tat_alle(["phieb", ID]); s._teilschaden(f, 60 if lage == "box" else 100, a.global_position)
# ---------- Edits nacheinander
func _schlange(dt: float) -> void:
	zt -= dt; var w := 0
	while zt <= 0 and q.size() and w < 6:
		w += 1; var e: Array = q.pop_front()
		match e[0]:
			"edit":
				if s.bau.teile.has(e[1]): s.tat_alle(["raster", e[1], e[2], e[4]]); q.push_front(["form", e[1], e[2], e[3]]); zt = e[4]
			"form":
				if s.bau.teile.has(e[1]): edits += 1; s.tat_alle(["form", e[1], e[2], e[3], ID])
			"bau": baue(e[1], e[2]); zt = .035 * F
			"warte": zt = e[1] * F
# ---------- Takt
func ziel() -> Akteur:
	var b := 1e9; var x: Akteur = null
	for id: int in s.akt:
		var c: Akteur = s.akt[id]; if c.bot or not c.lebt or not c.modus in ["boden", "fahr"]: continue
		var d := c.global_position.distance_to(a.global_position) * (.6 if c == o else 1.0); if d < b: b = d; x = c
	if x and not gejagt:
		if b < 100 and (b < 50 or s.strahl(a.kopf(), (x.kopf() - a.kopf()).normalized(), a.kopf().distance_to(x.kopf()) - .5, a, 1).is_empty()) or a.ki.wt > 0 or s.modus == "br" and s.lebend < 8: gejagt = true
	return x if gejagt else null
func takt(b: Akteur, dt: float) -> void:
	a = b; F = [1.6, 1.15, 1.0, .85, .7][int(G.az("stufe"))]; a.waffe = "flinte"; a.stufe = 4; a.ki.wt -= dt; a.takt -= dt; hieb_t -= dt; takt_b -= dt; zeit += dt; zu_t -= dt; putz += dt; a.spr = false; a.sprint = false; a.ducken = false; a.zielen = false; a.wunsch = Vector2.ZERO
	if a.ladezeit > 0: a.ladezeit -= dt; if a.ladezeit <= 0: a.magazin.flinte = 5
	if putz > 1: putz = 0; _aufraeumen()
	var alt := o; o = ziel(); if o != alt: _neu()
	_schlange(dt)
	if o == null: _ruhe(dt)
	elif lage == "jagd": _jagd(dt)
	else: _box(dt)
	umweg_t -= dt; if umweg_t <= 0: umweg = 0
	a.laufen(dt, hoch(a.global_position))
func _neu() -> void: lage = "jagd"; tor = {}; q.clear(); klettern = {}; gesperrt = {}; treppe = ""; akt = 0; zeit = 0; da = 0
func _aufraeumen() -> void: # alte eigene Teile weit weg vom Geschehen abbauen, damit es flüssig bleibt
	meine = meine.filter(func(k: String) -> bool: return s.bau.teile.has(k)); var zu_viel := meine.size() - 60; if zu_viel <= 0: return
	var weg: Array = []
	for k in meine:
		if weg.size() >= mini(zu_viel, 10): break
		var p: Vector3 = (s.bau.teile[k].node as Node3D).global_position; var nah := p.distance_to(a.global_position) < 12
		for id: int in s.akt: if not s.akt[id].bot and s.akt[id].global_position.distance_to(p) < 16: nah = true
		if not nah: weg.append(k)
	if weg.size(): s.tat_alle(["teilweg", s.bau.folgen(weg)])
func _ruhe(dt: float) -> void: # noch niemand entdeckt: bleibt am Funkturm, bis der Sturm ihn vertreibt
	var p := a.global_position; var zi: Vector3 = a.ki.ziel; a.ki.zt -= dt
	if zi == Vector3.ZERO or eben(zi - p).length() < 2 or a.ki.zt < -9 or s.modus == "br" and eben(zi).distance_to(s.ziel_z) > s.ziel_r:
		a.ki.zt = 0; var w := s.rng.randf() * TAU; var m := ORT if s.modus == "br" else p; if s.modus == "br" and eben(m).distance_to(s.ziel_z) > s.ziel_r - 30: m = Vector3(s.ziel_z.x, 0, s.ziel_z.y)
		a.ki.ziel = m + Vector3(cos(w), 0, sin(w)) * s.rng.randf_range(5, 28)
	_fahre(dt, a.ki.ziel, Vector3.INF, s.im_sturm(p))
# ---------- Laufen und Hindernisse
func _fahre(dt: float, z: Vector3, blick: Vector3, renn := true, genau := false) -> void:
	var p := a.global_position; var d := eben(z - p); var l := d.length(); if l > .01: d /= l
	d = d.rotated(umweg); var g := atan2(-d.x, -d.y); var nb := 0.0
	if blick != Vector3.INF: var e := blick - a.kopf(); g = atan2(-e.x, -e.z); nb = atan2(e.y, eben(e).length())
	elif l < .15: g = a.gier
	a.gier = lerp_angle(a.gier, g, minf(1, dt * 16)); a.neig = lerpf(a.neig, nb, minf(1, dt * 14)); var w := d.rotated(a.gier) * (clampf(l / .6, 0, 1) if genau else 1.0); if l < .10: w = Vector2.ZERO
	a.wunsch = w; a.sprint = renn and l > 1.0; a.tempo_f = (1.3 if l_weg() < 18 else 1.6) if renn else 1.05
	if l > .5: _hindernis(d)
	var v := eben(a.velocity).length(); if w.length() > .4 and v < 1.0: klemm += dt
	else: klemm = maxf(0, klemm - dt * 2)
	if klemm > .5: klemm = 0; a.spr = true; umweg = s.rng.randf_range(.7, 1.7) * (1 if s.rng.randf() < .5 else -1); umweg_t = .55
func _hindernis(d: Vector2) -> void: # eigene Wände aufeditieren, fremde einreißen
	var p := a.global_position; var r3 := Vector3(d.x, 0, d.y)
	for y: float in [.9, 1.6]:
		var h := s.strahl(p + Vector3(0, y, 0), r3, 1.5, a, 1); if h.is_empty() or absf(h.normal.y) > .5: continue
		var k := Fest.was(h); if k == "": return
		if s.bau.teile.has(k) and s.bau.teile[k].von == ID:
			var t: Dictionary = s.bau.teile[k]; if lage == "box" and k in _waende(): return
			if t.typ != "w":
				if h.position.distance_to(p + Vector3(0, y, 0)) < .8: _schlag(k)
				return
			if q.any(func(e: Array) -> bool: return e[1] is String and e[1] == k): return
			var u: float = fposmod((h.position.x if t.r == 0 else h.position.z) / G.T, 1.0); edit(k, SPALTE[clampi(int(u * 3), 0, 2) if t.r == 0 else 2 - clampi(int(u * 3), 0, 2)], .06); return
		if h.position.distance_to(p + Vector3(0, y, 0)) < 1.3: _schlag(k)
		return
func _kreuzt(p: Vector2, z: Vector2, r: Rect2) -> bool: # schneidet die Strecke das Rechteck?
	if r.has_point(p) or r.has_point(z): return true
	var e := r.end; for w: Array in [[r.position, Vector2(e.x, r.position.y)], [Vector2(e.x, r.position.y), e], [e, Vector2(r.position.x, e.y)], [Vector2(r.position.x, e.y), r.position]]: if Geometry2D.segment_intersects_segment(p, z, w[0], w[1]) != null: return true
	return false
func _drumherum(z: Vector3) -> Vector3: # Weg außen an der Box vorbei
	var r := Rect2(C.x * G.T, C.y * G.T, G.T, G.T); var p := eben(a.global_position); var zz := eben(z); if not _kreuzt(p, zz, r.grow(.42)): return z
	var g := r.grow(1.0); var b := 1e9; var x := zz
	for e: Vector2 in [g.position, g.end, Vector2(g.position.x, g.end.y), Vector2(g.end.x, g.position.y)]:
		if _kreuzt(p, e, r.grow(.40)) and not r.grow(.42).has_point(p) or p.distance_to(e) < .5: continue
		var w := p.distance_to(e) + e.distance_to(zz) + (4.0 if _kreuzt(e, zz, r.grow(.42)) else 0.0); if w < b: b = w; x = e
	return Vector3(x.x, z.y, x.y)
# ---------- Anlauf: Tunnel, Rampen, Doppel- und Triple-Edits
func _jagd(dt: float) -> void:
	var p := a.global_position; var op := o.global_position; var d := eben(op - p); var l := d.length(); frei -= dt
	luft = 0.0 if absf(o.velocity.y) < 1.5 or o.modus == "fahr" else luft + dt
	if l < 13.5 and absf(op.y - p.y) < 45 and o.modus == "boden" and luft < .05: _box_an(); return
	if o.modus == "fahr" and l < 5: _fahre(dt, op, op, true); return
	if tor.size(): _durchs_tor(dt); return
	flucht = lerpf(flucht, 1.0 if eben(o.velocity).dot(d / maxf(l, .1)) > 2.5 else 0.0, dt * 2.5)
	if frei <= 0 and l > 15 and (zeit < 14 or flucht < .4) and a.is_on_floor(): if not _plane_tor(d): frei = .3
	if tor.is_empty(): _fahre(dt, op, Vector3.INF, true)
func _plane_tor(d: Vector2) -> bool:
	var p := a.global_position; var ax := absf(d.x) > absf(d.y); if richt != Vector2i.ZERO and absf(absf(d.x) - absf(d.y)) < G.T * 1.2: ax = richt.x != 0
	var v := Vector2i(int(signf(d.x)), 0) if ax else Vector2i(0, int(signf(d.y))); if v == Vector2i.ZERO: return false
	richt = v; var c := zelle(p); var rand := (c.x + (1 if v.x > 0 else 0)) * G.T - p.x if v.x else (c.y + (1 if v.y > 0 else 0)) * G.T - p.z; if absf(rand) < 1.5: c += v
	var nz := c + v; var unten := auf_boden(p); var y := ebene(p) if not unten else boden_y(nz)
	for x: Vector2i in [c, nz]: if s.welt.bei_haus((x.x + .5) * G.T, (x.y + .5) * G.T, 4.2): return false
	muster += 1; var rampe := unten and flucht < .4 and muster % 3 == 1 and eben(o.global_position - p).length() > 26 and c != zelle(p)
	if rampe: # Rampe hoch, oben steht die Wand
		y = roundi(hoch(mitte(c) - Vector3(v.x, 0, v.y) * G.T * .5) / Bauten.S); var r := Bauten.HOCH.find(v); if not baue("r", [c.x, c.y, y, r]): return false
		y += 6
	var w := wand(c, v, y); if not baue("w", w): return false
	var k := schl("w", w); if y * Bauten.S - hoch(mitte(nz)) > .9: baue("b", [nz.x, nz.y, y, 0])
	var sv := Vector2i(v.y, v.x); q.append(["bau", "w", wand(nz, sv, y)]); q.append(["bau", "w", wand(nz, -sv, y)]); q.append(["bau", "b", [nz.x, nz.y, y + 6, 0]])
	spalte = (spalte + 1 + s.rng.randi() % 2) % 3; var m: int = SPALTE[spalte]; if spalte != 1 and s.rng.randf() < .35: m = 11 if spalte == 0 else 38
	match muster % 3:
		0: edit(k, 16, .07); edit(k, 0, .035); edit(k, m, .07) # doppelt
		1: edit(k, [38, 11, 11][spalte], .06); edit(k, 0, .03); edit(k, 16, .055); edit(k, 0, .03); edit(k, m, .06) # dreifach
		2: edit(k, m, .09)
	tor = {k = k, v = v, sp = spalte, z = w, t = 0.0, r = w[3]}; return true
func _durchs_tor(dt: float) -> void:
	var p := a.global_position; var v3 := Vector3(tor.v.x, 0, tor.v.y); tor.t += dt; var u: float = (tor.sp + .5) / 3.0 if tor.r == 0 else 1 - (tor.sp + .5) / 3.0
	var m := Vector3((tor.z[0] + u) * G.T, p.y, tor.z[1] * G.T) if tor.r == 0 else Vector3(tor.z[0] * G.T, p.y, (tor.z[1] + u) * G.T); var vor := (m - p).dot(v3); var seit := eben(m - p - v3 * vor).length(); var steht: bool = s.bau.teile.has(tor.k); var offen: bool = steht and s.bau.teile[tor.k].form in [73, 146, 292, 11, 38]
	if vor < -.65 or tor.t > 2.6 or not steht:
		if steht and vor < 0 and muster % 2 == 0: edit(tor.k, 0, .04)
		tor = {}; frei = (2.0 if l_weg() > 28 else .75) if flucht > .45 else 0.0; return
	var z := m + v3 * 1.6 if offen and (seit < .45 or vor < .5) else m - v3 * (.75 if not offen else .55)
	_fahre(dt, z, m + Vector3(0, 1.5, 0) if vor > .8 else Vector3.INF, true, not offen)
# ---------- Einsperren
func _waende() -> Array:
	var l: Array = []; for v: Vector2i in SEITEN: for i in H: l.append(schl("w", wand(C, v, Y + 6 * i)))
	return l
func _box_an() -> void:
	var op := o.global_position + Vector3(o.velocity.x, 0, o.velocity.z) * .10; lage = "box"; tor = {}; q.clear(); klettern = {}; gesperrt = {}; treppe = ""; akt = 0; zeit = 0; da = 0; takt_b = 0; n = Vector2i.ZERO; probe = false; neu_an += 1; leer_t = 0
	C = zelle(op); Y = boden_y(C) if auf_boden(op) else ebene(o.global_position)
	if auf_boden(op): for k: String in s.bau.zelle.get(C, {}): if s.bau.teile[k].typ == "w" and absf(s.bau.teile[k].y * Bauten.S - op.y) < 1.3: Y = s.bau.teile[k].y # an vorhandene Wände anschließen
	while auf_boden(op) and (Y + 6) * Bauten.S - op.y < 2.0: Y += 1
	H = 2 if op.y + 1.75 > (Y + 6) * Bauten.S else 1; yw = Y + 6 * clampi(floori((o.kopf().y / Bauten.S - Y) / 6.0), 0, 1)
func _drin() -> bool: var p := o.global_position; return zelle(p) == C and p.y > Y * Bauten.S - 1.4 and p.y < (Y + 6 * H) * Bauten.S - .5
func _schliessen() -> bool: # fehlende Seiten sofort setzen; wahr, wenn alles zu ist
	var v2 := eben(o.velocity); var l: Array = SEITEN.duplicate(); l.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return Vector2(x).dot(v2) > Vector2(y).dot(v2)); var zu := true; var ep := mitte(C)
	for i in H:
		for v: Vector2i in l:
			var w := wand(C, v, Y + 6 * i); var k := schl("w", w); var z := wandlage(k)
			if z == 1 or z == 2 or z == 3 and v == n and akt > 0 and i * 6 + Y == yw: continue
			zu = false
			if z == 0:
				if takt_b <= 0 and baue("w", w): takt_b = .045 * F
			elif z == 3:
				if zu_t <= 0: zu_t = .12; edit(k, 0, .04)
			elif a.global_position.distance_to(ep + Vector3(0, a.global_position.y, 0)) < 7.5: _schlag(k)
	var dach := [C.x, C.y, Y + 6 * H, 0]; var dk := s.bau._platz("b", C.x, C.y, Y + 6 * H)
	if dk == "" or not s.bau.teile.has(dk) and not s.welt.fest.lebt(dk): 
		zu = false
		if takt_b <= 0 and baue("b", dach): takt_b = .045 * F
	elif s.bau.teile.has(dk) and s.bau.teile[dk].form != 0:
		if s.bau.teile[dk].von == ID: zu = false; if zu_t <= 0: zu_t = .12; edit(dk, 0, .04)
	return zu
func _anteil(v: Vector2i) -> float: # wie weit der Spieler in der Zelle zur Seite v hin steht
	var p := o.global_position; var u := p.x / G.T - C.x; var w := p.z / G.T - C.y; return (u if v.x > 0 else 1 - u) if v.x else (w if v.y > 0 else 1 - w)
func _seite() -> void: # von welcher Seite er den Abschluss macht
	var b := 1e9; var beste := Vector2i.ZERO
	for v: Vector2i in SEITEN:
		var t := C + v; var m := mitte(t); var w: float = eben(m - a.global_position).length() + gesperrt.get(v, 0) * 25.0; var hy := yw * Bauten.S - hoch(m)
		if hy < -1.5: w += 30
		elif hy > 1.1 and a.global_position.y < yw * Bauten.S - 1.2: w += 9
		if _anteil(-v) < .56: w += 5
		if wandlage(schl("w", wand(C, v, yw))) == 2: w += 4
		var pr := s.bau._platz("r", t.x, t.y, yw); if pr != "": w += 6
		if s.welt.bei_haus(m.x, m.z, .3) and not s.welt.bei_haus(a.global_position.x, a.global_position.z, .3): w += 8
		if w < b: b = w; beste = v
	n = beste; klettern = {}; da = 0; akt = 0; leer_t = 0
	var la := _anteil(Vector2i(absi(n.y), absi(n.x))); quer = .85 if la < .5 else .15
func _platz_vor() -> Vector3: # Standort vor der Wand, seitlich versetzt
	var x := (C.x + (1.42 if n.x > 0 else -.42) if n.x else C.x + quer) * G.T; var z := (C.y + (1.42 if n.y > 0 else -.42) if n.y else C.y + quer) * G.T; return Vector3(x, yw * Bauten.S, z)
func _box(dt: float) -> void:
	var p := a.global_position; var op := o.global_position
	if not _drin() or o.modus != "boden": # entwischt: neu ansetzen
		leer_t += dt; if leer_t > .06: lage = "jagd"; zeit = 0; q.clear(); treppe = ""; tor = {}; frei = .1
		_fahre(dt, op, Vector3.INF, true); return
	leer_t = 0; var kh := Y + 6 * clampi(floori((o.kopf().y / Bauten.S - Y) / 6.0), 0, H - 1); if kh != yw and akt == 0: yw = kh; n = Vector2i.ZERO
	var zu := _schliessen() if p.distance_to(mitte(C) + Vector3(0, op.y, 0)) < 17.5 else false; if zu and not probe: probe = true; boxen += 1
	if n == Vector2i.ZERO or zeit > 5.0 and akt == 0 and klettern.is_empty(): if n != Vector2i.ZERO: gesperrt[n] = gesperrt.get(n, 0) + 1
	if n == Vector2i.ZERO or zeit > 5.0 and akt == 0 and klettern.is_empty(): zeit = 0; _seite()
	var z := _platz_vor(); var stand := C + n
	if z.y - p.y > 1.2 and not (zelle(p) == stand and p.y > z.y - 1.2): da = 0; _hinauf(dt, z); return
	if klettern.size(): klettern = {}; zeit = 0
	if z.y - hoch(mitte(stand)) > .9 and s.bau._platz("b", stand.x, stand.y, yw) == "": baue("b", [stand.x, stand.y, yw, 0])
	var dl := eben(z - p).length(); if dl > .55 or absf(p.y - z.y) > 1.6: da = 0; _fahre(dt, _drumherum(z), o.kopf() if dl < 3 else Vector3.INF, dl > 2.5, dl < 1.5)
	else: _fahre(dt, z, o.kopf(), false, true)
	if dl > 1.6: return
	da += dt; _abschluss(dt)
func _hinauf(dt: float, z: Vector3) -> void: # Rampen bis auf die Höhe des Spielers
	var stand := C + n; var p := a.global_position
	if klettern.is_empty():
		var b := 1e9
		for v: Vector2i in SEITEN:
			if v == -n: continue
			var st := 0; for c in range(1, 9): st = c; if (yw - 6 * c) * Bauten.S <= hoch(mitte(stand + v * c) + Vector3(v.x, 0, v.y) * G.T * .4) + .5: break
			var fuss := mitte(stand + v * st) + Vector3(v.x, 0, v.y) * G.T * .75; var w := eben(fuss - p).length() + st * 4.0
			for c in range(1, st + 1): var x := stand + v * c; var pl := s.bau._platz("r", x.x, x.y, yw - 6 * c); if pl != "" and not (s.bau.teile.has(pl) and s.bau.teile[pl].typ == "r" and s.bau.teile[pl].r == Bauten.HOCH.find(-v)): w += 25
			for c in range(1, st + 1): var x := mitte(stand + v * c); if s.welt.bei_haus(x.x, x.z, 1.5): w += 25
			if w < b: b = w; klettern = {v = v, st = st, fuss = fuss, t = 0.0}
	klettern.t += dt; var v: Vector2i = klettern.v; var r := Bauten.HOCH.find(-v)
	if takt_b <= 0 and eben(klettern.fuss - p).length() < 15 + klettern.st * 5:
		for c in range(klettern.st, -1, -1):
			var x := stand + v * c; var y: int = yw - 6 * c; var typ := "r" if c else "b"; var pl := s.bau._platz(typ, x.x, x.y, y)
			if pl == "" and baue(typ, [x.x, x.y, y, r if c else 0]): takt_b = .05 * F; break
			if c == 0 or q.size(): continue
			var dk := s.bau._platz("b", x.x, x.y, y + 6) # Decke über der Rampe öffnen
			if dk == "": continue
			if s.bau.teile.has(dk) and s.bau.teile[dk].von == ID:
				if s.bau.teile[dk].form == 0: edit(dk, {Vector2i(-1, 0): 5, Vector2i(1, 0): 10, Vector2i(0, -1): 3, Vector2i(0, 1): 12}[-v], .07)
			elif eben(mitte(x) - p).length() < 6: _schlag(dk)
	var q2 := eben(p - mitte(stand)); var lang := q2.dot(Vector2(v)); var ab := absf(q2.dot(Vector2(v.y, v.x))); var auf: bool = ab < 1.9 and lang < (klettern.st + .9) * G.T and lang > -1 and p.y > (yw * Bauten.S) - (lang / G.T - .5) * G.H - .5
	_fahre(dt, mitte(stand) if auf else _drumherum(klettern.fuss), Vector3.INF, true)
	if klettern.t > 4.5 + klettern.st * .8: gesperrt[n] = gesperrt.get(n, 0) + 1; _seite()
# ---------- Abschluss in der Box
func _bit(v: Vector2i) -> int: return 1 if v.x + v.y > 0 else 0
func _halb(hoch_zu: Vector2i, seite: int) -> Array: # halbe Treppe: steigt nach hoch_zu, bleibt nur auf der Seite 0 oder 1 stehen
	var q0 := 0; var q1 := 0
	if hoch_zu.x: q0 = (1 - _bit(hoch_zu)) + seite * 2; q1 = _bit(hoch_zu) + seite * 2
	else: q0 = seite + (1 - _bit(hoch_zu)) * 2; q1 = seite + _bit(hoch_zu) * 2
	for c in range(1, 9): var w := Formen.weg(c); if w[0] == q0 and w[1] == q1: return [c, Formen.zu_r(Formen.treppe(c).exit)]
	return [0, 0]
func _abschluss(_dt: float) -> void:
	if q.size() or zt > 0: return
	var w := wand(C, n, yw); var k := schl("w", w); var lg := wandlage(k)
	if lg == 0: baue("w", w); return
	if lg == 2 or lg == 4: _schlag(k); return # erst die Wand übernehmen
	var rechts := quer > .5; var sp := (2 if rechts else 0) if w[3] == 0 else (0 if rechts else 2)
	match akt:
		0: # Fenster auf, Treppe hinein, Fenster zu
			if not _drin(): return
			akt = 1; edit(k, 16, .08); var fr := _anteil(-n); treppe = ""
			if fr >= .56 and s.bau._platz("r", C.x, C.y, yw) == "": var z := [C.x, C.y, yw, Bauten.HOCH.find(-n)]; treppe = schl("r", z); q.append(["bau", "r", z])
			edit(k, 0, .045)
		1: # oberes Dreieck in die Wand, dann die Treppe zur Seite editieren
			akt = 2; edit(k, 200 if sp == 0 else 416, .10)
			if treppe != "" and s.bau.teile.has(treppe): var h := _halb(-n, 1 if rechts else 0); edit(treppe, h[0], .11, h[1])
			q.append(["warte", .05]); fest_t = 0
		2: _schuss_wenn_frei(k)
		3: # nachsetzen: zu, kurz täuschen, neue Lücke genau zum Kopf
			if a.takt > .30 or a.ladezeit > .30: return
			akt = 2; fest_t = 0; var m := _luecke(w); if s.rng.randf() < .5: edit(k, 16 if m != 16 else 146, .06); edit(k, 0, .035)
			edit(k, m, .08); q.append(["warte", .04])
func _luecke(w: Array) -> int: # Feld, durch das die Linie vom Auge zum Kopf geht
	var e := a.kopf(); var z := o.kopf(); var f := 0.0; var u := 0.0
	if w[3] == 0: f = clampf((w[1] * G.T - e.z) / (z.z - e.z), 0, 1) if absf(z.z - e.z) > .01 else .5; u = lerpf(e.x, z.x, f) / G.T - w[0]
	else: f = clampf((w[0] * G.T - e.x) / (z.x - e.x), 0, 1) if absf(z.x - e.x) > .01 else .5; u = 1 - (lerpf(e.z, z.z, f) / G.T - w[1])
	var h: float = (lerpf(e.y, z.y, f) - w[2] * Bauten.S) / G.H * 3; var c := clampi(int(u * 3), 0, 2); var rand := absf(fposmod(u * 3, 1.0) - .5) > .33 or absf(fposmod(h, 1.0) - .5) > .33
	if h < 1: return SPALTE[c]
	if rand: return 504
	return [8, 16, 32][c] if h < 2 else 448
func _schuss_wenn_frei(k: String) -> void:
	fest_t += 1.0 / 60; var e := a.kopf(); var z := o.kopf(); var d := z - e; var h := s.strahl(e, d.normalized(), d.length() - .3, a, 1)
	if a.takt > 0 or a.ladezeit > 0: return
	if h.is_empty():
		if absf(angle_difference(a.gier, atan2(-d.x, -d.z))) < .12: _schuss(d); akt = 3; q.append(["warte", .10]); edit(k, 0, .05)
		return
	if fest_t < .06: return
	var hk := Fest.was(h)
	if hk == k: akt = 3; edit(k, 0, .04)
	elif hk == treppe and treppe != "": # Treppe verdeckt ihn noch: andere Hälfte, sonst weg damit
		if fest_t < .2: var hb := _halb(-n, 0 if quer > .5 else 1); edit(treppe, hb[0], .08, hb[1]); q.append(["warte", .05]); fest_t = .3
		else: _schlag(hk)
	elif hk != "": _schlag(hk)
	if fest_t > 1.2: fest_t = 0; quer = 1 - quer; akt = 3
func _schuss(d: Vector3) -> void:
	if a.magazin.get("flinte", 0) <= 0: a.ladezeit = 2.2 * F; return
	a.magazin.flinte -= 1; a.takt = .95; schuesse += 1; var W: Dictionary = Waffen.W.flinte; var g: float = [.45, .70, .85, .93, .98][int(G.az("stufe"))] - minf(.35, eben(o.velocity).length() * .05); var kopf := s.rng.randf() < g
	var zi := o.kopf() if kopf else o.global_position + Vector3(s.rng.randf_range(-.5, .5), 1.0, s.rng.randf_range(-.5, .5)); s.tat_alle(["schuss", zi, "flinte", ID]); a.sol.pump = 1.0
	s._schaden(o.id, W.sch * W.n * Waffen.STUFE[4][2] * (W.kopf if kopf else .55) * clampf(1.1 - d.length() / W.weit, .3, 1), ID)
