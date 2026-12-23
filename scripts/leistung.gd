class_name Leistung
extends Node
# Hält die Bildrate: misst Bildzeiten, regelt zuerst die 3D-Auflösung, dann Kantenglättung, Gras, Schatten und Sichtweite. Das HUD bleibt immer scharf.
# Regeln: langsam hoch (4 s stabil), schnell runter (0,8 s), nie zwei Dinge zugleich. Erst wenn selbst mit allen Sparstufen keine 66 Bilder möglich sind,
# wird auf gleichmäßige 60 begrenzt; dazwischen läuft es frei, so schnell das Gerät kann. Keine Puffer, also keine zusätzliche Eingabeverzögerung.
# Wärme: Android meldet seinen Zustand selbst. Schon ab "leicht" sinkt die Last, ab "mäßig" gelten höchstens 60 Bilder, bevor das System den Takt drosselt.
const FENSTER := 30
var m: Node3D; var z := PackedFloat32Array(); var n := 0; var gut := 0.0; var schlecht := 0.0; var ruhe := 2.0; var gedeckelt := false; var decke_t := 0.0; var letzte := {}
var warm := 0; var _warm_t := 5.0; var _strom: Object; var _sperre := 20.0; var _seit := 0.0 # _sperre: so lange muss es stabil laufen, bis eine Sparstufe zurückgenommen wird; verdoppelt sich nach jedem Fehlversuch
func _init(main: Node3D) -> void: m = main; z.resize(FENSTER)
func neu() -> void: gut = 0; schlecht = 0; ruhe = 1.5; n = 0; gedeckelt = false; decke_t = 0; _sperre = 20.0; _seit = 0; _deckzeit = 40.0
func ziel() -> float: return minf(60.0 if gedeckelt else m.ziel_fps(), [999.0, 999.0, 60.0, 45.0, 30.0][warm])
func deckel() -> int: # Obergrenze für die Engine; 0 heißt frei bis zur Bildwiederholrate
	var x := int(G.E.fps) if G.E.fps < 119 else 0
	if gedeckelt: x = 60 if x == 0 else mini(x, 60)
	if m.spiel == null or m.opt: x = 60 if x == 0 else mini(x, 60) # Lobby und Menüs brauchen keine 120
	if warm > 1: x = int(ziel()) if x == 0 else mini(x, int(ziel()))
	return x
func grund() -> String: return "  Handy zu warm" if warm > 1 else ("  auf 60 begrenzt" if gedeckelt else "") # steht neben der FPS-Zahl
func setze_deckel() -> void: if Engine.max_fps != deckel(): Engine.max_fps = deckel()
func waerme() -> int: # 0 kühl, 1 leicht, 2 mäßig, 3 stark, 4 kritisch (Android 10 oder neuer, sonst 0)
	if G.args.has("warm"): return int(G.args["warm"])
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"): return 0
	if _strom == null:
		var kx: Object = Engine.get_singleton("AndroidRuntime").getApplicationContext(); if kx == null: return 0
		_strom = kx.getSystemService("power")
	if _strom == null or not _strom.has_java_method("getCurrentThermalStatus"): return 0
	return clampi(int(_strom.getCurrentThermalStatus()), 0, 4)
func _waermetakt(dt: float) -> void:
	_warm_t -= dt; if _warm_t > 0: return
	_warm_t = 3.0; setze_deckel(); var w := waerme(); if w == warm: return
	var mehr := w > warm; warm = w; print("LEISTUNG Wärmestufe ", w); setze_deckel(); ruhe = 1.5; n = 0
	if mehr and w > 0 and G.sparen < mini(3, w): stufe(mini(3, w))
	else: m.aufl(minf(m.get_viewport().scaling_3d_scale, m.grenze()))
func stufe(x: int) -> void: # Sparstufe setzen, die Auflösung dabei behalten
	var a: float = m.get_viewport().scaling_3d_scale; G.sparen = clampi(x, 0, 3); m.schaerfe(); m.aufl(minf(a, m.grenze())); setze_deckel()
func _process(dt: float) -> void:
	if not G.mobil or not m.bereit: return
	var echt := dt / maxf(Engine.time_scale, .01); if echt > .25: ruhe = 1.0; return # Laden, Tabwechsel
	_waermetakt(echt); z[n % FENSTER] = echt; n += 1; if ruhe > 0: ruhe -= echt; return
	if n < FENSTER or n % 12: return
	var s := z.duplicate(); s.sort(); var mitte := s[FENSTER / 2]; var p90 := s[int(FENSTER * .9)]; var soll := 1.0 / ziel(); letzte = {mitte = mitte, p90 = p90}; var dauer := mitte * 12.0
	if mitte > soll * 1.14 or p90 > soll * 1.6: schlecht += dauer * (2.0 if mitte > soll * 1.4 else 1.0); gut = 0
	elif mitte < soll * 1.05 and p90 < soll * 1.25: gut += dauer; schlecht = maxf(0, schlecht - dauer)
	else: gut = maxf(0, gut - dauer); schlecht = maxf(0, schlecht - dauer * .5)
	if schlecht > .8: schlecht = 0; _seit = 0; _runter(mitte / soll)
	elif gut > 4.0: _seit += gut; gut = 0; _hoch()
	if gedeckelt:
		decke_t += dauer
		if decke_t > _deckzeit and warm < 1 and schlecht <= 0: gedeckelt = false; decke_t = 0; _deckzeit = minf(_deckzeit * 2.0, 400.0); ruhe = 2; setze_deckel() # noch einmal versuchen, nach jedem Fehlschlag doppelt so spät, denn jeder Versuch heizt
func boden() -> float: return minf([.60, .66, .72][G.qual], m.grenze()) # tiefer wird es sichtbar grob, dann lieber andere Effekte sparen
func _runter(last: float) -> void:
	var vp := m.get_viewport(); var u := boden(); var x := vp.scaling_3d_scale; ruhe = .5; n = 0
	if x > u + .01: m.aufl(maxf(u, x / sqrt(clampf(last, 1.06, 1.5)))); return # Bildpunkte wachsen quadratisch
	if _probe > 0: _sperre = minf(_sperre * 2.0, 320.0); _probe = 0 # der letzte Versuch nach oben war zu früh
	if G.sparen < 3: stufe(G.sparen + 1); return
	if ziel() > 75 and last / ziel() > 1.0 / 66.0: gedeckelt = true; decke_t = 0; stufe(1); m.aufl(lerpf(u, m.grenze(), .5)); ruhe = 1.5
var _probe := 0; var _deckzeit := 40.0
func _hoch() -> void:
	var vp := m.get_viewport(); var o: float = m.grenze()
	if vp.scaling_3d_scale < o - .005: m.aufl(minf(o, vp.scaling_3d_scale + .04)); ruhe = .4; return
	if G.sparen > warm and _seit > _sperre: _seit = 0; _probe = 1; stufe(G.sparen - 1); ruhe = 2.0
