extends Node
# Gemeinsame Werte und Einstellungen. EIN Raster für Häuser und Bauteile.
const T := 5.12          # Zellbreite
const H := 3.84          # Etagenhöhe
const D := 0.30          # Wandstärke
const OB := 0.06         # Bodenoberkante über Etagenlinie
const UB := 0.12         # Deckenunterkante unter Etagenlinie
var qual := 1            # 0 niedrig, 1 mittel, 2 hoch
var empf := 1.0
var name_ich := "Spieler"
var touch := false
var shot := ""           # Prüfmodus (Bildaufnahme)
var args := {}
var mobil := false       # läuft auf einem Gerät mit Touchscreen
var pad := false         # Controller wird gerade benutzt
var edit_auto := true    # Editieren beim Loslassen bestätigen
var padx := 1.0
var neu_preset := true
# Admin-Menü (Code 0001), wirkt nur ohne Mitspieler
const ADEF := {unl = false, aim = false, aimStr = 85.0, aimFov = 40.0, aimBone = 0.0, aimKey = 0.0, aimFovShow = true, aimVis = false, wallHit = true, wallAll = 1.0, trig = false, trigMs = 60.0, noRec = false, noSpr = false, rapid = 100.0, infAmmo = false, instRel = false, esp = false, chams = true, box = true, name = true, dist = true, hp = true, wpn = true, line = false, loot = false, espD = 1000.0, radar = false, god = false, speed = 100.0, jump = 100.0, fly = false, noclip = false, freeze = false, stufe = 1.0, storm = false, time = 100.0, unbreak = false, infMats = false}
var adm := ADEF.duplicate()
const EDEF := {touch_ziel = 1.0, touch_bau = 1.0, pad_ziel = 1.0, pad_bau = 1.0, tot = .14, invy = false, hilfe = true, hud_g = 1.0, hud_a = 1.0, pos = {}, aufl = 1.0, fps = 120.0, sicht = 65.0, schatten = true, laut = 1.0, musik = 1.0, fps_an = 0.0, schritt = 1.0, laute = true, ultra = false, renn = false, rutsch_k = false}
const PRESET := ["120fps-Performance", "Balanced", "Quality"]
var sparen := 0 # 0 bis 3: zusätzliche Sparstufen, wenn das Gerät warm wird
var E := EDEF.duplicate(true) # alles aus dem Menü Optionen
func preset(i: int) -> void: # setzt Bildrate, Auflösung, Schatten und Dichte zusammen
	qual = i; sparen = 0; E.fps = [120.0, 60.0, 60.0][i]; E.aufl = [.85, 1.0, 1.0][i]; E.schatten = true
func a_ok() -> bool: return adm.unl and not Netz.aktiv()
func a(k: String) -> bool: return a_ok() and adm[k]
func az(k: String) -> float: return float(adm[k]) if a_ok() else float(ADEF[k])
func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var k := a.trim_prefix("--").split("=")
		args[k[0]] = k[1] if k.size() > 1 else "1"
	if OS.has_feature("web"):
		var q: Variant = JavaScriptBridge.eval("location.search.slice(1)", true)
		if q is String:
			for a: String in (q as String).split("&", false):
				var k := a.split("=")
				args[k[0]] = k[1].uri_decode() if k.size() > 1 else "1"
	touch = DisplayServer.is_touchscreen_available() or args.has("touch"); mobil = touch
	qual = 2 # 8.0: höchste Stufe überall, Schärfe vor Bildrate
	var cf := ConfigFile.new()
	if cf.load("user://einstellungen.cfg") == OK:
		qual = cf.get_value("a", "qual", qual); empf = cf.get_value("a", "empf", 1.0); name_ich = cf.get_value("a", "name", name_ich); edit_auto = cf.get_value("a", "edit_auto", true); padx = cf.get_value("a", "padx", 1.0)
		for k: String in EDEF: E[k] = cf.get_value("e", k, EDEF[k])
		for k: String in ADEF: adm[k] = cf.get_value("adm", k, ADEF[k])
		neu_preset = int(cf.get_value("a", "stand", 0)) < 53
		if int(cf.get_value("a", "stand", 0)) < 81: qual = 2; E.aufl = 1.0; E.fps = 60.0 # 8.0 startet einmal in voller Schärfe
		if int(cf.get_value("a", "stand", 0)) < 51: # neue Voreinstellungen einmal übernehmen
			E.fps = 120.0; for k: String in ["aimStr", "aimFov", "aimKey", "espD"]: adm[k] = ADEF[k]
	if args.has("qual"): qual = int(args["qual"])
	if args.has("name"): name_ich = args["name"]
func sichern() -> void:
	var cf := ConfigFile.new()
	cf.set_value("a", "stand", 81); cf.set_value("a", "qual", qual); cf.set_value("a", "empf", empf); cf.set_value("a", "name", name_ich); cf.set_value("a", "edit_auto", edit_auto); cf.set_value("a", "padx", padx)
	for k: String in E: cf.set_value("e", k, E[k])
	for k: String in adm: cf.set_value("adm", k, adm[k])
	cf.save("user://einstellungen.cfg"); verfahren_merken()
func verfahren_merken() -> void: # Handy: normal der Vulkan-Weg "mobile" (für Handychips gebaut, sieht hier gleich aus); "Ultra-Effekte" brauchen forward_plus. Gilt ab dem nächsten Start
	if not OS.has_feature("mobile") and not args.has("verfahren"): return
	var soll := "forward_plus" if E.get("ultra", false) else "mobile"; var cf := ConfigFile.new(); cf.load("user://renderer.cfg")
	if cf.get_value("rendering", "renderer/rendering_method.mobile", "mobile") == soll: return
	cf.set_value("rendering", "renderer/rendering_method.mobile", soll); cf.save("user://renderer.cfg")
