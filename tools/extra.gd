extends SceneTree
# Zweites Paket fürs Web: Skins 5 bis 20 und alle Gleiter. Aufruf: godot --headless --path . --script tools/extra.gd -- ziel.pck
func _init() -> void:
	var ziel: String = OS.get_cmdline_user_args()[0]; var p := PCKPacker.new(); p.pck_start(ziel); var n := 0
	for id in range(5, 21): n += _dazu(p, "s%02d" % id); n += _dat(p, "s%02df" % id)
	for id in range(1, 21): n += _dazu(p, "g%02d" % id)
	p.flush(); print("EXTRA ", n, " Dateien"); quit()
func _dat(p: PCKPacker, id: String) -> int: p.add_file("res://teile/%s.dat" % id, "res://teile/%s.dat" % id); return 1
func _dazu(p: PCKPacker, id: String) -> int:
	_dat(p, id)
	for e: String in ["_c.jpg", "_n.jpg", "_m.png"]:
		var q := "res://teile/%s%s" % [id, e]; var c := ConfigFile.new(); c.load(q + ".import"); var ct: String = c.get_value("remap", "path.etc2", c.get_value("remap", "path", "")); var neu := "user://%s%s.import" % [id, e]
		var o := ConfigFile.new(); o.set_value("remap", "importer", "texture"); o.set_value("remap", "type", "CompressedTexture2D"); o.set_value("remap", "path", ct); o.save(neu); p.add_file(q + ".import", ProjectSettings.globalize_path(neu)); p.add_file(ct, ct)
	return 7
