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
	touch = DisplayServer.is_touchscreen_available() or args.has("touch")
	if touch and not args.has("qual"): qual = 1
	elif not touch: qual = 2
	var cf := ConfigFile.new()
	if cf.load("user://einstellungen.cfg") == OK:
		qual = cf.get_value("a", "qual", qual); empf = cf.get_value("a", "empf", 1.0); name_ich = cf.get_value("a", "name", name_ich)
	if args.has("qual"): qual = int(args["qual"])
	if args.has("name"): name_ich = args["name"]
func sichern() -> void:
	var cf := ConfigFile.new()
	cf.set_value("a", "qual", qual); cf.set_value("a", "empf", empf); cf.set_value("a", "name", name_ich); cf.save("user://einstellungen.cfg")
