class_name PruefRohr
extends RefCounted
# Zielfernrohr: Knöpfe müssen über dem schwarzen Rand liegen. Bild und Zahlen.
var p: Pruef; var m: Node3D
func _init(q: Pruef) -> void: p = q; m = q.m
func lauf() -> void:
	G.touch = true; G.mobil = true; m.beginnen("bau", 5); var s: Spiel = m.spiel; await p.phys(10); await p.warte(4); s.waehlen(4, true); s.ich.zielen = true; for i in 30: await p.warte(1)
	var h: Hud = m.hud; print("ROHR sichtbar ", h.rohr != null and h.rohr.visible, ", unter den Knöpfen ", h.rohr != null and h.rohr.get_index() < h.ruhe_bild.get_index(), ", Auflösung ", m.get_viewport().scaling_3d_scale)
	await RenderingServer.frame_post_draw; m.get_viewport().get_texture().get_image().save_png(str(G.args.get("aus", "/tmp")) + "/rohr.png")
	s.ich.zielen = false; await p.warte(3); print("ROHR aus ", not h.rohr.visible)
