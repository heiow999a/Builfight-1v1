class_name Intro
extends Node3D
# Vorspann wie im Film: Ein Trupp läuft die Dorfstraße entlang, drei Kameraeinstellungen, dann der Titel. Antippen überspringt.
signal fertig
const O := Vector3(-30, 0, 0); const DAUER := 9.2
const TRUPP := [["", 0.0, 1.0, "gewehr"], ["s22", -2.6, -1.3, "smg"], ["s21", -4.4, 1.7, "gewehr"], ["s23", -6.4, -.6, "praezision"]]
var m: Node; var t := 0.0; var ende := false; var weiss: ColorRect; var cl := CanvasLayer.new(); var leute: Array[Soldat] = []; var titel: Label; var unter: Label; var strich: ColorRect; var balken: Array[ColorRect] = []; var schnitt := -1; var x0 := 0.0
func _init(main: Node) -> void: m = main
func _ready() -> void:
	for q: Array in TRUPP: var s := Soldat.new(Color.WHITE, q[0]); add_child(s); s.nimm(q[3]); s.rotation.y = -PI / 2; leute.append(s)
	add_child(cl)
	for i in 2: var b := ColorRect.new(); b.color = Color.BLACK; b.anchor_right = 1; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.anchor_top = float(i) * .885; b.anchor_bottom = .115 if i == 0 else 1.0; cl.add_child(b); balken.append(b)
	titel = Label.new(); titel.text = "BUILD ROYALE"; titel.add_theme_font_override("font", load("res://bilder/titel.ttf")); titel.add_theme_color_override("font_color", Color(.95, .94, .90)); titel.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .55)); titel.add_theme_constant_override("shadow_offset_y", 3); titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; titel.anchor_right = 1; titel.anchor_top = .36; titel.anchor_bottom = .36; cl.add_child(titel)
	strich = ColorRect.new(); strich.color = Color(.86, .62, .22); strich.anchor_left = .5; strich.anchor_right = .5; strich.anchor_top = .565; strich.anchor_bottom = .565; cl.add_child(strich)
	unter = Label.new(); unter.text = "100 SOLDATEN.  EINER BLEIBT."; unter.add_theme_font_override("font", load("res://bilder/text.ttf")); unter.add_theme_color_override("font_color", Color(.86, .86, .82)); unter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; unter.anchor_right = 1; unter.anchor_top = .585; unter.anchor_bottom = .585; cl.add_child(unter)
	weiss = ColorRect.new(); weiss.color = Color(0, 0, 0, 1); weiss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); weiss.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(weiss); m.ton.wind(.35)
func _input(e: InputEvent) -> void: if t > .3 and (e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed or e is InputEventKey and e.pressed or e is InputEventJoypadButton and e.pressed): t = maxf(t, DAUER - .4)
var _sc := 0.0
func takt(dt: float) -> void:
	dt = minf(dt, .05); t += dt; x0 = O.x + t * 1.75; _sc += dt * 1.75
	if _sc > .82: _sc = 0; m.ton.hier("schritt", -14) if m.ton.st.has("schritt") else null
	for i in leute.size():
		var s := leute[i]; var p := Vector3(x0 + TRUPP[i][1], 0, _mitte(x0 + TRUPP[i][1]) + TRUPP[i][2]); p.y = m.welt.hoch(p.x, p.z) + .02; s.position = p; s.tempo = Vector3(1.75, 0, 0); s.neig = -.10; s.anlegen = .25; s._hist = 0; s._takt = 119; s.schritt(dt); s.rotation.y = -PI / 2 + sin(t * .7 + i * 2.1) * .10
	var k: Camera3D = m.kam; k.h_offset = 0; var c := 0 if t < 2.7 else (1 if t < 5.2 else 2); var v := leute[0].position; var o: Vector3; var z: Vector3; var fo := 40.0; var u: float = [t, t - 2.7, t - 5.2][c]
	match c:
		0: o = Vector3(O.x + 9.6 - u * .25, 0, _mitte(O.x + 9.6) - .9); o.y = m.welt.hoch(o.x, o.z) + .34 + u * .05; z = v + Vector3(-1.0, .95, -.5); fo = 38
		1: o = v + Vector3(1.3 + u * .25, 1.42, -2.7); z = v + Vector3(-1.1, 1.36, -.2); fo = 44
		2: o = v + Vector3(-9.6 - u * .5, 2.3 + u * .62, 2.6); z = v + Vector3(3.5, 1.5 + u * .30, .2); fo = 52
	o += Vector3(sin(t * 1.9), sin(t * 2.6 + 1), sin(t * 1.6 + 2)) * .016 # ruhige Handkamera
	k.position = o; k.look_at(z); k.fov = fo
	if c != schnitt: schnitt = c; if c: m.ton.hier("bruch" if c == 2 else "bau", -10)
	var h: float = get_viewport().get_visible_rect().size.y; titel.add_theme_font_size_override("font_size", int(h * .15)); unter.add_theme_font_size_override("font_size", int(h * .034)); var a := smoothstep(6.1, 7.0, t); titel.modulate.a = a; unter.modulate.a = smoothstep(6.8, 7.5, t); var br := h * .55 * smoothstep(6.5, 7.4, t); strich.offset_left = -br; strich.offset_right = br; strich.offset_bottom = 2.0
	var b := 0.0; for q: float in [2.7, 5.2]: b = maxf(b, 1.0 - absf(t - q) / .09)
	weiss.color = Color(0, 0, 0, clampf(maxf(maxf(1.0 - t / .8, (t - DAUER + .4) / .4), b * .85), 0, 1))
	if t >= DAUER and not ende: ende = true; m.ton.wind(0); fertig.emit()
func _mitte(x: float) -> float: return lerpf(-3, 2, clampf((x + 66) / 56.0, 0, 1)) # Mitte der Dorfstraße
