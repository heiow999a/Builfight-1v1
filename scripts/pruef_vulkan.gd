class_name PruefVulkan
extends RefCounted
# Vergleicht Renderer: Zeit je Bild an drei Orten und ein Bild je Ort (nur mit --test=vulkan). Auf einem Rechner ohne Grafikkarte zählt nur das Verhältnis.
static func lauf(p: Pruef) -> void:
	var m := p.m; m.beginnen("bau", 5); var s: Spiel = m.spiel; s._voll(s.ich); s.waehlen(1, true); m.set_process(false); if m.leistung: m.leistung.set_process(false)
	Engine.max_fps = 0; G.E.fps_an = 0.0; var art := RenderingServer.get_current_rendering_method(); print("VULKAN Verfahren ", art, " Gerät ", RenderingServer.get_video_adapter_name(), " msaa=", m.get_viewport().msaa_3d, " ssao=", m.env.ssao_enabled)
	for q: Array in [["dorf", Vector3(18, 0, 2.5), 1.45], ["wald", Vector3(-90, 0, 60), .6], ["innen", Vector3(23.2, 0, -11.9), -.42]]:
		p.hin(q[1], q[2]); s.kpos = s.ich.kopf(); await p.warte(2); p.gras(); await p.warte(3); s.set_physics_process(false); var t := Time.get_ticks_usec(); var n := int(G.args.get("n", "4"))
		for i in n: await RenderingServer.frame_post_draw
		print("VULKAN %s %s %.0f ms je Bild" % [art, q[0], (Time.get_ticks_usec() - t) / 1000.0 / n]); await p.bild("vk_%s_%s" % [art, q[0]])
		if G.args.has("kante"): m.kante_nach.an(false); await p.warte(2); await p.bild("ohne_%s" % q[0]); m.kante_nach.an(true); await p.warte(2); await p.bild("mit_%s" % q[0])
		if G.args.has("kante"): break
		s.set_physics_process(true)
