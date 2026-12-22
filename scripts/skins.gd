class_name Skins
# Skin-Verwaltung: die einzige Stelle, die Netz und Material eines Skins kennt. Lobby, Spind, Shop, Vorschaubilder, Mitspieler und Bots
# rufen alle Skins.anwenden(). Neuer Skin = drei Bilder + Netz in teile/, eine Zeile in Katalog.SKINS und bei Bedarf eine hier.
# art: 0 Stoff, 1 Nebel, 2 Eis, 3 Rüstung, 4 Lava. rand: Randlicht (Farbe, Stärke). Alles andere hat gute Vorgaben.
const DEF := {
	"s08": {art = 2, f1 = Color("2f7fb8"), f2 = Color("8fdcff"), f3 = Color("f2fcff"), rand = Color(.55, .85, 1, .55), glut = 2.6},
	"s09": {art = 4, f1 = Color("ff3a05"), f2 = Color("ffb640"), f3 = Color("ffe08a"), rand = Color(1, .35, .08, .22), glut = 3.2},
	"s19": {art = 3, f1 = Color("c9d0d8"), f2 = Color("e0b04a"), rand = Color(.80, .88, 1, .30), korn = .05},
	"s20": {art = 1, f1 = Color("1a0b4a"), f2 = Color("7a24c9"), f3 = Color("ff58c8"), rand = Color(.72, .40, 1, .75), glut = 2.6, korn = .03},
	"s01": {rand = Color(1, .55, .20, .25), glut = 2.4}, "s11": {art = 3, rand = Color(.62, .45, 1, .40), glut = 2.6, korn = .02}, "s12": {rand = Color(.45, 1, .25, .25), glut = 2.4}, "s15": {rand = Color(1, .80, .35, .25)}, "s16": {rand = Color(1, .25, .75, .30), glut = 2.4}, "s18": {rand = Color(.5, 1, .4, .20), glut = 2.6}, "s13": {rand = Color(1, .55, .15, .25), glut = 2.6}}
static var _m := {}
const ECHT := ["s00", "s21", "s22", "s23", "s24"] # Soldaten aus Microsoft Rocketbox (MIT)
static var _detail: Texture2D
static func pfad(id: String) -> String: return "res://modelle/soldat" if id == "" else ("res://modelle/soldat_fern" if id == "@fern" else "res://teile/" + id)
static func material(id: String) -> ShaderMaterial: # gemeinsames Grundmaterial, nie direkt verändern
	if _m.has(id): return _m[id]
	if _detail == null: _detail = load("res://tex/skin_detail.png")
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/skin.gdshader"); m.set_shader_parameter("detail", _detail); var p := pfad(id); var alt := p.begins_with("res://modelle")
	m.set_shader_parameter("c", load(p + ("_c.png" if alt else "_c.jpg"))); m.set_shader_parameter("n", load(p + ("_n.png" if alt else "_n.jpg"))); if not alt: m.set_shader_parameter("m", load(p + "_m.png"))
	if alt: m.set_shader_parameter("rand", Color(.80, .88, 1, .03)); m.set_shader_parameter("korn", .05)
	if id in ECHT: m.set_shader_parameter("rand", Color(.8, .88, 1, .02)); m.set_shader_parameter("korn", .03)
	for k: String in DEF.get(id, {}): m.set_shader_parameter(k, DEF[id][k])
	_m[id] = m; return m
static func anwenden(s: Soldat, id: String) -> void: # überall derselbe Weg; Rucksack, Helm und Rüstung gehören zum Netz des Skins
	s.skin_id = id; s.ersatz = ""
	if not Nachlader.da(id): Nachlader.anfordern(id); Nachlader.warten(s); id = Nachlader.skin(id); s.ersatz = id
	if id == "": id = "s00"
	var echt := id in ECHT; s.knochen(id); s.m1.mesh = Soldat.teil(id); s.m2.mesh = null if echt else Soldat.teil(id + "f"); s.m1.visibility_range_end = 260.0 if echt else 22.0
	s.haut1 = material(id).duplicate(); s.haut2 = s.haut1; s.m1.material_override = s.haut1; s.m2.material_override = s.haut2; beleuchten(s, s.licht)
static func beleuchten(s: Soldat, l: float) -> void: # Raumhelligkeit und Teamtönung des Rekruten
	var k := lerpf(.62, 1.0, l); var t := Vector3(s.farbe.r * .90, s.farbe.g * .88, s.farbe.b * .84) if s.skin_id == "" and s.farbe != Color.WHITE else Vector3.ONE
	for m: ShaderMaterial in [s.haut1, s.haut2]: m.set_shader_parameter("licht", k); m.set_shader_parameter("toenung", t)
static func vorladen(id: String) -> void:
	if id == "": id = "s00"
	material(id); Soldat.teil(id); if not id in ECHT: Soldat.teil(id + "f")
static func gleich(a: Soldat, b: Soldat) -> String: # Prüfung: tragen zwei Figuren wirklich dasselbe? "" = ja
	if a.m1.mesh != b.m1.mesh or a.m2.mesh != b.m2.mesh: return "anderes Netz"
	if a.haut1.shader != b.haut1.shader: return "anderer Shader"
	for k: String in ["c", "n", "m", "detail", "art", "f1", "f2", "f3", "rand", "glut", "korn"]: if a.haut1.get_shader_parameter(k) != b.haut1.get_shader_parameter(k): return "Wert " + k
	return ""
