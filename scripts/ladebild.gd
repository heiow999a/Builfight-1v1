class_name Ladebild
extends Control
# Ladebildschirm: Logo, darunter mittig der Balken mit Prozentzahl
var wert := 0.0; var soll := 0.0; var was := "Starte"; var tf: Font = load("res://bilder/titel.ttf"); var f: Font = load("res://bilder/text.ttf"); var bg: Texture2D = load("res://bilder/m_br_h.jpg"); var t := 0.0; var aus := -1.0
const TEXTE := {Boden = "Gelände wird geformt"}
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; z_index = 50
func stand(x: float, s: String) -> void: soll = x; wert = maxf(wert, x - .04); was = s; queue_redraw()
func weg() -> void: aus = 0.0
func _process(dt: float) -> void:
	t += dt; wert = minf(soll, wert + dt * .6); if aus >= 0: aus += dt * 2.2; modulate.a = 1 - clampf(aus, 0, 1); if aus >= 1: queue_free()
	queue_redraw()
func _draw() -> void: # Foto aus dem Spiel, dunkler Verlauf, schmaler Balken
	var g := size; var s := minf(g.x / 1280, g.y / 720); draw_rect(Rect2(Vector2.ZERO, g), Color(.03, .035, .04)); var q := bg.get_size(); var z := maxf(g.x / q.x, g.y / q.y) * (1.03 + .02 * sin(t * .12)); draw_texture_rect(bg, Rect2((g - q * z) * .5, q * z), false, Color(.72, .72, .74))
	for i in 20: var a := i / 20.0; draw_rect(Rect2(0, g.y * (.45 + .55 * a), g.x, g.y * .55 / 20 + 1), Color(.02, .025, .03, a * a * .92)); draw_rect(Rect2(0, g.y * .28 * (1 - a) - g.y * .28 / 20, g.x, g.y * .28 / 20 + 1), Color(.02, .025, .03, a * a * .6))
	var x := 64 * s; var gt := int(58 * s); draw_string(tf, Vector2(x, g.y - 118 * s), "BUILD ROYALE", HORIZONTAL_ALIGNMENT_LEFT, -1, gt, Color(.96, .95, .91)); var b := Rect2(x, g.y - 74 * s, g.x - 2 * x, 4 * s); draw_rect(b, Color(1, 1, 1, .20)); draw_rect(Rect2(b.position, Vector2(b.size.x * wert, b.size.y)), Color(.90, .68, .30))
	var p := "%d %%" % roundi(wert * 100); var gi := int(17 * s); draw_string(f, Vector2(x, g.y - 44 * s), was, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, Color(.80, .81, .79)); var w := f.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; draw_string(f, Vector2(b.end.x - w, g.y - 44 * s), p, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, Color(.96, .95, .91))
