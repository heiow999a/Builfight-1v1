class_name Nachlader
extends Node
# Web: jeder Skin (ab 5, auch die Soldaten s21 bis s24) und jeder Gleiter ist ein eigenes kleines Paket. Reihenfolge: gerade ausgewählt, eigene Ausrüstung, dann der Rest
# in der Lobby im Hintergrund. Bis ein Paket da ist, trägt die Figur Ersatz. In der APK ist alles enthalten, dann tut diese Klasse nichts.
signal da_ist(id: String)
static var ich: Nachlader; var http: HTTPRequest; var reihe: Array[String] = []; var jetzt := ""; var pause := 0.0; var fehler := {}; var offen: Array = []; var basis := ""; var version := ""
var ruhig := Callable() # liefert true, wenn im Hintergrund geladen werden darf
static func da(id: String) -> bool: return id == "" or Soldat.NM.has(id) or FileAccess.file_exists("res://teile/%s.dat" % id)
static func skin(id: String) -> String: return id if da(id) else ("s00" if id in Skins.ECHT else "s%02d" % (absi(id.hash()) % 4 + 1)) # Soldaten vertritt der Rekrut
static func warten(s: Soldat) -> void: if ich and ich.basis != "": ich.offen.append(weakref(s))
static func anfordern(id: String) -> void: # drängelt sich vor
	if ich == null or ich.basis == "" or da(id) or ich.jetzt == id: return
	if id in Skins.ECHT and not (ich.ruhig.is_valid() and ich.ruhig.call()): return # Bots im laufenden Spiel: kein Laden mitten im Kampf, das Paket steht ohnehin vorn in der Reihe
	ich.reihe.erase(id); ich.reihe.push_front(id); ich.fehler.erase(id); ich.eilig = maxi(ich.eilig, 1); ich.pause = 0.0
static func laedt(id: String) -> bool: return ich != null and (ich.jetzt == id or id in ich.reihe)
func _init() -> void: ich = self
func start(eigene: Array) -> void:
	if not OS.has_feature("web"): return
	basis = str(JavaScriptBridge.eval("location.href.split(/[?#]/)[0].replace(/[^\\/]*$/,'')", true)); version = FileAccess.get_file_as_string("res://version.txt").strip_edges(); http = HTTPRequest.new(); http.use_threads = false; http.download_chunk_size = 1 << 18; add_child(http); http.request_completed.connect(_geladen)
	for id: String in eigene: if not da(id): reihe.append(id)
	for i: int in [21, 22, 23, 24] + range(5, 21): var id := "s%02d" % i; if not da(id) and not id in reihe: reihe.append(id)
	for i in range(1, 21): var id := "g%02d" % i; if not da(id) and not id in reihe: reihe.append(id)
	eilig = eigene.filter(func(id: String) -> bool: return not da(id)).size()
var eilig := 0
func _process(dt: float) -> void:
	if basis == "" or jetzt != "" or reihe.is_empty(): return
	pause -= dt; if pause > 0 or not (ruhig.is_valid() and ruhig.call()) and eilig <= 0: return
	jetzt = reihe.pop_front(); eilig -= 1; if http.request("%spaket/%s.pck.gz?v=%s" % [basis, jetzt, version]) != OK: jetzt = ""; pause = 2.0
func _geladen(res: int, code: int, _k: PackedStringArray, inhalt: PackedByteArray) -> void:
	var id := jetzt; pause = .15
	if res != OK or code != 200:
		jetzt = ""; fehler[id] = int(fehler.get(id, 0)) + 1; print("NACHLADEN ", id, " Fehler ", res, " ", code); pause = 3.0
		if fehler[id] < 4: reihe.append(id)
		return
	var roh := inhalt if inhalt.slice(0, 4).get_string_from_ascii() == "GDPC" else inhalt.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP); await get_tree().process_frame
	var p := "/tmp/%s.pck" % id; var f := FileAccess.open(p, FileAccess.WRITE); if f == null: p = "user://%s.pck" % id; f = FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(roh); f.close(); await get_tree().process_frame; var ok := ProjectSettings.load_resource_pack(p, false); jetzt = ""; print("NACHLADEN ", id, " ", "ok" if ok and da(id) else "unlesbar"); if not ok: return
	var rest := []
	for w: WeakRef in offen:
		var s: Soldat = w.get_ref(); if s == null or not is_instance_valid(s): continue
		if s.skin_id == id: s.kleide(id); await get_tree().process_frame
		else: rest.append(w)
	offen = rest; da_ist.emit(id)
