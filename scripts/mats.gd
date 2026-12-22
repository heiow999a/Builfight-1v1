class_name Mats
# Alle Oberflächen an einer Stelle: Häuser, Bauteile und Requisiten teilen sich dieselben Materialien.
static var M := {}
static var _n: Texture2D
static func rausch() -> Texture2D:
	if _n == null: _n = load("res://tex/rausch.png")
	return _n
static func tex(n: String) -> Texture2D: return load("res://tex/%s.jpg" % n)
const MATT := .70 # gedämpfte Farben wie in den Zielbildern
static var _sh := {}
static func shader(n: String) -> Shader: # sparsame Fassung für 120fps-Performance und Balanced, volle nur bei Quality
	if not _sh.has(n): var q: Shader = load("res://shaders/%s.gdshader" % n); var z := Shader.new(); z.code = q.code.replace("//KLEIN", "#define KLEIN") if G.qual < 2 else q.code; _sh[n] = z
	return _sh[n]
static func std(t: String, scale: Vector2, tint := Color.WHITE, metal := 0.0, nstr := 1.0, sat := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/std.gdshader")
	m.set_shader_parameter("c", tex(t + "_c")); m.set_shader_parameter("n", tex(t + "_n")); m.set_shader_parameter("scale", scale); m.set_shader_parameter("tint", tint); m.set_shader_parameter("metal", metal); m.set_shader_parameter("nstr", nstr); m.set_shader_parameter("sat", sat * MATT); return m
static func mixm(a: String, b: String, sa: Vector2, sb: Vector2, ta: Color, tb: Color, grenze: float, kante := .018, relief := 1.0, satt := 1.0, sattb := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader("mix")
	for k: Array in [["ac", tex(a + "_c")], ["an", tex(a + "_n")], ["bc", tex(b + "_c")], ["bn", tex(b + "_n")], ["rausch", rausch()], ["sa", sa], ["sb", sb], ["ta", ta], ["tb", tb], ["grenze", grenze], ["kante", kante], ["relief", relief], ["satt", satt * MATT], ["sattb", sattb * MATT]]: m.set_shader_parameter(k[0], k[1])
	return m
static func hol(n: String) -> Material:
	if M.has(n): return M[n]
	var m: Material
	match n:
		"putz": m = mixm("putz", "ziegel", Vector2(.30, .30), Vector2(.55, .55), Color(.93, .91, .86), Color(.92, .82, .74), .66, .016, 1.0, .8)
		"putz2": m = mixm("putz", "ziegel", Vector2(.30, .30), Vector2(.55, .55), Color(.90, .84, .74), Color(.92, .82, .74), .64, .016, 1.0, 1.0)
		"innen": m = mixm("putz", "ziegel", Vector2(.33, .33), Vector2(.55, .55), Color(.84, .84, .81), Color(.84, .78, .74), .655, .016, 1.0, .9)
		"ziegelwand": m = mixm("ziegel", "putz", Vector2(.55, .55), Vector2(.30, .30), Color(1.0, .88, .80), Color(.93, .90, .84), .56, .03, .5, .85)
		"decke": m = mixm("putz", "beton", Vector2(.28, .28), Vector2(.35, .35), Color(.78, .78, .75), Color(.70, .69, .66), .60, .02, .8, .8)
		"dielen": m = mixm("dielen", "schutt", Vector2(.42, .42), Vector2(.55, .55), Color(.80, .76, .72), Color(.74, .72, .68), .59, .08, .15, .72)
		"betonboden": m = mixm("beton", "schutt", Vector2(.3, .3), Vector2(.5, .5), Color(.95, .94, .9), Color(.8, .77, .7), .67, .08, .15)
		"beton": m = std("beton", Vector2(.32, .32), Color(1.0, .98, .94))
		"rostblech": m = mixm("wellblech", "rostblech", Vector2(.42, .42), Vector2(.42, .42), Color(.92, .97, 1.0), Color(1.12, 1.0, .92), .56, .13, .1, .9, .55)
		"rostblech_i": m = hol("rostblech").duplicate()
		"dachblech_i": m = hol("dachblech").duplicate(); (m as ShaderMaterial).set_shader_parameter("raum", 1.7)
		"dachblech": m = mixm("rostblech", "wellblech", Vector2(.42, .42), Vector2(.42, .42), Color(1.05, .96, .90), Color(.72, .72, .70), .52, .13, .1, .55)
		"ziegeldach": m = mixm("dachziegel", "dachgrau", Vector2(.40, .40), Vector2(.40, .40), Color(.80, .66, .58), Color(.66, .62, .58), .60, .10, 0.0, .72)
		"graudach": m = std("dachgrau", Vector2(.40, .40), Color(1, .98, .95), 0.0, 1.2)
		"holz": m = std("holz", Vector2(.55, .55), Color(.62, .55, .49), 0.0, 1.2, .80)
		"altholz": m = std("altholz", Vector2(.5, .5), Color(1.12, 1.0, .86), 0.0, 1.2)
		"bauholz": m = std("altholz", Vector2(.6, .6), Color(1.06, .94, .80), 0.0, 1.2, .66)
		"weissholz": m = std("holz", Vector2(.7, .7), Color(2.3, 2.25, 2.1), 0.0, .8, .25)
		"metall": m = std("lack", Vector2(.6, .6), Color(.9, .9, .88), .2)
		"olivlack": m = std("lack", Vector2(.35, .35), Color(.95, 1.0, .70), .05, .6, .55)
		"dunkel": m = std("lack", Vector2(1, 1), Color(.22, .22, .22), .3, .5, .3)
		"gold": m = std("lack", Vector2(1.2, 1.2), Color(1.75, 1.18, .36), .55, .5)
		"fels": m = std("fels", Vector2(.25, .25), Color(.9, .9, .88))
		"glas":
			var g := StandardMaterial3D.new(); g.albedo_color = Color(.5, .56, .58, .22); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.roughness = .12; g.metallic_specular = .8; m = g
		"loch":
			var g := StandardMaterial3D.new(); g.albedo_color = Color(.02, .02, .02); g.roughness = 1.0; m = g
		"zaun":
			var g := StandardMaterial3D.new(); g.albedo_texture = load("res://tex/zaun.png"); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; g.alpha_scissor_threshold = .35; g.cull_mode = BaseMaterial3D.CULL_DISABLED; g.roughness = .7; g.albedo_color = Color(.62, .58, .54); m = g
		"draht":
			var g := StandardMaterial3D.new(); g.albedo_color = Color(.06, .06, .06); g.roughness = .9; m = g
		_: push_error("Material fehlt: " + n)
	if n in ["innen", "decke", "dielen", "betonboden", "holz", "rostblech_i"]: (m as ShaderMaterial).set_shader_parameter("raum", 3.6 if n != "decke" else 3.8)
	M[n] = m; return m
