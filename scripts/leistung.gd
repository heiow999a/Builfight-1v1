class_name Leistung
extends Node
# Hält die Bildrate: misst Bildzeiten, regelt zuerst die 3D-Auflösung, dann Gras, Schatten und Sichtweite. Das HUD bleibt immer scharf.
# Regeln: langsam hoch (4 s stabil), schnell runter (0,8 s), nie zwei Dinge zugleich. Reicht alles nicht für 90/120, wird sauber auf 60 begrenzt,
# denn gleichmäßige 60 Bilder fühlen sich besser an als 80 bis 110 schwankende. Keine Puffer, also keine zusätzliche Eingabeverzögerung.
const FENSTER := 48
var m: Node3D; var z := PackedFloat32Array(); var n := 0; var gut := 0.0; var schlecht := 0.0; var ruhe := 2.0; var gedeckelt := false; var decke_t := 0.0; var letzte := {}
func _init(main: Node3D) -> void: m = main; z.resize(FENSTER)
func neu() -> void: gut = 0; schlecht = 0; ruhe = 1.5; n = 0; gedeckelt = false; decke_t = 0
func ziel() -> float: return 60.0 if gedeckelt else m.ziel_fps()
func _process(dt: float) -> void:
	if not G.mobil or not m.bereit: return
	var echt := dt / maxf(Engine.time_scale, .01); if echt > .25: ruhe = 1.0; return # Laden, Tabwechsel
	z[n % FENSTER] = echt; n += 1; if ruhe > 0: ruhe -= echt; return
	if n < FENSTER or n % 12: return
	var s := z.duplicate(); s.sort(); var mitte := s[FENSTER / 2]; var p90 := s[int(FENSTER * .9)]; var soll := 1.0 / ziel(); letzte = {mitte = mitte, p90 = p90}; var dauer := mitte * 12.0
	if mitte > soll * 1.14 or p90 > soll * 1.6: schlecht += dauer; gut = 0
	elif mitte < soll * 1.05 and p90 < soll * 1.25: gut += dauer; schlecht = maxf(0, schlecht - dauer)
	else: gut = maxf(0, gut - dauer); schlecht = maxf(0, schlecht - dauer * .5)
	if schlecht > .8: schlecht = 0; _runter(mitte / soll)
	elif gut > 4.0: gut = 0; _hoch()
	if gedeckelt: decke_t += dauer; if decke_t > 90 and gut > 2: gedeckelt = false; decke_t = 0; ruhe = 2; Engine.max_fps = 0 # nach eineinhalb Minuten noch einmal versuchen
func _runter(last: float) -> void:
	if G.qual == 2: return # höchste Stufe: nie unscharf machen, lieber weniger Bilder
	var vp := m.get_viewport(); var o: float = m.grenze(); var u := minf(.64, o); var x := vp.scaling_3d_scale; ruhe = .5; n = 0
	if x > u + .01: vp.scaling_3d_scale = maxf(u, x / sqrt(clampf(last, 1.06, 1.5))); return # Bildpunkte wachsen quadratisch
	if G.sparen < 3: G.sparen += 1; m.schaerfe(); vp.scaling_3d_scale = u; return
	if ziel() > 75: gedeckelt = true; decke_t = 0; Engine.max_fps = 60; G.sparen = 1; m.schaerfe(); Engine.max_fps = 60; vp.scaling_3d_scale = lerpf(u, o, .5); ruhe = 1.5
func _hoch() -> void:
	var vp := m.get_viewport(); var o: float = m.grenze(); if vp.scaling_3d_scale < o - .005: vp.scaling_3d_scale = minf(o, vp.scaling_3d_scale + .04); ruhe = .4; return
	if G.sparen > 0 and gedeckelt: G.sparen -= 1; var x := vp.scaling_3d_scale; m.schaerfe(); vp.scaling_3d_scale = x; Engine.max_fps = 60; ruhe = 2.0
