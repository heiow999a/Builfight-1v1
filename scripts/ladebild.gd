class_name Ladebild
extends Control
# Ladebildschirm: Logo, darunter mittig der Balken mit Prozentzahl
var wert := 0.0; var soll := 0.0; var was := "Starte"; var tf: Font = load("res://bilder/titel.ttf"); var f: Font = load("res://bilder/text.ttf"); var logo: Texture2D = load("res://bilder/logo.png"); var t := 0.0; var aus := -1.0
const TEXTE := {Boden = "Gelände wird geformt"}
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; z_index = 50
func stand(x: float, s: String) -> void: soll = x; wert = maxf(wert, x - .04); was = s; queue_redraw()
func weg() -> void: aus = 0.0
func _process(dt: float) -> void:
	t += dt; wert = minf(soll, wert + dt * .6); if aus >= 0: aus += dt * 2.2; modulate.a = 1 - clampf(aus, 0, 1); if aus >= 1: queue_free()
	queue_redraw()
func _draw() -> void:
	var g := size; var M := g * .5; var s := minf(g.x / 1280, g.y / 720); var o := Vector2(-200, 0)
	for i in 24: var a := i / 24.0; draw_rect(Rect2(o + Vector2(0, g.y * a), Vector2(g.x + 400, g.y / 24 + 1)), Color(.035, .060, .095).lerp(Color(.10, .17, .24), sin(a * PI) * .8))
	for i in 9: var x := (i - .5) * 210 * s + fposmod(t * 12, 210 * s) - 100; draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 60 * s, 0), Vector2(x - 200 * s, g.y), Vector2(x - 260 * s, g.y)]), Color(1, 1, 1, .012))
	var lb := 500 * s; var lh := lb * 585 / 900; draw_texture_rect(logo, Rect2(M.x - lb * .5, M.y - lh * .5 - 70 * s, lb, lh), false); var b := Rect2(M.x - 260 * s, M.y + 150 * s, 520 * s, 30 * s); draw_rect(b.grow(3 * s), Color(0, 0, 0, .55)); draw_rect(b, Color(.13, .18, .23))
	if wert > 0: var fb := Rect2(b.position, Vector2(b.size.x * wert, b.size.y)); draw_rect(fb, Color(.93, .64, .14)); draw_rect(Rect2(fb.position, Vector2(fb.size.x, fb.size.y * .45)), Color(1, .80, .32)); var gx := fposmod(t * 300, 800) * s; if gx < fb.size.x - 26 * s: draw_rect(Rect2(fb.position + Vector2(gx, 0), Vector2(26 * s, fb.size.y)), Color(1, 1, 1, .25))
	var p := "%d %%" % roundi(wert * 100); var gi := int(19 * s); var w := tf.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; draw_string_outline(tf, Vector2(M.x - w * .5, b.position.y + 22 * s), p, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, int(6 * s), Color(.05, .06, .08, .8)); draw_string(tf, Vector2(M.x - w * .5, b.position.y + 22 * s), p, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, Color.WHITE)
	gi = int(15 * s); w = f.get_string_size(was, HORIZONTAL_ALIGNMENT_LEFT, -1, gi).x; draw_string(f, Vector2(M.x - w * .5, b.end.y + 28 * s), was, HORIZONTAL_ALIGNMENT_LEFT, -1, gi, Color(.70, .76, .82))
