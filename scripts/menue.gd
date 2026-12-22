class_name Menue
# Menüs mit dem Controller bedienen: Kreuz oder linker Stick wählt, A drückt, Regler mit links/rechts
static var alt: Array[bool] = []; static var warte := 0.0; static var bereit := false
static func einrichten() -> void: # Godots eigene Controller-Zuordnung abschalten, sonst zählt jeder Druck doppelt
	if bereit: return
	bereit = true
	for a: StringName in InputMap.get_actions():
		if not str(a).begins_with("ui_"): continue
		for e: InputEvent in InputMap.action_get_events(a): if e is InputEventJoypadButton or e is InputEventJoypadMotion: InputMap.action_erase_event(a, e)
static func takt(g: Dictionary, wurzel: Control, dt: float, start: Control) -> void:
	einrichten(); var k: Array[bool] = g.k
	if alt.size() != k.size(): alt = k; return
	var d := Vector2.ZERO; warte -= dt
	for q: Array in [[12, Vector2.UP], [13, Vector2.DOWN], [14, Vector2.LEFT], [15, Vector2.RIGHT]]: if k[q[0]] and not alt[q[0]]: d = q[1]
	var l: Vector2 = g.l
	if l.length() > .6 and warte <= 0: d = Vector2(signf(l.x), 0) if absf(l.x) > absf(l.y) else Vector2(0, signf(l.y)); warte = .22
	if l.length() < .3: warte = 0
	var a := k[0] and not alt[0]; alt = k; var vp := wurzel.get_viewport(); var f := vp.gui_get_focus_owner()
	if f == null or not wurzel.is_ancestor_of(f) or not f.is_visible_in_tree():
		if g.aktiv and start: start.grab_focus()
		return
	if a:
		if f is Button:
			if not (f as Button).disabled: (f as Button).pressed.emit()
		elif f is LineEdit: (f as LineEdit).edit()
		return
	if d == Vector2.ZERO: return
	if f is HSlider and d.y == 0: (f as HSlider).value += d.x * (f as HSlider).step * 2; return
	var c := f.get_global_rect().get_center(); var best: Control = null; var bs := 1e9
	for n: Node in wurzel.find_children("*", "Control", true, false):
		var e := n as Control; if e == f or e.focus_mode != Control.FOCUS_ALL or not e.is_visible_in_tree() or not (e is Button or e is LineEdit or e is HSlider): continue
		var r := e.get_global_rect(); var v := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y)) - c; var vor := (r.get_center() - c).dot(d); if vor < 6: continue
		var quer := absf(v.dot(d.orthogonal())); var s := absf(v.dot(d)) + vor * .1 + quer * 2.5
		if s < bs: bs = s; best = e
	if best: best.grab_focus()
