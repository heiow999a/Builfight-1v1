class_name Grosskarte
extends Control
# Große Karte: antippen setzt eine Markierung, nochmal antippen löscht sie. Controller: Touchpad öffnet, linker Stick bewegt, Kreuz markiert.
var hud: Hud; var zeiger := Vector2.ZERO; var alt: Array[bool] = []; var f: Font
func _init(h: Hud) -> void: hud = h
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false; mouse_filter = MOUSE_FILTER_STOP; f = load("res://bilder/text.ttf"); z_index = 10
var seit := 0
func auf() -> void:
	visible = true; seit = Time.get_ticks_msec(); # der öffnende Tipp darf sie nicht gleich wieder schließen
	zeiger = Vector2.ZERO; alt = []; hud.sp.feuer = false; hud.sp.bau_halt.clear(); hud.stick_an = false; hud.schau = {}; queue_redraw(); if hud.sp.ich: var p := hud.sp.ich.global_position; if p.z < 900: zeiger = Vector2(p.x, p.z)
func zu() -> void: visible = false
func feld() -> Rect2: var g := minf(size.y * .94, size.x * .6); return Rect2((size - Vector2(g, g)) * .5, Vector2(g, g))
const W := 632.0 # halbe Kartenbreite in Metern
func zu_bild(p: Vector2) -> Vector2: var r := feld(); return r.position + (p / W * .5 + Vector2(.5, .5)) * r.size
func zu_welt(p: Vector2) -> Vector2: var r := feld(); return ((p - r.position) / r.size - Vector2(.5, .5)) * 2.0 * W
func markiere(p: Vector2) -> void:
	if absf(p.x) > W or absf(p.y) > W: return
	var s := hud.sp; var m: Vector2 = s.marken.get(Netz.ich(), Vector2.INF); s.tat_alle(["mark", Vector2.INF if m != Vector2.INF and m.distance_to(p) < 14 else p]); s.ton.hier("nimm")
func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		var q: Vector2 = e.position; accept_event()
		if Time.get_ticks_msec() - seit < 300: return
		if feld().has_point(q): markiere(zu_welt(q))
		else: zu()
func pad(k: Array[bool], l: Vector2, dt: float) -> void: # vom Hud je Bild gerufen
	if alt.size() != k.size(): alt = k; return
	if l.length() > .15: zeiger = (zeiger + l * l.length() * 360.0 * dt).clamp(Vector2(-W, -W), Vector2(W, W))
	if k[0] and not alt[0] or k[2] and not alt[2]: markiere(zeiger)
	elif k[1] and not alt[1] or k[8] and not alt[8]: zu()
	alt = k
func _process(_d: float) -> void: if visible: queue_redraw()
func _draw() -> void:
	var s := hud.sp; if s == null or s.ich == null: return
	var S := hud.S; var r := feld(); draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .03, .035, .78)); draw_rect(r.grow(3 * S), Color(1, 1, 1, .5)); var tx := hud.karte.texture; var v := W / Welt.KM; draw_texture_rect_region(tx, r, Rect2(Vector2(768, 768) * (.5 - v * .5), Vector2(768, 768) * v))
	if s.modus == "br": # Sturm und nächster Kreis
		var pk := PackedVector2Array(); for i in 73: pk.append(zu_bild(s.zone + Vector2.from_angle(TAU * i / 72) * s.zr).clamp(r.position, r.end))
		draw_polyline(pk, Color(.55, .75, .98), 3 * S, true); pk = PackedVector2Array(); for i in 73: pk.append(zu_bild(s.ziel_z + Vector2.from_angle(TAU * i / 72) * s.ziel_r).clamp(r.position, r.end))
		draw_polyline(pk, Color.WHITE, 2.4 * S, true)
	if s.auftakt and s.auftakt.phase in ["insel", "flug"]: # Flugbahn
		var fa := s.auftakt.a; var fb := s.auftakt.b; var p1 := zu_bild(Vector2(fa.x, fa.z)); var p2 := zu_bild(Vector2(fb.x, fb.z)); var pk := PackedVector2Array(); for i in 81: var q := p1.lerp(p2, i / 80.0); if r.has_point(q): pk.append(q)
		if pk.size() > 1: draw_polyline(pk, Color(1, .80, .28), 4 * S, true); var e := pk[-1]; var d := (p2 - p1).normalized() * 16 * S; draw_colored_polygon(PackedVector2Array([e, e - d + d.orthogonal() * .6, e - d - d.orthogonal() * .6]), Color(1, .80, .28))
	for o: Array in Welt.ORTE: hud_txt(zu_bild(Vector2(o[1], o[2] - o[4] - 6)), o[0], (18 if o[3] >= 70 else 14) * S, Color(1, .92, .62) if o[3] >= 70 else Color(1, .97, .86))
	var n := 0
	for id: int in s.akt:
		var a: Akteur = s.akt[id]; if a.bot or a.team != s.ich.team and a != s.ich: continue
		var q := zu_bild(Vector2(a.global_position.x, a.global_position.z)); var d := Vector2(0, -1).rotated(-a.gier); draw_colored_polygon(PackedVector2Array([q + d * 13 * S, q + d.rotated(2.5) * 11 * S, q + d.rotated(-2.5) * 11 * S]), Color.WHITE if a == s.ich else Spiel.MF[n % 4]); n += 1
		if a != s.ich: hud_txt(q + Vector2(0, 24 * S), a.anzeige, 13 * S, Color.WHITE)
	for id: int in s.marken: _nadel(zu_bild(s.marken[id]), S, Spiel.MF[posmod(s.akt.keys().find(id), 4)])
	if G.pad: var q := zu_bild(zeiger); draw_arc(q, 13 * S, 0, TAU, 32, Color.WHITE, 2.4 * S, true); draw_line(q - Vector2(20, 0) * S, q + Vector2(20, 0) * S, Color.WHITE, 1.4 * S); draw_line(q - Vector2(0, 20) * S, q + Vector2(0, 20) * S, Color.WHITE, 1.4 * S)
	hud_txt(Vector2((r.end.x + size.x) * .5, size.y * .5), ("%s  markieren" % Hud.tn("A")) if G.pad else "Tippen: markieren", 15 * S, Color(1, 1, 1, .85)); hud_txt(Vector2((r.end.x + size.x) * .5, size.y * .5 + 26 * S), ("%s  schließen" % Hud.tn("B")) if G.pad else "Daneben: schließen", 15 * S, Color(1, 1, 1, .6))
func hud_txt(p: Vector2, t: String, g: float, c: Color) -> void: var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(g)).x; draw_string_outline(f, p - Vector2(w * .5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(g), 6, Color(0, 0, 0, .7)); draw_string(f, p - Vector2(w * .5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(g), c)
func _nadel(q: Vector2, S: float, c: Color) -> void: draw_colored_polygon(PackedVector2Array([q, q + Vector2(-9, -16) * S, q + Vector2(9, -16) * S]), c); draw_circle(q + Vector2(0, -19) * S, 10 * S, c); draw_circle(q + Vector2(0, -19) * S, 4 * S, Color(.05, .05, .05))
