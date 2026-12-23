class_name PruefSkala
extends RefCounted
# Füllt das 3D-Bild bei JEDER Auflösungsstufe und Sparstufe den ganzen Bildschirm? Vergleicht rechten und unteren Rand mit der leeren Hintergrundfarbe.
static func lauf(p: Pruef) -> void:
	var m := p.m; m.beginnen("bau", 5); m.set_process(false); m.hud.visible = false; if m.leistung: m.leistung.set_process(false)
	var leer: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"); var schlecht := 0
	for sp in 4:
		for x: float in [1.0, .9, .77, .64, .5]:
			G.sparen = sp; m.schaerfe(); m.aufl(x); await p.warte(4)
			var b := m.get_viewport().get_texture().get_image(); var tot := 0; var n := 0
			for i in 40:
				for q: Vector2 in [Vector2(.97, (i + .5) / 40.0), Vector2((i + .5) / 40.0, .97)]:
					var c := b.get_pixel(int(q.x * b.get_width()), int(q.y * b.get_height())); n += 1; if absf(c.r - leer.r) + absf(c.g - leer.g) + absf(c.b - leer.b) < .03: tot += 1
			if G.args.has("wie_android") and m.get_viewport().msaa_3d != 0 and (x < .999 or m.env.glow_enabled): schlecht += 1; print("SKALA MSAA trotz Puffer")
			if tot > n / 3: schlecht += 1; b.save_png("/tmp/a/skala_%d_%d.png" % [sp, x * 100])
			print("SKALA sparen=", sp, " x=", x, " msaa=", m.get_viewport().msaa_3d, " leer ", tot, "/", n)
	print("SKALA FEHLER: ", schlecht)
