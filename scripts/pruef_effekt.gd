class_name PruefEffekt
extends RefCounted
# Bildfolgen: Truhe öffnen, Wand zerschlagen, Quad in drei Schadensstufen und Explosion, Kamerawackeln. Ohne Karte, damit es auch ohne Grafikkarte schnell geht. Prüft nebenbei die Obergrenzen.
var p: Pruef; var m: Node3D; var s: Spiel; var bogen: Image; var zeile := 0; var spalte := 0; const B := Vector2i(300, 220); const SP := 8
func _init(q: Pruef) -> void: p = q; m = q.m
func ruhig(sek: float) -> void: # Zeit in festen Schritten laufen lassen, ohne zu zeichnen
	var z := 0.0
	while z < sek: await m.get_tree().process_frame; z += m.get_process_delta_time()
func bild(z: Vector3, weit: float, hoch := 1.2, w := .7) -> void:
	if bogen == null: return
	var k: Camera3D = m.kam; k.h_offset = 0; k.fov = 45; k.global_position = z + Vector3(sin(w) * weit, hoch, cos(w) * weit); k.look_at(z); s.fx.wackeln(k); RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw
	var im: Image = m.get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var g := im.get_size(); var br := mini(g.x, g.y * B.x / B.y); var aus := im.get_region(Rect2i((g.x - br) / 2, 0, br, g.y)); aus.resize(B.x, B.y); bogen.blit_rect(aus, Rect2i(Vector2i.ZERO, B), Vector2i(spalte * B.x, zeile * B.y)); spalte += 1; RenderingServer.render_loop_enabled = false
func lauf() -> void:
	m.beginnen("bau", 5); s = m.spiel; await p.phys(4); await p.warte(2); m.hud.visible = false; G.E.fps_an = 0.0; s.ich.visible = false; s.set_physics_process(false); s.set_process(false); m.leistung.set_process(false); Engine.max_fps = 0; var mit := DisplayServer.get_name() != "headless"
	if mit:
		bogen = Image.create(B.x * SP, B.y * 6, false, Image.FORMAT_RGB8); m.welt.visible = false; RenderingServer.render_loop_enabled = false; m.sonne.directional_shadow_max_distance = 30
		var bo := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); bo.mesh = pm; var bm := StandardMaterial3D.new(); bm.albedo_color = Color(.30, .33, .24); bm.roughness = 1; bo.material_override = bm; m.add_child(bo); bo.global_position = Vector3(-150, m.welt.hoch(-150, 60) - .02, 60)
	var O := Vector3(-150, m.welt.hoch(-150, 60), 60); s._kiste(9001, O, .0); await ruhig(.1); await bild(O + Vector3(0, .6, 0), 3.4); s.tat_alle(["kiste", 9001, 5]); var alt := 0.0
	for t: float in [.10, .24, .45, .70, 1.0, 1.5, 2.6]: await ruhig(t - alt); alt = t; await bild(O + Vector3(0, .6, 0), 3.4)
	zeile += 1; spalte = 0; s.bau.setzen("w", [-29, 10, 0, 0], "holz"); s.bau.setzen("w", [-28, 10, 0, 0], "ziegel"); s.bau.setzen("w", [-27, 10, 0, 0], "metall"); var W := Vector3(-27.5 * G.T, O.y + 1.6, 10 * G.T); await ruhig(.2); await bild(W, 13.0)
	var ks: Array = s.bau.teile.keys()
	for f: float in [.6, .3]:
		for k: String in ks: s.bau.zeige(k, s.bau.teile[k].max * f, W + Vector3(0, 0, 4))
		await ruhig(.2); await bild(W, 13.0)
	for k: String in ks: s._teilschaden(k, 9999)
	alt = 0
	for t: float in [.06, .2, .45, .9, 1.6]: await ruhig(t - alt); alt = t; await bild(W, 13.0)
	zeile += 1; spalte = 0; var f: Fahrzeug = s.fahrz[901]; var Q := O + Vector3(9, 0, 0); f.global_position = Q; f.g0 = f.global_transform; f.g1 = f.g0
	for h: float in [1.0, .6, .38, .15]: f.hp = 400 * h; f._wach = true; f.zeigen(.02); await ruhig(1.3); f.zeigen(.02); await bild(Q + Vector3(0, .8, 0), 5.0)
	s._fz_schaden(901, 9999); alt = 0
	for t: float in [.05, .15, .30, .50]: await ruhig(t - alt); alt = t; await bild(Q + Vector3(0, 1.2, 0), 9.0)
	zeile += 1; spalte = 0
	for t: float in [.70, .95, 1.3, 1.8, 2.4, 3.2]: await ruhig(t - alt); alt = t; await bild(Q + Vector3(0, 1.2, 0), 9.0)
	zeile += 1; spalte = 0; s._bruch(W, "holz", Vector3(4.6, 3.4, .3)) # Hubschrauber und Hieb
	var hk: Fahrzeug = s.fahrz[902]; hk.hp = 90; hk._wach = true; hk.zeigen(.02); await ruhig(1.5); await bild(hk.global_position + Vector3(0, 1.8, 0), 12.0); var HP := hk.global_position + Vector3(0, 1.8, 0); s._fz_schaden(902, 9999); alt = 0
	for t: float in [.08, .25, .6, 1.2]: await ruhig(t - alt); alt = t; await bild(HP, 14.0)
	if mit: bogen.save_png("%s/effekt.png" % p.aus); print("BILD effekt"); RenderingServer.render_loop_enabled = true
	# Obergrenzen: hundert Brüche und zwanzig Explosionen auf einmal legen nichts Neues an
	var kn := m.get_tree().get_node_count(); var ob := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	for i in 100: s._bruch(O + Vector3(i % 10, 1, i / 10), Bauten.ARTEN[i % 3], Vector3(4, 3, .3))
	for i in 20: s.fx.knall(O + Vector3(i, 1, 0))
	var z := s.fx.zahl(); var gr: int = Effekte.VORRAT[G.qual] * 4; var w0 := s.fx.wackel; await ruhig(3.5); print("EFFEKT Stücke gleichzeitig ", z, " (Grenze ", gr, "), Wackeln ", w0, " (Grenze 1), Knoten ", kn, " -> ", m.get_tree().get_node_count(), ", Objekte ", ob, " -> ", int(Performance.get_monitor(Performance.OBJECT_COUNT)), ", danach aktiv ", s.fx.zahl())
	var gm := 0.0; s.fx.wackel = 1.0
	for i in 200: var k := Camera3D.new(); m.add_child(k); s.fx._zeit = i * .037; s.fx.wackeln(k); gm = maxf(gm, rad_to_deg(k.global_basis.get_rotation_quaternion().angle_to(Quaternion.IDENTITY))); k.free()
	print("EFFEKT Kamera wackelt höchstens %.2f Grad" % gm)
