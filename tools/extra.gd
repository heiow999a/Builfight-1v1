extends SceneTree
# Pakete fürs Web: je Skin (5 bis 24) und Gleiter eine Datei. Aufruf: godot --headless --path . --script tools/extra.gd -- zielordner
func _init() -> void:
	var ziel: String = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(ziel); var n := 0
	for id in range(5, 25): var p := PCKPacker.new(); p.pck_start("%s/s%02d.pck" % [ziel, id]); n += _dazu(p, "s%02d" % id) + _dat(p, "s%02df" % id); _knochen(p, "s%02d" % id); p.flush()
	for id in range(1, 21): var p := PCKPacker.new(); p.pck_start("%s/g%02d.pck" % [ziel, id]); n += _dazu(p, "g%02d" % id); p.flush()
	print("EXTRA ", n, " Dateien in 40 Paketen"); quit()
func _knochen(p: PCKPacker, id: String) -> void: # gescannte Soldaten bringen ihre Körpermaße mit
	var q := "res://teile/%s.json" % id; if FileAccess.file_exists(q): p.add_file(q, q)
func _dat(p: PCKPacker, id: String) -> int: p.add_file("res://teile/%s.dat" % id, "res://teile/%s.dat" % id); return 1
func _dazu(p: PCKPacker, id: String) -> int:
	_dat(p, id)
	for e: String in ["_c.jpg", "_n.jpg", "_m.png"]:
		var q := "res://teile/%s%s" % [id, e]; var c := ConfigFile.new(); c.load(q + ".import"); var ct: String = c.get_value("remap", "path.etc2", c.get_value("remap", "path.astc", c.get_value("remap", "path", ""))); var neu := "user://%s%s.import" % [id, e]
		var o := ConfigFile.new(); o.set_value("remap", "importer", "texture"); o.set_value("remap", "type", "CompressedTexture2D"); o.set_value("remap", "path", ct); o.save(neu); p.add_file(q + ".import", ProjectSettings.globalize_path(neu)); p.add_file(ct, ct)
	return 7
