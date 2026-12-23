class_name PruefTreffer
extends RefCounted
# Trifft die Spitzhacke (und jeder Schuss) genau das, was unter dem Fadenkreuz liegt? Viele Winkel, Abstände, Blickhöhen und h_offset-Werte.
# Die Wahrheit kommt aus einem anderen Weg als im Spiel: gedreht wird, bis der Zielpunkt laut unproject_position in der Bildmitte liegt.
var p: Pruef; var m: Node3D; var s: Spiel
func _init(q: Pruef) -> void: p = q; m = q.m
func stell(o: Vector3, y := -99.0) -> void:
	var a := s.ich; a.global_position = Vector3(o.x, m.welt.hoch(o.x, o.z) + .02 if y < -90 else y, o.z); a.velocity = Vector3.ZERO; a.g0 = a.global_position; a.g1 = a.global_position; a.modus = "boden"; s.kpos = a.kopf()
func ziele(P: Vector3) -> bool: # Blick drehen, bis P in der Bildmitte liegt
	var a := s.ich; var mi: Vector2 = m.get_viewport().get_visible_rect().size * .5; var d := P - a.kopf(); a.gier = atan2(-d.x, -d.z); a.neig = 0
	for i in 60:
		s.ruck = 0; s.kamera(1.0); s.kamera(1.0); var k := s.kam
		if k.is_position_behind(P): a.gier += .4; continue
		var f := k.unproject_position(P) - mi; if f.length() < .6: return true
		var h := tan(deg_to_rad(k.fov) * .5) / mi.y; a.gier -= atan(f.x * h) * .7; a.neig = clampf(a.neig - atan(f.y * h) * .7, -1.35, 1.3)
	return false
func gleich(h: Dictionary, z: Dictionary) -> bool: return h.size() > 0 and (Fest.was(h) == z.k if z.has("k") else h.collider == z.o)
func alt() -> Dictionary: return s.strahl(s.ich.kopf(), -s.kam.global_basis.z, Waffen.W.hacke.weit, s.ich) # so wurde bis 7.1.1 getroffen
func lauf() -> void:
	m.beginnen("bau", 5); s = m.spiel; await p.phys(4); s.set_physics_process(false); s.set_process(false); var w: Welt = m.welt; var a := s.ich; s.waehlen(0, true); var li := []
	var bk := w.fest.st.keys().filter(func(k: String) -> bool: return k[0] == "T" and w.fest.st[k].p.distance_to(Vector3(-150, 0, 60)) < 130)
	for i in 5: var k: String = bk[(i * 37) % bk.size()]; var q: Vector3 = w.fest.st[k].p; li.append({n = "Baum", k = k, p = q, r = .3, y = [.5, 1.1, 1.7]})
	var zs := [["w", [-30, 11, 0, 0], 0], ["w", [-33, 14, 0, 0], 0], ["r", [-26, 10, 0, 0], 0]]
	for z: Array in zs: s.bau.setzen(z[0], z[1], "holz"); var k: String = s.bau.teile.keys()[-1]; var n: Node3D = s.bau.teile[k].node; li.append({n = "Wand" if z[0] == "w" else "Rampe", k = k, p = n.global_position, r = .25 if z[0] == "w" else 2.7, y = [.7, 1.5, 2.6] if z[0] == "w" else [.4], nah = z[0] == "w"})
	var e := s._bot_neu(-500, "Gegner", 900); e.global_position = Vector3(-140, w.hoch(-140, 40) + .02, 40); li.append({n = "Gegner", o = e, p = e.global_position, r = .36, y = [.5, 1.1, 1.6]})
	var fz: Fahrzeug = s.fahrz[901]; li.append({n = "Quad", o = fz, p = fz.global_position, r = 1.0, y = [.7]}); var kt: Fahrzeug = s.fahrz[902]; li.append({n = "Hubschrauber", o = kt, p = kt.global_position, r = 2.0, y = [1.3]})
	var tp := Vector3(-160, w.hoch(-160, 38), 38); s._kiste(9001, tp, .3); var tr: Truhe = s.kisten[9001].node; li.append({n = "Truhe", o = tr.find_children("*", "StaticBody3D", true, false)[0], p = tp, r = .6, y = [.35, .6]})
	var rq := w.fest.st.keys().filter(func(k: String) -> bool: return w.fest.st[k].typ == "O" and k[0] != "T" and w.fest.st[k].shp >= 0 and w.fest.st[k].gr == Vector3.ONE and w.fest.st[k].p.y < w.hoch(w.fest.st[k].p.x, w.fest.st[k].p.z) + .5)
	var gz := 0
	for i in rq.size(): # Requisiten, die frei stehen: nur solche, die ein senkrechter Strahl findet
		var k: String = rq[(i * 71) % rq.size()]; var q: Vector3 = w.fest.st[k].p; var h := s.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 3, 0), q - Vector3(0, .5, 0), 1)); if h.is_empty() or Fest.was(h) != k: continue
		var ho: float = h.position.y - q.y; if ho < .5 or ho > 2.0: continue
		li.append({n = "Requisite", k = k, p = q, r = .5, y = [ho * .5, ho * .85]}); gz += 1; if gz >= 6: break
	await p.phys(3); var su := {}; var fehl := 0; var raum := s.get_world_3d().direct_space_state; var mitte: Vector2 = m.get_viewport().get_visible_rect().size * .5
	for z: Dictionary in li:
		if not su.has(z.n): su[z.n] = [0, 0, 0, 0]
		for wi in 10: for ab: float in [.55, 1.0, 1.6, 2.2]: for yy: float in z.y: for ho: float in [0.0, -.7, .7]:
			var ri := TAU * wi / 10 + .13; if z.has("nah") and absf(sin(ri)) > .8: continue
			var P: Vector3 = z.p + Vector3(0, yy, 0); stell(z.p + Vector3(sin(ri), 0, cos(ri)) * (z.r + ab)); s.kam.h_offset = ho; a.ducken = wi % 4 == 3
			if raum.intersect_shape(_kaps(a.global_position), 1).size(): continue # Platz ist besetzt
			if not ziele(P): continue
			var h0 := raum.intersect_ray(PhysicsRayQueryParameters3D.create(s.kam.project_ray_origin(mitte), P + (P - s.kam.global_position).normalized() * .4, 3, s._freunde())); if not gleich(h0, z): continue # verdeckt
			var g := a.global_position; if (h0.position as Vector3).distance_to(Vector3(g.x, clampf(h0.position.y, g.y + .4, a.kopf().y), g.z)) > Waffen.W.hacke.weit - .05: continue # zu weit weg
			su[z.n][0] += 1; var t := s.hackziel(); if gleich(t, z): su[z.n][1] += 1
			elif fehl < 10: fehl += 1; print("  DANEBEN ", z.n, " Winkel %d Abstand %.1f Höhe %.1f h_offset %.1f getroffen=" % [wi, ab, yy, ho], Fest.was(t) if t else "nichts", " ", t.get("collider"))
			if gleich(alt(), z): su[z.n][2] += 1
			var sc: Dictionary = s.zielstrahl(240.0).s; if gleich(sc, z) and (s._freie_bahn(a.kopf(), sc.position, s._freunde()).is_empty() or gleich(s._freie_bahn(a.kopf(), sc.position, s._freunde()), z)): su[z.n][3] += 1
	s.kam.h_offset = 0; a.ducken = false; var sg := [0, 0, 0, 0]
	for n: String in su: for i in 4: sg[i] += su[n][i]
	for n: String in su: print("TREFFER %-13s Fälle %4d, Hacke trifft %4d (vorher %4d), Schuss trifft %4d" % [n, su[n][0], su[n][1], su[n][2], su[n][3]])
	print("TREFFER gesamt Fälle ", sg[0], ", Hacke ", sg[1], ", alte Rechnung ", sg[2], ", Schuss ", sg[3])
	# Außer Reichweite, durch Teamkameraden hindurch, nicht durch Wände
	var b0: Dictionary = li[0]; stell(b0.p + Vector3(4.6, 0, 0)); ziele(b0.p + Vector3(0, 1.2, 0)); var weit := s.hackziel(); print("TREFFER zu weit weg: ", "ok" if weit.is_empty() or Fest.was(weit) != b0.k else "FEHLER")
	stell(e.global_position + Vector3(0, 0, 2.0)); var f := s._bot_neu(-501, "Freund", a.team); f.global_position = e.global_position + Vector3(.1, 0, .9); await p.phys(2); ziele(e.global_position + Vector3(0, 1.2, 0)); print("TREFFER durch Teamkameraden: ", "ok" if gleich(s.hackziel(), {o = e}) else "FEHLER")
	s.bau.setzen("w", [-28, 8, 0, 0], "holz"); e.global_position = Vector3(-27.5 * G.T, w.hoch(-27.5 * G.T, 40.6), 8 * G.T - .8); f.global_position.x += 40; await p.phys(2); stell(Vector3(-27.5 * G.T, 0, 8 * G.T + .9)); ziele(e.global_position + Vector3(0, 1.2, 0)); var hw := s.hackziel(); print("TREFFER nicht durch Wände: ", "ok" if hw.size() and not hw.collider is Akteur else "FEHLER")
	# Echte Schläge und Schüsse mit laufender Physik: kommt der Schaden am anvisierten Stück an?
	e.queue_free(); s.akt.erase(-500); f.queue_free(); s.akt.erase(-501); s.set_physics_process(true); s.set_process(true); G.args["auto"] = "1"; var gut := 0; var ges := 0; var echt := li.filter(func(z: Dictionary) -> bool: return z.n in ["Baum", "Wand", "Requisite"])
	for z: Dictionary in echt:
		for wi in 3:
			if s.bau.leben(z.k).is_empty(): break
			var ri := TAU * wi / 3 + (.2 if z.n != "Wand" else -.3); stell(z.p + Vector3(sin(ri), 0, cos(ri)) * (z.r + 1.3)); a.g0 = Vector3.INF
			if raum.intersect_shape(_kaps(a.global_position), 1).size(): continue
			await p.phys(3); if not ziele(z.p + Vector3(0, z.y[-1], 0)) or not gleich(s.zielstrahl(3.5).s, z): continue
			for art in 2:
				var h0: float = s.bau.leben(z.k)[0]; ges += 1
				if art == 0: s.waehlen(0, true); a.takt = 0; await p.phys(2); s._hieb(); await p.phys(22)
				else: a.slots[0] = {art = "praezision", st = 0, mag = 1}; s.waehlen(1, true); a.takt = 0; await p.phys(2); s.schiessen(); await p.phys(3)
				var l := s.bau.leben(z.k); if l.is_empty() or l[0] < h0: gut += 1
				else: print("  OHNE SCHADEN ", z.n, " ", "Schuss" if art else "Hieb")
				if l.is_empty(): break
	print("TREFFER echte Hiebe und Schüsse: ", gut, " von ", ges, " mit Schaden am anvisierten Stück")
func _kaps(q: Vector3) -> PhysicsShapeQueryParameters3D: var k := CapsuleShape3D.new(); k.radius = .3; k.height = 1.5; var x := PhysicsShapeQueryParameters3D.new(); x.shape = k; x.transform = Transform3D(Basis.IDENTITY, q + Vector3(0, 1.05, 0)); x.collision_mask = 1; return x
