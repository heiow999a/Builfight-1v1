class_name Nachlader
extends Node
# Web: Skins und Gleiter liegen in einem zweiten Paket, das geladen wird, sobald die Lobby steht. Bis dahin gibt es Ersatz.
# In der APK ist alles enthalten, dann tut diese Klasse nichts.
signal fertig
static var ich: Nachlader; var http: HTTPRequest; var anteil := 0.0; var laeuft := false; var offen: Array = [] # Figuren, die auf ihren Skin warten
static func da(id: String) -> bool: return id == "" or Soldat.NM.has(id) or FileAccess.file_exists("res://teile/%s.dat" % id)
static func skin(id: String) -> String: # sofort zeigbarer Ersatz
	if da(id): return id
	return "s%02d" % (absi(id.hash()) % 4 + 1)
static func warten(s: Soldat) -> void: if ich and ich.laeuft: ich.offen.append(weakref(s))
func _init() -> void: ich = self
func start() -> void:
	if laeuft or not OS.has_feature("web") or da("s20"): return
	laeuft = true; http = HTTPRequest.new(); http.use_threads = false; http.download_chunk_size = 1 << 18; add_child(http); http.request_completed.connect(_da)
	var basis := str(JavaScriptBridge.eval("location.href.split(/[?#]/)[0].replace(/[^\\/]*$/,'')", true)); if http.request(basis + "extra.pck.gz?v=" + FileAccess.get_file_as_string("res://version.txt").strip_edges()) != OK: laeuft = false
func _process(_dt: float) -> void: if laeuft and http and http.get_body_size() > 0: anteil = float(http.get_downloaded_bytes()) / http.get_body_size()
func _da(res: int, code: int, _k: PackedStringArray, inhalt: PackedByteArray) -> void:
	http.queue_free(); http = null
	if res != OK or code != 200: laeuft = false; print("NACHLADEN fehlgeschlagen ", res, " ", code); return
	var roh := inhalt if inhalt.slice(0, 4).get_string_from_ascii() == "GDPC" else inhalt.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP); inhalt = PackedByteArray(); await get_tree().process_frame
	var p := "user://extra.pck"; var f := FileAccess.open(p, FileAccess.WRITE); f.store_buffer(roh); f.close(); roh = PackedByteArray(); await get_tree().process_frame
	var ok := ProjectSettings.load_resource_pack(p, false); laeuft = false; anteil = 1.0; print("NACHLADEN ", "fertig" if ok else "Paket unlesbar", " s20=", da("s20"))
	if not ok: return
	for w: WeakRef in offen: var s: Soldat = w.get_ref(); if s and is_instance_valid(s): s.kleide(s.skin_id); await get_tree().process_frame
	offen.clear(); fertig.emit()
