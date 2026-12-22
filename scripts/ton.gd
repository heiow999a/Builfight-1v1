class_name Ton
extends Node3D
# Geräusche werden beim Start berechnet, keine Tondateien nötig
var st := {}; var pool: Array[AudioStreamPlayer3D] = []; var i := 0; var flach := AudioStreamPlayer.new()
func _ready() -> void:
	st.gewehr = _k(.34, func(t: float, r: float) -> float: return r * exp(-t * 26) * 1.1 + sin(t * 520 * exp(-t * 9)) * exp(-t * 17) * .8 + r * exp(-t * 8) * .16)
	st.flinte = _k(.6, func(t: float, r: float) -> float: return r * exp(-t * 14) * 1.2 + sin(t * 330 * exp(-t * 7)) * exp(-t * 10) * .9 + r * exp(-t * 5) * .2)
	st.praezision = _k(.9, func(t: float, r: float) -> float: return r * exp(-t * 18) * 1.3 + sin(t * 380 * exp(-t * 6)) * exp(-t * 9) * .8 + r * exp(-t * 3.4) * .22)
	st.pistole = _k(.25, func(t: float, r: float) -> float: return r * exp(-t * 36) + sin(t * 700 * exp(-t * 12)) * exp(-t * 24) * .7)
	st.schritt = _k(.12, func(t: float, r: float) -> float: return r * exp(-t * 60) * .5 + sin(t * 420) * exp(-t * 50) * .3)
	st.bau = _k(.22, func(t: float, r: float) -> float: return (sin(t * 1100) + sin(t * 1730) * .6) * exp(-t * 32) * .5 + r * exp(-t * 45) * .6 + sin(maxf(0, t - .08) * 900) * exp(-maxf(0, t - .08) * 40) * (.5 if t > .08 else 0.0))
	st.hacke = _k(.18, func(t: float, r: float) -> float: return sin(t * 2600) * exp(-t * 40) * .4 + r * exp(-t * 50) * .7)
	st.bruch = _k(.5, func(t: float, r: float) -> float: return r * exp(-t * 9) * (.6 + .4 * sin(t * 90)) * .8)
	st.treffer = _k(.07, func(t: float, _r: float) -> float: return sin(t * 6200) * exp(-t * 55) * .6)
	st.laden = _k(.16, func(t: float, r: float) -> float: return r * (exp(-t * 90) + (exp(-(t - .09) * 80) if t > .09 else 0.0)) * .6)
	st.nimm = _k(.14, func(t: float, _r: float) -> float: return sin(t * (2200 + t * 9000)) * exp(-t * 22) * .35)
	for k in 14: var p := AudioStreamPlayer3D.new(); p.unit_size = 9; p.max_distance = 260; p.attenuation_filter_cutoff_hz = 6000; add_child(p); pool.append(p)
	add_child(flach)
func _k(l: float, f: Callable) -> AudioStreamWAV:
	var n := int(l * 22050); var b := PackedByteArray(); b.resize(n * 2); var r := RandomNumberGenerator.new(); r.seed = n; var z := 0.0
	for j in n: z = lerpf(z, r.randf_range(-1, 1), .72); b.encode_s16(j * 2, int(clampf(f.call(j / 22050.0, z), -1, 1) * 30000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.data = b; return w
func da(n: String, p: Vector3, db := 0.0) -> void: var a := pool[i]; i = (i + 1) % pool.size(); a.stream = st[n]; a.global_position = p; a.volume_db = db; a.pitch_scale = randf_range(.94, 1.06); a.play()
func hier(n: String, db := -6.0) -> void: flach.stream = st[n]; flach.volume_db = db; flach.play()
