class_name PruefLast
extends RefCounted
# Lastmessung: Zeichenaufrufe und Dreiecke je Ort und je Gruppe (nur mit --test=last)
var p: Pruef
func _init(q: Pruef) -> void: p = q
const ORT := [["dorf", Vector3(18, 0, 2.5), 1.45], ["strasse", Vector3(133.5, 0, -88), 0.0], ["stadt", Vector3(-389, 0, -80), 0.0], ["wald", Vector3(-90, 0, 60), 0.6], ["innen", Vector3(23.2, 0, -11.9), -.42]]
func info(m: Node3D) -> Array:
	var v: RID = m.get_viewport().get_viewport_rid(); var a := []
	for t in 3: for i in [RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]: a.append(RenderingServer.viewport_get_render_info(v, t, i))
	return a
func gruppe(n: Node) -> String:
	if n.has_meta("gr"): return n.get_meta("gr")
	if n is MultiMeshInstance3D: var me := (n as MultiMeshInstance3D).multimesh.mesh; return "mm_%d" % me.get_surface_count() if me else "mm"
	if n.get_parent() is Soldat or n.get_parent().get_parent() is Soldat or n is Soldat: return "figur"
	return "netz"
func lauf() -> void:
	var m := p.m; m.leistung.set_process(false); m.get_viewport().scaling_3d_scale = float(G.args.get("skala", ".4")); m.beginnen("bau", 5); var s: Spiel = m.spiel; s._voll(s.ich); s.waehlen(1, true); m.set_process(false)
	for q: Array in ORT:
		p.hin(q[1], q[2]); s.kpos = s.ich.kopf(); await p.warte(6); p.gras(); await p.warte(6); await RenderingServer.frame_post_draw; var g := info(m); print("LAST %-8s sichtbar %d Aufrufe %d Dreiecke | Schatten %d / %d | HUD %d" % [q[0], g[0], g[1], g[2], g[3], g[4]])
		if G.args.has("fein"): await p.bild("last_" + q[0])
		if not G.args.has("gruppen"): continue
		var gr := {}
		for n in m.find_children("*", "GeometryInstance3D", true, false):
			if not (n as GeometryInstance3D).is_visible_in_tree(): continue
			var k := gruppe(n); if not gr.has(k): gr[k] = []
			gr[k].append(n)
		for k: String in gr:
			for n: GeometryInstance3D in gr[k]: n.visible = false
			await p.warte(2); await RenderingServer.frame_post_draw; var h := info(m); print("    %-14s %d Knoten: %d Aufrufe %d Dreiecke, Schatten %d / %d" % [k, gr[k].size(), g[0] - h[0], g[1] - h[1], g[2] - h[2], g[3] - h[3]])
			for n: GeometryInstance3D in gr[k]: if is_instance_valid(n): n.visible = true
