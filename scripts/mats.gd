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
	if not _sh.has(n): var q: Shader = load("res://shaders/%s.gdshader" % n); var z := Shader.new(); z.code = q.code.replace("//KLEIN", "#define KLEIN") if G.qual < 2 or G.mobil and n == "gelaende" else q.code; _sh[n] = z
	return _sh[n]
static func std(t: String, scale: Vector2, tint := Color.WHITE, metal := 0.0, nstr := 1.0, sat := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/std.gdshader")
	m.set_shader_parameter("c", tex(t + "_c")); m.set_shader_parameter("n", tex(t + "_n")); m.set_shader_parameter("scale", scale); m.set_shader_parameter("tint", tint); m.set_shader_parameter("metal", metal); m.set_shader_parameter("nstr", nstr); m.set_shader_parameter("sat", sat * MATT); return m
# Baustoffe im Textur-Array: Name -> [Lage, Wiederholungen je Meter, Tönung, Raumlicht]
const RL := 1.7
static var STOFF := {
	putz = [0, Vector2(.4, .4), Color(1, .99, .97)], putz_warm = [0, Vector2(.4, .4), Color(.97, .92, .84)], putz_grau = [0, Vector2(.4, .4), Color(.70, .71, .72)], putz_dunkel = [0, Vector2(.4, .4), Color(.47, .48, .50)], akzent = [0, Vector2(.4, .4), Color(.47, .60, .62)],
	lamelle = [1, Vector2(.5, .5), Color(1, 1, 1)], lamelle_hell = [1, Vector2(.5, .5), Color(1, 1, 1)], lamelle_dunkel = [1, Vector2(.5, .5), Color(.50, .50, .52)], falz = [2, Vector2(.5, .5), Color(.41, .43, .45)], falz_grau = [2, Vector2(.5, .5), Color(.58, .60, .62)], klinker = [3, Vector2(.5, .5), Color(1, 1, 1)], ziegelwand = [3, Vector2(.5, .5), Color(1, 1, 1)], ziegeldach = [3, Vector2(.5, .5), Color(.9, .85, .85)], klinker_sand = [3, Vector2(.5, .5), Color(1, .97, .90)],
	putz_gelb = [0, Vector2(.4, .4), Color(.99, .945, .84)], putz_blau = [0, Vector2(.4, .4), Color(.88, .925, .94)], holz_weiss = [6, Vector2(.667, .667), Color(1.0, .99, .96)], holz_blau = [6, Vector2(.667, .667), Color(.52, .60, .66)], bohlen = [6, Vector2(.45, .45), Color(.60, .50, .40)], lamelle_rot = [6, Vector2(.5, .5), Color(.70, .42, .35)], falz_gruen = [2, Vector2(.5, .5), Color(.33, .42, .36)],
	trapez_blau = [8, Vector2(.5, .5), Color(.40, .50, .61)], trapez_rot = [8, Vector2(.5, .5), Color(.62, .40, .35)], trapez_gelb = [8, Vector2(.5, .5), Color(.84, .72, .46)], trapez_gruen = [8, Vector2(.5, .5), Color(.42, .50, .42)], lack_rot = [7, Vector2(1, 1), Color(.74, .32, .27)], lack_blau = [7, Vector2(1, 1), Color(.20, .36, .56)], lack_gelb = [7, Vector2(1, 1), Color(.90, .74, .26)], gruen = [7, Vector2(1, 1), Color(.30, .46, .26)], stroh = [10, Vector2(.7, 3.0), Color(1.0, .86, .50)], borke = [10, Vector2(1, .5), Color(.46, .37, .30)], erde = [14, Vector2(1.6, 1.6), Color(.42, .32, .24)], sand = [14, Vector2(2.4, 2.4), Color(1.0, .88, .66)], saegemehl = [14, Vector2(3, 3), Color(1.0, .78, .48)], sport = [4, Vector2(.4, .4), Color(.62, .34, .26)], asphalt = [4, Vector2(.6, .6), Color(.44, .45, .46)], wasser = [32, Vector2(1, 1), Color(.16, .50, .60)], lampe_rot = [48, Vector2(1, 1), Color(1, .16, .10)],
	beton = [4, Vector2(.4, .4), Color(1, .99, .97)], trapez = [8, Vector2(.5, .5), Color(.50, .53, .56)], trapez_hell = [8, Vector2(.5, .5), Color(.86, .87, .87)], platten = [9, Vector2(.4167, .4167), Color(1, 1, 1)], altholz = [10, Vector2(1, 1), Color(1, 1, 1)], bauholz = [10, Vector2(.8, .8), Color(1, 1, 1)], fels = [11, Vector2(.25, .25), Color(1, 1, 1)], solar = [12, Vector2(1, .588), Color(1, 1, 1)], kies = [14, Vector2(.833, .833), Color(1, .99, .97)], rost = [15, Vector2(.5, .5), Color(1, 1, 1)], rostblech = [7, Vector2(1, 1), Color(.52, .55, .57)], dachblech = [8, Vector2(.5, .5), Color(.62, .64, .65)],
	metall = [7, Vector2(1, 1), Color(.55, .57, .59)], rahmen = [7, Vector2(1, 1), Color(.29, .30, .315)], latte = [6, Vector2(.667, .667), Color(.72, .70, .66)], dunkel = [7, Vector2(1, 1), Color(.16, .165, .17)], draht = [7, Vector2(1, 1), Color(.10, .10, .10)], weissholz = [7, Vector2(1, 1), Color(1, 1, .98)], olivlack = [7, Vector2(1, 1), Color(.44, .47, .36)], loch = [32, Vector2(1, 1), Color(.12, .15, .18)], fenster = [32, Vector2(1, 1), Color(.17, .21, .25)], lampe = [48, Vector2(1, 1), Color(1, .86, .62)],
	innen = [0, Vector2(.4, .4), Color(.96, .95, .92), RL], innen2 = [0, Vector2(.4, .4), Color(.76, .81, .79), RL], innen_blech = [8, Vector2(.5, .5), Color(.78, .79, .79), RL], dach_innen = [8, Vector2(.5, .5), Color(.62, .63, .63), RL * .8], decke = [0, Vector2(.4, .4), Color(.98, .98, .96), RL], dielen = [5, Vector2(.5, .5), Color(1, 1, 1), RL], betonboden = [4, Vector2(.4, .4), Color(.92, .91, .89), RL], fliesen = [9, Vector2(.4167, .4167), Color(1, .99, .96), RL], holz = [6, Vector2(.667, .667), Color(.95, .93, .90), RL * .8],
	m_holz = [6, Vector2(.667, .667), Color(.98, .96, .92), RL], m_dunkel = [6, Vector2(.667, .667), Color(.60, .55, .51), RL], m_weiss = [7, Vector2(1, 1), Color(.98, .98, .97), RL], m_grau = [13, Vector2(2, 2), Color(.50, .53, .56), RL], m_stoff = [13, Vector2(2, 2), Color(.86, .83, .77), RL], m_blau = [13, Vector2(2, 2), Color(.33, .44, .52), RL], m_metall = [7, Vector2(1, 1), Color(.34, .35, .36), RL], m_schirm = [32, Vector2(1, 1), Color(.05, .06, .07)]}
const FEIN := ["innen", "innen2", "innen_blech", "dach_innen", "decke", "dielen", "betonboden", "fliesen", "holz", "m_holz", "m_dunkel", "m_weiss", "m_grau", "m_stoff", "m_blau", "m_metall", "m_schirm"]
static func gruppe(m: String) -> String: # Netzfläche: "a" Hülle, "a#" nur aus der Nähe, sonst eigenes Material
	var n := m.trim_suffix("#"); return m if not STOFF.has(n) else ("a#" if n in FEIN or m.ends_with("#") else "a")
static func hol(n: String) -> Material:
	if M.has(n): return M[n]
	var m: Material
	if STOFF.has(n) and n != "dunkel": return hol("a")
	match n:
		"a":
			var s := ShaderMaterial.new(); s.shader = shader("bau"); s.set_shader_parameter("c", load("res://tex/flaechen_c.jpg")); s.set_shader_parameter("n", load("res://tex/flaechen_n.jpg")); s.set_shader_parameter("rausch", rausch()); m = s
		"dunkel":
			var g := StandardMaterial3D.new(); g.albedo_color = Color(.09, .09, .095); g.roughness = .5; m = g
		"gold":
			var g := StandardMaterial3D.new(); g.albedo_color = Color(.95, .66, .22); g.metallic = .6; g.roughness = .32; m = g
		"glas":
			var g := StandardMaterial3D.new(); g.albedo_color = Color(.10, .14, .17, .34); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.roughness = .04; g.metallic_specular = 1.0; m = g
		"zaunnetz":
			var g := StandardMaterial3D.new(); g.albedo_color = Color(.05, .05, .05, .55); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.cull_mode = BaseMaterial3D.CULL_DISABLED; m = g
		"zaun":
			var g := StandardMaterial3D.new(); g.albedo_texture = load("res://tex/zaun.png"); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; g.alpha_scissor_threshold = .35; g.cull_mode = BaseMaterial3D.CULL_DISABLED; g.roughness = .7; g.albedo_color = Color(.62, .58, .54); m = g
		_: push_error("Material fehlt: " + n)
	M[n] = m; return m
