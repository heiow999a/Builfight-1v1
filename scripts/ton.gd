class_name Ton
extends Node3D
# Geräusche werden beim Start berechnet, nur die Schritte sind echte Aufnahmen (Quellen: toene/QUELLEN.txt)
var st := {}; var pool: Array[AudioStreamPlayer3D] = []; var i := 0; var flach := AudioStreamPlayer.new()
func _ready() -> void:
	st.gewehr = _k(.34, func(t: float, r: float) -> float: return r * exp(-t * 26) * 1.1 + sin(t * 520 * exp(-t * 9)) * exp(-t * 17) * .8 + r * exp(-t * 8) * .16)
	st.flinte = _k(.6, func(t: float, r: float) -> float: return r * exp(-t * 14) * 1.2 + sin(t * 330 * exp(-t * 7)) * exp(-t * 10) * .9 + r * exp(-t * 5) * .2)
	st.praezision = _k(.9, func(t: float, r: float) -> float: return r * exp(-t * 18) * 1.3 + sin(t * 380 * exp(-t * 6)) * exp(-t * 9) * .8 + r * exp(-t * 3.4) * .22)
	st.pistole = _k(.25, func(t: float, r: float) -> float: return r * exp(-t * 36) + sin(t * 700 * exp(-t * 12)) * exp(-t * 24) * .7)
	st.bau = _k(.22, func(t: float, r: float) -> float: return (sin(t * 1100) + sin(t * 1730) * .6) * exp(-t * 32) * .5 + r * exp(-t * 45) * .6 + sin(maxf(0, t - .08) * 900) * exp(-maxf(0, t - .08) * 40) * (.5 if t > .08 else 0.0))
	st.hacke = _k(.18, func(t: float, r: float) -> float: return sin(t * 2600) * exp(-t * 40) * .4 + r * exp(-t * 50) * .7)
	st.bruch = _k(.5, func(t: float, r: float) -> float: return r * exp(-t * 9) * (.6 + .4 * sin(t * 90)) * .8)
	st.knall = _k(1.5, func(t: float, r: float) -> float: return tanh((r * exp(-t * 7.0) * 1.3 + sin(t * 300.0 * exp(-t * 3.2)) * exp(-t * 3.6) * 1.2 + r * exp(-t * 2.4) * .4) * 1.5)) # Explosion: Schlag, tiefer Druck, langes Rollen
	st.treffer = _k(.07, func(t: float, _r: float) -> float: return sin(t * 6200) * exp(-t * 55) * .6)
	st.laden = _k(.16, func(t: float, r: float) -> float: return r * (exp(-t * 90) + (exp(-(t - .09) * 80) if t > .09 else 0.0)) * .6)
	st.nimm = _k(.14, func(t: float, _r: float) -> float: return sin(t * (2200 + t * 9000)) * exp(-t * 22) * .35)
	st.smg = _k(.2, func(t: float, r: float) -> float: return r * exp(-t * 44) * .9 + sin(t * 900 * exp(-t * 16)) * exp(-t * 30) * .7 + r * exp(-t * 12) * .08)
	st.wusch = _k(.7, func(t: float, r: float) -> float: return r * sin(minf(1, t * 1.6) * PI) * .8)
	st.kiste = _k(.8, func(t: float, r: float) -> float: return (sin(t * 3300) * exp(-t * 6) + sin(t * 4950) * exp(-maxf(0, t - .1) * 6) * (1.0 if t > .1 else 0.0) + sin(t * 6600) * exp(-maxf(0, t - .2) * 5) * (1.0 if t > .2 else 0.0)) * .22 + r * exp(-t * 26) * .5)
	st.kauf = _k(.5, func(t: float, _r: float) -> float: return (sin(t * 6280) + sin(t * 9420) * .6) * exp(-t * 9) * .3 + (sin((t - .09) * 8380) * exp(-(t - .09) * 9) * .35 if t > .09 else 0.0))
	st.sieg = _k(2.6, func(t: float, _r: float) -> float:
		var s := 0.0; var no := [[0.0, 392.0], [.18, 523.3], [.36, 659.3], [.54, 784.0], [.54, 523.3], [.54, 1046.5]]
		for q: Array in no: if t > q[0]: var z: float = t - q[0]; s += (sin(z * TAU * q[1]) + .4 * sin(z * TAU * q[1] * 2) + .2 * sin(z * TAU * q[1] * 3)) * exp(-z * (2.2 if q[0] < .5 else 1.3)) * .16
		return s)
	st.motor = _k(1.0, func(t: float, r: float) -> float: return (sin(t * TAU * 62) * .5 + sin(t * TAU * 124) * .3 + sin(t * TAU * 93) * .25 + r * .35) * (.75 + .25 * sin(t * TAU * 16)) * .6); st.motor.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.motor.loop_end = 22050
	st.quad = _k(1.0, func(t: float, r: float) -> float: # Einzylinder: dumpfe Zündstöße mit Auspuffklang
		var z := fposmod(t * 38.0, 1.0); return (exp(-z * 7.0) * sin(z * 19.0) * .9 + sin(t * TAU * 38) * .22 + sin(t * TAU * 76) * .16 + sin(t * TAU * 152) * .07 + r * exp(-z * 5.0) * .30) * .8); st.quad.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.quad.loop_end = 22050
	st.kopter = _k(1.0, func(t: float, r: float) -> float: # Rotorschlag über Turbinenrauschen
		var z := fposmod(t * 14.0, 1.0); return (exp(-z * 6.5) * sin(z * 11.0) * 1.0 + r * (.16 + .55 * exp(-z * 8.0)) + sin(t * TAU * 410) * .035 + sin(t * TAU * 615) * .025) * .85); st.kopter.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.kopter.loop_end = 22050
	st.wind = _k(1.0, func(t: float, r: float) -> float: return r * (.8 + .2 * sin(t * TAU * 2)) * .7); st.wind.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.wind.loop_end = 22050
	mo.stream = st.motor; wi.stream = st.wind; add_child(mo); add_child(wi); add_child(mu)
	for k in 14: var p := AudioStreamPlayer3D.new(); p.unit_size = 9; p.max_distance = 260; p.attenuation_filter_cutoff_hz = 6000; add_child(p); pool.append(p)
	add_child(flach); add_child(fuss)
	for k: String in ["gras", "holz", "stein", "kies", "diele", "wasser"]:
		schr[k] = []
		for n in [0, 2, 4, 6, 7]: var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.data = FileAccess.get_file_as_bytes("res://toene/%s%d.dat" % [k, n]); schr[k].append(w)
	for k in 5: var p := AudioStreamPlayer3D.new(); p.unit_size = 5.0; p.max_distance = 34; p.attenuation_filter_cutoff_hz = 9000; add_child(p); fusse.append(p)
var schr := {}; var fuss := AudioStreamPlayer.new(); var fusse: Array[AudioStreamPlayer3D] = []; var _fi := 0; var _fn := 0
func schritt(p: Vector3, grund: String, eigen: bool, laut: float) -> void: # grund: gras, stein, holz. Gegner klingen anders: Kies draußen, Dielen drinnen
	if G.E.schritt <= .01 or laut <= .01: return
	_fn += 1; var art := grund if eigen or grund == "wasser" else ("diele" if grund == "holz" else "kies"); var li: Array = schr[art]; var w: AudioStreamWAV = li[(_fn * 2 + randi() % 2) % li.size()]; var db := linear_to_db(laut * G.E.schritt) + randf_range(-1.5, 1.0)
	if eigen: fuss.stream = w; fuss.volume_db = db - 21.0; fuss.pitch_scale = randf_range(.93, 1.04) * (1.03 if _fn % 2 else .97); fuss.play()
	else: var a := fusse[_fi]; _fi = (_fi + 1) % fusse.size(); a.stream = w; a.global_position = p; a.volume_db = db - 5.0; a.pitch_scale = randf_range(.84, .96); a.play()
func _k(l: float, f: Callable) -> AudioStreamWAV:
	var n := int(l * 22050); var b := PackedByteArray(); b.resize(n * 2); var r := RandomNumberGenerator.new(); r.seed = n; var z := 0.0
	for j in n: z = lerpf(z, r.randf_range(-1, 1), .72); b.encode_s16(j * 2, int(clampf(f.call(j / 22050.0, z), -1, 1) * 30000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.data = b; return w
var mo := AudioStreamPlayer.new(); var wi := AudioStreamPlayer.new(); var mu := AudioStreamPlayer.new(); var takte := {}
func motor(v: float) -> void: _schleife(mo, v)
func wind(v: float) -> void: _schleife(wi, v)
func _schleife(p: AudioStreamPlayer, v: float) -> void:
	if v <= .01:
		if p.playing: p.stop()
		return
	p.volume_db = linear_to_db(v) - 9; if not p.playing: p.play()
func tanz(n: String) -> void: # eigene Taktschleife je Tanzart, berechnet statt aufgenommen
	if n == "": mu.stop(); return
	var d: Array = Tanz.D.get(n, Tanz.D.t00); var k := "%d_%d" % [d[3], d[1]]
	if not takte.has(k): takte[k] = _takt(d[3], d[1])
	mu.stream = takte[k]; mu.volume_db = -11 + linear_to_db(maxf(.001, G.E.musik)); mu.play()
func _takt(art: int, bpm: int) -> AudioStreamWAV: # 4 Schläge: Bass, Trommel, kleine Melodie
	var sl := 60.0 / bpm; var n := int(sl * 8 * 22050); var b := PackedByteArray(); b.resize(n * 2); var r := RandomNumberGenerator.new(); r.seed = art * 7 + 1; var tonl: Array = [[0, 0, 7, 5], [0, 0, 3, -2], [0, 7, 10, 5], [0, 12, 0, 7], [0, 0, 5, 7], [0, 5, 7, 3], [0, 4, 7, 9], [0, 0, 3, 5]][art]; var gr: float = [110.0, 55.0, 65.4, 82.4, 55.0, 73.4, 98.0, 82.4][art]; var hart := art == 7; var ph := 0.0
	for j in n:
		var t := j / 22050.0; var q := t / sl; var f := fposmod(q, 1.0) * sl; var h := fposmod(q * 2, 1.0) * sl * .5; var i := int(q); var no: float = gr * pow(2.0, tonl[i % 4] / 12.0); ph += no / 22050.0; var s := sin(TAU * 52 * f * exp(-f * 9)) * exp(-f * 11) * (1.0 if art in [2, 4, 6] or i % 2 == 0 else 0.0) * .9
		if i % 2 == 1: s += (r.randf() * 2 - 1) * exp(-f * 19) * .42
		s += (r.randf() * 2 - 1) * exp(-h * 70) * .16; var w := fposmod(ph, 1.0); s += (signf(w - .5) * .16 if hart else (absf(w * 4 - 2) - 1) * .24) * exp(-f * 3.0); var m := int(q * 2); var hn: float = gr * 4 * pow(2.0, ([0, 3, 7, 10, 7, 3, 5, 12][(m * 3 + art) % 8]) / 12.0); s += sin(TAU * hn * t) * exp(-h * 9) * .10 * (1.0 if (m + art) % 3 else 0.0); b.encode_s16(j * 2, int(clampf(s, -1, 1) * 24000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.data = b; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n; return w
func da(n: String, p: Vector3, db := 0.0) -> void: var a := pool[i]; i = (i + 1) % pool.size(); a.stream = st[n]; a.global_position = p; a.volume_db = db; a.pitch_scale = randf_range(.94, 1.06); a.play()
func hier(n: String, db := -6.0) -> void: flach.stream = st[n]; flach.volume_db = db; flach.play()
