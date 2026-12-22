extends Node3D
var welt: Welt
func _ready() -> void:
	var t0 := Time.get_ticks_msec(); Licht.aufbauen(self); welt = Welt.new(); add_child(welt); await welt.bauen(func(f: float, s: String) -> void: print("%.2f %s %d ms" % [f, s, Time.get_ticks_msec() - t0]); await get_tree().process_frame)
	print("Welt fertig ", Time.get_ticks_msec() - t0, " ms")
	var cam := Camera3D.new(); cam.fov = 62; cam.far = 900; add_child(cam); cam.make_current(); var so := Soldat.new(); add_child(so); so.nimm("gewehr")
	var S: Array = [["strasse", Vector3(133.5, 0, -88), 0.0, 1], ["dorf", Vector3(18, 0, 2.5), 1.45, 1], ["flug", Vector3(24, 46, 52), 0.35, 2], ["innen", Vector3(26.5, 0, -12.0), .75, 1], ["halle", Vector3(150, 0, -110), .3, 1], ["figur", Vector3(6, 0, -34), 2.6, 3], ["treppe", Vector3(23.2, 0, -11.9), -.42, 1], ["figur2", Vector3(6, 0, -34), .4, 3], ["wald", Vector3(-70, 0, -90), 1.0, 1]]
	for s: Array in S:
		if G.args.has("nur") and not (s[0] in str(G.args["nur"]).split(",")): continue
		var p: Vector3 = s[1]; p.y += maxf(welt.hoch(p.x, p.z), .06); so.position = p; so.rotation.y = s[2]; so.schirm_auf(s[3] == 2); so.neig = -.05; var bs := Basis(Vector3.UP, s[2]) * Basis(Vector3.RIGHT, -.04 if s[3] != 2 else -.22); var kopf := p + Vector3(0, 1.62, 0); cam.basis = bs
		cam.position = kopf + bs * (Vector3(.62, .12, 2.35) if s[3] == 1 else Vector3(0, 1.9, 7.5)); if s[3] == 3: cam.position = p + Basis(Vector3.UP, s[2] + PI * .82) * Vector3(0, 1.3, -2.9); cam.look_at(p + Vector3(0, 1.0, 0))
		for k in 200: welt.gras_um(cam.position, true)
		for k in 8: so.schritt(.1); await get_tree().process_frame
		var t := Time.get_ticks_msec(); await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.save_png("%s/%s.png" % [G.args.get("aus", "user://"), s[0]]); print(s[0], " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Aufrufe")
		var _t := t
	get_tree().quit()
