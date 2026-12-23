class_name Messung
extends Label
# FPS- und Frametime-Anzeige. G.E.fps_an: 0 aus, 1 nur Bilder je Sekunde, 2 mit Aufteilung und Protokoll
var ring := PackedFloat32Array(); var t := 0.0; var tp := 0.0; var alt := 0; var skript := 0.0; var phys := 0.0; var n := 0
# Godots eigene Zeitwerte enthalten das Warten auf Grafikchip und Bildschirm. Deshalb stoppt ein Hilfsknoten vor allen anderen die reine Rechenzeit.
class Anfang extends Node:
	var b := 0; var ph := 0
	func _process(_dt: float) -> void: b = Time.get_ticks_usec()
	func _physics_process(_dt: float) -> void: ph = Time.get_ticks_usec()
var anf := Anfang.new(); var pz := 0.0
func _physics_process(_dt: float) -> void: if visible: phys += (Time.get_ticks_usec() - anf.ph) / 1000.0
func _ready() -> void:
	anf.process_priority = -1000; anf.process_physics_priority = -1000; process_physics_priority = 100; add_child(anf)
	z_index = 60; mouse_filter = MOUSE_FILTER_IGNORE; add_theme_font_override("font", load("res://bilder/text.ttf")); add_theme_font_size_override("font_size", 15); add_theme_color_override("font_outline_color", Color(0, 0, 0, .8)); add_theme_constant_override("outline_size", 5); anchor_left = .5; anchor_right = .5; offset_left = -330; offset_right = 330; offset_top = 78; horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; process_priority = 100
func _process(_dt: float) -> void:
	var jetzt := Time.get_ticks_usec(); var ms := (jetzt - alt) / 1000.0; alt = jetzt; visible = G.E.fps_an > 0; if not visible: ring.clear(); return
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), G.E.fps_an > 1); ring.append(ms); skript += (jetzt - anf.b) / 1000.0; n += 1; t += ms; if t < 500: return
	t = 0; var s := ring.duplicate(); s.sort(); var sum := 0.0; for x in s: sum += x
	var mittel := sum / s.size(); var schlecht := s[int((s.size() - 1) * .99)]; text = "%d FPS" % roundi(1000 / mittel); var ma := get_node_or_null("/root/Main"); if ma == null: ma = get_tree().current_scene
	if ma and ma.get("leistung"): text += ma.leistung.grund()
	if G.E.fps_an > 1:
		var v := get_viewport().get_viewport_rid(); var gpu := RenderingServer.viewport_get_measured_render_time_gpu(v); var cpu := RenderingServer.viewport_get_measured_render_time_cpu(v) + RenderingServer.get_frame_setup_time_cpu()
		text += "   %.1f ms   schlechteste 1 %%: %.1f ms\nProzessor %.1f   Zeichnen %.1f   Grafikchip und Warten %.1f%s\n%d Aufrufe   %dk Dreiecke   Auflösung %d %%   Sparstufe %d   Wärme %d" % [mittel, schlecht, (skript + phys) / n, cpu, maxf(0, mittel - (skript + phys) / n - cpu), "  (Chip %.1f)" % gpu if gpu > .01 else "", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, roundi(get_viewport().scaling_3d_scale * 100), G.sparen, ma.leistung.warm if ma and ma.get("leistung") else 0]
		tp += 1; if tp >= 10: tp = 0; print("LEISTUNG ", text.replace("\n", " | "))
	skript = 0; phys = 0; n = 0; if ring.size() > 600: ring = ring.slice(ring.size() - 400)
